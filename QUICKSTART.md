# Quick Start Guide

## Quick Setup

1. **Build the app:**
   ```bash
   swift build -c release
   ```

2. **Create app bundle:**
   ```bash
   ./create_app.sh
   ```

3. **Run with sudo (REQUIRED for port 53):**
   ```bash
   sudo open DoHDNS.app
   ```

   **⚠️ CRITICAL: You MUST run with sudo!**
   - Without sudo, the app cannot bind to port 53
   - DNS will be set to 127.0.0.1 but no server will be listening
   - Your internet will stop working!
   - If this happens, run: `sudo ./restore_dns.sh`

4. **Use the app:**
   - Select a DoH server (Cloudflare, Google, or Quad9)
   - Click "Enable DoH"
   - Enter your administrator password when prompted
   - Your DNS queries are now encrypted over HTTPS!

## What Happens When You Enable DoH

1. The app saves your current DNS settings
2. Starts a local DNS proxy server on `127.0.0.1:53`
3. Changes system DNS to point to `127.0.0.1`
4. All DNS queries are forwarded to the selected DoH server over HTTPS
5. Responses are sent back to your system

## Disabling DoH

- Click "Disable DoH" in the app
- Enter your administrator password
- Your original DNS settings are restored

## Troubleshooting

### "App is damaged or incomplete" Error

This is a Gatekeeper issue. Fix it with:

```bash
# Option 1: Use the fix script
./fix_gatekeeper.sh

# Option 2: Remove quarantine manually
xattr -cr DoHDNS.app

# Option 3: Right-click the app and select "Open"
```

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for more solutions.

### "Cannot bind to port 53" Error

The app needs root privileges to bind to port 53. Make sure you're running with `sudo`.

### "Failed to change DNS settings" Error

- Grant administrator privileges when prompted
- Check System Preferences > Security & Privacy
- Make sure you're not blocking the app

### DNS Not Working

- Verify your internet connection
- Try a different DoH server
- Check if the proxy server started (look for "DoH Proxy Server started" in console)
- Disable and re-enable DoH

For more help, see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Alternative: Building as .app Bundle

For a proper macOS app bundle, see [SETUP_XCODE.md](SETUP_XCODE.md).

## Production Deployment

For production use, consider:
- Creating a privileged helper tool (see [INSTALL.md](INSTALL.md))
- Code signing with a Developer ID
- Distributing through the Mac App Store or direct download

## Security

- All DNS queries are encrypted over HTTPS
- Your DNS queries are not logged or stored
- Original DNS settings are saved and can be restored
- The app only modifies DNS settings on your local machine


