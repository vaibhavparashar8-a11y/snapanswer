#!/usr/bin/env bash
# Prepares a Claude Code cloud session: installs the pinned Flutter and runs
# `flutter pub get` + `npm ci` for functions/. Idempotent and quiet; run by the
# SessionStart hook in .claude/settings.json.
set -euo pipefail

FLUTTER_VERSION="3.50.3"   # keep in sync with .github/workflows/build.yml
FLUTTER_SHA256="2e33e549e2dc61593bad95296ca55da2bae072c2d84e9c010d80a982037364ce"
FLUTTER_ROOT="/opt/sdk/flutter"

# Only run inside Claude Code on the web; never touch a developer laptop.
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

REPO_DIR="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"

if ! "$FLUTTER_ROOT/bin/flutter" --version 2>/dev/null | grep -q "Flutter $FLUTTER_VERSION "; then
  echo "Installing Flutter $FLUTTER_VERSION..."
  mkdir -p "$(dirname "$FLUTTER_ROOT")"
  rm -rf "$FLUTTER_ROOT"
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/flutter.tar.xz" \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
  echo "$FLUTTER_SHA256  $tmp/flutter.tar.xz" | sha256sum -c --quiet
  tar -xf "$tmp/flutter.tar.xz" -C "$(dirname "$FLUTTER_ROOT")"
  rm -rf "$tmp"
  git config --global --add safe.directory "$FLUTTER_ROOT"
  "$FLUTTER_ROOT/bin/flutter" --disable-analytics >/dev/null 2>&1 || true
fi

# Make flutter/dart available to every later command in this session.
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"$FLUTTER_ROOT/bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
fi
export PATH="$FLUTTER_ROOT/bin:$PATH"

cd "$REPO_DIR"
flutter pub get >/dev/null
if [ -f functions/package-lock.json ]; then
  (cd functions && npm ci --silent >/dev/null)
fi
echo "SnapAnswer dev environment ready (Flutter $FLUTTER_VERSION)."
