#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest=${1:-"$PWD/build"}
dest="$(cd "$dest" && pwd)"
testapp="$dest/Test.app"
ditto "$dest/Perde.app" "$testapp"
plutil -replace CFBundleIdentifier -string local.perde.tests "$testapp/Contents/Info.plist"
files=()
for file in Sources/*.swift; do
  if [[ "$file" != "Sources/App.swift" ]]; then files+=("$file");fi
done
swiftc -swift-version 5 -target arm64-apple-macos14.0 -module-cache-path "${PERDE_CACHE:-$dest/ModuleCache}" "${files[@]}" Tests/Check.swift -o "$testapp/Contents/MacOS/Perde"
codesign --force --sign - "$testapp"
echo "Test programı hazır. Çalıştırmak için"
echo "\"$testapp/Contents/MacOS/Perde\" \"$dest/Tests\""
