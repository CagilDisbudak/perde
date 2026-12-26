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
archive="$dest/Sparkle-2.11.1.tar.xz"
if [[ ! -f "$archive" ]]; then
  curl --fail --location --proto '=https' --retry 2 -o "$archive.part" \
    https://github.com/sparkle-project/Sparkle/releases/download/2.11.1/Sparkle-2.11.1.tar.xz
  mv "$archive.part" "$archive"
fi
echo "d1ab0b72bb04127d1bc3c530a65521a69399149c772d18937e4b5a18a73ade98  $archive" | shasum -a 256 -c -
mkdir -p "$dest/sparkle" "$c/Frameworks"
tar -xf "$archive" -C "$dest/sparkle"
ditto "$dest/sparkle/Sparkle.framework" "$c/Frameworks/Sparkle.framework"
cp "$dest/sparkle/LICENSE" "$c/Resources/Sparkle-LICENSE.txt"
argsApp=(-F "$c/Frameworks" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks)
cp Info.plist "$c/Info.plist"
cp Screen.plist "$saver/Contents/Info.plist"
cp Media/Perde.icns "$c/Resources/"
cp Media/*.mov Media/*.jpg Media/Logo.png "$c/Resources/Media/"
cp Packs/*.jpg Packs/catalog.json "$c/Resources/Media/"
mkdir -p "$cache"
for arch in arm64 x86_64; do
  swiftc "${args[@]}" -target "$arch-apple-macos14.0" Screen.swift -emit-library -Xlinker -bundle -o "$cache/Screen.$arch"
  swiftc "${args[@]}" -target "$arch-apple-macos14.0" "${argsApp[@]}" Sources/*.swift -o "$cache/Perde.$arch"
done
lipo -create "$cache/Screen.arm64" "$cache/Screen.x86_64" -output "$saver/Contents/MacOS/PerdeScreen"
lipo -create "$cache/Perde.arm64" "$cache/Perde.x86_64" -output "$c/MacOS/Perde"
codesign --force --timestamp=none --sign - "$saver"
codesign --force --timestamp=none --sign - "$app"
codesign --verify --deep --strict --verbose=2 "$app"
echo "Hazır  $app"

