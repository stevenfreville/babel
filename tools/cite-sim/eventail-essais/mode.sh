# bash mode.sh <échantillon> <mode> [options] : un mode de capture du jeu (kcrew, kruins, kstrikes, kworks) sur un échantillon
G="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
S="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/876862780509/scratchpad"
n="$1"; m="$2"; shift 2
o="$S/shots/$n-$m"
mkdir -p "$o"
timeout 300 "$G" --path C:/dev/eventail-game --resolution 720x1280 res://kingdom.tscn -- --sample="$S/sims/$n.json" --$m="$o" --aa=fxaa --knobend "$@" > "$o.log" 2>&1
echo "$n-$m $(grep -c 'SCRIPT ERROR' "$o.log") erreurs $(ls "$o" | tr '\n' ' ')"
grep -m3 "SCRIPT ERROR" -A2 "$o.log"
