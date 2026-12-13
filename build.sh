#!/bin/bash
# Build a standalone universal Mac app without installing it or changing login items.
set -euo pipefail
cd "$(dirname "$0")"
version="$(cat VERSION)"
mkdir -p build
work="$(mktemp -d "$PWD/build/bundle.XXXXXX")"
app="$work/Accents FR.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
for arch in arm64 x86_64; do
  xcrun swiftc -O -target "$arch-apple-macosx14.0" Sources/*.swift -o "$work/$arch"
done
xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$app/Contents/MacOS/AccentsFR"
xcrun swiftc Sources/Lettering.swift tools/make-icon.swift -o "$work/make-icon"
"$work/make-icon" "$work/AccentsFR.iconset"
iconutil -c icns "$work/AccentsFR.iconset" -o "$app/Contents/Resources/AccentsFR.icns"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.melvynx.accentsfr</string>
  <key>CFBundleName</key><string>Accents FR</string>
  <key>CFBundleExecutable</key><string>AccentsFR</string>
  <key>CFBundleIconFile</key><string>AccentsFR</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>CFBundleDevelopmentRegion</key><string>fr</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>© 2026 Melvynx</string>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"
else
  codesign --force --sign - "$app"
fi
codesign --verify --strict --all-architectures "$app"
if [[ -d "build/Accents FR.app" ]]; then mv "build/Accents FR.app" "$work/previous.app"; fi
mv "$app" build/
# Only the intermediate files created by this build remain here.
if command -v trash >/dev/null; then trash "$work"; fi
echo "Built build/Accents FR.app ($version)"
