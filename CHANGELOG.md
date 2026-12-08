# Changelog

All notable changes to RoadFix are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning: [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.6.0] – 2026-12-09

### Added
- Separate development and production configuration with per-environment
  Firebase and Sentry plists, so both builds can live on the same device (#5)
- Structured logging with `os.Logger`, replacing all `print` calls (#8)
- Sentry events now include the app version, breadcrumbs for key user
  actions, and a dSYM upload script for symbolicated stack traces (#9)
- Pull request template and `CONTRIBUTING.md` (#11)
- This changelog and automated GitHub releases on version tags (#13)

### Fixed
- Login error no longer carries over to the Create Account screen (#19)
- A wrong staff invite code now shows an error instead of silently
  creating a citizen account (#18)

### Security
- The one-report-per-minute rate limit can no longer be bypassed by
  deleting and recreating a user profile (#15)

## [0.5.0] – 2026-11-16

### Added
- Crash and error monitoring with Sentry (`sentry-cocoa` 9.34.0):
  crashes, app hangs, and unexpected Firebase errors
- `Sentry-Info.example.plist` for local setup
- Unit tests for the error filter
- "Crash reports" section in the Privacy Policy (English, Romanian, Russian)

### Changed
- Expected errors (wrong password, taken email, refused report, connection
  problems) are not sent to Sentry
- Sentry stays off while unit tests run

### Security
- No personal data is sent to Sentry: no emails, IP addresses, screenshots
  or view hierarchies
- The Sentry DSN is git-ignored; without it the app runs with Sentry off
- Privacy manifest declares crash and diagnostic data, not linked to the user

## [0.4.0] – 2026-11-06

### Added
- Terms of Use and Privacy Policy, shown at sign-up and in Settings
- Sign-up asks for age (16+) and consent to the terms
- Email verification at sign-up, with resend and check buttons
- Privacy manifest (`PrivacyInfo.xcprivacy`)
- Romanian and Russian translations

### Changed
- Solid buttons and cards instead of Liquid Glass

### Security
- Passwords must be at least 12 characters; common passwords and ones
  containing the email are refused
- Email addresses are normalized before sign-in and sign-up
- Firestore rules: verified email required, one report per minute, field
  validation, list cap at 500, users cannot change their own role
- `.env` files are git-ignored

## [0.3.0] – 2026-10-01

### Added
- Forgot Password and Delete Account
- Warning about duplicate reports within 50 m
- Reporters can edit or withdraw their own report while it is still Reported
- Map: status and category filters, locate-me button
- My Reports: "Updated" marker and tab badge for status changes
- Staff dashboard: search, sort and status filter
- Staff notes visible to citizens, and a status history timeline
- Romanian and Russian translations
- Unit tests (Swift Testing) and a shared scheme

### Changed
- Failed writes now show an error message instead of failing silently
- Firestore rules updated for the new features; unused `storage.rules` removed

## [0.2.0] – 2026-09-30

### Added
- Tap-to-pin and current-location positioning on the map
- Photos on reports (camera or library), shown to citizens and staff
- Street address on every report
- Staff dashboard: thumbnails, report detail, swipe-to-delete
- Change Password screen in Settings
- New app icon and logo

### Changed
- Bundle ID: `md.roadfix.RoadFix`
- Photos stored in Firestore (`reportPhotos`) instead of Firebase Storage
- Map fills the whole home tab

### Security
- Staff invite code checked by Firestore rules on the server
- Only staff can delete reports and their photos

## [0.1.0] – 2026-09-29

### Added
- Sign up and log in with email and password (Firebase Authentication)
- Reports saved to Cloud Firestore
- Map, New Report, Report Detail and Staff Dashboard screens
- One upvote per user per report
- Tabs: Map, My Reports, Settings, Staff (staff only)
- Login and sign-up over the map, with show/hide password
- `firestore.rules` and `storage.rules`
- `web-sim`: browser simulation for teammates on Windows

### Fixed
- Firebase sign-in callbacks now update the screen on the main thread
