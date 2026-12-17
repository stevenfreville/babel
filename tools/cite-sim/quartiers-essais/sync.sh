E="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1"; R="C:/Users/Steven-PC/WebstormProjects/calamities"
mkdir -p "$E/rendu/g/game" "$E/rendu/cites"
MSYS_NO_PATHCONV=1 robocopy "$(cygpath -w "$E/game")" "$(cygpath -w "$E/rendu/g/game")" /MIR /NFL /NDL /NJH /NJS /NP /XD .godot > /dev/null
[ -d "$E/rendu/g/game/.godot" ] || cp -r "$E/game/.godot" "$E/rendu/g/game/.godot"
python "$R/tools/rendus/patch_kvues.py" "$E/rendu/g/game"
python "$E/outils/place_vue.py"
cp "$E"/out/neuf/*-j???.json "$E"/out/migre-*.json "$E/rendu/cites/" 2>/dev/null
