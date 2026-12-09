G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
S="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/283732697776/scratchpad"
SIMS="${1:-sims}"
OUT="${2:-shots}"
for f in "$S/$SIMS"/*.json; do
  n=$(basename "$f" .json)
  [ "$n" = "index" ] && continue
  [ -f "$S/$OUT/$n/plan.png" ] && continue
  timeout 120 "$G" --path C:/dev/sim-game --resolution 720x1280 res://kingdom.tscn -- --sample="$f" --ksim="$S/$OUT/$n" --aa=fxaa > "$S/$OUT/$n.log" 2>&1
  echo "$n $(grep -c 'SCRIPT ERROR' "$S/$OUT/$n.log")"
done
