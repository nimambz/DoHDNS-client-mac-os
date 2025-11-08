//
//  DohDNSApp.swift
//  DoH DNS
//
//  Created on macOS
//

import SwiftUI

@main
struct DohDNSApp: App {
    @StateObject private var dnsManager = DNSManager.shared
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(dnsManager)
        }
        .windowStyle(.hiddenTitleBar)
    }
}


