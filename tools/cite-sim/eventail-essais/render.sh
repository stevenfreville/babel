# bash render.sh nom1 nom2 ... [-- options du jeu]
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
S="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/876862780509/scratchpad"
EXTRA="${EXTRA:-}"
for n in "$@"; do
  o="$S/shots/$n${TAG:-}"
  mkdir -p "$o"
  timeout 240 "$G" --path "${GAME:-C:/dev/eventail-game}" --resolution 720x1280 res://kingdom.tscn -- --sample="$S/sims/$n.json" --ksim="$o" --aa=fxaa $EXTRA > "$o.log" 2>&1
  echo "$n${TAG:-} $(grep -c 'SCRIPT ERROR' "$o.log") erreurs $(ls "$o" | tr '\n' ' ')"
  grep -m3 "SCRIPT ERROR" -A2 "$o.log"
done
