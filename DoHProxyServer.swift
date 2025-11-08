//
//  DoHProxyServer.swift
//  DoH DNS
//

import Foundation
import Network

class DoHProxyServer {
    private let port: UInt16
    private let dohServerURL: String
    private var listener: NWListener?
    private let dohClient: DoHClient
    private(set) var isRunning = false
    private let listenerQueue = DispatchQueue(label: "doh.proxy.server")
    
    init(port: UInt16, dohServerURL: String) {
        self.port = port
        self.dohServerURL = dohServerURL
        self.dohClient = DoHClient(serverURL: dohServerURL)
    }
    
    func start() throws {
        guard !isRunning else { return }
        
        let parameters = NWParameters.udp
        parameters.allowLocalEndpointReuse = true
        
        // Allow binding to privileged ports if we have permissions
        if port < 1024 {
            // On macOS, binding to port 53 requires root privileges
            // This will fail if not running as root, but we'll handle it
        }
        
        let portValue = NWEndpoint.Port(rawValue: port)!
        listener = try NWListener(using: parameters, on: portValue)
        
        // Wait a moment to see if binding succeeds
        // Note: This is a synchronous wait, but it's necessary to verify binding
        let semaphore = DispatchSemaphore(value: 0)
        var bindingSucceeded = false
        
        listener?.stateUpdateHandler = { [weak self] state in
            guard let self = self else { 
                semaphore.signal()
                return 
            }
            switch state {
            case .ready:
                print("DoH Proxy Server started on port \(self.port)")
                self.isRunning = true
                bindingSucceeded = true
                semaphore.signal()
            case .failed(let error):
                print("DoH Proxy Server failed: \(error)")
                self.isRunning = false
                bindingSucceeded = false
                semaphore.signal()
            case .cancelled:
                print("DoH Proxy Server cancelled")
                self.isRunning = false
                bindingSucceeded = false
                semaphore.signal()
            default:
                break
            }
        }
        
        // For UDP, we need to handle incoming messages differently
        // NWListener for UDP will create a new connection for each incoming datagram
        listener?.newConnectionHandler = { [weak self] connection in
            guard let self = self else { return }
            // For UDP, each connection represents a single datagram exchange
            self.handleUDPConnection(connection)
        }
        
        listener?.start(queue: listenerQueue)
        
        // Wait up to 2 seconds for binding to complete
        let result = semaphore.wait(timeout: .now() + 2.0)
        
        if result == .timedOut || !bindingSucceeded {
            listener?.cancel()
            throw DoHProxyError.bindFailed(port: port)
        }
    }
    
    func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false
        print("DoH Proxy Server stopped")
    }
    
    deinit {
        stop()
    }
    
    private func handleUDPConnection(_ connection: NWConnection) {
        // For UDP, each connection represents a single request/response pair
        connection.stateUpdateHandler = { state in
            switch state {
            case .ready:
                // Start receiving the DNS query
                connection.receiveMessage { [weak self] data, context, isComplete, error in
                    guard let self = self else {
                        connection.cancel()
                        return
                    }
                    
                    if let error = error {
                        print("Receive error: \(error.localizedDescription)")
                        connection.cancel()
                        return
                    }
                    
                    if let data = data, !data.isEmpty {
                        if let endpoint = connection.currentPath?.remoteEndpoint {
                            print("Received DNS query: \(data.count) bytes from \(endpoint)")
                        } else {
                            print("Received DNS query: \(data.count) bytes")
                        }
                        // Handle the query and send response on the same connection
                        self.handleDNSQuery(data: data, connection: connection)
                    } else {
                        print("No data received")
                        connection.cancel()
                    }
                }
            case .failed(let error):
                print("Connection failed: \(error.localizedDescription)")
                connection.cancel()
            case .cancelled:
                // Connection cancelled, this is normal for UDP
                break
            default:
                break
            }
        }
        connection.start(queue: .global())
    }
    
    private func handleDNSQuery(data: Data, connection: NWConnection) {
        // Parse DNS query
        guard data.count >= 12 else {
            print("DNS query too short: \(data.count) bytes")
            connection.cancel()
            return
        }
        
        // Extract DNS message ID (first 2 bytes)
        let queryID = Data(data.prefix(2))
        let dnsQuery = data
        
        print("Processing DNS query, ID: \(queryID.map { String(format: "%02x", $0) }.joined())")
        
        // Forward to DoH server with timeout
        Task {
            do {
                print("Forwarding to DoH server: \(self.dohServerURL)")
                let response = try await withTimeout(seconds: 10) {
                    try await self.dohClient.query(dnsMessage: dnsQuery)
                }
                
                print("DoH response received: \(response.count) bytes")
                
                // Replace response ID with query ID to maintain consistency
                var responseData = response
                if responseData.count >= 2 {
                    responseData[0] = queryID[0]
                    responseData[1] = queryID[1]
                }
                
                // Send response back on the same connection
                if connection.state == .ready || connection.state == .preparing {
                    // Use contentProcessed to ensure data is sent
                    connection.send(content: responseData, contentContext: .defaultMessage, isComplete: true, completion: .contentProcessed { error in
                        if let error = error {
                            print("Send error: \(error.localizedDescription)")
                        } else {
                            print("DNS response sent successfully: \(responseData.count) bytes")
                        }
                        // Cancel connection after sending (UDP is stateless)
                        connection.cancel()
                    })
                } else {
                    print("Connection not ready for sending, state: \(connection.state)")
                    connection.cancel()
                }
            } catch {
                print("DoH query error: \(error.localizedDescription)")
                // Send error response (SERVFAIL)
                let errorResponse = self.createErrorResponse(queryID: queryID, rcode: 2)
                
                if connection.state == .ready || connection.state == .preparing {
                    connection.send(content: errorResponse, contentContext: .defaultMessage, isComplete: true, completion: .contentProcessed { sendError in
                        if let sendError = sendError {
                            print("Failed to send error response: \(sendError.localizedDescription)")
                        } else {
                            print("Sent SERVFAIL error response")
                        }
                        connection.cancel()
                    })
                } else {
                    print("Connection not ready for error response, state: \(connection.state)")
                    connection.cancel()
                }
            }
        }
    }
    
    private func withTimeout<T>(seconds: TimeInterval, operation: @escaping () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw DoHProxyError.timeout
            }
            
            guard let result = try await group.next() else {
                throw DoHProxyError.timeout
            }
            group.cancelAll()
            return result
        }
    }
    
    private func createErrorResponse(queryID: Data, rcode: UInt8) -> Data {
        var response = queryID
        // Flags: QR=1, Opcode=0, AA=0, TC=0, RD=1, RA=0, Z=0, RCODE=rcode
        response.append(contentsOf: [0x81, rcode]) // Standard query response with error
        response.append(contentsOf: [0x00, 0x01]) // QDCOUNT = 1
        response.append(contentsOf: [0x00, 0x00]) // ANCOUNT = 0
        response.append(contentsOf: [0x00, 0x00]) // NSCOUNT = 0
        response.append(contentsOf: [0x00, 0x00]) // ARCOUNT = 0
        return response
    }
}

