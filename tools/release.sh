#!/bin/bash
# Builds and notarizes locally. Publication is a separate step.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY to your Developer ID Application identity}"
./test.sh
./build.sh
app="build/Accents FR.app"
mkdir -p release
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$app" build/notarize.zip
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  xcrun notarytool submit build/notarize.zip --keychain-profile "$NOTARY_PROFILE" --wait
else
  asc notarization submit --file build/notarize.zip --wait --timeout 20m --output table
fi
xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute "$app"
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$app" release/Accents-FR.zip
(cd release && shasum -a 256 Accents-FR.zip > SHA256SUMS)
