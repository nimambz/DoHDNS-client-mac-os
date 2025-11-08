# Setting Up Xcode Project

Since this is a macOS GUI application, you'll need to create an Xcode project to build the .app bundle.

## Option 1: Create New Xcode Project (Recommended)

1. Open Xcode
2. Create a new project:
   - Choose "macOS" > "App"
   - Product Name: `DoHDNS`
   - Interface: SwiftUI
   - Language: Swift
   - Uncheck "Use Core Data" and "Include Tests" (optional)

3. Replace the default files with the project files:
   - Delete `ContentView.swift` and `DoHDNSApp.swift` (if they exist)
   - Copy all `.swift` files from this directory to the Xcode project
   - Make sure `DohDNSApp.swift` is set as the main entry point

4. Configure the project:
   - Select the project in the navigator
   - Under "Signing & Capabilities", configure code signing
   - Set Deployment Target to macOS 12.0 or later
   - In "Info" tab, set the Main Interface to `Main` (or create a Main.storyboard)

5. Build and run (⌘R)

## Option 2: Use Swift Package Manager + Manual App Bundle

1. Build the package:
   ```bash
   swift build -c release
   ```

2. Create an app bundle structure:
   ```bash
   mkdir -p DoHDNS.app/Contents/MacOS
   mkdir -p DoHDNS.app/Contents/Resources
   ```

3. Copy the executable:
   ```bash
   cp .build/release/DoHDNS DoHDNS.app/Contents/MacOS/
   ```

4. Create Info.plist (already provided in the project)

5. Copy Info.plist:
   ```bash
   cp Info.plist DoHDNS.app/Contents/
   ```

6. Make the app executable:
   ```bash
   chmod +x DoHDNS.app/Contents/MacOS/DoHDNS
   ```

7. Run the app:
   ```bash
   sudo open DoHDNS.app
   ```

## Option 3: Use XcodeGen (Advanced)

If you have XcodeGen installed, you can use the `Project.swift` file:

1. Install XcodeGen:
   ```bash
   brew install xcodegen
   ```

2. Generate Xcode project:
   ```bash
   xcodegen generate
   ```

3. Open the generated project:
   ```bash
   open DoHDNS.xcodeproj
   ```

## Notes

- The app requires root privileges to bind to port 53
- For production, consider creating a privileged helper tool
- See [INSTALL.md](INSTALL.md) for more installation options


