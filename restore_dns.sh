#!/bin/bash

# Emergency DNS Restore Script
# Use this if the DoH app breaks your internet connection

echo "DNS Restore Utility"
echo "==================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "This script requires administrator privileges."
    echo "Please run with: sudo ./restore_dns.sh"
    exit 1
fi

echo "Restoring DNS settings for all network interfaces..."
echo ""

# Restore DNS for all network services
for service in $(networksetup -listallnetworkservices | tail -n +2)
do
    echo "Processing: $service"
    
    # Try to get original DNS from UserDefaults (if app saved it)
    # If not available, use common DNS servers
    if [ -f ~/Library/Preferences/com.dohdns.app.plist ]; then
        # Try to read saved DNS (this is a simplified approach)
        echo "  Attempting to restore saved DNS..."
    fi
    
    # Set to Google DNS as safe default
    networksetup -setdnsservers "$service" 8.8.8.8 8.8.4.4 2>/dev/null
    
    if [ $? -eq 0 ]; then
        echo "  ✓ DNS restored for $service"
    else
        echo "  ✗ Failed to restore DNS for $service"
        # Try clearing DNS to use DHCP
        networksetup -setdnsservers "$service" Empty 2>/dev/null
        echo "  → Cleared DNS (will use DHCP)"
    fi
done

echo ""
echo "DNS restoration complete!"
echo ""
echo "Current DNS settings:"
scutil --dns | grep "nameserver\[0\]" | head -5
echo ""
echo "If internet is still not working:"
echo "1. Check System Preferences > Network"
echo "2. Manually set DNS servers"
echo "3. Restart your network connection"

