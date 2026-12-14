"""Ajoute l'option --kvues=<json> à une COPIE du jeu (jamais à game/ lui-même) : une caméra libre et plusieurs
vues d'un coup, pour les images du site et du store. Sans effet si la copie l'a déjà.

python tools/rendus/patch_kvues.py <copie de game/>

Le fichier JSON : {"out": dossier, "size": [l, h], "ss": 1.5, "nolife": 1, "shots": [vue, ...]}
Une vue : name, show (fichier de cité), t (heure, 0.34 le matin, 0.93 la nuit), nomist, wait (images),
  home [haut, bas] | site [haut, bas] | dist + x y z pitch fov yaw shift (caméra libre),
  menace + approach + phase (la masse à l'horizon), strike + ids + lost + at [secondes] (une frappe, image par image),
  fete + at [secondes] (la fête d'un palier), proj [étages ou "top"] (où tombent ces hauteurs de la tour dans l'image).
"""
import pathlib
import sys

FONC = '''

## --kvues (tools/rendus/patch_kvues.py) : les vues des images du site et du store, caméra libre.
func _vues() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(vues))
	var out: String = spec["out"]
	DirAccess.make_dir_recursive_absolute(out)
	if spec.has("size"):
		var w := get_window()
		w.borderless = true
		w.position = Vector2i(0, 0)
		w.size = Vector2i(int(spec["size"][0]), int(spec["size"][1]))
		for k in 5:
			await get_tree().process_frame
		print("vue taille ", w.size, " ", get_viewport().get_visible_rect().size)
	if spec.has("nolife"):
		life.visible = false
	if spec.has("ss"):
		get_viewport().scaling_3d_scale = float(spec["ss"])
	for k in 20:
		await get_tree().process_frame
	for sh: Dictionary in spec["shots"]:
		if sh.has("show"):
			rn_show(FileAccess.get_file_as_string(sh["show"]))
			for k in 30:
				await get_tree().process_frame
		cycle.t = float(sh.get("t", 0.34))
		cycle.storm = 0.0
		cycle.storm_target = 0.0
		if city_mist:
			city_mist.off = bool(sh.get("nomist", false))
		if sh.has("menace"):
			_menace_seen = false
			rn_menace(float(sh["menace"]), float(sh.get("approach", 1.0)), str(sh.get("phase", "frappe" if sh.has("strike") else "presage")), str(sh.get("kind", "")))
			cycle.storm = float(sh.get("storm", sh["menace"]))
			cycle.storm_target = cycle.storm
		elif front:
			front.snap(0.0)
		cycle.apply()
		if sh.has("home"):
			_at_home = true
			rn_home(float(sh["home"][0]), float(sh["home"][1]))
		elif sh.has("site"):
			rn_site(true, 0, 0, 1, float(sh["site"][0]), float(sh["site"][1]), 0)
		else:
			_at_home = false
			crew.hide_site()
		if sh.has("dist"):
			cam.zoom_max = 9999.0
			cam.show_view({"target": Vector3(float(sh.get("x", 0)), float(sh.get("y", 0)), float(sh.get("z", 0))),
				"dist": float(sh["dist"]), "pitch": float(sh.get("pitch", 29)), "fov": float(sh.get("fov", 54)),
				"shift": float(sh.get("shift", 0)), "yaw": HOME_YAW + deg_to_rad(float(sh.get("yaw", 0)))})
		for k in int(sh.get("wait", 60)):
			await get_tree().process_frame
		if sh.has("strike"):
			rn_calamity(sh["strike"], JSON.stringify(sh.get("ids", [])), bool(sh.get("lost", false)))
			var start := Time.get_ticks_msec()
			for a in sh["at"]:
				while (Time.get_ticks_msec() - start) / 1000.0 < float(a):
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(out.path_join("%s-%.1f.png" % [sh["name"], float(a)]))
			while strike.playing():
				await get_tree().process_frame
		elif sh.has("fete"):
			rn_fete()
			var start2 := Time.get_ticks_msec()
			for a in sh["at"]:
				while (Time.get_ticks_msec() - start2) / 1000.0 < float(a):
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(out.path_join("%s-%.1f.png" % [sh["name"], float(a)]))
			await get_tree().create_timer(7.0).timeout
		else:
			get_viewport().get_texture().get_image().save_png(out.path_join("%s.png" % sh["name"]))
		if sh.has("proj"):
			var vs := get_viewport().get_visible_rect().size
			var line := "proj " + str(sh["name"])
			for f in sh["proj"]:
				var py: float = view.tower.top_y() if str(f) == "top" else float(f) * Tower.H
				var q := cam.cam.unproject_position(Vector3(0, py, 0))
				line += " %s:%.4f,%.4f" % [str(f), q.x / vs.x, q.y / vs.y]
			print(line)
		print("vue ", sh["name"], " dist ", snappedf(cam.dist, 0.1), " pitch ", snappedf(cam.pitch_base, 0.1), " shift ", snappedf(cam.shift, 0.001), " top ", snappedf(view.tower.top_y(), 0.1))
	get_tree().quit()
'''


def main():
    f = pathlib.Path(sys.argv[1]) / 'scripts/kingdom/kingdom_city.gd'
    assert 'Temp' in str(f.resolve()) or 'dev' in str(f.resolve()).lower(), 'une copie, pas game/'
    raw = f.read_bytes()
    nl = b'\r\n' if b'\r\n' in raw else b'\n'
    s = raw.decode('utf-8').replace('\r\n', '\n')
    if 'func _vues()' in s:
        print('déjà là')
        return

    def once(old, new):
        nonlocal s
        assert s.count(old) == 1, old
        s = s.replace(old, new)

    once('var aa_arg := ""', 'var vues := ""\nvar aa_arg := ""')
    once('\t\tif arg.begins_with("--aa="):',
         '\t\tif arg.begins_with("--kvues="):\n\t\t\tvues = arg.trim_prefix("--kvues=")\n\t\t\tshots_dir = "x"\n'
         '\t\tif arg.begins_with("--aa="):')
    once('\tif grain_shots != "":\n\t\t_grain_shots()', '\tif vues != "":\n\t\t_vues()\n\telif grain_shots != "":\n\t\t_grain_shots()')
    s = s.rstrip('\n') + '\n' + FONC
    f.write_bytes(s.replace('\n', nl.decode()).encode('utf-8'))
    print('--kvues ajouté à', f)


if __name__ == '__main__':
    main()
