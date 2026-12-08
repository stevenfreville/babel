#!/usr/bin/env bash
# Exporte la cité Godot (../game) dans godot-export/main, puis la copie dans le projet Android s'il existe.
# À relancer après chaque changement dans le jeu. `expo prebuild` la recopie aussi (plugins/withGodotAssets.js).
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
game="${GAME_DIR:-$here/../game}"
godot="${GODOT_EDITOR:-$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
out="$here/godot-export"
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
