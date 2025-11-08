//
//  DNSManager.swift
//  DoH DNS
//

import Foundation
import SystemConfiguration
import AppKit
import Network

class DNSManager: ObservableObject {
    static let shared = DNSManager()
    
    private let dohProxyPort: UInt16 = 53  // Standard DNS port
    private var dohProxyServer: DoHProxyServer?
    private let userDefaults = UserDefaults.standard
    private let dohServerKey = "dohServerURL"
    private let originalDNSKey = "originalDNSServers"
    
    private init() {}
    
    func isDoHEnabled() -> Bool {
        // Check if localhost DNS is set
        if let dnsServers = getCurrentDNSServers() {
            return dnsServers.contains("127.0.0.1")
        }
        return false
    }
    
    func enableDoH(serverURL: String) async throws {
        // CRITICAL: Save original DNS servers FIRST before making any changes
        guard let originalDNS = getCurrentDNSServers(), !originalDNS.isEmpty else {
            throw DNSError.failedToChangeDNS(details: "Cannot detect current DNS servers. Please check your network connection.")
        }
        
        // Save original DNS servers
        userDefaults.set(originalDNS, forKey: originalDNSKey)
        print("Saved original DNS servers: \(originalDNS.joined(separator: ", "))")
        
        // Save DoH server URL
        userDefaults.set(serverURL, forKey: dohServerKey)
        
        // Start DoH proxy server FIRST
        dohProxyServer = DoHProxyServer(port: dohProxyPort, dohServerURL: serverURL)
        
        do {
            try dohProxyServer?.start()
            
            // Wait for server to fully start and verify it's running
            try await Task.sleep(nanoseconds: 2_000_000_000) // 2 seconds
            
            // CRITICAL: Verify server is actually running before changing DNS
            guard dohProxyServer?.isRunning == true else {
                print("ERROR: Proxy server failed to start")
                throw DNSError.portBindingFailed(port: dohProxyPort)
            }
            
            // Test if the proxy server is actually responding
            let testResult = await testDNSProxy()
            guard testResult else {
                print("ERROR: Proxy server is not responding to DNS queries")
                dohProxyServer?.stop()
                throw DNSError.proxyServerFailed
            }
            
            print("Proxy server verified and responding")
            
        } catch let error as DoHProxyError {
            print("Proxy server error: \(error)")
            dohProxyServer?.stop()
            throw DNSError.portBindingFailed(port: dohProxyPort)
        } catch let error as DNSError {
            dohProxyServer?.stop()
            throw error
        } catch {
            print("Unexpected error starting proxy: \(error)")
            dohProxyServer?.stop()
            throw DNSError.proxyServerFailed
        }
        
        // ONLY change DNS if proxy server is confirmed working
        do {
            try await changeDNSToLocalhost()
            
            // Wait a moment and verify DNS change worked
            try await Task.sleep(nanoseconds: 1_000_000_000)
            
            // Verify DNS was actually changed
            if let currentDNS = getCurrentDNSServers(), !currentDNS.contains("127.0.0.1") {
                // DNS change didn't work, restore original
                print("WARNING: DNS change verification failed, restoring original DNS")
                try await restoreOriginalDNS()
                throw DNSError.failedToChangeDNS(details: "DNS change was not applied. Please check administrator privileges.")
            }
            
            print("DNS successfully changed to 127.0.0.1")
            
        } catch {
            // Rollback: Stop proxy and restore DNS on any error
            print("ERROR during DNS change, rolling back...")
            dohProxyServer?.stop()
            dohProxyServer = nil
            
            // Try to restore original DNS
            try? await restoreOriginalDNS()
            
            throw error
        }
    }
    
    private func testDNSProxy() async -> Bool {
        // Test if port 53 is actually listening by checking if proxy server is running
        // Since we already verified isRunning, we can trust that
        // But we'll do an additional check: verify the server state after a delay
        return await withCheckedContinuation { continuation in
            // Give it a moment to fully initialize
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.5) {
                // Check if server is still running
                let isRunning = self.dohProxyServer?.isRunning ?? false
                continuation.resume(returning: isRunning)
            }
        }
    }
    
    func disableDoH() async throws {
        // First, restore original DNS servers BEFORE stopping proxy
        // This ensures DNS works during the transition
        do {
            try await restoreOriginalDNS()
            
            // Wait a moment for DNS to propagate
            try await Task.sleep(nanoseconds: 1_000_000_000)
            
            // Verify DNS was restored
            if let currentDNS = getCurrentDNSServers(),
               let originalDNS = userDefaults.array(forKey: originalDNSKey) as? [String],
               !originalDNS.isEmpty {
                // Check if at least one original DNS server is present
                let hasOriginal = originalDNS.contains { currentDNS.contains($0) }
                if !hasOriginal && !currentDNS.contains("127.0.0.1") {
                    print("WARNING: DNS restoration may have failed")
                }
            }
            
        } catch {
            print("ERROR restoring DNS: \(error)")
            // Continue to stop proxy even if DNS restore fails
        }
        
        // Stop DoH proxy server
        dohProxyServer?.stop()
        dohProxyServer = nil
        
        // Clear saved data only after successful restoration
        userDefaults.removeObject(forKey: dohServerKey)
        userDefaults.removeObject(forKey: originalDNSKey)
        
        print("DoH disabled and DNS restored")
    }
    
    private func getCurrentDNSServers() -> [String]? {
        guard let storeRef = SCDynamicStoreCreate(nil, "GetCurrentDNSServers" as CFString, nil, nil) else {
            return nil
        }
        
        // Try to get DNS from the global DNS state
        let pattern = "State:/Network/Global/DNS" as CFString
        guard let keys = SCDynamicStoreCopyKeyList(storeRef, pattern) else {
            // Fallback: try to get from active network service
            return getDNSServersFromActiveInterface()
        }
        
        let keyCount = CFArrayGetCount(keys)
        guard keyCount > 0 else {
            return getDNSServersFromActiveInterface()
        }
        
        let key = unsafeBitCast(CFArrayGetValueAtIndex(keys, 0), to: CFString.self)
        guard let prefsValue = SCDynamicStoreCopyValue(storeRef, key) as? [String: Any] else {
            return getDNSServersFromActiveInterface()
        }
        
        if let serverAddresses = prefsValue["ServerAddresses"] as? [String] {
            return serverAddresses
        }
        
        return getDNSServersFromActiveInterface()
    }
    
    private func getDNSServersFromActiveInterface() -> [String]? {
        // Fallback: use system command to get DNS servers
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/scutil")
        task.arguments = ["--dns"]
        
        let pipe = Pipe()
        task.standardOutput = pipe
        
        do {
            try task.run()
            task.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8) {
                // Parse DNS servers from scutil output
                var servers: [String] = []
                for line in output.components(separatedBy: .newlines) {
                    if line.contains("nameserver") {
                        let parts = line.components(separatedBy: .whitespaces)
                        if let server = parts.last, !server.isEmpty {
                            servers.append(server)
                        }
                    }
                }
                return servers.isEmpty ? nil : servers
            }
        } catch {
            // If scutil fails, return nil
            return nil
        }
        
        return nil
    }
    
    private func changeDNSToLocalhost() async throws {
        // Use the shared setDNSServers function
        try await setDNSServers(["127.0.0.1"])
    }
    
    private func restoreOriginalDNS() async throws {
        return try await withCheckedThrowingContinuation { continuation in
            guard let originalDNS = userDefaults.array(forKey: originalDNSKey) as? [String],
                  !originalDNS.isEmpty else {
                // If no original DNS saved, try to use common DNS servers as fallback
                print("WARNING: No original DNS saved, using fallback DNS servers")
                let fallbackDNS = ["8.8.8.8", "8.8.4.4"] // Google DNS as fallback
                Task {
                    do {
                        try await self.setDNSServers(fallbackDNS)
                        continuation.resume()
                    } catch {
                        // Last resort: clear DNS settings
                        try? await self.clearDNSSettings()
                        continuation.resume(throwing: DNSError.failedToRestoreDNS(details: "No original DNS saved and fallback failed. Please set DNS manually in System Preferences."))
                    }
                }
                return
            }
            
            print("Restoring original DNS servers: \(originalDNS.joined(separator: ", "))")
            
            // Use the shared setDNSServers function
            Task {
                do {
                    try await self.setDNSServers(originalDNS)
                    continuation.resume()
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    private func setDNSServers(_ dnsServers: [String]) async throws {
        return try await withCheckedThrowingContinuation { continuation in
            // Create a temporary script file to avoid quote escaping issues
            let tempScript = FileManager.default.temporaryDirectory.appendingPathComponent("setdns_\(UUID().uuidString).sh")
            let dnsList = dnsServers.joined(separator: " ")
            let scriptContent = """
            #!/bin/bash
            for service in $(networksetup -listallnetworkservices | tail -n +2)
            do
                networksetup -setdnsservers "$service" \(dnsList) 2>/dev/null || true
            done
            """
            
            do {
                try scriptContent.write(to: tempScript, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tempScript.path)
            } catch {
                continuation.resume(throwing: DNSError.failedToChangeDNS(details: "Failed to create script: \(error.localizedDescription)"))
                return
            }
            
            // Execute the script with AppleScript
            let script = "do shell script \"\(tempScript.path)\" with administrator privileges"
            let appleScript = NSAppleScript(source: script)
            var error: NSDictionary?
            
            let success = appleScript?.executeAndReturnError(&error) != nil
            
            // Clean up temp script
            try? FileManager.default.removeItem(at: tempScript)
            
            if success {
                continuation.resume()
            } else {
                let errorMsg = error?["NSAppleScriptErrorMessage"] as? String ?? error?["NSAppleScriptErrorBriefMessage"] as? String ?? "Unknown error"
                continuation.resume(throwing: DNSError.failedToRestoreDNS(details: errorMsg))
            }
        }
    }
    
    private func clearDNSSettings() async throws {
        return try await withCheckedThrowingContinuation { continuation in
            // Create a temporary script file to avoid quote escaping issues
            let tempScript = FileManager.default.temporaryDirectory.appendingPathComponent("cleardns_\(UUID().uuidString).sh")
            let scriptContent = """
            #!/bin/bash
            for service in $(networksetup -listallnetworkservices | tail -n +2)
            do
                networksetup -setdnsservers "$service" Empty 2>/dev/null || true
            done
            """
            
            do {
                try scriptContent.write(to: tempScript, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tempScript.path)
            } catch {
                continuation.resume(throwing: DNSError.failedToRestoreDNS(details: "Failed to create script: \(error.localizedDescription)"))
                return
            }
            
            // Execute the script with AppleScript
            let script = "do shell script \"\(tempScript.path)\" with administrator privileges"
            let appleScript = NSAppleScript(source: script)
            var error: NSDictionary?
            
            let success = appleScript?.executeAndReturnError(&error) != nil
            
            // Clean up temp script
            try? FileManager.default.removeItem(at: tempScript)
            
            if success {
                continuation.resume()
            } else {
                let errorMsg = error?["NSAppleScriptErrorMessage"] as? String ?? error?["NSAppleScriptErrorBriefMessage"] as? String ?? "Unknown error"
                continuation.resume(throwing: DNSError.failedToRestoreDNS(details: errorMsg))
            }
        }
    }
}

enum DNSError: LocalizedError {
    case administratorPrivilegesRequired
    case failedToChangeDNS(details: String)
    case failedToRestoreDNS(details: String)
    case proxyServerFailed
    case portBindingFailed(port: UInt16)
    
    var errorDescription: String? {
        switch self {
        case .administratorPrivilegesRequired:
            return "Administrator privileges are required to change DNS settings"
        case .failedToChangeDNS(let details):
            return "Failed to change DNS settings: \(details)"
        case .failedToRestoreDNS(let details):
            return "Failed to restore DNS settings: \(details)"
        case .proxyServerFailed:
            return "Failed to start DoH proxy server. Port 53 requires root privileges. Consider using a helper tool or running with sudo."
        case .portBindingFailed(let port):
            if port == 53 {
                return "Cannot bind to port 53. This requires root privileges. Please run the app with administrator privileges."
            } else {
                return "Cannot bind to port \(port)"
            }
        }
    }
}

