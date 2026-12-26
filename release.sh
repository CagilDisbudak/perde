#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest="$(cd "${1:-build}" && pwd)"
app="$dest/Perde.app"
info="$app/Contents/Info.plist"
bin="$dest/sparkle/bin"
account=local.perde.video.updates
cmp Info.plist "$info"
codesign --verify --all-architectures --deep --strict "$app"
version="$(plutil -extract CFBundleShortVersionString raw "$info")"
key="$(plutil -extract SUPublicEDKey raw "$info")"
[[ "$key" = "$("$bin/generate_keys" --account "$account" -p)" ]] || { echo "İmzalama anahtarı eşleşmiyor." >&2; exit 1; }
stage="$(mktemp -d "$dest/release.XXXXXXXX")"
prefix="https://raw.githubusercontent.com/CagilDisbudak/perde/refs/tags/v$version/Dagitim/"
ditto -c -k --norsrc --keepParent "$app" "$stage/Perde-Mac.zip"
cp Notes.txt "$stage/Perde-Mac.txt"
"$bin/generate_appcast" --account "$account" --maximum-deltas 0 --embed-release-notes \
  --download-url-prefix "$prefix" "$stage"
swift -module-cache-path "${PERDE_CACHE:-$dest/ModuleCache}" Tests/VerifyRelease.swift "$stage"
mkdir "$stage/image"
ditto "$app" "$stage/image/Perde.app"
ln -s /Applications "$stage/image/Applications"
hdiutil create -volname Perde -srcfolder "$stage/image" -format UDZO "$stage/Perde.dmg"
hdiutil verify "$stage/Perde.dmg"
(cd "$stage" && shasum -a 256 Perde-Mac.zip Perde.dmg > SHA256SUMS.txt)
mkdir -p Dagitim
cp "$stage"/{Perde-Mac.zip,Perde.dmg,appcast.xml,SHA256SUMS.txt} Dagitim/
echo "Perde $version hazır."
