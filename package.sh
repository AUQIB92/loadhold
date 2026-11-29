#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

./build.sh

APP="build/Loadhold.app"
STAGE="build/dmg-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE" dist
cp -R "$APP" "$STAGE/Loadhold.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create \
  -volname "Loadhold" \
  -srcfolder "$STAGE" \
  -ov -format UDZO \
  "dist/Loadhold-1.0.dmg" >/dev/null

ditto -c -k --keepParent "$APP" "dist/Loadhold-1.0.zip"
mkdir -p "site/assets/download" "web/public/download"
cp "dist/Loadhold-1.0.dmg" "site/assets/download/Loadhold-1.0.dmg"
cp "dist/Loadhold-1.0.dmg" "web/public/download/Loadhold-1.0.dmg"

echo "Packaged dist/Loadhold-1.0.dmg"
shasum -a 256 "dist/Loadhold-1.0.dmg"
