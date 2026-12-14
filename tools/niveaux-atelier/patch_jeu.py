"""Essais de niveaux d'atelier (14 décembre) : ce que j'ai ajouté à une COPIE du jeu pour les rendre.

  python patch_jeu.py C:/dev/niveaux-game        (jamais game/ : la copie se fait avec robocopy, sans android ni build)

Ensuite : blender -b --factory-startup -P niveaux.py -- --out <copie>/models, Godot --headless --path <copie> --import,
eventail.test.ts (vitest depuis app/) pour les cités de vitrine, render.sh <A|B|C|base>, planche.py, page.py.
Les chemins du dossier temporaire dans ces scripts sont à refaire. Page montrée à Steven : art/progression/niveaux-atelier.

« -- --look=A|B|C » choisit la piste, « -- --klevels=<dossier> » prend les ateliers qui ont un « lvl » de près, puis de loin.
"""
import sys

from gdpatch import Patch

game = sys.argv[1].rstrip("/\\")

p = Patch(game + "/scripts/kingdom/kingdom_city.gd")
a = 'var grain_shots := ""'
p.rep(a, 'var level_shots := ""   ## « -- --klevels=<dossier> » : chaque atelier qui a un niveau (« lvl »), de près\n' + a)
a = '\t\tif arg.begins_with("--sample="):'
p.rep(a, '\t\tif arg.begins_with("--klevels="):\n\t\t\tlevel_shots = arg.trim_prefix("--klevels=")\n\t\t\tshots_dir = level_shots\n'
         '\t\tif arg.begins_with("--look="):\n\t\t\tKingdomView.LEVEL_LOOK = arg.trim_prefix("--look=")\n' + a)
a = '\tif grain_shots != "":\n\t\t_grain_shots()\n'
p.rep(a, '\tif level_shots != "":\n\t\t_level_shots()\n\telif grain_shots != "":\n\t\t_grain_shots()\n')
a = '## Les ateliers qui bougent, de près : chaque scierie bâtie'
p.rep(a, '''## Les niveaux d'atelier : chaque atelier de l'échantillon qui a un « lvl », de près, de jour, puis tous de loin.
func _level_shots() -> void:
	DirAccess.make_dir_recursive_absolute(level_shots)
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample)) if FileAccess.file_exists(sample) else {}
	cycle.t = 0.34
	cycle.apply()
	var mid := Vector3.ZERO
	var n := 0
	var level_name := ""
	for b in (d["buildings"] if d is Dictionary else []):
		if not b.has("lvl"):
			continue
		level_name = b["type"]
		var big: bool = b["type"] == "quarry"
		var yard := KingdomView._yard(b)
		var lot := (KingdomView._core(b) + Vector3(yard.get_center().x, 0, yard.get_center().y)) * 0.5
		mid += lot
		n += 1
		_at_home = false
		cam.show_view({"target": lot + Vector3(0, 0.5, 0), "dist": 37.0 if big else 26.0,
				"pitch": 36.0, "fov": 18.0, "shift": 0.0, "yaw": HOME_YAW}, 0.0)
		_tilt_focus(0.5)
		for k in 90:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(level_shots.path_join("%s-%d.png" % [b["type"], int(b.get("lvl", 1))]))
	if n > 0:
		cam.show_view({"target": mid / n + Vector3(0, 0.5, 0), "dist": 84.0, "pitch": 40.0, "fov": 18.0, "shift": 0.0, "yaw": HOME_YAW}, 0.0)
		_tilt_focus(0.5)
		for k in 90:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(level_shots.path_join("%s-rang.png" % level_name))
	get_tree().quit()


''' + a)
p.save()

p = Patch(game + "/scripts/kingdom/kingdom_view.gd")
a = 'static var VARIETY := true'
p.rep(a, a + '\n## Comment un atelier montre son niveau (« lvl ») : "" rien, "A", "B" ou "C" (essais, « -- --look= »).\nstatic var LEVEL_LOOK := ""')

a = '## Ce qui entoure un atelier de la famille (tools/blender/famille.py, cours() et carriere()), [modèle, transformée] :'
p.rep(a, '''## Essais de niveaux : le niveau d'un atelier (1 pour le reste), la cour cuite la plus proche (A), la taille (B).
static func lvl(b: Dictionary) -> int:
	return maxi(int(b.get("lvl", 1)), 1) if b["type"] in ["sawmill", "brickworks", "quarry"] else 1


static func lvl_baked(b: Dictionary) -> int:
	var n := lvl(b)
	return 8 if n >= 8 else 5 if n >= 5 else 3 if n >= 3 else n


static func lvl_size(b: Dictionary) -> int:
	var n := lvl(b)
	return 3 if n >= 5 else 2 if n >= 2 else 1


## B : le modèle d'un atelier agrandi tient tout son lot. Son milieu, son grand côté du cœur vers la cour, sa
## façade vers la rue (éventail) ou vers la caméra d'accueil.
func _lot_xform(b: Dictionary) -> Transform3D:
	var core := _core(b)
	var r := _yard(b)
	var yc := Vector3(r.get_center().x, 0, r.get_center().y)
	var ax := (yc - core).normalized()
	var rot := atan2(-ax.z, ax.x)
	var want := Vector3(sin(HOME_YAW), 0, cos(HOME_YAW))
	if b.has("pol"):
		var street := Basis(Vector3.UP, float(b["pol"][2])).z
		if absf(street.dot(Basis(Vector3.UP, rot).z)) > 0.3:
			want = street
	if Basis(Vector3.UP, rot).z.dot(want) < 0.0:
		rot += PI
	return Transform3D(Basis(Vector3.UP, rot), (core + yc) * 0.5)


## C : la bannière de l'atelier, une bande par niveau (la cinquième et la dixième dorées), au coin du cœur le plus
## à droite à l'écran, tournée vers la caméra d'accueil. Rien au niveau 1.
const LEVEL_BANDS := ["#b98068", "#7d93aa"]

func _level_banner(st: SurfaceTool, b: Dictionary, xf: Transform3D) -> void:
	var n := mini(lvl(b), 10)
	var half := Vector2(2.36, 1.95) if b["type"] == "quarry" else Vector2(1.17, 1.17)
	var right := Vector3(cos(HOME_YAW), 0, -sin(HOME_YAW))
	var cam := Vector3(sin(HOME_YAW), 0, cos(HOME_YAW))
	var best := Vector3.ZERO
	for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
		var c := xf.basis.x.normalized() * q.x * half.x + xf.basis.z.normalized() * q.y * half.y
		if best == Vector3.ZERO or c.dot(right) > best.dot(right):
			best = c
	var foot := Vector3(xf.origin.x, 0, xf.origin.z) + best
	var wood := Geo.col("#76604d")
	var h := 2.75
	Geo.box(st, foot + Vector3(0, 0.07, 0), Vector3(0.24, 0.14, 0.24), Geo.col("#cdb596"), 0.03, HOME_YAW)
	Geo.cylinder(st, foot, 0.045, 0.032, h, 8, wood)
	Geo.sphere(st, foot + Vector3(0, h + 0.05, 0), 0.07, 5, 8, Geo.col(BANNER_GOLD))
	var top := h - 0.1
	var w := 0.5
	var bh := 0.17
	var a0 := foot + right * 0.07
	Geo.box(st, foot + right * (w * 0.5 + 0.05) + Vector3(0, top + 0.02, 0), Vector3(w + 0.2, 0.05, 0.05), wood, 0.0, HOME_YAW)
	for k in n:
		var color := Geo.col(BANNER_GOLD) if k % 5 == 4 else Geo.col(LEVEL_BANDS[k % 2])
		var y1 := top - k * bh
		var y0 := y1 - bh
		for side in 2:
			var o := cam * (-0.008 * side)
			var tone := color if side == 0 else color.darkened(0.15)
			var face := cam if side == 0 else -cam
			var p0 := a0 + Vector3(0, y1, 0) + o
			var p1 := a0 + right * w + Vector3(0, y1, 0) + o
			var p2 := a0 + right * w + Vector3(0, y0, 0) + o
			var p3 := a0 + Vector3(0, y0, 0) + o
			Geo.tri_lit(st, p0, p1, p2, tone, face)
			Geo.tri_lit(st, p0, p2, p3, tone, face)
			if k == n - 1:
				Geo.tri_lit(st, p3, p2, a0 + right * w * 0.5 + Vector3(0, y0 - 0.2, 0) + o, tone, face)


''' + a)

a = '''	var put := func(node: String, at: Transform3D) -> void:
		var m := Models.mesh("famille-cours", node)
		if m:
			out.append([m, at])
'''
p.rep(a, '''	if LEVEL_LOOK == "B" and built and lvl_size(b) > 1 and b["type"] in ["sawmill", "brickworks"] \\
			and Models.mesh("niveaux-scierie-2", "niveaux_scierie_2"):
		return out
	var step := lvl_baked(b) if LEVEL_LOOK == "A" and built else 1
	var put := func(node: String, at: Transform3D) -> void:
		var m := Models.mesh("famille-cours", node)
		if step > 1 and node.begins_with("cour_"):
			var full := Models.mesh("niveaux-" + node.replace("_", "-"), "%s_%d" % [node, step])
			if full:
				m = full
		if m:
			out.append([m, at])
''')

a = '''func _add_crane(xf: Transform3D, id: int) -> void:
	var c := {"xf": xf, "phase": fposmod(id * 7.3, 1.0)}'''
p.rep(a, '''func _add_crane(xf: Transform3D, id: int, swing := 1.0) -> void:
	var c := {"xf": xf, "phase": fposmod(id * 7.3, 1.0), "swing": swing}''')
a = '''				turn = lerpf(float(st[1]), float(st[2]), e) * CRANE_SWING'''
p.rep(a, a + ''' * float(c["swing"])''')
a = '''					model = _crane["fosse_fixe"]
					_add_crane(xf, int(b["id"]))
'''
# Une seule grue en plus, en face de la première : à trois, quel que soit le bord, les flèches se croisent.
p.rep(a, a + '''					var mast := Models.mesh("niveaux-grue", "niveaux_grue") if LEVEL_LOOK == "B" else null
					var lanes_c: Array = [] if lvl_size(b) < 2 else [-0.95]
					if mast:
						for lane: float in lanes_c:
							var at := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, lane))
							var mk := str(mast.get_instance_id())
							if not lists.has(mk):
								lists[mk] = {"mesh": mast, "xf": [], "hurt": false, "paint": [], "tone": [], "at": null}
							lists[mk]["xf"].append(at)
							lists[mk]["paint"].append(0.0)
							_add_crane(at, int(b["id"]) + int(lane * 10.0) + 23, -0.4 if lane < 0.0 else 0.4)
''')

a = '''				if b["type"] == "brickworks":
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin)
'''
p.rep(a, '''				if b["type"] == "brickworks" and not (LEVEL_LOOK == "B" and lvl_size(b) > 1):
					(_late_kiln if int(b["id"]) == asleep else kilns).append(xf.origin)
				if LEVEL_LOOK == "C" and lvl(b) > 1:
					_level_banner(pads, b, xf)
					any_pad = true
''')

a = '''		var level := hurt_level(b)
		var overlay := false
		if VARIETY and b["state"] == "built" and level == 0:'''
p.rep(a, '''		var lanes: Array = [0.0]
		if LEVEL_LOOK == "B" and b["state"] == "built" and lvl_size(b) > 1 and b["type"] in ["sawmill", "brickworks"]:
			var kind := "scierie" if b["type"] == "sawmill" else "briqueterie"
			var big := Models.mesh("niveaux-%s-%d" % [kind, lvl_size(b)], "niveaux_%s_%d" % [kind, lvl_size(b)])
			if big:
				model = big
				xf = _lot_xform(b)
				tops[int(b["id"])] = model.get_aabb().end.y
				if b["type"] == "sawmill":
					lanes = [-1.18, 1.18] if lvl_size(b) == 2 else [-1.56, 0.0, 1.56]
				else:
					var fours: Array = [-1.2, 1.2] if lvl_size(b) == 2 else [-1.5, 0.0, 1.5]
					for x: float in fours:
						kilns.append(xf * Vector3(x, 0, -0.06))
''' + a)
a = '''		if _saw and b["type"] == "sawmill" and b["state"] != "site":
			_add_blade(xf, level == 0 and int(b["id"]) != asleep, int(b["id"]))'''
p.rep(a, '''		if _saw and b["type"] == "sawmill" and b["state"] != "site":
			for lane: float in lanes:
				_add_blade(xf * Transform3D(Basis(), Vector3(lane, 0, 0)), level == 0 and int(b["id"]) != asleep, int(b["id"]) + int(lane * 7.0))''')
p.save()
print("ok")
