#!/bin/bash

# Script to create a macOS app bundle from the built executable

set -e

APP_NAME="DoHDNS"
BUILD_DIR=".build/release"
APP_BUNDLE="${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

echo "Creating macOS app bundle..."

# Clean up old app bundle if it exists
rm -rf "${APP_BUNDLE}"

# Create app bundle structure
mkdir -p "${MACOS_DIR}"
mkdir -p "${RESOURCES_DIR}"

# Copy executable
if [ ! -f "${BUILD_DIR}/${APP_NAME}" ]; then
    echo "Error: Executable not found at ${BUILD_DIR}/${APP_NAME}"
    echo "Please build the app first: swift build -c release"
    exit 1
fi

cp "${BUILD_DIR}/${APP_NAME}" "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"

# Create Info.plist with proper values
echo "Creating Info.plist..."
cat > "${CONTENTS_DIR}/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>DoH DNS</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.dohdns.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2024. All rights reserved.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>NSAppTransportSecurity</key>
    <dict>
        <key>NSAllowsArbitraryLoads</key>
        <true/>
    </dict>
</dict>
</plist>
EOF

# Remove quarantine attribute (allows app to run without code signing)
echo "Removing quarantine attribute..."
xattr -d com.apple.quarantine "${APP_BUNDLE}" 2>/dev/null || true
xattr -cr "${APP_BUNDLE}" 2>/dev/null || true

# Try to ad-hoc code sign (allows app to run on development machines)
echo "Ad-hoc code signing..."
codesign --force --deep --sign - "${APP_BUNDLE}" 2>/dev/null || {
    echo "Warning: Code signing failed. Trying alternative method..."
    # Try without --deep flag
    codesign --force --sign - "${APP_BUNDLE}" 2>/dev/null || {
        echo "Warning: Code signing failed. You may need to allow the app manually."
    }
}

echo ""
echo "✅ App bundle created successfully: ${APP_BUNDLE}"
echo ""
echo "If you see 'damaged or incomplete' error:"
echo "  1. Run: ./fix_gatekeeper.sh"
echo "  2. Or right-click the app and select 'Open'"
echo "  3. Or run: xattr -cr ${APP_BUNDLE}"
echo ""
echo "To run the app:"
echo "  sudo open ${APP_BUNDLE}"
echo ""
echo "Note: The app requires root privileges to bind to port 53"

