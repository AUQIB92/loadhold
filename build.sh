#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Loadhold"
BUNDLE="build/${APP_NAME}.app"
CONFIG="release"

echo "Building ${APP_NAME} (${CONFIG})…"
swift build -c "$CONFIG"

rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"

cp ".build/${CONFIG}/${APP_NAME}" "$BUNDLE/Contents/MacOS/${APP_NAME}"
cp "Resources/Info.plist" "$BUNDLE/Contents/Info.plist"
cp "Resources/GeistPixel-Square.ttf" "$BUNDLE/Contents/Resources/" 2>/dev/null || true
cp "Resources/GeistPixel-OFL.txt" "$BUNDLE/Contents/Resources/" 2>/dev/null || true
cp "LICENSE" "$BUNDLE/Contents/Resources/LICENSE.txt" 2>/dev/null || true

# Optional Rust accelerator for large token logs. Swift has a fallback.
CARGO_BIN="$(command -v cargo || true)"
if [[ -z "$CARGO_BIN" && -x "$HOME/.cargo/bin/cargo" ]]; then CARGO_BIN="$HOME/.cargo/bin/cargo"; fi
if [[ -n "$CARGO_BIN" ]]; then
  "$CARGO_BIN" build --release --manifest-path rust/loadhold-tokens/Cargo.toml >/dev/null 2>&1 || true
  if [[ -x "rust/loadhold-tokens/target/release/loadhold-tokens" ]]; then
    cp "rust/loadhold-tokens/target/release/loadhold-tokens" "$BUNDLE/Contents/MacOS/loadhold-tokens"
  fi
fi

# App icon from the same SwiftUI renderer used for the screenshots.
if [[ ! -f "renders/icon-1024.png" ]]; then
  .build/${CONFIG}/${APP_NAME} --render >/dev/null 2>&1 || true
fi
if [[ -f "renders/icon-1024.png" ]]; then
  ICONSET="build/AppIcon.iconset"
  rm -rf "$ICONSET"; mkdir -p "$ICONSET"
  for spec in "16 16x16" "32 16x16@2x" "32 32x32" "64 32x32@2x" "128 128x128" "256 128x128@2x" "256 256x256" "512 256x256@2x" "512 512x512" "1024 512x512@2x"; do
    size="${spec%% *}"
    name="${spec#* }"
    sips -z "$size" "$size" "renders/icon-1024.png" --out "$ICONSET/icon_$name.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$BUNDLE/Contents/Resources/AppIcon.icns"
fi

/usr/bin/codesign --force --deep --sign - "$BUNDLE" >/dev/null 2>&1 || true

echo "Built $BUNDLE"
echo "Open it with: open \"$BUNDLE\""
