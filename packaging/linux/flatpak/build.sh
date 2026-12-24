#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:?Usage: build.sh VERSION BUNDLE_DIR OUTPUT_DIR}"
BUNDLE_DIR="${2:?Usage: build.sh VERSION BUNDLE_DIR OUTPUT_DIR}"
OUTPUT_DIR="${3:?Usage: build.sh VERSION BUNDLE_DIR OUTPUT_DIR}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
MANIFEST_DIR="$ROOT/packaging/linux/flatpak"
APP_ID="com.sortomega.DevicesAndPrinters"
BUNDLE_ARCHIVE="$MANIFEST_DIR/devices-and-printers-linux-bundle.tar.gz"
WORK_DIR="$(mktemp -d)"
FLATPAK_BUILD_LOG="$WORK_DIR/flatpak-builder.log"
trap 'rm -rf "$WORK_DIR"' EXIT

: "${GPG_FINGERPRINT:?GPG_FINGERPRINT must contain the signing key fingerprint}"
: "${GNUPGHOME:?GNUPGHOME must point to the imported signing key}"
if [[ -e "$BUNDLE_ARCHIVE" ]]; then
  echo "Temporary Flatpak bundle source already exists: $BUNDLE_ARCHIVE" >&2
  exit 1
fi
trap 'rm -rf "$WORK_DIR" "$BUNDLE_ARCHIVE"' EXIT
if [[ ! -x "$BUNDLE_DIR/DevicesAndPrinters" ]]; then
  echo "Flutter Linux release bundle not found: $BUNDLE_DIR" >&2
  exit 1
fi

tar -czf "$BUNDLE_ARCHIVE" -C "$BUNDLE_DIR" .
if AS_VALIDATE_NONET=1 flatpak-builder --user --force-clean --install-deps-from=flathub \
    --gpg-sign="$GPG_FINGERPRINT" \
    --gpg-homedir="$GNUPGHOME" \
    --repo="$WORK_DIR/repo" \
    "$WORK_DIR/build" "$MANIFEST_DIR/manifest.yml" 2>&1 | tee "$FLATPAK_BUILD_LOG"; then
  :
else
  BUILD_STATUS=$?
  COMPOSE_ROOT="$(sed -n 's/^Processing directory: //p' "$FLATPAK_BUILD_LOG" | tail -n 1)"
  if [[ -n "$COMPOSE_ROOT" && -d "$COMPOSE_ROOT" ]]; then
    echo "Flatpak build failed; rerunning AppStream compose to print full diagnostics."
    AS_VALIDATE_NONET=1 appstreamcli compose \
      --print-report=full \
      --hints-dir="$WORK_DIR/appstream-hints" \
      --result-root="$WORK_DIR/appstream-result" \
      "$COMPOSE_ROOT" || true
  else
    echo "Flatpak build failed, but its AppStream compose directory is no longer available." >&2
  fi
  exit "$BUILD_STATUS"
fi

gpg --batch --armor --export "$GPG_FINGERPRINT" \
  > "$WORK_DIR/signing-key.asc"
mkdir -p "$OUTPUT_DIR"
flatpak build-bundle \
  --gpg-homedir="$GNUPGHOME" \
  --gpg-keys="$WORK_DIR/signing-key.asc" \
  --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
  "$WORK_DIR/repo" \
  "$OUTPUT_DIR/$APP_ID-$VERSION-x86_64.flatpak" \
  "$APP_ID" stable
