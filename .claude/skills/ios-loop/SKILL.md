---
name: ios-loop
description: Build RetAIn, check it in the simulator (screenshot + AXe), and deliver it to the founder's iPhone — direct install at home, a tailnet-only install link away. Use for every app change in the phone-driven loop (CLAUDE.md), and whenever asked to "put it on my phone", "install it", "show me", or to check an iOS change works.
---

# iOS loop: build, see, deliver

Plain Apple command-line tools + AXe (Homebrew `cameroncooke/axe/axe`). No MCP server: see
"Why not an MCP" below. Both scripts regenerate the Xcode project with xcodegen first.

## 1. Simulator: build, launch, look

```bash
.claude/skills/ios-loop/sim.sh <scratchpad>/sim.png     # build Debug, install, launch signed in, screenshot
```
- Prints `SIM <udid>` and `SCREENSHOT <path>`. Read the PNG to look at it.
- Signed in via `-devToken` from `.env.local`; the simulator build talks to the local service
  (127.0.0.1:8585), so restart the service first after `src/` changes.
- Read the native UI: `axe describe-ui --agent --udid <udid>` (rows: `id|action|type|label|value`).
- Act: `axe tap --label "My Reads" --udid <udid>`, `axe tap -x <pt> -y <pt>`, `axe type "text"`,
  `axe swipe ...`. Then screenshot again: `xcrun simctl io <udid> screenshot <path>`.
- **The reader is a WKWebView.** `axe describe-ui --web` lists only links/buttons/fields; the
  reader's text and highlights are none of those, so it sees nothing there (tested 2026-12-12).
  Check the reader by screenshot; tap highlights by coordinates (screenshot px ÷ 3 = points).
- Regression checks stay the XCUITest suites (`xcodebuild ... test -only-testing:...`, token via
  `TEST_RUNNER_RETAIN_DEV_TOKEN`; see PROGRESS.md).

## 2. Deliver to the iPhone

```bash
.claude/skills/ios-loop/deliver.sh          # auto: direct if the phone is on the Mac's network, else link
.claude/skills/ios-loop/deliver.sh direct   # force direct install
.claude/skills/ios-loop/deliver.sh link     # force install link
```
- **Direct (home):** Debug build → `devicectl` install + launch. Installs while the phone is locked;
  launch needs it unlocked (the script says which happened).
- **Link (away):** Release archive, development-signed (no dev token inside) → exported with a
  manifest into `/Users/ray/RetAIn-builds/<stamp>/`, served tailnet-only at
  `https://rays-mac-mini.tailb493b3.ts.net:8443/` (Tailscale Serve → `com.retain.builds`, a
  Python static server on 127.0.0.1:8586; **not** Funnel — the public :443 doesn't serve it).
  Tell the founder: open that URL **in Safari** (not inside RetAIn), tap Install. If it doesn't
  load, toggle Tailscale on the phone (stale tunnel).
- Each link build is a new folder (never overwrite or delete; ~2 MB each). The page always points
  at the newest.
- Either route replaces the installed app (same bundle id); data stays.

## Fixed facts
- iPhone: `E0B2FD9A-8177-5EC0-80BC-E1ECD504D3A8` (iPhone 16 Pro). Team `UKGU6PX43H`, automatic signing.
- Simulator: iPhone 17. Scheme `RetAIn`, project `ios/RetAIn/RetAIn.xcodeproj` (generated; edit `project.yml`).
- `project-device.yml` / `RetAIn-Device.xcodeproj`: old free-team variant, unused by this loop.

## Why not an MCP (researched 2026-12-12)
- **MobileBuildMCP** (formerly XcodeBuildMCP) bundles AXe 1.8, which can't see into web views (issue #582),
  and had no release since Sept 2026.
- **Apple's Xcode MCP** (`xcrun mcpbridge`) needs Xcode open, shows an approval dialog that needs a click,
  and on Xcode 26.4 can't run the app or install it on a phone.
- Revisit both on Xcode 27.
