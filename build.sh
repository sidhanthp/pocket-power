#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/Pocket.app"
mkdir -p "$app/Contents/MacOS"
flags=(-target arm64-apple-macos14.0)
# Some CLT versions ship two declarations of SwiftBridging.
inc=/Library/Developer/CommandLineTools/usr/include/swift
if [[ -f "$inc/module.modulemap" && -f "$inc/bridging.modulemap" ]] && grep -q 'module SwiftBridging' "$inc/module.modulemap" && grep -q 'module SwiftBridging' "$inc/bridging.modulemap"; then
  touch build/empty
  echo "{ 'version': 0, 'roots': [ { 'type': 'file', 'name': '$inc/module.modulemap', 'external-contents': '$PWD/build/empty' } ] }" > build/overlay.yaml
  flags+=(-vfsoverlay "$PWD/build/overlay.yaml" -Xcc -ivfsoverlay -Xcc "$PWD/build/overlay.yaml")
fi
if [[ "${1:-}" == test ]]; then
  swiftc "${flags[@]}" Power.swift Tests/main.swift -o build/test
  build/test
  exit 0
fi
swiftc "${flags[@]}" -import-objc-header Usage.h Usage.swift Power.swift Panel.swift main.swift -o "$app/Contents/MacOS/Pocket"
cp Info.plist "$app/Contents/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
