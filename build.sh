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
SDK=$(xcrun --sdk macosx --show-sdk-path)
SPARKLE_VERSION=2.10.1
SPARKLE_SHA256=1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27
SPARKLE_DIR="$BUILD_DIR/sparkle"
SPARKLE_ARCHIVE="$BUILD_DIR/Sparkle-$SPARKLE_VERSION.tar.xz"
swift_flags=(-sdk "$SDK" -F "$SPARKLE_DIR")

mkdir -p "$SPARKLE_DIR"
if [ ! -f "$SPARKLE_ARCHIVE" ]; then
    curl --fail --silent --show-error --location --retry 3 \
        "https://github.com/sparkle-project/Sparkle/releases/download/$SPARKLE_VERSION/Sparkle-$SPARKLE_VERSION.tar.xz" \
        -o "$SPARKLE_ARCHIVE.download"
    printf '%s  %s\n' "$SPARKLE_SHA256" "$SPARKLE_ARCHIVE.download" | shasum -a 256 -c -
    mv "$SPARKLE_ARCHIVE.download" "$SPARKLE_ARCHIVE"
else
    printf '%s  %s\n' "$SPARKLE_SHA256" "$SPARKLE_ARCHIVE" | shasum -a 256 -c -
fi
tar -xf "$SPARKLE_ARCHIVE" -C "$SPARKLE_DIR" \
    ./Sparkle.framework ./bin/generate_appcast ./bin/generate_keys ./bin/sign_update

echo "Building $APP_NAME..."

# Replace the bundle without deleting other build outputs.
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

for arch in "${architectures[@]}"; do
    swiftc -target "$arch-apple-macos$MINIMUM_MACOS" LivingRoomApp.swift \
        -o "$BUILD_DIR/$APP_NAME-$arch" -framework Cocoa "${swift_flags[@]}" -framework Sparkle \
        -Xlinker -rpath -Xlinker '@executable_path/../Frameworks'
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
ditto "$SPARKLE_DIR/Sparkle.framework" "$CONTENTS_DIR/Frameworks/Sparkle.framework"

# Ad-hoc sign local and CI builds. The release workflow replaces this signature.
codesign --force --sign - "$APP_BUNDLE"

# SourceKit-LSP needs the active SDK and framework search path from a local build.
if [ "$BUILD_DIR" = build ]; then
    printf '%s\n' "${swift_flags[@]}" > compile_flags.txt
fi

echo "Build complete! Application bundle created at: $APP_BUNDLE"
echo ""
echo "To run the app:"
printf '  open %q\n' "$APP_BUNDLE"
echo ""
echo "To install to Applications folder:"
printf '  cp -r %q /Applications/\n' "$APP_BUNDLE"
