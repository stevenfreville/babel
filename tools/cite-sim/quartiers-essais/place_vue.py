# La copie des images seulement : une vue « place » montre la pose (contour, emprise, fantôme), « focus » une fiche.
import pathlib
f = pathlib.Path(r"C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1/rendu/g/game/scripts/kingdom/kingdom_city.gd")
raw=f.read_bytes().decode("utf-8"); s=raw.replace("\r\n","\n")
a='\t\tif sh.has("dist"):\n\t\t\tcam.zoom_max = 9999.0\n'
assert s.count(a)==1
if '"place"' not in s:
    s=s.replace(a,'''\t\tif sh.has("place"):
\t\t\tvar pl: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sh["place"]))
\t\t\trn_place_free(JSON.stringify(pl["lines"]), 0.1, 0.4)
\t\t\tif pl.has("rect"):
\t\t\t\trn_cursor_free(JSON.stringify(pl["rect"]), bool(pl["ok"]), str(pl["type"]), float(pl["pol"][0]), float(pl["pol"][1]), float(pl["pol"][2]), float(pl["fit"]))
\t\telif view.placing_size > 0:
\t\t\trn_place_free("", 0, 0)
\t\tif sh.has("focus"):
\t\t\trn_focus(int(sh["focus"][0]), int(sh["focus"][1]), int(sh["focus"][2]), 0.1, 0.47, str(sh["focus"][4]), int(sh["focus"][3]))
\t\tif sh.has("bsite"):
\t\t\trn_finish_end()
\t\t\trn_site(false, int(sh["bsite"][0]), int(sh["bsite"][1]), int(sh["bsite"][2]), 0.15, 0.3, int(sh["bsite"][3]))
\t\tif sh.has("fin"):
\t\t\trn_finish_end()
\t\t\tfor x: Dictionary in crew._list:
\t\t\t\tif int(x["id"]) == int(sh["fin"]):
\t\t\t\t\trn_finish(int(x["id"]), int(x["i"]), int(x["j"]), int(x["w"]), int(x["d"]), false, false)
\t\t\tif sh.has("lay"):
\t\t\t\tfor k in 120:
\t\t\t\t\tawait get_tree().process_frame
\t\t\t\trn_lay(FileAccess.get_file_as_string(sh["lay"]))
'''+a)
    q='\t\tif sh.has("show"):\n'
    assert s.count(q)==1
    s=s.replace(q,'\t\tif view.placing_size > 0:\n\t\t\trn_place_free("", 0, 0)\n'+q)
    f.write_bytes(s.encode("utf-8")); print("vue place ajoutée")
