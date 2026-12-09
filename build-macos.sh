#!/bin/bash
set -euo pipefail

project_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$project_dir"
package_dir="$project_dir/build/Floatnote-for-Brave"
app_dir="$package_dir/Floatnote.app"
cache_dir="$project_dir/build/module-cache"
mkdir -p "$app_dir/Contents/MacOS" "$app_dir/Contents/Resources" "$cache_dir"
cp Native/Info.plist "$app_dir/Contents/"
cp Native/Floatnote.icns "$app_dir/Contents/Resources/"
ditto Floatnote "$package_dir/Floatnote"
cp 'Install Floatnote.command' Start-Here.txt "$package_dir/"

for architecture in arm64 x86_64; do
    swiftc -module-cache-path "$cache_dir" -target "$architecture-apple-macosx13.0" -O \
        Native/Floatnote.swift Native/NoteFile.swift -o "build/Floatnote-$architecture"
    swiftc -module-cache-path "$cache_dir" -target "$architecture-apple-macosx13.0" -O \
        Native/Bridge.swift Native/NoteFile.swift -o "build/FloatnoteBridge-$architecture"
done
for executable in Floatnote FloatnoteBridge; do
    lipo -create "build/$executable-arm64" "build/$executable-x86_64" -output "$app_dir/Contents/MacOS/$executable"
done
codesign --force --sign - "$app_dir/Contents/MacOS/FloatnoteBridge"
codesign --force --sign - "$app_dir"
codesign --verify --deep --strict "$app_dir"
ditto -c -k --keepParent "$package_dir" build/Floatnote-for-Brave.zip
printf 'Built %s\n' "$project_dir/build/Floatnote-for-Brave.zip"
