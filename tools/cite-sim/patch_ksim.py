"""Ajoute le mode de captures « --ksim=<dossier> » à une COPIE du jeu (jamais à game/).

python tools/cite-sim/patch_ksim.py C:/dev/sim-game
Captures : jour, nuit (vue d'accueil), pres, ville, ville-nuit (cadrée sur la ville), plan (vue de haut).
"""
import sys

root = sys.argv[1]
p = root + "/scripts/kingdom/kingdom_city.gd"
s = open(p, encoding="utf-8").read()
if "--ksim=" in s:
    print("déjà là")
    sys.exit(0)


def sub(old, new):
    global s
    assert old in s, old
    s = s.replace(old, new, 1)


sub('var aa_arg := ""', 'var aa_arg := ""\nvar sim_shots := ""     ## copie de simulation : « -- --ksim=<dossier> »')
sub('		if arg.begins_with("--aa="):', '		if arg.begins_with("--ksim="):\n			sim_shots = arg.trim_prefix("--ksim=")\n			shots_dir = sim_shots\n		if arg.begins_with("--aa="):')
sub('		rn_show(FileAccess.get_file_as_string(sample))\n	if ', '		rn_show(FileAccess.get_file_as_string(sample))\n	if sim_shots != "":\n		_sim_shots()\n		return\n	if ')
s += '''

func _sim_shots() -> void:
	DirAccess.make_dir_recursive_absolute(sim_shots)
	rn_home(0.19, 0.12)
	for k in 40:
		await get_tree().process_frame
	for shot in [["jour", 0.34], ["nuit", 0.93]]:
		cycle.t = shot[1]
		cycle.apply()
		for k in 25:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(sim_shots.path_join("%s.png" % shot[0]))
	cycle.t = 0.34
	cycle.apply()
	var d0 := cam.dist
	var p0 := cam.pitch_base
	cam.show_view({"dist": d0 * 0.55, "pitch": p0 - 2.0, "target": Vector3(0, 0, 0)})
	for k in 25:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(sim_shots.path_join("pres.png"))
	cycle.t = 0.93
	cycle.apply()
	for k in 25:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(sim_shots.path_join("pres-nuit.png"))
	cycle.t = 0.34
	cycle.apply()
	var vt := view.tower.floors
	rn_home(0.19, 0.12)
	for k in 25:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(sim_shots.path_join("ville.png"))
	cycle.t = 0.93
	cycle.apply()
	for k in 25:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(sim_shots.path_join("ville-nuit.png"))
	cycle.t = 0.34
	cycle.apply()
	_debug.append("no_blur")
	var half := 13.0 * KingdomMap.CELL
	var tv := tan(deg_to_rad(DESERT_FOV) * 0.5)
	var vs := get_viewport().get_visible_rect().size
	var dd := half / (tv * vs.x / vs.y) * 1.05
	cam.show_view({"target": Vector3.ZERO, "dist": dd, "pitch": 62.0, "shift": 0.0, "yaw": HOME_YAW})
	for k in 25:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(sim_shots.path_join("plan.png"))
	get_tree().quit()
'''
open(p, "w", encoding="utf-8").write(s)
print("ok")
