# DoH DNS macOS App

A macOS application that enables DNS-over-HTTPS (DoH) by configuring system DNS settings to use a local DoH proxy server.

## Features

- **DNS-over-HTTPS Support**: Encrypts DNS queries using HTTPS
- **System DNS Configuration**: Changes macOS system DNS settings automatically
- **Multiple DoH Servers**: Pre-configured support for Cloudflare, Google, and Quad9 DoH servers
- **Custom Server Support**: Add your own DoH server URL
- **Easy Toggle**: Enable/disable DoH with a single click

## Requirements

- macOS 12.0 or later
- Administrator privileges (required to change system DNS settings and bind to port 53)
- Swift 5.9 or later

## How It Works

1. The app starts a local DNS proxy server on `127.0.0.1:53` (requires root privileges)
2. When enabled, it changes your system DNS settings to point to `127.0.0.1`
3. All DNS queries are intercepted by the local proxy
4. The proxy forwards queries to a DoH server over HTTPS
5. Responses are sent back to your system

**Important:** Binding to port 53 requires root/administrator privileges. See [INSTALL.md](INSTALL.md) for installation options.

## Building the App

### Using Xcode

1. Open Terminal and navigate to the project directory
2. Create an Xcode project:
   ```bash
   swift package generate-xcodeproj
   ```
3. Open the generated `.xcodeproj` file in Xcode
4. Build and run the project (⌘R)

### Using Swift Package Manager

1. Build the project:
   ```bash
   swift build -c release
   ```

2. Create app bundle:
   ```bash
   ./create_app.sh
   ```

3. Fix Gatekeeper issues (if needed):
   ```bash
   ./fix_gatekeeper.sh
   ```

4. Run the app:
   ```bash
   sudo open DoHDNS.app
   ```

   **Note:** 
   - The app requires root privileges to bind to port 53
   - If you see "damaged or incomplete" error, run `./fix_gatekeeper.sh` first
   - Or right-click the app and select "Open" to bypass Gatekeeper

### Using Make

```bash
make build    # Build the app
make run      # Build and run (requires sudo)
make clean    # Clean build artifacts
```

See [BUILD.md](BUILD.md) for detailed build instructions.

## Usage

⚠️ **CRITICAL: The app MUST be run with sudo to work properly!**

```bash
sudo open DoHDNS.app
```

**Why sudo is required:**
- The app needs to bind to port 53 (standard DNS port)
- Port 53 requires root/administrator privileges
- Without sudo, the proxy won't start and your internet will break

**Steps:**
1. Launch the app with `sudo open DoHDNS.app`
2. Select a DoH server from the preset list or enter a custom URL
3. Click "Enable DoH" - you'll be prompted for administrator password
4. Your DNS queries will now be encrypted over HTTPS
5. Click "Disable DoH" to restore your original DNS settings

**⚠️ If your internet stops working:**
- Run: `sudo ./restore_dns.sh`
- See [EMERGENCY_FIX.md](EMERGENCY_FIX.md) for detailed instructions

## Supported DoH Servers

- **Cloudflare**: `https://cloudflare-dns.com/dns-query`
- **Google**: `https://dns.google/dns-query`
- **Quad9**: `https://dns.quad9.net/dns-query`

## Security Notes

- The app requires administrator privileges to change DNS settings
- All DNS queries are encrypted when using DoH
- The app does not log or store your DNS queries
- Original DNS settings are saved and restored when disabling DoH

## Troubleshooting

### DNS not working after enabling
- Check if the DoH proxy server started successfully
- Verify your internet connection
- Try a different DoH server

### Cannot change DNS settings
- Make sure you have administrator privileges
- Check System Preferences > Security & Privacy > Privacy settings
- Try disabling and re-enabling DoH

### App crashes on startup
- Make sure you're running macOS 12.0 or later
- Check Console.app for error messages

## License

This project is provided as-is for educational purposes.

## Disclaimer

This app modifies system DNS settings. Use at your own risk. Make sure you understand what DNS-over-HTTPS does before using this app.

