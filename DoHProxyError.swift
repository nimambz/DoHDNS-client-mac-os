//
//  DoHProxyError.swift
//  DoH DNS
//

import Foundation

enum DoHProxyError: LocalizedError {
    case bindFailed(port: UInt16)
    case serverNotRunning
    case timeout
    
    var errorDescription: String? {
        switch self {
        case .bindFailed(let port):
            if port == 53 {
                return "Failed to bind to port 53. This port requires administrator privileges. Please run the app with administrator privileges or use a helper tool."
            } else {
                return "Failed to bind to port \(port)"
            }
        case .serverNotRunning:
            return "DoH proxy server is not running"
        case .timeout:
            return "DoH query timed out"
        }
    }
}


