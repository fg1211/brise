#!/usr/bin/env bash
# Build the portable archive for the native Qt Quick client without starting it.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="2.1.0"
stage="$(mktemp -d "${TMPDIR:-/tmp/opencode}/brise-package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT

cp -R "$root/src-qt" "$stage/src-qt"
find "$stage/src-qt" -type d -name __pycache__ -prune -exec rm -rf {} + 2>/dev/null || true

cp "$root/dist/brise" "$root/dist/brise-launch" "$root/dist/brise.desktop" \
  "$root/dist/install.sh" "$root/dist/README.md" "$stage/"
if [ -d "$root/dist/brise-runtime" ] && [ -x "$root/dist/brise-native" ]; then
  cp -R "$root/dist/brise-runtime" "$stage/brise-runtime"
  install -m 0755 "$root/dist/brise-native" "$stage/brise-native"
fi
cp -R "$root/dist/icons" "$stage/icons"
cp "$root/LICENSE" "$root/THIRD_PARTY_NOTICES.md" "$stage/" 2>/dev/null || true

tar -czf "$root/dist/brise-$version-x86_64.tar.gz" -C "$stage" .
echo "$root/dist/brise-$version-x86_64.tar.gz"
