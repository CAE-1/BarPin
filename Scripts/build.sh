#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product BarPin
bin="$(swift build -c release --show-bin-path)"
app="dist/BarPin.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" .build/BarPin.iconset
cp Resources/Info.plist "$app/Contents/"
cp LICENSE "$app/Contents/Resources/LICENSE"
cp "$bin/BarPin" "$app/Contents/MacOS/"
strip -S "$app/Contents/MacOS/BarPin"
swiftc -parse-as-library Sources/BarPin/BarPinMark.swift Scripts/Icon.swift -o .build/RenderIcon
.build/RenderIcon .build/BarPin.iconset
cp .build/BarPin.iconset/icon_128x128.png "$app/Contents/Resources/PanelIcon.png"
iconutil -c icns .build/BarPin.iconset -o "$app/Contents/Resources/BarPin.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
