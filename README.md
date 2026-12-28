# Rex Sign iOS

Standalone native SwiftUI client for the Rex Sign backend at https://sign.shafay.site.

## Native features
- Google authentication using the same Supabase Auth system used by the Rex Sign web project.
- Secure session persistence in iOS Keychain.
- Native Apps, UDID, Account and About tabs.
- Dynamic app list and API-provided app icons.
- Native certificate import for .p12 + .mobileprovision.
- Native certificate selection and real signing-job polling.
- System handoff to backend-provided iOS install URLs.
- Light / Dark / System appearance.
- No WebView and no Website tab.

## Required Google/Supabase configuration
The repository intentionally does not contain private backend credentials.

Before a production build, replace the two public configuration placeholders in RexSign/AuthService.swift:
- supabaseURL: the same Supabase project URL used by the website.
- supabasePublishableKey: the website public/publishable Supabase key.

In Supabase, enable Google as an OAuth provider and allow the redirect URI:
rexsign://auth/callback

## Backend contract
The app calls the existing Rex Sign backend directly with the authenticated access token:
- GET /api/apps
- GET /api/account
- GET /api/account/certificates
- POST /api/account/certificates
- DELETE /api/account/certificates/:id
- POST /api/udid/session
- GET /api/udid/session/:token
- GET /api/udid/profile?t=:token
- POST /api/sign
- GET /api/sign/:id

No backend contracts are renamed or changed by the iOS app.

## Build
GitHub Actions runs on macOS, generates XcodeGen project files, archives without signing, packages the app as an IPA, verifies the file exists, and uploads it.

Local macOS:
brew install xcodegen
xcodegen generate
xcodebuild -project RexSign.xcodeproj -scheme RexSign -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build
