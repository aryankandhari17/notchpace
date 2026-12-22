#!/bin/zsh
# Builds "Notchpace.app" and a zip to copy to another Mac.
set -e
cd "${0:h}"
swift build -c release --arch arm64 --arch x86_64 --product Notchpace
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/Notchpace"
APP="dist/Notchpace.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/Notchpace"
cat > "$APP/Contents/Info.plist" <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.labs22.notchpace</string>
<key>CFBundleName</key><string>Notchpace</string>
<key>CFBundleExecutable</key><string>Notchpace</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.2</string>
<key>LSUIElement</key><true/>
<key>NSAudioCaptureUsageDescription</key><string>Notchpace checks when other people on a call are talking, so it only measures you. Only the loudness is used. Nothing is saved.</string>
<key>NSMicrophoneUsageDescription</key><string>Notchpace measures how fast you speak. Audio stays on this Mac and is never saved.</string>
</dict></plist>
P
codesign --force --sign - "$APP"
ditto -c -k --keepParent "$APP" "dist/Notchpace.zip"
echo "Built $PWD/$APP"
