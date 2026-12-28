# Rex Sign (iOS)

SwiftUI iOS app for Rex Sign (same backend/features as sign.shafay.site).

## Features
- Apps list + app details (from `https://sign.shafay.site/api/apps`)
- UDID fetch flow (profile download + polling)
- Account screen
- Website portal button (Admin/Owner portal is on website only)

## Branding
- Name: **Rex Sign**
- Website only (no Telegram)

## Build (GitHub Actions)
Workflow: `.github/workflows/build.yml`

On push to `main`/`master` (or manual run), GitHub Actions will:
- generate the Xcode project with XcodeGen
- build for iOS Simulator
- archive an unsigned iOS build artifact

## Local (macOS)
```bash
brew install xcodegen
cd rex-sign-ios
xcodegen generate
open RexSign.xcodeproj
```
