#!/bin/bash

# Build script for DoH DNS macOS App

set -e

echo "Building DoH DNS macOS App..."

# Check if Xcode is installed
if ! command -v xcodebuild &> /dev/null; then
    echo "Error: Xcode is not installed. Please install Xcode from the App Store."
    exit 1
fi

# Create Xcode project if it doesn't exist
if [ ! -f "DoHDNS.xcodeproj/project.pbxproj" ]; then
    echo "Creating Xcode project..."
    # For now, we'll use Swift Package Manager approach
    echo "Note: This project uses Swift Package Manager. Use 'swift build' to build."
fi

# Build using Swift Package Manager
echo "Building with Swift Package Manager..."
swift build -c release

echo "Build complete!"
echo "To run the app, execute: .build/release/DoHDNS"


