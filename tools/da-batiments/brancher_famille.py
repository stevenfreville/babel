"""Branche la famille (tools/blender/famille.py : logements, ateliers, jardin, ruines) dans les scripts du jeu.

  python tools/da-batiments/brancher_famille.py <dossier du jeu>
Rejouable : un remplacement déjà fait est sauté, un texte introuvable arrête tout avant d'écrire ce fichier-là.
Ensuite : cuire les modèles (famille.py), puis Godot --headless --path game --import.
"""
import sys
root=sys.argv[1]
def edit(path, subs):
    s=open(path,encoding='utf-8',newline='').read(); nl="\r\n" if "\r\n" in s else "\n"; s=s.replace("\r\n","\n")
    for a,b in subs:
        if b in s: continue
        assert a in s,(path,a); s=s.replace(a,b,1)
    open(path,'w',encoding='utf-8',newline='').write(s.replace("\n",nl))
edit(root+'/scripts/game/map_view.gd',[
 ('"house": [["maison-desert"','"house": [["famille-maison", "famille_maison"], ["maison-desert"'),
 ('"house_white": [["maison-desert"','"house_white": [["famille-maison", "famille_maison"], ["maison-desert"'),
 ('"house_tall": [["maison-brique"','"house_tall": [["famille-maison-brique", "famille_maison_brique"], ["maison-brique"'),
])
edit(root+'/scripts/kingdom/kingdom_view.gd',[
 ('				tall = 1.45\n','				tall = 1.0 if ResourceLoader.exists("res://models/famille-maison.glb") else 1.45\n'),
])

edit(root+'/scripts/kingdom/kingdom_view.gd',[
 ('lists[key]["paint"].append(TownGround.paint_value(b) if DESERT else 0.0)',
  '# La porte bleue est la marque de la famille (docs/da-batiments.md) : pas de peinture sur les logements.\n\t\tvar own_door: bool = b["type"] in ["house", "brickHouse", "villa", "palace", "garden"]\n\t\tlists[key]["paint"].append(TownGround.paint_value(b) if DESERT and not own_door else 0.0)'),
 ('squares.append(Shadows.entry(p, Vector2(1.95, 1.75), rot, 1.35 * h, 0.9, 0.8))','squares.append(Shadows.entry(p, Vector2(1.95, 2.3), rot, 1.35 * h, 0.9, 0.8))'),
 ('squares.append(Shadows.entry(p, Vector2(2.1, 1.95), rot, 2.0 * h, 0.9, 0.8))','squares.append(Shadows.entry(p, Vector2(1.95, 2.3), rot, 2.0 * h, 0.9, 0.8))'),
])
edit(root+'/scripts/kingdom/town_ground.gd',[
 ('const POT := "#b6876a"','const POT := "#dab595"'),
 ('	var cloth := Geo.col(PAINTS[paint_of(b)])\n	var turn','	# La toile écrue du kit, à peine teintée de la peinture de la maison.\n	var cloth := Geo.col("#dcc9a3").lerp(Geo.col(PAINTS[paint_of(b)]), 0.4)\n	var turn'),
 ('''			_jar(st, at.call(-0.42, 0.06, 0.78))
			_pot(st, at.call(0.44, 0.06, 0.42), 0.9, rng)
			var r0: Vector3 = at.call(0.0, 0.66, -0.58)
			match roof:
				1:
					_canopy(st, r0, Vector2(0.72, 0.5), turn, cloth)
				2:
					_jar(st, at.call(-0.22, 0.66, -0.75))
					_jar(st, at.call(0.2, 0.66, -0.4))
				3:
					Geo.box(st, r0 + Vector3(0, 0.02, 0), Vector3(0.6, 0.02, 0.42), cloth, 0.0, turn)''',
  '''			_jar(st, at.call(-0.54, 0.0, 0.72))
			_pot(st, at.call(0.54, 0.0, 0.44), 0.9, rng)
			var r0: Vector3 = at.call(0.1, 1.39, -0.45)
			match roof:
				1:
					_canopy(st, r0, Vector2(1.0, 0.66), turn, cloth)
				2:
					_jar(st, at.call(-0.46, 1.39, -0.68))
					_jar(st, at.call(-0.08, 1.39, -0.72))
				3:
					Geo.box(st, r0 + Vector3(0, 0.015, 0), Vector3(0.8, 0.03, 0.5), cloth, 0.0, turn)'''),
 ('''			for x in [-0.52, 0.52]:
				_pot(st, at.call(x, 1.16, 0.62), 0.85, rng)
			if roof % 2 == 1:
				_canopy(st, at.call(0.0, 1.16, 0.22), Vector2(0.8, 0.42), turn, cloth)''',
  '''			# La chambre du toit et son auvent sont dans le modèle.
			_jar(st, at.call(0.54, 0.0, 0.72))
			_pot(st, at.call(-0.54, 0.0, 0.44), 0.9, rng)
			if roof % 2 == 1:
				_pot(st, at.call(0.34, 1.39, -0.08), 0.8, rng)'''),
])

edit(root+'/scripts/game/map_view.gd',[
 ('"warehouse": [["villa"','"warehouse": [["famille-villa", "famille_villa"], ["villa"'),
 ('"temple": [["palais"','"temple": [["famille-palais", "famille_palais"], ["palais"'),
])
edit(root+'/scripts/kingdom/kingdom_view.gd',[
 ('squares.append(Shadows.entry(p + Vector3(0, 0, -0.5), Vector2(4.5, 2.9), 0.0, 1.7 * h, 0.9, 0.8))','squares.append(Shadows.entry(p, Vector2(3.8, 4.25), rot, 2.5 * h, 0.9, 0.8))'),
 ('squares.append(Shadows.entry(p, Vector2(5.6, 5.6), 0.0, 3.0 * h, 0.5, 0.8))','squares.append(Shadows.entry(p, Vector2(3.8, 4.25), rot, 2.5 * h, 0.9, 0.8))'),
])
edit(root+'/scripts/models.gd',[
 ('static var _cache := {}',"""## Les bâtiments de la famille (tools/blender/famille.py), dans le repère de leur modèle. bite : le morceau de toit
## arraché quand il est très abîmé (hurt), son centre et son rayon ; sans lui, le coin du faîte, qui tomberait ici
## dans le vide de la cour. cut : la hauteur des murs d'un chantier à mi-parcours, juste sous les poutres d'une
## maison, au bandeau de l'étage d'une grande. roof : le haut du toit, où s'arrête l'échafaudage (pas au dôme).
const FAMILY := {
	"famille-maison": {"bite": Vector4(0.74, 1.5, 0.04, 0.58), "cut": 0.82},
	"famille-maison-brique": {"bite": Vector4(-0.62, 2.05, -0.2, 0.5), "cut": 1.04},
	"famille-villa": {"bite": Vector4(1.1, 2.55, 0.2, 0.85), "cut": 1.24},
	"famille-palais": {"bite": Vector4(1.1, 2.55, 0.2, 0.85), "cut": 1.24, "roof": 2.6},
	"famille-scierie": {"bite": Vector4(0.85, 1.65, -1.0, 0.55), "cut": 0.86},
	"famille-briqueterie": {"bite": Vector4(0.3, 1.05, 0.15, 0.4), "cut": 0.5},
	"famille-jardin": {"bite": Vector4(1.0, 0.4, -0.2, 0.45), "cut": 0.25},
	"famille-carriere": {"bite": Vector4(0, -9, 0, 0.01), "cut": 0.36},   # rien d'arraché : la grue resterait en l'air
}

static var _cache := {}"""),
 ("""			out.set_meta("model", true)
		root.free()""","""			out.set_meta("model", true)
			if FAMILY.has(file):
				out.set_meta("family", FAMILY[file])
		root.free()"""),
 ("""mat.set_shader_parameter("clip_y", aabb.position.y + aabb.size.y * ratio)""","""mat.set_shader_parameter("clip_y", m.get_meta("family")["cut"] if m.has_meta("family") else aabb.position.y + aabb.size.y * ratio)"""),
 ("""			mat.set_shader_parameter("bite_r", minf(aabb.size.x, aabb.size.z) * 0.42)""","""			mat.set_shader_parameter("bite_r", minf(aabb.size.x, aabb.size.z) * 0.42)
			if m.has_meta("family"):
				var bite: Vector4 = m.get_meta("family")["bite"]
				mat.set_shader_parameter("bite_at", Vector3(bite.x, bite.y, bite.z))
				mat.set_shader_parameter("bite_r", bite.w)"""),
])
edit(root+'/scripts/kingdom/town_ground.gd',[
 ("""			_pool(st, at.call(0.95, 0.0, 0.85), Vector2(1.1, 0.75), turn)
			_pot(st, at.call(-0.45, 0.0, 1.55), 1.0, rng)
			if roof % 2 == 1:
				_canopy(st, at.call(-0.6, 2.2, -1.05), Vector2(1.0, 0.7), turn, cloth)""","""			# Le bassin est dans le modèle ; le palmier de la cour est celui de la ville.
			_add_palm(at.call(-1.08, 0.0, 1.2), 0.56, rng)
			_pot(st, at.call(-0.52, 0.0, 0.5), 1.1, rng)
			match roof:
				0:
					Geo.box(st, at.call(0.6, 2.475, -0.7), Vector3(1.3, 0.03, 0.8), cloth, 0.0, turn)
				2:
					for x in [-1.2, -0.85]:
						_jar(st, at.call(x, 2.46, -1.5 - x * 0.1))
				_:
					_canopy(st, at.call(-0.75, 2.46, -1.0), Vector2(1.5, 1.1), turn, cloth)
		"palace":
			# Une grande cité compte des dizaines de palais : la cour et le toit changent de l'un à l'autre.
			match posmod(id * 5 + id / 4, 4):
				0:
					_fountain(st, at.call(0.98, 0.0, 1.1))
					_pot(st, at.call(-1.3, 0.0, 0.6), 1.1, rng)
				1:
					_add_palm(at.call(-1.05, 0.0, 1.15), 0.56, rng)
					_bed(st, at.call(1.2, 0.0, 1.05), Vector2(0.6, 1.2), turn, rng, 3)
				2:
					for x in [-1.3, 1.3]:
						_cypress(st, at.call(x, 0.0, 1.45), 1.5)
				3:
					for x in [-1.2, 1.2]:
						_bed(st, at.call(x, 0.0, 1.05), Vector2(0.6, 1.2), turn, rng, 3)
			match roof:
				0:
					Geo.box(st, at.call(0.8, 2.475, -0.75), Vector3(1.2, 0.03, 0.8), cloth, 0.0, turn)
				2:
					for x in [0.35, 0.8, 1.25]:
						_pot(st, at.call(x, 2.46, -0.12), 1.0, rng)
				_:
					_canopy(st, at.call(0.75, 2.46, -1.1), Vector2(1.4, 1.1), turn, cloth)"""),
])
edit(root+'/scripts/kingdom/kingdom_view.gd',[
 ("""				var full_h := model.get_aabb().end.y * xf.basis.get_scale().y""","""				var full_h := model.get_aabb().end.y * xf.basis.get_scale().y
				if model.has_meta("family") and model.get_meta("family").has("roof"):
					full_h = float(model.get_meta("family")["roof"])"""),
 ("""if b["type"] == "quarry":   # des éclats de marbre, pas de la brique""","""if b["type"] in ["quarry", "palace"]:   # des éclats de pierre ivoire, pas de la brique"""),
])
# La nuit, un chantier passe au bleu de lune comme les bâtiments finis (il restait orange).
edit(root+'/shaders/clay_site.gdshader',[
 ("""global uniform float night;
""","""global uniform float night;
global uniform float night_blue;   // désert : la nuit passe au bleu de lune (voir clay.gdshaderinc)
"""),
 ("""	EMISSION = ALBEDO * vec3(1.0, 0.6, 0.35) * 0.12 * night;
""","""	float blue = night * night_blue;
	EMISSION = ALBEDO * vec3(1.0, 0.6, 0.35) * 0.12 * night * (1.0 - blue);
	ALBEDO = mix(ALBEDO, dot(ALBEDO, vec3(0.3, 0.55, 0.15)) * vec3(0.8, 0.88, 1.0), blue);
"""),
])


# --- Les ateliers et le jardin ---------------------------------------------------------------------
edit(root+'/scripts/game/map_view.gd',[
 ('"kiln": [["four"','"kiln": [["famille-briqueterie", "famille_briqueterie"], ["four"'),
 ('"farm": [["scierie"','"farm": [["famille-scierie", "famille_scierie"], ["scierie"'),
])
V=root+'/scripts/kingdom/kingdom_view.gd'
edit(V,[
 # La lame : devant l'auvent, dans le plan du mur (SCIE_Y dans famille.py).
 ("""## La lame de la scierie de la maquette, dans le repère du modèle : mesurée à la cuisson (meshy_import.py
## --blade 1 écrit le centre au ras du sol, l'axe et le rayon). Comme sur la maquette, un peu plus d'une
## demi-lame sort du sable ; tournée de 18° vers la caméra d'accueil (axe cuit à 10°, la caméra à 54°),
## pour qu'on la lise comme un disque et pas comme une crête.
const SAW_CENTER := Vector3(-0.199, 0.06, -0.491)
const SAW_AXIS := Vector3(0.883, 0.0, 0.469)
""","""## La lame de la scierie, dans le repère du modèle (SCIE_Y dans tools/blender/famille.py) : devant l'auvent,
## dans le plan du mur ; un peu plus d'une demi-lame sort de sa fente.
const SAW_CENTER := Vector3(0.0, 0.06, 0.6)
const SAW_AXIS := Vector3(0.0, 0.0, 1.0)
"""),
 ('const CRANE_SWING := -0.5 ','const CRANE_SWING := -0.42 '),
 ('tools/blender/carriere.py, nœuds fosse_fixe','tools/blender/famille.py, carriere(), nœuds fosse_fixe'),
 ('var pit := Models.mesh("carriere-fosse", "fosse") if DESERT else null','var pit := Models.mesh("famille-carriere", "fosse") if DESERT else null'),
 ('_pit_dug = Models.mesh("carriere-fosse", "fosse_creusee")','_pit_dug = Models.mesh("famille-carriere", "fosse_creusee")'),
 ('_crane[n] = Models.mesh("carriere-fosse", n)','_crane[n] = Models.mesh("famille-carriere", n)'),
 ('var saw := Models.mesh("scierie-scie", "scierie_scie") if DESERT else null','var saw := Models.mesh("famille-scierie", "famille_scierie") if DESERT else null'),
 ('const PIT_STEP_H := 0.9\nconst PIT_LEDGE := 0.6\nconst PIT_STEPS := 2\n','const PIT_STEP_H := 0.6\nconst PIT_LEDGE := 0.45\nconst PIT_STEPS := 3\n'),
 ('		meshes["garden"] = TownGround.garden_mesh()\n','''		var garden := Models.mesh("famille-jardin", "famille_jardin")
		meshes["garden"] = garden if garden else TownGround.garden_mesh()
'''),
 ("""			# La scierie de la maquette garde sa lame face à la caméra d'accueil.
			if not (key == "farm" and _saw):
				rot = ((id * 3) % 4) * PI * 0.5
""","""			rot = _work_rot(b)
"""),
 ("""## Le cœur d'un bâtiment, où va son modèle""","""## Un atelier se montre toujours de face à la caméra d'accueil (vers +z ou +x) : la scierie en travers de son lot,
## sa cour à côté d'elle ; la briqueterie ouverte sur sa cour quand celle-ci est devant.
static func _work_rot(b: Dictionary) -> float:
	var dm := KingdomMap.dims(b)
	if b["type"] == "brickworks" and dm.x != dm.y:
		var core := _core(b)
		var d := _yard(b).get_center() - Vector2(core.x, core.z)
		if d.x > 0.1:
			return PI * 0.5
		if d.y > 0.1:
			return 0.0
	return 0.0 if dm.x >= dm.y else PI * 0.5


## Ce qui entoure un atelier de la famille (tools/blender/famille.py, cours() et carriere()), [modèle, transformée] :
## le tas de grumes de la scierie, du côté de la caméra (le scieur est de l'autre), la cour de chacun, et le mur
## en équerre de la carrière, au fond et à gauche de tout son lot vu de l'accueil : jamais devant la fosse.
func _around(b: Dictionary) -> Array:
	var out := []
	var r := _yard(b)
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	var xf := _xform(b)
	var built: bool = b["state"] == "built"
	var put := func(node: String, at: Transform3D) -> void:
		var m := Models.mesh("famille-cours", node)
		if m:
			out.append([m, at])
	match String(b["type"]):
		"sawmill":
			if built:
				var side := 1.0 if xf.basis.z.z > 0.5 else -1.0
				put.call("tas_grumes", xf * Transform3D(Basis(), Vector3(0.93 * side, 0, 0.3)))
				if r.size != Vector2.ZERO:
					put.call("cour_scierie", Transform3D(xf.basis, c))
		"brickworks":
			if built and r.size != Vector2.ZERO:
				put.call("cour_briqueterie", Transform3D(Basis(), c))
		"quarry":
			if built and r.size != Vector2.ZERO:
				put.call("cour_carriere", Transform3D(Basis() if r.size.x >= r.size.y else Basis(Vector3.UP, -PI * 0.5), c))
			var dm := KingdomMap.dims(b)
			if _is_pit(b) and mini(dm.x, dm.y) == 2 and maxi(dm.x, dm.y) == 3:
				var wall := Models.mesh("famille-carriere", "mur_x" if dm.x > dm.y else "mur_z")
				# Aux murs du chantier, il n'est encore qu'à mi-hauteur.
				var up := WALLS_CUT if not built and site_stage(float(b.get("progress", 0.0))) == 1 else 1.0
				if wall and hurt_level(b) > 0:
					wall = Models.hurt(wall, 1)
				if wall:
					out.append([wall, Transform3D(Basis.from_scale(Vector3(1, up, 1)), KingdomMap.footprint_center(int(b["i"]), int(b["j"]), dm.x, dm.y))])
	return out


## Le cœur d'un bâtiment, où va son modèle"""),
 ("""				if _yard_props(pads, b):
					any_pad = true
""","""				if not Models.mesh("famille-cours", "cour_scierie") and _yard_props(pads, b):
					any_pad = true
"""),
 ("""		if _saw and b["type"] == "sawmill" and b["state"] != "site":
			_add_blade(""","""		for a: Array in _around(b):
			var k := str((a[0] as Mesh).get_instance_id())
			if not lists.has(k):
				lists[k] = {"mesh": a[0], "xf": [], "hurt": false, "paint": [], "at": null}
			lists[k]["xf"].append(a[1])
			lists[k]["paint"].append(0.0)
		if _saw and b["type"] == "sawmill" and b["state"] != "site":
			_add_blade("""),
 ("""				squares.append(Shadows.entry(p, Vector2(2.1, 2.1), rot, 1.4 * h, 0.9, 0.6))
""","""				squares.append(Shadows.entry(xf * Vector3(0, 0, -1.0), Vector2(2.4, 0.42), rot, 1.4 * h, 0.9, 0.8))
				squares.append(Shadows.entry(xf * Vector3(0, 0, -0.3), Vector2(2.0, 1.5), rot, 0.8 * h, 0.5, 0.5))
"""),
 ("""				rounds.append(Shadows.entry(p, Vector2(2.3, 2.3), 0.0, 1.7 * h, 0.35, 0.75))
""","""				squares.append(Shadows.entry(p, Vector2(2.35, 2.35), rot, 1.2 * h, 0.9, 0.8))
			"garden":
				squares.append(Shadows.entry(p, Vector2(2.35, 2.35), rot, 0.6 * h, 0.9, 0.8))
"""),
])
edit(root+'/scripts/kingdom/town_ground.gd',[
 ("* Vector3(-0.55, 0, -0.55), 0.5, rng)","* Vector3(-0.74, 0.1, -0.74), 0.5, rng)"),
])
# Le four de la famille est plus bas : sa fumée sort du col.
edit(root+'/scripts/fx.gd',[
 ("func set_kilns(kilns: Array[Vector3], top := 1.75) -> void:","func set_kilns(kilns: Array[Vector3], top := 1.15) -> void:"),
])

# --- Les ruines : le même bâtiment, tombé, à la même place et tourné pareil ---
def entre(path, deb, fin, neuf):
    """Remplace tout de `deb` (compris) à `fin` (exclu) ; déjà fait, `deb` n'y est plus."""
    s=open(path,encoding='utf-8',newline='').read(); nl="\r\n" if "\r\n" in s else "\n"; s=s.replace("\r\n","\n")
    if deb not in s: return
    i=s.index(deb); j=s.index(fin,i+len(deb))
    open(path,'w',encoding='utf-8',newline='').write((s[:i]+neuf+s[j:]).replace("\n",nl))
vue=root+'/scripts/kingdom/kingdom_view.gd'
entre(vue,'var _ruins: MeshInstance3D\n','var _shadows: Node3D\n','var _ruins: Array[MultiMeshInstance3D] = []   ## les ruines, un groupe par modèle\n')
entre(vue,'\t_ruins = _add(null, false)\n','\t','')
entre(vue,'## Les ruines : la ruine modélisée pour une case','\n\n# --- La tour ---','''## Les ruines (tools/blender/famille.py) : le même bâtiment, tombé, à la même place et tourné pareil. Un atelier
## a aussi ce qui traîne dans sa cour ; la carrière, d'un seul tenant, couvre tout son lot, sa fosse comblée.
const RUINS := {
	"house": ["famille-ruine-maison", "famille_ruine_maison"], "brickHouse": ["famille-ruine-maison-brique", "famille_ruine_maison_brique"],
	"villa": ["famille-ruine-villa", "famille_ruine_villa"], "palace": ["famille-ruine-palais", "famille_ruine_palais"],
	"garden": ["famille-ruine-jardin", "famille_ruine_jardin"], "sawmill": ["famille-ruine-ateliers", "ruine_scierie"],
	"brickworks": ["famille-ruine-ateliers", "ruine_briqueterie"], "quarry": ["famille-ruine-ateliers", "ruine_carriere"],
}

func _draw_ruins(ruins: Array) -> void:
	for g in _ruins:
		g.queue_free()
	_ruins.clear()
	var at := {}   # modèle -> ses transformées
	for r: Dictionary in ruins:
		var kind: String = r["type"]
		var dm := KingdomMap.dims(r)
		var xf := _xform(r)
		if kind == "quarry":
			# Le mur en équerre au fond et à gauche, comme celui de la carrière debout.
			xf = Transform3D(Basis() if dm.x >= dm.y else Basis(Vector3.UP, PI * 0.5), KingdomMap.footprint_center(int(r["i"]), int(r["j"]), dm.x, dm.y))
		at.get_or_add(RUINS[kind], []).append(xf)
		var yard := _yard(r)
		if kind != "quarry" and yard.size != Vector2.ZERO:
			var node := "ruine_cour_scierie" if kind == "sawmill" else "ruine_cour_briqueterie"
			at.get_or_add(["famille-ruine-ateliers", node], []).append(Transform3D(xf.basis, Vector3(yard.get_center().x, 0, yard.get_center().y)))
	for m: Array in at:
		var xforms: Array[Transform3D] = []
		xforms.assign(at[m])
		_ruins.append(_multi(Models.mesh(m[0], m[1]), xforms))
''')
