#!/bin/bash
set -e

APP_NAME="QuizTimer"
BUILD_DIR="build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CORE_BINARY="$APP_BUNDLE/Contents/MacOS/QuizTimerCore"
INSTALL_DIR="$HOME/Library/QuizTimer"

echo "🔨 Building $APP_NAME..."

# Clean
rm -rf "$BUILD_DIR"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

# Compile Swift
echo "   Compiling QuizTimer.swift..."
swiftc -O -o "$CORE_BINARY" QuizTimer.swift -framework AppKit
chmod +x "$CORE_BINARY"

# Create Info.plist
cat > "$APP_BUNDLE/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>QuizTimer</string>
    <key>CFBundleIdentifier</key>
    <string>com.quiztimer.app</string>
    <key>CFBundleName</key>
    <string>QuizTimer</string>
    <key>CFBundleDisplayName</key>
    <string>QuizTimer</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
PLIST

echo "✅ Build complete: $APP_BUNDLE"
echo ""
echo "📦 To install, run:"
echo "   ./install.sh"
