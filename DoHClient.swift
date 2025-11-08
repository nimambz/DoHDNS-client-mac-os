//
//  DoHClient.swift
//  DoH DNS
//

import Foundation

class DoHClient {
    private let serverURL: String
    private let session: URLSession
    
    init(serverURL: String) {
        self.serverURL = serverURL
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
    }
    
    func query(dnsMessage: Data) async throws -> Data {
        guard let url = URL(string: serverURL) else {
            print("ERROR: Invalid DoH server URL: \(serverURL)")
            throw DoHError.invalidServerURL
        }
        
        print("DoH Client: Querying \(serverURL)")
        print("DoH Client: DNS message size: \(dnsMessage.count) bytes")
        
        // Create URL with dns parameter (base64url encoded)
        let base64String = dnsMessage.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "dns", value: base64String)]
        
        guard let requestURL = components?.url else {
            print("ERROR: Failed to create request URL")
            throw DoHError.invalidServerURL
        }
        
        // Try POST first (more reliable for DoH)
        do {
            print("DoH Client: Trying POST method...")
            return try await performPOSTRequest(dnsMessage: dnsMessage, url: url)
        } catch {
            print("DoH Client: POST failed: \(error.localizedDescription), trying GET...")
            // Fallback to GET
            var request = URLRequest(url: requestURL)
            request.httpMethod = "GET"
            request.setValue("application/dns-message", forHTTPHeaderField: "Accept")
            request.setValue("application/dns-message", forHTTPHeaderField: "Content-Type")
            
            do {
                return try await performGETRequest(request: request)
            } catch {
                print("DoH Client: GET also failed: \(error.localizedDescription)")
                throw error
            }
        }
    }
    
    private func performGETRequest(request: URLRequest) async throws -> Data {
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw DoHError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw DoHError.serverError(statusCode: httpResponse.statusCode)
        }
        
        guard httpResponse.value(forHTTPHeaderField: "Content-Type")?.contains("application/dns-message") == true else {
            throw DoHError.invalidContentType
        }
        
        return data
    }
    
    private func performPOSTRequest(dnsMessage: Data, url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/dns-message", forHTTPHeaderField: "Content-Type")
        request.setValue("application/dns-message", forHTTPHeaderField: "Accept")
        request.httpBody = dnsMessage
        request.timeoutInterval = 10
        
        print("DoH Client: Sending POST request to \(url.absoluteString)")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("ERROR: Invalid HTTP response")
            throw DoHError.invalidResponse
        }
        
        print("DoH Client: HTTP status: \(httpResponse.statusCode)")
        
        guard httpResponse.statusCode == 200 else {
            print("ERROR: HTTP error \(httpResponse.statusCode)")
            throw DoHError.serverError(statusCode: httpResponse.statusCode)
        }
        
        print("DoH Client: Received response: \(data.count) bytes")
        return data
    }
}

enum DoHError: LocalizedError {
    case invalidServerURL
    case invalidResponse
    case invalidContentType
    case serverError(statusCode: Int)
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidServerURL:
            return "Invalid DoH server URL"
        case .invalidResponse:
            return "Invalid response from DoH server"
        case .invalidContentType:
            return "Invalid content type in response"
        case .serverError(let code):
            return "Server error: \(code)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}


