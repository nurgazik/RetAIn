#!/bin/bash
# Build RetAIn for the simulator, install, launch signed in (dev token), and screenshot.
# Usage: sim.sh [screenshot-path]   → prints the screenshot path. Then inspect with axe (see SKILL.md).
set -euo pipefail

SIM_NAME="iPhone 17"
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
IOS="$ROOT/ios/RetAIn"
SHOT="${1:-$(mktemp -d)/sim.png}"
TOKEN="$(grep -E '^RETAIN_DEV_TOKEN=' "$ROOT/.env.local" | cut -d= -f2- | tr -d '"')"

UDID="$(xcrun simctl list devices available | grep -E "^\s+$SIM_NAME \(" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')"
xcrun simctl boot "$UDID" 2>/dev/null || true          # already booted is fine

cd "$IOS"
xcodegen generate --quiet
DEST="platform=iOS Simulator,id=$UDID"
xcodebuild -project RetAIn.xcodeproj -scheme RetAIn -configuration Debug -destination "$DEST" -quiet build
APP="$(xcodebuild -project RetAIn.xcodeproj -scheme RetAIn -configuration Debug -destination "$DEST" \
  -showBuildSettings 2>/dev/null | awk -F' = ' '/ BUILT_PRODUCTS_DIR /{d=$2} / FULL_PRODUCT_NAME /{n=$2} END{print d"/"n}')"

xcrun simctl install "$UDID" "$APP"
xcrun simctl launch --terminate-running-process "$UDID" com.retain.app -devToken "$TOKEN" >/dev/null
sleep 4                                                  # let the first screen load from the local service
xcrun simctl io "$UDID" screenshot "$SHOT" >/dev/null 2>&1
echo "SIM $UDID"
echo "SCREENSHOT $SHOT"
