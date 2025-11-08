# Troubleshooting Guide

## "App is damaged or incomplete" Error

This error occurs because macOS Gatekeeper is blocking the unsigned app. Here are several ways to fix it:

### Solution 1: Remove Quarantine Attribute (Recommended)

```bash
# Remove quarantine attribute
xattr -cr DoHDNS.app

# Or use the fix script
./fix_gatekeeper.sh
```

### Solution 2: Right-Click to Open

1. Right-click on `DoHDNS.app`
2. Select "Open" from the context menu
3. Click "Open" in the security dialog
4. The app will be added to the exception list

### Solution 3: Use Terminal to Open

```bash
# Open with sudo (bypasses some Gatekeeper checks)
sudo open DoHDNS.app
```

### Solution 4: Disable Gatekeeper (Not Recommended)

```bash
# Temporarily disable Gatekeeper (requires admin)
sudo spctl --master-disable

# Re-enable Gatekeeper after testing
sudo spctl --master-enable
```

### Solution 5: Allow in System Preferences

1. Go to System Preferences > Security & Privacy
2. Click "Open Anyway" if the app is listed
3. Or click the lock icon and allow the app

## "Cannot bind to port 53" Error

The app requires root privileges to bind to port 53. Run with sudo:

```bash
sudo open DoHDNS.app
```

## "Failed to change DNS settings" Error

1. Make sure you're granting administrator privileges when prompted
2. Check System Preferences > Security & Privacy > Privacy settings
3. Try disabling and re-enabling DoH
4. Verify you have administrator rights on your Mac

## DNS Not Working After Enabling

1. Check if the DoH proxy server started successfully
2. Verify your internet connection
3. Try a different DoH server
4. Check system logs: `log show --predicate 'process == "DoHDNS"' --last 5m`
5. Verify DNS is set to 127.0.0.1: `scutil --dns | grep nameserver`

## App Crashes on Startup

1. Check Console.app for error messages
2. Verify you're running macOS 12.0 or later
3. Try rebuilding the app: `swift build -c release && ./create_app.sh`
4. Check if port 53 is already in use: `sudo lsof -i :53`

## Code Signing Issues

For development, the app uses ad-hoc signing. For production:

1. Get a Developer ID from Apple
2. Code sign with your certificate:
   ```bash
   codesign --force --deep --sign "Developer ID Application: Your Name" DoHDNS.app
   ```
3. Notarize the app with Apple
4. Create a disk image for distribution

## Permission Issues

If you encounter permission issues:

1. Check file permissions: `ls -la DoHDNS.app/Contents/MacOS/DoHDNS`
2. Make executable: `chmod +x DoHDNS.app/Contents/MacOS/DoHDNS`
3. Fix ownership: `sudo chown -R $(whoami) DoHDNS.app`

## Network Issues

If DNS queries aren't working:

1. Check firewall settings
2. Verify DoH server URL is correct
3. Test DoH server connectivity:
   ```bash
   curl -H "Accept: application/dns-json" "https://cloudflare-dns.com/dns-query?name=example.com&type=A"
   ```
4. Check if a VPN is interfering
5. Verify network interface is active

## Getting Help

If you continue to have issues:

1. Check the logs: `log show --predicate 'process == "DoHDNS"' --last 1h`
2. Verify app bundle structure: `ls -la DoHDNS.app/Contents/`
3. Test the executable directly: `sudo DoHDNS.app/Contents/MacOS/DoHDNS`
4. Check System Information > Software > Applications for app status

## Common Error Messages

### "The application cannot be opened"
- **Fix**: Remove quarantine: `xattr -cr DoHDNS.app`

### "DoHDNS.app is damaged and can't be opened"
- **Fix**: Right-click and select "Open", or use `./fix_gatekeeper.sh`

### "You do not have permission to open the application"
- **Fix**: `chmod +x DoHDNS.app/Contents/MacOS/DoHDNS`

### "Address already in use" (port 53)
- **Fix**: Another process is using port 53. Stop it or restart your Mac.

### "Operation not permitted" (DNS change)
- **Fix**: Run with sudo: `sudo open DoHDNS.app`

