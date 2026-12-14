#!/usr/bin/env bash
# Repris d'Unfried (scripts/verify-ios-archive.sh), pour Calamity.app.
# Verify the most recent iOS xcarchive is free of the recurring App Store
# rejection triggers:
#   1. UIRequiredDeviceCapabilities MUST contain "arm64" in main app + every
#      extension (App Store Connect ITMS-90502 — "64-bit slice requires arm64").
#   2. UIDeviceFamily MUST equal [1] (iPhone-only) in every extension to match
#      the host app's supportsTablet=false (guideline 2.3 iPad install failure).
#   3. No local network keys (NSLocalNetworkUsageDescription, NSBonjourServices)
#      in the main app. Debug builds keep them so the dev launcher can find
#      Metro; plugins/withCleanInfoPlist.js strips them at build time from
#      every other configuration.
#
# Extensions can live in PlugIns/ (legacy NSExtension) or Extensions/
# (ExtensionKit), so this script scans both directories.
#
# Usage: bash scripts/verify-ios-archive.sh [path/to/.xcarchive]
# If no path is given, the latest archive under ~/Library/Developer/Xcode/Archives is used.

set -u

PLISTBUDDY=/usr/libexec/PlistBuddy
ARCHIVE="${1:-}"

if [ -z "$ARCHIVE" ]; then
  ARCHIVE_ROOT="$HOME/Library/Developer/Xcode/Archives"
  if [ ! -d "$ARCHIVE_ROOT" ]; then
    echo "error: no archives directory at $ARCHIVE_ROOT"
    exit 1
  fi
  ARCHIVE="$(ls -1dt "$ARCHIVE_ROOT"/*/*.xcarchive 2>/dev/null | head -1)"
fi

if [ -z "$ARCHIVE" ] || [ ! -d "$ARCHIVE" ]; then
  echo "error: no .xcarchive found"
  exit 1
fi

APP="$ARCHIVE/Products/Applications/Calamity.app"
if [ ! -d "$APP" ]; then
  echo "error: Calamity.app not found inside $ARCHIVE"
  exit 1
fi

echo "Verifying: $ARCHIVE"
echo

FAIL=0

# Every embedded extension, wherever it lives: PlugIns/ (NSExtension) and
# Extensions/ (ExtensionKit).
# Calamity has no extension yet: with `set -u`, macOS bash 3.2 calls an empty "${APPEX_DIRS[@]}" unbound,
# hence the ${APPEX_DIRS[@]+...} form in the loops below.
APPEX_DIRS=()
for d in "$APP/PlugIns/"*.appex "$APP/Extensions/"*.appex; do
  [ -d "$d" ] && APPEX_DIRS+=("$d")
done

PLISTS=("$APP/Info.plist")
for ext in ${APPEX_DIRS[@]+"${APPEX_DIRS[@]}"}; do
  PLISTS+=("$ext/Info.plist")
done

# ---- Check 1: UIRequiredDeviceCapabilities present and contains "arm64" ----
echo "[1/3] UIRequiredDeviceCapabilities MUST contain arm64 (ITMS-90502 fix)"
for p in "${PLISTS[@]}"; do
  rel="${p#$APP/}"
  RAW="$($PLISTBUDDY -c "Print :UIRequiredDeviceCapabilities" "$p" 2>&1)"
  if echo "$RAW" | grep -q "Does Not Exist"; then
    echo "  FAIL: $rel missing UIRequiredDeviceCapabilities"
    FAIL=1
  elif ! echo "$RAW" | grep -q "arm64"; then
    echo "  FAIL: $rel UIRequiredDeviceCapabilities present but no arm64 entry"
    FAIL=1
  else
    echo "  ok:   $rel"
  fi
done
echo

# ---- Check 2: UIDeviceFamily = [1] in every extension (iPhone-only) ----
echo "[2/3] Extension UIDeviceFamily MUST equal [1] (iPhone-only, matches host)"
for ext in ${APPEX_DIRS[@]+"${APPEX_DIRS[@]}"}; do
  p="$ext/Info.plist"
  rel="${p#$APP/}"
  RAW="$($PLISTBUDDY -c "Print :UIDeviceFamily" "$p" 2>&1)"
  if echo "$RAW" | grep -q "Does Not Exist"; then
    echo "  ok:   $rel (no UIDeviceFamily key — Xcode default for ext is iPhone)"
  elif echo "$RAW" | grep -q " 2$\| 2 \|^2$"; then
    echo "  FAIL: $rel UIDeviceFamily includes iPad (2):"
    echo "$RAW" | sed 's/^/        /'
    FAIL=1
  else
    echo "  ok:   $rel"
  fi
done
echo

# ---- Check 3: no local network keys in the main app ----
echo "[3/3] Main app MUST NOT carry the local network keys (dev launcher only)"
for key in NSLocalNetworkUsageDescription NSBonjourServices; do
  if $PLISTBUDDY -c "Print :$key" "$APP/Info.plist" >/dev/null 2>&1; then
    echo "  FAIL: Info.plist has $key (was this archive built in Debug?)"
    FAIL=1
  else
    echo "  ok:   no $key"
  fi
done
echo

if [ "$FAIL" -ne 0 ]; then
  echo "Result: FAILED — fix the issues above before submitting to App Store Connect."
  exit 1
fi

echo "Result: PASSED — archive is clear of known rejection triggers. Safe to submit."
