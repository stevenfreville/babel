"""Banc d'essai, dans une COPIE du jeu seulement : « -- --kbanc=<dossier> » prend de près chaque bâtiment de
l'échantillon qui porte un champ « shot » (etats.test.ts), de jour, et l'enregistre sous ce nom.

  python banc.py C:/dev/evo-game
"""
import sys

from gdpatch import Patch

game = sys.argv[1].rstrip("/\\")
p = Patch(game + "/scripts/kingdom/kingdom_city.gd")
a = 'var grain_shots := ""'
p.rep(a, 'var banc_shots := ""    ## banc d\'essai (tools/niveaux-atelier/banc.py)\n' + a)
a = '\t\tif arg.begins_with("--sample="):'
p.rep(a, '\t\tif arg.begins_with("--kbanc="):\n\t\t\tbanc_shots = arg.trim_prefix("--kbanc=")\n\t\t\tshots_dir = banc_shots\n' + a)
a = '\tif grain_shots != "":\n\t\t_grain_shots()\n'
p.rep(a, '\tif banc_shots != "":\n\t\t_banc_shots()\n\telif grain_shots != "":\n\t\t_grain_shots()\n')
a = '## Le grain de l\'argile à trois forces (0 : lisse, comme avant), de jour : l\'accueil, la tour de près,'
p.rep(a, '''func _banc_shots() -> void:
	DirAccess.make_dir_recursive_absolute(banc_shots)
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample)) if FileAccess.file_exists(sample) else {}
	for tour in [["", 0.34], ["-nuit", 0.93]]:
		cycle.t = tour[1]
		cycle.apply()
		for k in (240 if tour[0] != "" else 1):
			await get_tree().process_frame
		for b in (d["buildings"] if d is Dictionary else []):
			if not b.has("shot") or (tour[0] != "" and b["type"] != "brickworks"):
				continue
			await _banc_one(b, tour[0])
	get_tree().quit()


func _banc_one(b: Dictionary, suffix: String) -> void:
	if true:
		var big: bool = b["type"] == "quarry"
		var yard := KingdomView._yard(b)
		var lot := (KingdomView._core(b) + Vector3(yard.get_center().x, 0, yard.get_center().y)) * 0.5
		_at_home = false
		cam.show_view({"target": lot + Vector3(0, 0.5, 0), "dist": 30.0 if big else 20.0,
				"pitch": 36.0, "fov": 18.0, "shift": 0.0, "yaw": HOME_YAW}, 0.0)
		_tilt_focus(0.5)
		for k in 90:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(banc_shots.path_join("%s%s.png" % [b["shot"], suffix]))


''' + a)
p.save()
print("ok")
