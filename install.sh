#!/bin/bash
set -e

APP_NAME="QuizTimer"
BUILD_DIR="build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CORE_BINARY="$APP_BUNDLE/Contents/MacOS/QuizTimerCore"
INSTALL_DIR="$HOME/Library/QuizTimer"
DESKTOP_APP="$HOME/Desktop/$APP_NAME.app"

# Build first if needed
if [ ! -f "$CORE_BINARY" ]; then
    echo "🔨 Build not found. Building first..."
    ./build.sh
fi

echo "📦 Installing $APP_NAME..."

# Install core binary
mkdir -p "$INSTALL_DIR"
cp "$CORE_BINARY" "$INSTALL_DIR/QuizTimerCore"
chmod +x "$INSTALL_DIR/QuizTimerCore"

# Create .app on Desktop using osacompile (supports multiple instances)
echo "   Creating app on Desktop..."
osacompile -o "$DESKTOP_APP" -e "do shell script \"$INSTALL_DIR/QuizTimerCore &> /dev/null &\""

echo ""
echo "✅ Installed!"
echo "   📍 Binary: $INSTALL_DIR/QuizTimerCore"
echo "   📍 App:    $DESKTOP_APP"
echo ""
echo "🚀 Double-click QuizTimer on your Desktop to start!"
echo "   (First launch: right-click → Open if macOS blocks it)"
