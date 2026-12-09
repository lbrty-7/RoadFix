# Contributing to RoadFix

## Workflow

1. Pick an [open issue](https://github.com/lbrty-7/RoadFix/issues) or create one.
2. Create a branch from `main` using the naming convention below.
3. Make your changes in small, focused commits.
4. Open a pull request — the template will guide you.
5. Wait for CI to pass and a teammate to approve.
6. Merge with a merge commit (the `main` ruleset allows only this; no squash or rebase).

## Branch names

| Prefix | Use |
|--------|-----|
| `feature/` | New functionality |
| `fix/` | Bug fix |
| `docs/` | Documentation only |
| `test/` | Adding or updating tests |
| `ci/` | CI/CD pipeline changes |

Examples: `fix/login-error-on-signup`, `feature/dark-mode`, `ci/release-workflow`.

## Commits

- Use the imperative mood: "Add rate limit" not "Added rate limit".
- Be specific: "Fix login error persisting on sign-up screen" not "Fix bug".
- One logical change per commit.
- Reference the issue in the commit body or PR: `Closes #19`.

## Code

- Keep functions and view bodies under 30 lines where possible.
- No `print()` — use `Log` (see `Services/Log.swift`).
- Never commit secrets (`GoogleService-Info.plist`, `Sentry-Info.plist`, `.env`).

## Pull requests

- Fill in every section of the PR template.
- CI must pass before merging.
- At least one teammate must approve.

## Running locally

```bash
# Run the CI checks
bash ci/check-no-secrets.sh
xcodebuild test -project RoadFix.xcodeproj -scheme RoadFix \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```
