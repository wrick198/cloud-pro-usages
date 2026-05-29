#!/bin/bash
set -euo pipefail

APP_NAME="Claude Pro Widget"
EXEC_NAME="ClaudeProWidget"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/.build/release"
APP_BUNDLE="${APP_PATH:-/Applications/$APP_NAME.app}"

if [[ "$(uname)" != "Darwin" ]]; then
    echo "This app can only be built on macOS."
    exit 1
fi

if ! command -v swift >/dev/null 2>&1; then
    echo "Swift toolchain not found. Install Xcode or Command Line Tools first."
    exit 1
fi

pkill -x "$EXEC_NAME" 2>/dev/null && sleep 0.5 || true

echo "Building $EXEC_NAME..."
cd "$SCRIPT_DIR"
swift build -c release

NEED_SUDO=0
APP_PARENT="$(dirname "$APP_BUNDLE")"
if [[ ! -w "$APP_PARENT" ]]; then
    NEED_SUDO=1
fi

run_with_privilege() {
    if [[ "$NEED_SUDO" -eq 1 ]]; then
        sudo "$@"
    else
        "$@"
    fi
}

run_with_privilege rm -rf "$APP_BUNDLE"
run_with_privilege mkdir -p "$APP_BUNDLE/Contents/MacOS"
run_with_privilege mkdir -p "$APP_BUNDLE/Contents/Resources"

run_with_privilege cp "$BUILD_DIR/$EXEC_NAME" "$APP_BUNDLE/Contents/MacOS/$EXEC_NAME"
run_with_privilege cp "$SCRIPT_DIR/Resources/Info.plist" "$APP_BUNDLE/Contents/Info.plist"
run_with_privilege cp "$SCRIPT_DIR/Resources/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

if command -v codesign >/dev/null 2>&1; then
    run_with_privilege codesign --sign - --force --deep "$APP_BUNDLE" 2>/dev/null && echo "Signed." \
        || echo "Sign failed; local launch may require allowing the app in System Settings."
fi
run_with_privilege xattr -cr "$APP_BUNDLE" 2>/dev/null || true

echo "Installed to $APP_BUNDLE"
