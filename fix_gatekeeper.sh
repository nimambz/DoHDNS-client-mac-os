#!/bin/bash

# Script to fix Gatekeeper issues with DoHDNS.app

set -e

APP_BUNDLE="DoHDNS.app"

if [ ! -d "${APP_BUNDLE}" ]; then
    echo "Error: ${APP_BUNDLE} not found!"
    echo "Please run ./create_app.sh first"
    exit 1
fi

echo "Fixing Gatekeeper issues for ${APP_BUNDLE}..."

# Remove all extended attributes (including quarantine)
echo "Removing quarantine and extended attributes..."
xattr -cr "${APP_BUNDLE}"

# Ad-hoc code sign
echo "Ad-hoc code signing..."
codesign --force --deep --sign - "${APP_BUNDLE}"

echo ""
echo "✅ Gatekeeper fixes applied!"
echo ""
echo "If the app still shows as damaged:"
echo "1. Right-click the app and select 'Open'"
echo "2. Or run: sudo xattr -cr ${APP_BUNDLE}"
echo "3. Or run: sudo spctl --master-disable (not recommended)"
echo ""
echo "To open the app:"
echo "  sudo open ${APP_BUNDLE}"

