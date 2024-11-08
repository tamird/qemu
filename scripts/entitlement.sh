#!/usr/bin/env bash
#
# Helper script for the build process to apply entitlements

set -euo pipefail

in_place=:
if [ "$1" = --install ]; then
  shift
  in_place=false
fi

DST="$1"
SRC="$2"
ICON="$3"
shift 3 # The following arguments are entitlements.

tmp_files=()
trap 'rm "${tmp_files[@]}"' EXIT

if $in_place; then
  tmp_files+=("$DST.tmp")
  cp -pPf "$SRC" "$DST.tmp"
  SRC="$DST.tmp"
else
  cd "$MESON_INSTALL_DESTDIR_PREFIX"
fi

if [ "$#" -ne 0 ]; then
  # Create the entitlements plist dynamically.
  ENTITLEMENTS_TMP="dynamic-entitlements.plist"
  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    echo '<plist version="1.0">'
    echo '<dict>'
  } >"$ENTITLEMENTS_TMP"

  tmp_files+=("$ENTITLEMENTS_TMP")

  # Add each entitlement as a key.
  for ENTITLEMENT in "$@"; do
    if [ -n "$ENTITLEMENT" ]; then
      {
        echo "    <key>$ENTITLEMENT</key>"
        echo "    <true/>"
      } >>"$ENTITLEMENTS_TMP"
    fi
  done

  {
    echo '</dict>'
    echo '</plist>'
  } >>"$ENTITLEMENTS_TMP"

  codesign --entitlements "$ENTITLEMENTS_TMP" --force -s - "$SRC"
fi

# Add the QEMU icon to the binary on Mac OS
Rez -append "$ICON" -o "$SRC"
SetFile -a C "$SRC"

mv -f "$SRC" "$DST"
if $in_place; then
  tmp_files=("${tmp_files[@]:1}")
fi
