#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:?Usage: build.sh VERSION BUNDLE_DIR OUTPUT_DIR}"
BUNDLE_DIR="${2:?Usage: build.sh VERSION BUNDLE_DIR OUTPUT_DIR}"
OUTPUT_DIR="${3:?Usage: build.sh VERSION BUNDLE_DIR OUTPUT_DIR}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
APP_ID="com.sortomega.DevicesAndPrinters"
TOOLS_DIR="$(mktemp -d)"
APPDIR="$(mktemp -d)"
trap 'rm -rf "$TOOLS_DIR" "$APPDIR"' EXIT

if [[ ! -x "$BUNDLE_DIR/DevicesAndPrinters" ]]; then
  echo "Flutter Linux release bundle not found: $BUNDLE_DIR" >&2
  exit 1
fi

mkdir -p \
  "$APPDIR/usr/bin" \
  "$APPDIR/usr/lib/devices-and-printers" \
  "$APPDIR/usr/share/applications" \
  "$APPDIR/usr/share/icons/hicolor/512x512/apps" \
  "$APPDIR/usr/share/metainfo"
cp -a "$BUNDLE_DIR/." "$APPDIR/usr/lib/devices-and-printers/"
ln -s ../lib/devices-and-printers/DevicesAndPrinters \
  "$APPDIR/usr/bin/DevicesAndPrinters"
cp "$ROOT/linux/runner/resources/$APP_ID.desktop" \
  "$APPDIR/usr/share/applications/$APP_ID.desktop"
cp "$ROOT/linux/runner/resources/app_icon.png" \
  "$APPDIR/usr/share/icons/hicolor/512x512/apps/$APP_ID.png"
cp "$ROOT/linux/runner/resources/$APP_ID.metainfo.xml" \
  "$APPDIR/usr/share/metainfo/$APP_ID.metainfo.xml"
ln -s "usr/share/icons/hicolor/512x512/apps/$APP_ID.png" "$APPDIR/.DirIcon"
chmod -R a+rX "$APPDIR"

XKB_X11="$(ldconfig -p | awk '/libxkbcommon-x11\.so\.0 / && !found {library = $NF; found = 1} END {print library}')"
if [[ -z "$XKB_X11" ]]; then
  echo "libxkbcommon-x11.so.0 not found; install libxkbcommon-x11-0" >&2
  exit 1
fi

curl --fail --location --silent --show-error \
  https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-x86_64.AppImage \
  --output "$TOOLS_DIR/linuxdeploy"
chmod +x "$TOOLS_DIR/linuxdeploy"

mkdir -p "$OUTPUT_DIR"
APPIMAGE_PATH="$OUTPUT_DIR/DevicesAndPrinters-$VERSION-x86_64.AppImage"
export UPDATE_INFORMATION="gh-releases-zsync|SortOmega|devices_and_printers|latest|DevicesAndPrinters-*-x86_64.AppImage.zsync"
LDAI_OUTPUT="$APPIMAGE_PATH" \
PATH="$TOOLS_DIR:$PATH" \
APPIMAGE_EXTRACT_AND_RUN=1 \
  "$TOOLS_DIR/linuxdeploy" --appimage-extract-and-run \
    --appdir "$APPDIR" \
    --executable "$APPDIR/usr/bin/DevicesAndPrinters" \
    --library "$XKB_X11" \
    --desktop-file "$APPDIR/usr/share/applications/$APP_ID.desktop" \
    --icon-file "$APPDIR/usr/share/icons/hicolor/512x512/apps/$APP_ID.png" \
    --output appimage

GITHUB_SERVER_URL="${GITHUB_SERVER_URL:-https://github.com}"
GITHUB_REPOSITORY="${GITHUB_REPOSITORY:-SortOmega/devices_and_printers}"
APPIMAGE_FILENAME="$(basename "$APPIMAGE_PATH")"
APPIMAGE_DOWNLOAD_URL="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/releases/download/v$VERSION/$APPIMAGE_FILENAME"
zsyncmake -e \
  -u "$APPIMAGE_DOWNLOAD_URL" \
  -o "$APPIMAGE_PATH.zsync" \
  "$APPIMAGE_PATH"
