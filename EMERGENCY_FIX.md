# Emergency DNS Fix Guide

If your internet stopped working after using the DoH app, follow these steps:

## Quick Fix

### Option 1: Use the Restore Script (Recommended)

```bash
sudo ./restore_dns.sh
```

This will restore DNS settings for all network interfaces.

### Option 2: Manual DNS Restore

1. **Open Terminal** (you might need to use VPN or another network to access internet)

2. **Restore DNS manually:**
   ```bash
   # For Wi-Fi
   sudo networksetup -setdnsservers Wi-Fi 8.8.8.8 8.8.4.4
   
   # For Ethernet
   sudo networksetup -setdnsservers Ethernet 8.8.8.8 8.8.4.4
   
   # Or clear DNS to use DHCP
   sudo networksetup -setdnsservers Wi-Fi Empty
   sudo networksetup -setdnsservers Ethernet Empty
   ```

3. **Verify DNS is restored:**
   ```bash
   scutil --dns | grep nameserver
   ```

### Option 3: Use System Preferences

1. Open **System Preferences** > **Network**
2. Select your network interface (Wi-Fi or Ethernet)
3. Click **Advanced** > **DNS**
4. Remove `127.0.0.1` if present
5. Add DNS servers:
   - `8.8.8.8` (Google DNS)
   - `8.8.4.4` (Google DNS)
   - Or click **-** to remove all and use DHCP
6. Click **OK** and **Apply**

## Why This Happened

The app changes your DNS to `127.0.0.1` (localhost) to route queries through the DoH proxy. If:
- The proxy server fails to start (can't bind to port 53)
- The app crashes
- The app is closed unexpectedly

Then your DNS points to `127.0.0.1` but there's no server listening, so DNS resolution fails.

## Prevention

1. **Always run the app with sudo:**
   ```bash
   sudo open DoHDNS.app
   ```

2. **Check if port 53 is available:**
   ```bash
   sudo lsof -i :53
   ```
   If something is using port 53, stop it first.

3. **Verify the app is working:**
   - Check the app shows "Active" status
   - Test DNS resolution: `nslookup google.com`
   - If it fails, disable DoH immediately

## If Nothing Works

1. **Restart your Mac** - This will reset network settings
2. **Use another device** to look up your router's DNS settings
3. **Contact your network administrator** if on a managed network

## After Fixing

Once your internet is restored:

1. **Check what went wrong:**
   ```bash
   # Check if DoH app is still running
   ps aux | grep DoHDNS
   
   # Check current DNS
   scutil --dns | grep nameserver
   ```

2. **Before using the app again:**
   - Make sure you run it with `sudo`
   - Verify port 53 is not in use
   - Test with a simple website first

3. **Report the issue** with:
   - macOS version
   - Whether you ran with sudo
   - Error messages from the app
   - Console logs: `log show --predicate 'process == "DoHDNS"' --last 1h`

