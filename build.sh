#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest=${1:-"$PWD/build"}
mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"
app="$dest/Perde.app"
c="$app/Contents"
saver="$c/Resources/Perde.saver"
cache="${PERDE_CACHE:-$dest/ModuleCache}"
args=(-swift-version 5 -O -whole-module-optimization -module-cache-path "$cache")
mkdir -p "$c/MacOS" "$c/Resources/Media" "$saver/Contents/MacOS"
cp Info.plist "$c/Info.plist"
cp Screen.plist "$saver/Contents/Info.plist"
cp Media/Perde.icns "$c/Resources/"
cp Media/*.mov Media/*.jpg Media/Logo.png "$c/Resources/Media/"
mkdir -p "$cache"
for arch in arm64 x86_64; do
  swiftc "${args[@]}" -target "$arch-apple-macos14.0" Screen.swift -emit-library -Xlinker -bundle -o "$cache/Screen.$arch"
  swiftc "${args[@]}" -target "$arch-apple-macos14.0" Sources/*.swift -o "$cache/Perde.$arch"
done
lipo -create "$cache/Screen.arm64" "$cache/Screen.x86_64" -output "$saver/Contents/MacOS/PerdeScreen"
lipo -create "$cache/Perde.arm64" "$cache/Perde.x86_64" -output "$c/MacOS/Perde"
codesign --force --timestamp=none --sign - "$saver"
codesign --force --timestamp=none --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
echo "Hazır  $app"

