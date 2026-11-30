#!/bin/zsh
set -e
trap 'echo "build_sim.sh: step on line $LINENO failed" >&2' ERR
SRC="${0:A:h}/WYDUP"
# Build outside the Desktop folder: macOS adds file tags there that codesign rejects.
OUT="${TMPDIR:-/tmp}/wydup-build"
APP="$OUT/WYDUP.app"
rm -rf "$OUT"; mkdir -p "$APP" "$OUT/assets"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
TARGET=arm64-apple-ios17.0-simulator
cd "$SRC"
xcrun -sdk iphonesimulator swiftc -parse-as-library -target $TARGET -sdk "$SDK" -swift-version 5 -Onone -g \
  -module-name WYDUP -o "$APP/WYDUP" *.swift Views/*.swift
cp Assets.xcassets/Logo.imageset/logo.png "$APP/Logo.png"
sips -z 120 120 Assets.xcassets/AppIcon.appiconset/icon.png --out "$APP/AppIcon60x60@2x.png" > /dev/null
sips -z 180 180 Assets.xcassets/AppIcon.appiconset/icon.png --out "$APP/AppIcon60x60@3x.png" > /dev/null
xcrun xcstringstool compile Localizable.xcstrings --output-directory "$APP" > /dev/null
for f in Fonts/*.(ttf|otf)(N); do cp "$f" "$APP/"; done
cat > "$OUT/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>ch.wydup.demo</string>
<key>CFBundleName</key><string>WYDUP</string>
<key>CFBundleDisplayName</key><string>WYDUP</string>
<key>CFBundleExecutable</key><string>WYDUP</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>
<key>MinimumOSVersion</key><string>17.0</string>
<key>UIDeviceFamily</key><array><integer>1</integer></array>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict>
<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationPortrait</string></array>
<key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>AppIcon60x60</string></array><key>CFBundleIconName</key><string>AppIcon</string></dict></dict>
<key>UIUserInterfaceStyle</key><string>Light</string>
</dict></plist>
PL
cp "$OUT/Info.plist" "$APP/Info.plist"
xattr -cr "$APP"
# Files on the Desktop carry macOS tags that codesign rejects, so strip them first (line above).
if ! codesign --force --sign - "$APP" 2>"$OUT/codesign.log"; then cat "$OUT/codesign.log"; exit 1; fi
echo "BUILT $APP"
# Install and open on a booted simulator:
xcrun simctl install booted "$APP" && xcrun simctl launch booted ch.wydup.demo
