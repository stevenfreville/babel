#!/bin/bash
# bash render.sh <nom> [variante]     NUIT=1 pour la nuit
N=$1; HERE="$(cd "$(dirname "$0")" && pwd -W)"; GAME="C:/Users/Steven-PC/WebstormProjects/calamities/game"
GODOT="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
rm -rf "$HERE/out/$N"; mkdir -p "$HERE/out/$N"
FRAMES="$HERE/out/$N" VAR="$2" PROTO="$HERE/proto.gd" timeout 240 "$GODOT" --path "$GAME" --resolution 540x1170 --fixed-fps 30 -s "$HERE/film.gd" > "$HERE/out/$N.log" 2>&1
echo "exit $?"; ls "$HERE/out/$N" | wc -l; grep -i "error\|PERF" "$HERE/out/$N.log" | head -10
