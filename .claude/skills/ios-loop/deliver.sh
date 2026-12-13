#!/bin/bash
# Deliver the current RetAIn code to the founder's iPhone (phone-driven build loop).
#   Phone on the Mac's Wi-Fi (CoreDevice tunnel connected) → Debug build, direct install + launch.
#   Otherwise → development-signed Release archive, published as an over-the-air install page
#   served tailnet-only (Tailscale Serve :8443 → com.retain.builds on 127.0.0.1:8586; never Funnel).
# Usage: deliver.sh [auto|direct|link]   (default auto)
set -euo pipefail

DEVICE=E0B2FD9A-8177-5EC0-80BC-E1ECD504D3A8          # Nurgazy's iPhone 16 Pro
TEAM=UKGU6PX43H
HOST=https://rays-mac-mini.tailb493b3.ts.net:8443      # tailnet only
BUILDS=/Users/ray/RetAIn-builds                        # served folder (outside the repo)
IOS="$(cd "$(dirname "$0")/../../../ios/RetAIn" && pwd)"
MODE="${1:-auto}"

cd "$IOS"
xcodegen generate --quiet

connected() {
  # Read all of it before matching: grep -q stops early, and under pipefail the cut-off devicectl fails the check.
  xcrun devicectl device info details --device "$DEVICE" 2>/dev/null | grep 'tunnelState: connected' >/dev/null
}

if [ "$MODE" = direct ] || { [ "$MODE" = auto ] && connected; }; then
  DEST='generic/platform=iOS'
  xcodebuild -project RetAIn.xcodeproj -scheme RetAIn -configuration Debug -destination "$DEST" \
    -allowProvisioningUpdates -quiet build
  APP="$(xcodebuild -project RetAIn.xcodeproj -scheme RetAIn -configuration Debug -destination "$DEST" \
    -showBuildSettings 2>/dev/null | awk -F' = ' '/ BUILT_PRODUCTS_DIR /{d=$2} / FULL_PRODUCT_NAME /{n=$2} END{print d"/"n}')"
  xcrun devicectl device install app --device "$DEVICE" "$APP" >/dev/null
  if xcrun devicectl device process launch --device "$DEVICE" --terminate-existing com.retain.app >/dev/null 2>&1; then
    echo "DELIVERED direct: installed and launched"
  else
    echo "DELIVERED direct: installed; phone locked, so not launched"
  fi
  exit 0
fi

STAMP="$(date +%Y%m%d-%H%M%S)"
WORK="$(mktemp -d)"                                    # archive + export options: fresh temp dir per run
OUT="$BUILDS/$STAMP"
mkdir -p "$BUILDS"
[ -f "$BUILDS/icon.png" ] || sips -s format png -Z 512 \
  /System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/GenericApplicationIcon.icns \
  --out "$BUILDS/icon.png" >/dev/null

xcodebuild -project RetAIn.xcodeproj -scheme RetAIn -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$WORK/RetAIn.xcarchive" -allowProvisioningUpdates -quiet archive

cat > "$WORK/ExportOptions.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>debugging</string>
  <key>teamID</key><string>$TEAM</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manifest</key><dict>
    <key>appURL</key><string>$HOST/$STAMP/RetAIn.ipa</string>
    <key>displayImageURL</key><string>$HOST/icon.png</string>
    <key>fullSizeImageURL</key><string>$HOST/icon.png</string>
  </dict>
</dict></plist>
EOF

xcodebuild -exportArchive -archivePath "$WORK/RetAIn.xcarchive" -exportPath "$OUT" \
  -exportOptionsPlist "$WORK/ExportOptions.plist" -allowProvisioningUpdates -quiet

cat > "$BUILDS/index.html" <<EOF
<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1">
<title>RetAIn build $STAMP</title>
<body style="font:18px -apple-system;margin:2em">
<h2>RetAIn</h2><p>Build $STAMP</p>
<p><a style="font-size:22px" href="itms-services://?action=download-manifest&amp;url=$HOST/$STAMP/manifest.plist">Install</a></p>
</body>
EOF
echo "DELIVERED link: open $HOST/ in Safari on the phone and tap Install (build $STAMP)"
