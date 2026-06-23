#!/usr/bin/env bash
#
# secrets.sh — pack/unpack the project's local secret files into a single
# portable base64 blob (a tar.gz, base64-encoded on one line).
#
# Use it to back up the git-ignored credentials (keystore, key.properties,
# fastlane .env, service-account JSONs) into one string you can store in a
# password manager or a single secret, and restore them on a fresh checkout.
#
#   scripts/secrets.sh encode [bundle-file]   # pack  -> secrets.bundle.b64
#   scripts/secrets.sh decode [bundle-file]   # unpack into the correct paths
#   scripts/secrets.sh list                   # show which files are bundled
#
# decode restores every file to its original repo-relative path automatically
# (tar preserves the directory structure), creating any missing directories.
#
# The bundle itself CONTAINS SECRETS — it is git-ignored. Never commit it.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# Files to bundle, repo-relative. Add or remove entries here.
FILES=(
  "android/app/upload-keystore.jks"
  "android/key.properties"
  "android/fastlane/.env"
  "android/fastlane/play-service-account.json"
  "android/fastlane/firebase-service-account.json"
  "ios/fastlane/.env"
  "ios/fastlane/AuthKey.p8"
)

BUNDLE="${2:-secrets.bundle.b64}"

die() { echo "error: $*" >&2; exit 1; }

case "${1:-}" in
  encode)
    present=()
    for f in "${FILES[@]}"; do
      if [ -f "$f" ]; then
        present+=("$f")
      else
        echo "skip (missing): $f" >&2
      fi
    done
    [ ${#present[@]} -gt 0 ] || die "no secret files found to bundle"
    # tar (preserve paths) -> gzip -> base64 single line
    tar -czf - "${present[@]}" | openssl base64 -A > "$BUNDLE"
    echo "encoded ${#present[@]} file(s) -> $BUNDLE ($(wc -c <"$BUNDLE" | tr -d ' ') bytes)"
    printf '  + %s\n' "${present[@]}"
    ;;

  decode)
    [ -f "$BUNDLE" ] || die "bundle not found: $BUNDLE"
    # Show what will be written before touching anything.
    echo "restoring from $BUNDLE into $REPO_ROOT:"
    openssl base64 -d -A -in "$BUNDLE" | tar -tzf - | sed 's/^/  -> /'
    openssl base64 -d -A -in "$BUNDLE" | tar -xzf - -C "$REPO_ROOT"
    echo "done — files restored to their original paths."
    ;;

  list)
    echo "files this bundle manages:"
    for f in "${FILES[@]}"; do
      if [ -f "$f" ]; then echo "  ✓ $f"; else echo "  ✗ $f (missing)"; fi
    done
    ;;

  *)
    echo "usage: scripts/secrets.sh {encode|decode|list} [bundle-file]" >&2
    exit 1
    ;;
esac
