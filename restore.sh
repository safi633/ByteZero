#!/usr/bin/env bash
# Restore the full ByteZero project tree from the snapshot/ bundles.
# Usage: ./restore.sh [target-dir]   (default: .)
# core bundle = 98 first-party files + full manifest (always present)
# rest bundle = src/ + scripts/ + plugins (342 files)
set -euo pipefail
TARGET="${1:-.}"
CORE_SHA="1f04dcb79dd2d794100fb51a05dea23d11a2b4149d0e308b66b5509b339290ea"
REST_SHA="e40ca597c45e6ff0661e22c2ee23ff15ad29c94e5cd1df5ec1c5589255e9ca6b"

cd "$(dirname "$0")"
restore() { # <name> <sha>
  local name="$1" sha="$2"
  cat "snapshot/$name"-* > "/tmp/bz-$name.b64"
  base64 -d "/tmp/bz-$name.b64" > "/tmp/bz-$name.tar.xz"
  local actual
  actual=$(sha256sum "/tmp/bz-$name.tar.xz" | cut -d' ' -f1)
  if [ "$actual" != "$sha" ]; then
    echo "FATAL: $name bundle checksum mismatch (got $actual)" >&2
    exit 1
  fi
  tar -xJf "/tmp/bz-$name.tar.xz" -C "$TARGET"
  rm -f "/tmp/bz-$name.b64" "/tmp/bz-$name.tar.xz"
}
mkdir -p "$TARGET"
restore core "$CORE_SHA"
if ls snapshot/rest-* >/dev/null 2>&1; then
  restore rest "$REST_SHA"
else
  echo "(rest bundle not present yet - core tree restored only)"
fi
N=$(cd "$TARGET" && find . -type f | wc -l)
echo "OK: bundles verified and extracted ($N files) into $TARGET"
echo "Not bundled (regenerable, listed in snapshot/manifest.tsv): seed skills"
echo "library, lockfiles, vendor runtime parts, browser cache."
