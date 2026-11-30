#!/bin/bash

set -euo pipefail

case "${1:-}" in
    "") architectures=("$(uname -m)") ;;
    --universal) architectures=(arm64 x86_64) ;;
    *) echo "Usage: $0 [--universal]" >&2; exit 2 ;;
esac

APP_NAME="LivingRoom"
BUILD_DIR="${BUILD_DIR:-build}"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
MINIMUM_MACOS=$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' Info.plist)

echo "Building $APP_NAME..."

# Replace the bundle without deleting other build outputs.
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

for arch in "${architectures[@]}"; do
    swiftc -target "$arch-apple-macos$MINIMUM_MACOS" LivingRoomApp.swift \
        -o "$BUILD_DIR/$APP_NAME-$arch" -framework Cocoa
done

EXECUTABLE="$MACOS_DIR/$APP_NAME"
if [ "${#architectures[@]}" -eq 1 ]; then
    mv "$BUILD_DIR/$APP_NAME-${architectures[0]}" "$EXECUTABLE"
else
    slices=("$BUILD_DIR/$APP_NAME-arm64" "$BUILD_DIR/$APP_NAME-x86_64")
    lipo -create "${slices[@]}" -output "$EXECUTABLE"
    rm "${slices[@]}"
fi

# Copy Info.plist
cp Info.plist "$CONTENTS_DIR/"

# Copy resources
cp AirPlay.scpt "$RESOURCES_DIR/"
cp LivingRoom.icns "$RESOURCES_DIR/"

# Ad-hoc sign local and CI builds. The release workflow replaces this signature.
codesign --force --sign - "$APP_BUNDLE"

echo "Build complete! Application bundle created at: $APP_BUNDLE"
echo ""
echo "To run the app:"
printf '  open %q\n' "$APP_BUNDLE"
echo ""
echo "To install to Applications folder:"
printf '  cp -r %q /Applications/\n' "$APP_BUNDLE"
