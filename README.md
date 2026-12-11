# RoadFix

RoadFix is an iPhone app for reporting road problems in the city: potholes, broken streetlights, damaged sidewalks and faded road markings. A resident takes a photo, pins the spot on the map and sends the report. City staff see every report, move it from **Reported** to **In Progress** to **Resolved**, and can leave a note the resident sees.

- **Residents** get one place to report a problem and can follow what happens to it in **My Reports**.
- **City staff** get every report with a photo, an exact location and a status, and duplicates are caught before they're sent.

The app is in English, Romanian and Russian. The full plan (users and roles, features, data, security, roadmap) is in [`docs/plan.md`](docs/plan.md).

## Contents

- [Setup and run](#setup-and-run)
- [Tests](#tests)
- [CI/CD](#cicd)
- [Configuration and secrets](#configuration-and-secrets)
- [Architecture](#architecture)
- [Error handling and logging](#error-handling-and-logging)
- [Contributing](#contributing)

## Setup and run

### Requirements

- A Mac with **Xcode 27.2**
- The iOS **26.2** simulator (or later), or an iPhone on iOS 26.2 or later
- Access to the team's Firebase project, for `GoogleService-Info.plist`

Swift packages (Firebase and Sentry) are downloaded by Xcode; nothing else needs installing.

### Steps

1. **Clone the repo**

   ```bash
   git clone https://github.com/lbrty-7/RoadFix.git
   cd RoadFix
   ```

2. **Add the Firebase config.** Ask a teammate for `GoogleService-Info.plist` and put it in `RoadFix/`, next to `RoadFixApp.swift`. It's git-ignored because the repo is public, so it's shared privately. The app can't start without it.

3. **Add the Sentry config (optional).** Copy the example file and paste the DSN from the team's Sentry project:

   ```bash
   cp Sentry-Info.example.plist RoadFix/Sentry-Info.plist
   ```

   Without this file Sentry stays off and the app works as before. It's git-ignored too.

4. **Open and run.** Open `RoadFix.xcodeproj`, wait for the Swift packages to resolve, pick an iPhone simulator and press **Run** (⌘R).

   If resolving `sentry-cocoa` fails with a network or HTTP/2 error, switch git to HTTP/1.1 and resolve again (**File → Packages → Resolve Package Versions**):

   ```bash
   git config --global http.version HTTP/1.1
   ```

5. **Sign in.** Create an account on the **Create Account** screen. New reports need a verified email, so open the link Firebase sends you, then tap **I've Confirmed My Email** in New Report. A staff account needs the staff invite code (ask the team).

### Web simulator (no Mac)

[`web-sim/`](web-sim) is a browser mock-up of the app's screens with a fake Firebase backend, for trying the flows without Xcode. It doesn't use the Swift code or real data.

```bash
cd web-sim
node server.js   # then open http://localhost:3000
```

## Tests

The unit tests use **Swift Testing** and live in [`RoadFixTests/`](RoadFixTests). They cover logic that doesn't need Firebase: reading reports from Firestore data, descriptions, photo compression, duplicate detection, dashboard sorting and search, password and email rules, the offline submit flow, and the error messages and what goes to Sentry.

- **In Xcode:** **Product → Test** (⌘U).
- **From the terminal** (the same command CI runs):

  ```bash
  xcodebuild test -project RoadFix.xcodeproj -scheme RoadFix \
    -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
  ```

  Use any simulator listed by `xcrun simctl list devices available`.

The tests don't need the real Firebase config: like CI, you can write a placeholder with `bash ci/write-test-config.sh` if you don't have one (it leaves an existing file alone).

### Firestore rules tests

[`rules-tests/`](rules-tests) checks [`firestore.rules`](firestore.rules) on the Firebase Emulator: roles and the staff invite code, email verification, one report per minute, field types and lengths, who may edit or delete a report, upvotes, photos and list sizes. Each rule has at least one write that must be allowed and one that must be refused, sent straight to Firestore without the app. The tests use a fake project (`demo-roadfix`) and never touch real data.

Needs Node.js 22 or newer and Java 21 (for the emulator). One command:

```bash
cd rules-tests && npm install && npm test
```

## CI/CD

Every pull request and every push to `main` runs [`.github/workflows/ci.yml`](.github/workflows/ci.yml) on GitHub Actions. A failure turns the pull request red. [`docs/ci.md`](docs/ci.md) explains each step, the speed-ups and how to read the results.

| # | Stage | What it does |
|---|---|---|
| 1 | Check out the code | Downloads the commit being tested |
| 2 | Check that no private config is committed | [`ci/check-no-secrets.sh`](ci/check-no-secrets.sh) fails if `GoogleService-Info.plist`, `Sentry-Info.plist` or a `.env` file is tracked |
| 3 | Select Xcode 27.2 | The same Xcode the project is developed with |
| 4 | Restore Swift packages from cache | Keyed on `Package.resolved` |
| 5 | Write placeholder Firebase config | Fake values, so the app starts for the tests |
| 6 | Resolve Swift packages | The exact versions pinned in `Package.resolved` |
| 7 | Pick an iPhone simulator | Newest released iOS runtime |
| 8 | Build | App and tests (`build-for-testing`) |
| 9 | Boot the simulator | Waits until it's ready |
| 10 | Run tests | Every unit test; one failure fails the run |
| 11 | Write test summary | Totals and failed tests on the run page |
| 12 | Upload test results | `TestResults.xcresult` and logs, kept 14 days |
| – | Firestore rules tests | A second job, on Linux at the same time: runs [`rules-tests/`](rules-tests) on the Firebase Emulator; one refused-but-allowed write fails the run |

**Why it makes the project more secure**

- **Nothing broken reaches `main`:** every change is built and tested before it's merged.
- **Secrets stay out of the repo:** stage 2 stops a run that commits the Firebase or Sentry config or a `.env` file.
- **Tests never touch production:** CI uses fake Firebase values and no Sentry DSN, and holds no production secrets.
- **Least privilege:** the workflow token can only read the repository.
- **Pinned dependencies:** Swift packages at the versions in `Package.resolved`, and each action pinned to a commit hash.

To run the same checks before pushing:

```bash
bash ci/check-no-secrets.sh
xcodebuild test -project RoadFix.xcodeproj -scheme RoadFix -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Versioned releases with a changelog are planned in [#13](https://github.com/lbrty-7/RoadFix/issues/13); past releases are on the [releases page](https://github.com/lbrty-7/RoadFix/releases).

## Configuration and secrets

| File | In git? | What it holds | Where it comes from |
|---|---|---|---|
| `RoadFix/GoogleService-Info.plist` | No | Firebase project config | Shared privately by the team |
| `RoadFix/Sentry-Info.plist` | No | `SENTRY_DSN` | Copy of [`Sentry-Info.example.plist`](Sentry-Info.example.plist) with the DSN filled in |
| `Sentry-Info.example.plist` | Yes | An empty `SENTRY_DSN` | Template |
| [`firestore.rules`](firestore.rules) | Yes | The server-side security rules | Deployed to Firebase by the repository owner |

- The repo is public, so both config files are in [`.gitignore`](.gitignore), and CI fails if either is committed.
- The Firebase API key only identifies the project; the Firestore rules are what protect the data.
- Sentry gets the DSN from `Sentry-Info.plist` at launch. It's off in unit tests, and builds tag events `debug` or `production`.
- Secrets needed later by CI (for example uploading debug symbols) will be stored as GitHub Actions secrets, never in the repo.
- **Planned:** separate development and production Firebase projects ([#5](https://github.com/lbrty-7/RoadFix/issues/5)). Today development and real use share one project, so be careful with test data.

## Architecture

SwiftUI views read state from a view model and two services. Those talk to Firebase and Sentry; nothing else leaves the phone.

```mermaid
flowchart LR
    subgraph App["RoadFix app (SwiftUI)"]
        Views["Views<br/>Map, New Report, My Reports,<br/>Staff Dashboard, Settings"]
        AuthVM["AuthViewModel<br/>accounts"]
        RS["ReportService<br/>reports, photos, live updates"]
        LM["LocationManager<br/>GPS"]
        CR["CrashReporting"]
    end
    Views --> AuthVM
    Views --> RS
    Views --> LM
    AuthVM --> FA["Firebase Auth"]
    AuthVM --> FS["Cloud Firestore<br/>+ firestore.rules"]
    RS --> FS
    AuthVM -. unexpected errors .-> CR
    RS -. unexpected errors .-> CR
    CR --> Sentry["Sentry"]
```

- **Live updates:** `ReportService` keeps two Firestore listeners open: the newest 500 reports (map and dashboard) and all of the user's own reports (My Reports). Changes appear on every phone within a second or two.
- **Security lives on the server:** [`firestore.rules`](firestore.rules) decide who can read and write what, so a modified app can't get around them (see [`docs/plan.md`](docs/plan.md#5-security-and-privacy)).
- **Offline:** Firestore keeps a new report on the phone and sends it when the connection is back; My Reports shows it as **Waiting to Send**.

### Folders

| Folder | What's in it |
|---|---|
| `RoadFix/RoadFixApp.swift`, `RootView.swift` | Where the app starts: sets up Sentry and Firebase, then shows the login screen or the main tabs |
| `RoadFix/Models/` | Plain Swift types with no UI: `Report`, `AppUser`, `PasswordPolicy`, duplicates, search and sorting |
| `RoadFix/Services/` | The outside world: `ReportService` (Firestore), `LocationManager` (GPS), `CrashReporting` (Sentry), `ErrorMessage` (error texts) |
| `RoadFix/Auth/` | Login, Create Account and Forgot Password screens, and `AuthViewModel` |
| `RoadFix/Views/` | Every other screen: map, new report, report detail, My Reports, Staff Dashboard, Settings, legal documents |
| `RoadFix/Localizable.xcstrings` | All texts in English, Romanian and Russian |
| `RoadFixTests/` | Unit tests |
| `ci/` | Scripts used by the CI pipeline |
| `docs/` | The app plan and the CI documentation |
| `web-sim/` | Browser simulator of the screens |
| `rules-tests/` | Firestore rules tests on the Firebase Emulator |

To read the code, start at `RoadFixApp.swift`, then `RootView.swift`, then `Views/ContentView.swift` (the tabs).

## Error handling and logging

- **What the user sees:** every error is turned into a message that says what failed and what to do next. `ErrorMessage.describe` picks it by where the error came from: no connection, permission denied, a Firebase Auth error (`AuthViewModel.mapAuthError`) or anything else. Failed writes show as an alert; if the live reports stop loading, a banner with **Try Again** appears on the map, in My Reports and on the Staff Dashboard.
- **What goes to Sentry** (`CrashReporting`): crashes, app hangs and unexpected errors, each tagged with a short, data-free action such as `submit report`. Expected errors (a wrong password, no internet, a refused report) aren't sent. No email, IP address, screenshot or view hierarchy leaves the phone.
- **Logs:** for now the app writes short messages to the Xcode console with `print`, without personal data.
- **Planned:** structured logging with `os.Logger` instead of `print` ([#8](https://github.com/lbrty-7/RoadFix/issues/8)), and the exact file, line and cause of each error in Sentry ([#9](https://github.com/lbrty-7/RoadFix/issues/9)).

## Contributing

1. Every change starts from an issue.
2. Work on a branch of your own, one commit per issue, and sign your commits so GitHub shows them as **Verified**.
3. Open a pull request that says `Closes #N`, and wait for CI to pass.
4. After review it's merged into `main`, and the issue closes itself.

New texts go in `Localizable.xcstrings` with Romanian and Russian translations.
