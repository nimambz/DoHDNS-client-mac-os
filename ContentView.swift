//
//  ContentView.swift
//  DoH DNS
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var dnsManager: DNSManager
    @State private var selectedDohServer: String = "https://cloudflare-dns.com/dns-query"
    @State private var isEnabled: Bool = false
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("DoH DNS Configuration")
                .font(.largeTitle)
                .padding()
            
            VStack(alignment: .leading, spacing: 15) {
                Text("DNS-over-HTTPS Server")
                    .font(.headline)
                
                TextField("DoH Server URL", text: $selectedDohServer)
                    .textFieldStyle(.roundedBorder)
                
                HStack {
                    Text("Status:")
                    if isEnabled {
                        Label("Active", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        Label("Inactive", systemImage: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }
                
                if isEnabled {
                    Text("Current DNS: 127.0.0.1")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(10)
            
            HStack(spacing: 15) {
                Button(action: enableDoh) {
                    Label("Enable DoH", systemImage: "power")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(isEnabled)
                
                Button(action: disableDoh) {
                    Label("Disable DoH", systemImage: "power.off")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!isEnabled)
            }
            .padding()
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Preset DoH Servers:")
                    .font(.headline)
                
                Picker("Preset", selection: $selectedDohServer) {
                    Text("Cloudflare").tag("https://cloudflare-dns.com/dns-query")
                    Text("Google").tag("https://dns.google/dns-query")
                    Text("Quad9").tag("https://dns.quad9.net/dns-query")
                    Text("Custom").tag(selectedDohServer)
                }
                .pickerStyle(.menu)
            }
            .padding()
            
            Spacer()
        }
        .padding()
        .frame(width: 500, height: 400)
        .onAppear {
            checkStatus()
        }
        .alert("DNS Configuration", isPresented: $showAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
    }
    
    private func checkStatus() {
        isEnabled = dnsManager.isDoHEnabled()
    }
    
    private func enableDoh() {
        Task {
            do {
                try await dnsManager.enableDoH(serverURL: selectedDohServer)
                await MainActor.run {
                    isEnabled = true
                    alertMessage = "DoH DNS enabled successfully!\n\nYour DNS queries are now encrypted over HTTPS."
                    showAlert = true
                }
            } catch {
                await MainActor.run {
                    var errorMsg = "Failed to enable DoH: \(error.localizedDescription)"
                    
                    // Add helpful hints for common errors
                    if error.localizedDescription.contains("port 53") || error.localizedDescription.contains("bind") {
                        errorMsg += "\n\n⚠️ IMPORTANT: The app must be run with administrator privileges to bind to port 53.\n\nPlease run: sudo open DoHDNS.app"
                    } else if error.localizedDescription.contains("DNS") {
                        errorMsg += "\n\n⚠️ If your internet stopped working, run: sudo ./restore_dns.sh"
                    }
                    
                    alertMessage = errorMsg
                    showAlert = true
                    isEnabled = false
                }
            }
        }
    }
    
    private func disableDoh() {
        Task {
            do {
                try await dnsManager.disableDoH()
                await MainActor.run {
                    isEnabled = false
                    alertMessage = "DoH DNS disabled.\n\nYour original DNS settings have been restored."
                    showAlert = true
                }
            } catch {
                await MainActor.run {
                    var errorMsg = "Failed to disable DoH: \(error.localizedDescription)"
                    errorMsg += "\n\n⚠️ If your internet is not working, run: sudo ./restore_dns.sh"
                    alertMessage = errorMsg
                    showAlert = true
                }
            }
        }
    }
}

// Preview removed for command-line build compatibility
// Use Xcode for preview support


