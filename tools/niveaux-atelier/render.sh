# bash render.sh <look ou "base"> [types] : rend les vitrines avec ce rendu des niveaux.
#   PRE=rang  : les cités à trois ateliers côte à côte (rang-<type>.json) au lieu des cinq de eventail-<type>.json
#   RES=1400x800, RANG=31 : la taille des images, la distance de la vue d'ensemble ; DIR : le dossier de sortie
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
N="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/594037229401/scratchpad/niveaux"
LOOK="$1"; shift
TYPES="${@:-sawmill brickworks quarry}"
OUT="$N/shots/${DIR:-$LOOK}"; mkdir -p "$OUT"
for t in $TYPES; do
  ARG=""; [ "$LOOK" != "base" ] && ARG="--look=$LOOK"
  R="${RANG:-84}"; [ "$t" = "quarry" ] && [ -n "$RANG_Q" ] && R="$RANG_Q"
  timeout 150 "$G" --path C:/dev/niveaux-game --resolution "${RES:-900x900}" res://kingdom.tscn -- --sample="$N/samples/${PRE:-eventail}-$t.json" --klevels="$OUT" --rang="$R" --aa=fxaa $ARG > "$OUT/$t.log" 2>&1
  echo "$t $(grep -c 'SCRIPT ERROR' "$OUT/$t.log") erreurs"
  grep -m3 "SCRIPT ERROR" -A2 "$OUT/$t.log"
done
ls "$OUT" | grep -c png
