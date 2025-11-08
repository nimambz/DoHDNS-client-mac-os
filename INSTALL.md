# Installation Instructions

## Important: Port 53 Requirements

This app needs to bind to port 53 (the standard DNS port) to intercept DNS queries. On macOS, binding to port 53 requires **root privileges**.

## Installation Options

### Option 1: Run with Administrator Privileges (Recommended for Testing)

1. Build the app:
   ```bash
   swift build -c release
   ```

2. Run with sudo:
   ```bash
   sudo .build/release/DoHDNS
   ```

   **Note:** Running GUI apps with sudo is not recommended for production use.

### Option 2: Create a Privileged Helper Tool (Production)

For production use, you should create a privileged helper tool using SMJobBless. This requires:

1. Code signing with a Developer ID
2. Creating a helper tool that runs with elevated privileges
3. Installing the helper tool with SMJobBless

### Option 3: Use Port Forwarding (Alternative)

Alternatively, you can set up port forwarding using `pfctl`:

```bash
# Forward port 53 to 5353 (requires root)
sudo pfctl -f /dev/stdin <<EOF
rdr on lo0 inet proto udp from any to 127.0.0.1 port 53 -> 127.0.0.1 port 5353
EOF
```

Then modify the app to use port 5353 instead of 53.

## Building the App

### Using Swift Package Manager

```bash
swift build -c release
```

### Using Xcode

1. Create an Xcode project:
   ```bash
   swift package generate-xcodeproj
   ```
   Or create a new macOS app project in Xcode and add the Swift files.

2. Open the project in Xcode:
   ```bash
   open DoHDNS.xcodeproj
   ```

3. Build and run (⌘R)

## Troubleshooting

### "Cannot bind to port 53" Error

This error occurs because the app doesn't have permission to bind to port 53. Solutions:

1. **Run with sudo** (testing only):
   ```bash
   sudo .build/release/DoHDNS
   ```

2. **Create a helper tool** (production):
   - Use SMJobBless to create a privileged helper
   - The helper tool runs with root privileges and binds to port 53
   - The main app communicates with the helper tool

3. **Use a different approach**:
   - Modify the app to use a non-privileged port
   - Set up port forwarding (see Option 3 above)

### "Failed to change DNS settings" Error

- Make sure you're granting administrator privileges when prompted
- Check System Preferences > Security & Privacy > Privacy settings
- Try disabling and re-enabling DoH

### DNS Not Working After Enabling

- Verify the DoH proxy server started successfully
- Check your internet connection
- Try a different DoH server
- Check system logs: `log show --predicate 'process == "DoHDNS"' --last 5m`

## Security Considerations

- The app requires administrator privileges to change DNS settings
- Port 53 requires root privileges to bind
- Consider using a privileged helper tool for production deployments
- All DNS queries are encrypted when using DoH
- The app does not log or store your DNS queries


