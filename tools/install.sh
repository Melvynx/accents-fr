#!/bin/bash
# Install the signed bundle built by build.sh and manage one per-user login item.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# -gt 1 || ( $# -eq 1 && "$1" != --check ) ]]; then
  echo "Usage: ./tools/install.sh [--check]" >&2
  exit 2
fi
label=com.melvynx.accentsfr
domain="gui/$(id -u)"
bundle="build/Accents FR.app"
app="$HOME/Applications/Accents FR.app"
agent="$HOME/Library/LaunchAgents/$label.plist"
binary="$app/Contents/MacOS/AccentsFR"

verify() {
  local plist="$1/Contents/Info.plist"
  [[ -x "$1/Contents/MacOS/AccentsFR" ]] || { echo "Missing bundle: $1" >&2; return 1; }
  [[ "$(plutil -extract CFBundleIdentifier raw "$plist")" == "$label" ]]
  [[ "$(plutil -extract CFBundleShortVersionString raw "$plist")" == "$(cat VERSION)" ]]
  codesign --verify --strict --all-architectures "$1"
}
team() {
  codesign -dv "$1" 2>&1 | sed -n 's/^TeamIdentifier=//p'
}
verify "$bundle"
identity="$(team "$bundle")"
if [[ -z "$identity" || "$identity" == "not set" ]]; then
  echo "Use SIGN_IDENTITY with ./build.sh before installing a login item." >&2
  exit 1
fi
if [[ -e "$app" && "$(team "$app")" != "$identity" ]]; then
  echo "Another signing identity owns $app. Leaving it untouched." >&2
  exit 1
fi

work="$(mktemp -d "$PWD/build/install.XXXXXX")"
staged="$work/Accents FR.app"
plist="$work/$label.plist"
ditto "$bundle" "$staged"
verify "$staged"
plutil -create xml1 "$plist"
plutil -insert Label -string "$label" "$plist"
plutil -insert ProgramArguments -array "$plist"
plutil -insert ProgramArguments.0 -string "$binary" "$plist"
plutil -insert RunAtLoad -bool YES "$plist"
plutil -insert KeepAlive -dictionary "$plist"
plutil -insert KeepAlive.SuccessfulExit -bool NO "$plist"
plutil -lint "$plist"
if [[ "${1:-}" == --check ]]; then
  echo "Verified bundle and login item in $work. Nothing installed."
  exit 0
fi

mkdir -p "$(dirname "$app")" "$(dirname "$agent")"
if launchctl print "$domain/$label" >/dev/null 2>&1; then
  launchctl bootout "$domain/$label"
  for _ in {1..20}; do
    launchctl print "$domain/$label" >/dev/null 2>&1 || break
    sleep 0.25
  done
fi
if [[ -e "$app" ]]; then mv "$app" "$work/previous.app"; fi
if [[ -e "$agent" ]]; then mv "$agent" "$work/previous.plist"; fi
if ! mv "$staged" "$app" || ! mv "$plist" "$agent" || ! launchctl bootstrap "$domain" "$agent"; then
  if [[ -e "$app" ]]; then mv "$app" "$work/failed.app"; fi
  if [[ -e "$agent" ]]; then mv "$agent" "$work/failed.plist"; fi
  if [[ -e "$work/previous.app" ]]; then mv "$work/previous.app" "$app"; fi
  if [[ -e "$work/previous.plist" ]]; then
    mv "$work/previous.plist" "$agent"
    launchctl bootstrap "$domain" "$agent"
  fi
  exit 1
fi
echo "Installed $app. Previous files are in $work."
