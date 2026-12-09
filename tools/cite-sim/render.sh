# Rend quelques cités simulées depuis la copie du jeu : bash render.sh <dossier_sortie> nom1 nom2 ...
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
SIMS="${SIMS:-C:/Users/Steven-PC/AppData/Local/Temp/claude/s/283732697776/scratchpad/sims}"
GAME="${GAME:-C:/dev/sim-game}"
OUT="$1"; shift
mkdir -p "$OUT"
for n in "$@"; do
  timeout 150 "$G" --path "$GAME" --resolution 720x1280 res://kingdom.tscn -- --sample="$SIMS/$n.json" --ksim="$OUT/$n" --aa=fxaa > "$OUT/$n.log" 2>&1
  echo "$n $(grep -c 'SCRIPT ERROR' "$OUT/$n.log") erreurs"
  grep -m3 "SCRIPT ERROR" -A1 "$OUT/$n.log"
done
