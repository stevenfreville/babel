#!/usr/bin/env bash
# Exporte la cité Godot (../game) dans godot-export/main, puis la copie dans le projet Android s'il existe.
# À relancer après chaque changement dans le jeu. `expo prebuild` la recopie aussi (plugins/withGodotAssets.js).
#
# iPhone (sur le Mac) : `bash scripts/sync-godot.sh ios` exporte godot-export/main.pck, que l'appli iOS
# embarque (option iosPacks du plugin Godot dans app.json, chemin vu depuis ios/). Le prebuild ne fait que
# pointer vers ce fichier : le relancer avant chaque compilation iPhone.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
game="${GAME_DIR:-$here/../game}"
if [ "$(uname)" = "Darwin" ]; then
  godot="${GODOT_EDITOR:-/Applications/Godot_v4.7.2.app/Contents/MacOS/Godot}"
else
  godot="${GODOT_EDITOR:-$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
fi
out="$here/godot-export"

if [ "${1:-}" = "ios" ]; then
  pck="$out/main.pck"
  mkdir -p "$out"
  rm -f "$pck"
  "$godot" --headless --path "$game" --export-pack "iOS" "$pck" > "$out/export.log" 2>&1
  test -s "$pck" || { echo "Export Godot raté, voir godot-export/export.log"; exit 1; }
  echo "Cité exportée pour l'iPhone : $(du -sh "$pck" | cut -f1) -> godot-export/main.pck"
  exit 0
fi

zip="$out/main.zip"
assets="$here/android/app/src/main/assets/main"

mkdir -p "$out"
rm -f "$zip"
"$godot" --headless --path "$game" --export-pack "Android" "$(cygpath -w "$zip" 2>/dev/null || echo "$zip")" > "$out/export.log" 2>&1
test -s "$zip" || { echo "Export Godot raté, voir godot-export/export.log"; exit 1; }

rm -rf "$out/main"
mkdir -p "$out/main"
unzip -qo "$zip" -d "$out/main"
echo "Cité exportée : $(du -sh "$zip" | cut -f1) -> godot-export/main"

if [ -d "$here/android" ]; then
  rm -rf "$assets"
  mkdir -p "$assets"
  cp -r "$out/main/." "$assets/"
  echo "Copiée dans android/app/src/main/assets/main"
fi
