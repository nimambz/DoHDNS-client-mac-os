# Build Instructions

## Quick Build

```bash
# Build the app
swift build -c release

# Create app bundle
./create_app.sh

# Run the app (requires sudo for port 53)
sudo open DoHDNS.app
```

## Using Make

```bash
# Build
make build

# Build and run
make run

# Clean
make clean
```

## Manual Build Steps

1. **Build the executable:**
   ```bash
   swift build -c release
   ```

2. **Create app bundle:**
   ```bash
   ./create_app.sh
   ```

3. **Run the app:**
   ```bash
   sudo open DoHDNS.app
   ```

## App Bundle Structure

```
DoHDNS.app/
├── Contents/
│   ├── Info.plist
│   ├── MacOS/
│   │   └── DoHDNS (executable)
│   └── Resources/
```

## Requirements

- macOS 12.0 or later
- Swift 5.9 or later
- Administrator/root privileges (for port 53)

## Troubleshooting

### Build Errors

- Make sure you have Xcode Command Line Tools installed:
  ```bash
  xcode-select --install
  ```

- Check Swift version:
  ```bash
  swift --version
  ```

### Runtime Errors

- **Cannot bind to port 53**: Run with `sudo`
- **Failed to change DNS**: Grant administrator privileges when prompted
- **App won't start**: Check Console.app for error messages

## Distribution

For distribution, you'll need to:

1. Code sign the app (Developer ID)
2. Notarize the app (Apple notarization)
3. Create a disk image or installer

See [INSTALL.md](INSTALL.md) for production deployment options.

