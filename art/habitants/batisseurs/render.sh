#!/bin/bash
# bash render.sh <nom> [variante]     SCENE=etage pour l'étage de la tour, PRES=1 pour la vue rapprochée
# Les images vont dans $OUT/<nom> (par défaut ./out), le film dans page/<nom>.mp4.
N=$1; HERE="$(cd "$(dirname "$0")" && pwd -W)"; GAME="C:/Users/Steven-PC/WebstormProjects/calamities/game"
OUT="${OUT:-$HERE/out}"
GODOT="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
rm -rf "$OUT/$N"; mkdir -p "$OUT/$N" "$HERE/page"
FRAMES="$OUT/$N" CITY="$HERE/city.json" VAR="$2" PROTO="$HERE/proto.gd" timeout 300 "$GODOT" --path "$GAME" --resolution 540x1170 --fixed-fps 30 -s "$HERE/film.gd" > "$OUT/$N.log" 2>&1
echo "exit $?"; ls "$OUT/$N" | wc -l; grep -i "error\|PERF" "$OUT/$N.log" | head -10
if [ "$NOFILM" != "1" ]; then
  ffmpeg -y -loglevel error -framerate 30 -i "$OUT/$N/f%05d.png" -c:v libx264 -pix_fmt yuv420p -crf 23 -movflags +faststart "$HERE/page/$N.mp4" && ls -la "$HERE/page/$N.mp4"
fi
