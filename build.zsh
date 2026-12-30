#!/bin/zsh
set -euo pipefail
cd -- "${0:A:h}"
out="${1:-$PWD/Build}"
mkdir -p "$out"
out="${out:A}"
stage=$(mktemp -d "$out/build.XXXXXX")
mkdir -p "$stage/Volume"
setup="$stage/Volume/Установить RU.app"
app="$setup/Contents"
identity="${SIGN_IDENTITY:--}"
function sign_item {
    if [[ "$identity" == "-" ]]; then
        codesign --force --sign - "$1"
    else
        codesign --force --sign "$identity" --timestamp --options runtime "$1"
    fi
    codesign --verify --strict "$1"
}
mkdir -p "$app/"{Resources,MacOS,Helpers,PlugIns}
zsh Palettes/build.zsh "$stage"
zsh "Palettes/Запуск/build.zsh" "$stage"
cp -R "$stage/ACRUPalettes2027.bundle/Contents/MacOS/ACRUPalettes.bundle" "$app/PlugIns/"
cp -R "$stage/AutoCAD 2027 RU.app" "$app/Helpers/"
cp "$stage/AutoCAD 2027 RU.app/Contents/Resources/Start.icns" "$app/Resources/"
cp Palettes/PackageContents.xml "$app/Resources/"
mkdir "$app/Resources/data"; cp data/*.json "$app/Resources/data/"
cp Info.plist "$app/"
xcrun swiftc -swift-version 5 -target arm64-apple-macos14.0 -O Engine.swift View.swift main.swift -o "$app/MacOS/Setup"
sign_item "$app/PlugIns/ACRUPalettes.bundle"
sign_item "$app/Helpers/AutoCAD 2027 RU.app"
sign_item "$setup"
codesign --verify --strict --deep "$setup"
image="$out/AutoCAD-RU-1.3.0.dmg"
if [[ -f "$image" ]]; then mv "$image" "$stage/previous.dmg"; fi
hdiutil create -quiet -volname "AutoCAD 2027 RU" -fs HFS+ -srcfolder "$stage/Volume" -format UDZO "$image"
if [[ "$identity" != "-" ]]; then
    codesign --force --sign "$identity" --timestamp "$image"
fi
hdiutil verify -quiet "$image"
printf '%s\n' "$setup" > "$out/installer-path.txt"
echo "$image"
