#!/usr/bin/env bash
# Uploads dSYM debug symbols to Sentry so stack traces from release
# builds show Swift file names and line numbers instead of addresses.
#
# Requires:
#   SENTRY_AUTH_TOKEN  — API token (stored as a GitHub Actions secret)
#   SENTRY_ORG         — Sentry organisation slug
#   SENTRY_PROJECT     — Sentry project slug
#
# Usage:  bash ci/upload-dsyms.sh <derived-data-path>
#   e.g.  bash ci/upload-dsyms.sh build
set -euo pipefail

DERIVED="$1"
DSYM_DIR="$DERIVED/Build/Products/Release-iphoneos"

if [[ -z "${SENTRY_AUTH_TOKEN:-}" ]]; then
  echo "SENTRY_AUTH_TOKEN not set — skipping dSYM upload."
  exit 0
fi

if ! command -v sentry-cli &>/dev/null; then
  echo "Installing sentry-cli..."
  curl -sL https://sentry.io/get-cli/ | bash
fi

echo "Uploading dSYMs from $DSYM_DIR..."
sentry-cli debug-files upload \
  --org "$SENTRY_ORG" \
  --project "$SENTRY_PROJECT" \
  --include-sources \
  "$DSYM_DIR"
echo "dSYM upload complete."
