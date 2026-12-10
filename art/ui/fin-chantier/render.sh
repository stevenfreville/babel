#!/bin/bash
# Filme une scène de la fin d'un chantier dans la vraie cité, sans rien changer dans game/.
#   bash render.sh a | b | c        (play.gd)          bash render.sh brique brick.gd
# Les images (540 x 1170, 30 par seconde) vont dans un dossier temporaire ; « MARK » donne l'image de chaque moment.
S=$1; HERE="$(cd "$(dirname "$0")" && pwd -W)"; GAME="$HERE/../../../game"
OUT="$(cygpath -m "${TMPDIR:-/tmp}")/fin-chantier"
GODOT="${GODOT_EDITOR:-$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
rm -rf "$OUT/$S"; mkdir -p "$OUT/$S"
FRAMES="$OUT/$S" SCENE=$S CITY="$HERE/city.json" "$GODOT" --path "$GAME" --resolution 540x1170 --fixed-fps 30 -s "$HERE/${2:-play.gd}" > "$OUT/$S.log" 2>&1
grep MARK "$OUT/$S.log"; echo "$OUT/$S"
