#!/bin/zsh
set -eu
cd -- "${0:A:h}"
out="${1:-$PWD/Build}/ACRUPalettes2027.bundle"
mod="$out/Contents/MacOS/ACRUPalettes.bundle"
mkdir -p "$mod/Contents/MacOS" "$mod/Contents/Resources"
cp PackageContents.xml "$out/"
cp Info.plist "$mod/Contents/"
cp arx.plist Palettes.json Home.js "$mod/Contents/Resources/"
lib='/Applications/Autodesk/AutoCAD 2027/AutoCAD 2027.app/Contents/Frameworks'
xcrun clang++ -fobjc-arc -fvisibility=hidden -std=c++17 -arch arm64 -mmacosx-version-min=14.0 -O2 -Wall -bundle Palettes.mm -framework AppKit -framework WebKit "$lib/libacdb.dylib" -o "$mod/Contents/MacOS/ACRUPalettes"
codesign --force --sign - "$mod"
codesign --verify --strict "$mod"
