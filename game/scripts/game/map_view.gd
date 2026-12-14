class_name MapView
extends Node3D
## La cité du jeu à l'écran : sol, fleuve, bâtiments, tour, ombres et grille de construction.
## Elle lit la simulation et se reconstruit quand un bâtiment ou un étage change.

signal rebuilt        ## bâtiments redessinés (les effets et les habitants suivent)
signal tower_changed  ## un étage de plus

const EXTRA := 18     ## cases de décor autour de la carte

var sim: Sim
var mat: ShaderMaterial
var water_mat: ShaderMaterial
var tower := Tower.new(1)
var tower_body: MeshInstance3D
var site_wall: MeshInstance3D
var scaffold: MeshInstance3D
var ground: MeshInstance3D
var overlay: MeshInstance3D
var overlay_img: Image
var overlay_tex: ImageTexture
var cursor: MeshInstance3D
var cursor_mat: StandardMaterial3D
var shadow_root: Node3D
var ruins_mi: MeshInstance3D
var ruin_models: MultiMeshInstance3D

## Modèle 3D de chaque forme : [fichier dans game/models, nœud], du préféré au plus simple.
const MODELS := {
	# La maison du désert, avec sa cour (Meshy, art/ia-3d/maison-desert.png, d'après la maquette de l'accueil).
	"house": [["famille-maison", "famille_maison"], ["maison-desert", "maison_desert"], ["maison", "maison"], ["house", "maison"]],
	"house_white": [["famille-maison", "famille_maison"], ["maison-desert", "maison_desert"], ["maison", "maison"], ["house", "maison"]],
	"house_tall": [["famille-maison-brique", "famille_maison_brique"], ["maison-brique", "maison_brique"], ["maison-etage", "maison_etage"]],
	"kiln": [["famille-briqueterie", "famille_briqueterie"], ["four", "four"]],
	"farm": [["famille-scierie", "famille_scierie"], ["scierie", "scierie"]],  # la ferme de l'ancien jeu devient la scierie de la v1
	"palm": [["palmier", "palmier"]],
	"warehouse": [["famille-villa", "famille_villa"], ["villa", "villa"]],  # l'entrepôt de l'ancien jeu prête sa place à la villa de la v1
	"mine": [["carriere", "carriere"]],  # la mine de cuivre de l'ancien jeu devient la carrière de marbre
	"temple": [["famille-palais", "famille_palais"], ["palais", "palais"]],  # le temple de l'ancien jeu devient le palais de marbre
}

var shown_version := -1
var shown_floors := -1
var shown_parcels := -1
var groups: Array[Node] = []
var growing: Array = []        ## [MultiMesh, index, Transform3D, ready_at]
var kilns: Array[Vector3] = []
var kiln_top := 1.75           ## hauteur de la cheminée du four, pour la fumée
var temple_pos := Vector3.ZERO
var bank_points := PackedVector3Array()
var meshes := {}
var island: Island            ## l'île qui porte la cité (Island.ON), sinon null
var skirt: MeshInstance3D
var falls: MeshInstance3D
var _cols := {}


func setup(p_sim: Sim, city_mat: ShaderMaterial, p_water: ShaderMaterial) -> void:
	sim = p_sim
	mat = city_mat
	water_mat = p_water
	meshes = {
		"house": Buildings.house(false), "house_white": Buildings.house(true), "house_tall": Buildings.house_tall(),
		"farm": Buildings.farm(), "kiln": Buildings.brickworks(), "well": Buildings.bitumen_well(),
		"mine": Buildings.copper_mine(), "granary": Buildings.granary(), "warehouse": Buildings.warehouse(),
		"lodge": Buildings.masons_lodge(), "temple": Buildings.temple(), "palm": Buildings.palm(),
	}
	# Modèles 3D quand ils existent : ceux de Meshy d'après la planche (tools/blender/meshy_import.py),
	# sinon la maison faite dans Blender (tools/blender/models.py), sinon les formes en code.
	for key: String in MODELS:
		for src: Array in MODELS[key]:
			var m := Models.mesh(src[0], src[1])
			if m:
				meshes[key] = m
				break
	kiln_top = (meshes["kiln"] as Mesh).get_aabb().end.y
	if Island.ON:
		island = Island.new(sim.map)
	_water()
	_terrain_decor()
	_scenery()
	var st := Geo.begin()
	var half := (Defs.TOWER_HALF + 0.5) * Defs.CELL - 0.1
	if island:
		# Sur l'île : une place ronde en terre battue claire autour de la tour.
		Geo.cylinder(st, Vector3(0, -0.06, 0), half + 0.3, half + 0.3, 0.09, 64, Geo.col("#e6d8bd"), true)
	else:
		Geo.box(st, Vector3(0, 0.02, 0), Vector3(half * 2.0, 0.08, half * 2.0), Geo.col("#e2cdaa"), 0.3)
	_add(st.commit(), false)
	tower_body = _add(null, true)
	site_wall = _add(null, false)
	scaffold = _add(null, false)
	shadow_root = Node3D.new()
	add_child(shadow_root)
	ruins_mi = _add(null, false)
	_overlay()
	_cursor()
	update(0.0)


func _add(mesh: Mesh, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## À chaque image : reconstruit ce qui a changé, fait pousser les chantiers et monter l'étage.
func update(_delta: float) -> void:
	if sim.map.parcels.size() != shown_parcels:
		shown_parcels = sim.map.parcels.size()
		_ground()
	if sim.version != shown_version:
		shown_version = sim.version
		_buildings()
		_shadows()
		rebuilt.emit()
	if sim.floors != shown_floors:
		shown_floors = sim.floors
		_tower()
		_shadows()
		tower_changed.emit()
	site_wall.scale = Vector3(1, maxf(sim.progress, 0.03), 1)
	site_wall.visible = not sim.collapsed
	for g: Array in growing:
		var mm: MultiMesh = g[0]
		var xf: Transform3D = g[2]
		var k := clampf(1.0 - (g[3] - sim.t) / Defs.BUILD_TIME, 0.08, 1.0)
		mm.set_instance_transform(g[1], Transform3D(xf.basis.scaled(Vector3(1, k, 1)), xf.origin))


# --- Sol, fleuve et décor ---------------------------------------------------------------

func _terrain_color(i: int, j: int) -> Color:
	if island:
		return _island_color(i, j)
	var c := Color("#d6b591")
	var p := WorldMap.cell_center(i, j)
	var off := absf(sim.map.river_offset(p))
	var h := WorldMap.CREEK_HALF
	c = c.lerp(Color("#93a85c"), (1.0 - smoothstep(h + 1.0, h + 5.0, off)) * 0.85)
	c = c.lerp(Color("#6f7d4a"), 1.0 - smoothstep(h + 0.2, h + 1.0, off))
	if WorldMap.inside(i, j):
		match sim.map.cell_type(i, j):
			Defs.T.CLAY:
				c = Color("#c4845a")
			Defs.T.BITUMEN:
				c = Color("#6b5646")
			Defs.T.ROCK:
				c = Color("#aaa08f")
		if not sim.map.is_open(i, j):
			c = c.darkened(0.14)
			c = c.lerp(Color("#b9a48a"), 0.25)
	else:
		c = c.lerp(Color("#cfae84"), 0.5).darkened(0.08)
	var wave := sin(p.x * 0.11 + 1.3) * sin(p.z * 0.13 - 0.7) * 0.5 + 0.5
	return c.darkened(wave * 0.04)


## Sur l'île : une herbe tendre, de la terre battue autour de la tour (le bord du ruisseau : _creek_tint).
func _island_color(i: int, j: int) -> Color:
	var p := WorldMap.cell_center(i, j)
	var c := Color("#c4c493")
	c = c.lerp(Color("#e2cfa6"), (1.0 - smoothstep(6.5, 10.0, Vector2(p.x, p.z).length())) * 0.55)
	var wave := sin(p.x * 0.11 + 1.3) * sin(p.z * 0.13 - 0.7) * 0.5 + 0.5
	return c.darkened(wave * 0.05)


## Herbe plus verte le long du ruisseau, calculée au point près (le ruisseau est plus fin qu'une case).
func _creek_tint(c: Color, p: Vector3) -> Color:
	var off := absf(sim.map.river_offset(p))
	var h := WorldMap.CREEK_HALF
	c = c.lerp(Color("#a9bf68"), (1.0 - smoothstep(h + 0.6, h + 3.5, off)) * 0.8)
	return c.lerp(Color("#8a9d55"), 1.0 - smoothstep(h + 0.05, h + 0.6, off))


## Sol : un sommet par coin de case, couleur moyenne des cases voisines (des bords doux).
func _ground() -> void:
	if ground:
		ground.queue_free()
	if island:
		_island_ground()
		return
	var n := Defs.N + EXTRA * 2
	var cols := {}
	for j in range(-EXTRA - 1, Defs.N + EXTRA + 1):
		for i in range(-EXTRA - 1, Defs.N + EXTRA + 1):
			cols[Vector2i(i, j)] = _terrain_color(i, j)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for vj in n + 1:
		for vi in n + 1:
			var i := vi - EXTRA
			var j := vj - EXTRA
			# Coin bas-gauche de la case (i, j).
			var p := WorldMap.cell_center(i, j) - Vector3(Defs.CELL * 0.5, 0, Defs.CELL * 0.5)
			p.y = sim.map.river_bed(p)
			var c: Color = (cols[Vector2i(i, j)] + cols[Vector2i(i - 1, j)] + cols[Vector2i(i, j - 1)] + cols[Vector2i(i - 1, j - 1)]) * 0.25
			c.a = 1.0
			st.set_color(c)
			st.add_vertex(p)
	for vj in n:
		for vi in n:
			var a := vj * (n + 1) + vi
			var c := a + n + 1
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(c + 1)
			st.add_index(a)
			st.add_index(c + 1)
			st.add_index(c)
	st.generate_normals()
	ground = _add(st.commit(), false)


## L'île : le dessus (couleurs du sol lissées), les couches de terre dessous et les cascades.
func _island_ground() -> void:
	island.radius = island.compute_radius()
	_cols.clear()
	ground = _add(island.top_mesh(_color_at), false)
	if skirt:
		skirt.queue_free()
		falls.queue_free()
	skirt = _add(island.skirt_mesh(), false)
	falls = _add(island.fall_mesh(), false)
	var fall_mat := ShaderMaterial.new()
	fall_mat.shader = load("res://shaders/waterfall.gdshader")
	falls.material_override = fall_mat


## Couleur du sol en un point : moyenne pondérée des quatre cases voisines.
func _color_at(p: Vector3) -> Color:
	var u := p.x / Defs.CELL + Defs.CENTER
	var v := p.z / Defs.CELL + Defs.CENTER
	var i := floori(u)
	var j := floori(v)
	var fu := u - i
	var fv := v - j
	var c00 := _cell_col(i, j)
	var c10 := _cell_col(i + 1, j)
	var c01 := _cell_col(i, j + 1)
	var c11 := _cell_col(i + 1, j + 1)
	var c := c00.lerp(c10, fu).lerp(c01.lerp(c11, fu), fv)
	if island:
		c = _creek_tint(c, p)
	c.a = 1.0
	return c


func _cell_col(i: int, j: int) -> Color:
	var k := Vector2i(i, j)
	if not _cols.has(k):
		_cols[k] = _terrain_color(i, j)
	return _cols[k]


func _water() -> void:
	var st := Geo.begin()
	var w := WorldMap.CREEK_HALF
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var down := Vector3(0, -0.12, 0)
	var s := -60.0
	while s <= 60.0:
		var c := sim.map.river_point(s)
		var n := sim.map.river_normal(s)
		var l := c - n * w + down
		var r := c + n * w + down
		var keep := s > -60.0
		if island and keep:
			var mid := (prev_l + prev_r + l + r) * 0.25
			keep = island.inside(mid, -2.0)
		if keep and island:
			# L'eau s'arrête net au bord de l'île, là où la cascade commence.
			Geo.quad(st, island.clamp_in(prev_l, 0.15), island.clamp_in(l, 0.15), island.clamp_in(r, 0.15),
					island.clamp_in(prev_r, 0.15), Color.WHITE, Vector3.UP)
		elif keep:
			Geo.quad(st, prev_l, l, r, prev_r, Color.WHITE, Vector3.UP)
		prev_l = l
		prev_r = r
		s += 0.5 if island else 1.5
	var mi := _add(st.commit(), false)
	mi.material_override = water_mat


## Rocaille et gisements de bitume se voient aussi en relief : quelques pierres, des flaques noires.
func _terrain_decor() -> void:
	if island:
		return   # sur l'île, pas de rocaille ni de bitume : bois et briques seulement
	var st := Geo.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.map.seed_value + 3
	for j in Defs.N:
		for i in Defs.N:
			var c := WorldMap.cell_center(i, j)
			match sim.map.cell_type(i, j):
				Defs.T.ROCK:
					for k in 3:
						var o := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
						Geo.sphere(st, c + o, rng.randf_range(0.22, 0.42), 3, 6, Geo.col("#9d9384"), true)
				Defs.T.BITUMEN:
					Geo.cylinder(st, c + Vector3(rng.randf_range(-0.4, 0.4), 0.01, rng.randf_range(-0.4, 0.4)), 0.55, 0.55, 0.03, 10, Geo.col("#1d1713"), true)
	_add(st.commit(), false)


## Hors de la zone constructible : des champs le long du ruisseau (sol plat), des palmiers sur les rives
## et, sur l'île, tout autour du bord.
func _scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.map.seed_value + 7
	var lo := WorldMap.cell_center(0, 0) - Vector3(Defs.CELL, 0, Defs.CELL)
	var hi := WorldMap.cell_center(Defs.N - 1, Defs.N - 1) + Vector3(Defs.CELL, 0, Defs.CELL)
	var outside := func(p: Vector3) -> bool:
		if island:
			if not island.inside(p, 2.0):
				return false
			var c := WorldMap.world_to_cell(p)
			return not WorldMap.inside(c.x, c.y) or not sim.map.is_open(c.x, c.y)
		return p.x < lo.x or p.z < lo.z or p.x > hi.x or p.z > hi.z
	var st := Geo.begin()
	var greens := ["#9db65f", "#b5c26a", "#d3c07a", "#8cab57", "#a9b863"]
	var s0 := -112.0 if not island else 112.0   # sur l'île, pas de grands champs : des palmiers
	while s0 < 112.0:
		var n := sim.map.river_normal(s0)
		for side in [-1.0, 1.0]:
			for row in 4:
				if rng.randf() < 0.22:
					continue
				var p: Vector3 = sim.map.river_point(s0 + rng.randf_range(-0.4, 0.4)) + n * side * (3.4 + row * 4.3)
				if not outside.call(p):
					continue
				var h := 0.05 + rng.randf() * 0.03
				Geo.box(st, p + Vector3(0, h * 0.5 - 0.02, 0), Vector3(6.2, h, 3.6), Geo.col(greens[rng.randi() % greens.size()]), 0.0, atan2(n.x, n.z))
		s0 += 7.0
	_add(st.commit(), false)
	var xf: Array[Transform3D] = []
	var x := -95.0
	while x < 95.0:
		var n := sim.map.river_normal(x)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var p: Vector3 = sim.map.river_point(x + rng.randf_range(-1, 1)) + n * side * rng.randf_range(WorldMap.CREEK_HALF + 1.0, WorldMap.CREEK_HALF + 4.0)
				if outside.call(p) and (not island or xf.size() < 3):
					var s := rng.randf_range(0.8, 1.25) * (0.8 if island else 1.0)
					xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
				if absf(x) < 50.0:
					for k in 2:
						var b := p + Vector3(rng.randf_range(-2, 2), rng.randf_range(0.3, 1.8), rng.randf_range(-2, 2))
						# Sur l'île, pas de lucioles dans le vide au-dessus des nuages.
						if not island or island.inside(b, 1.0):
							bank_points.append(b)
		x += rng.randf_range(1.8, 3.4)
	if island:
		# Des palmiers au bord de l'île, hors des cases constructibles et loin de l'eau.
		for k in 60:
			var a := rng.randf() * TAU
			var p := island.center + Vector3(cos(a), 0, sin(a)) * (island.edge(a) - rng.randf_range(0.9, 1.7))
			var c := WorldMap.world_to_cell(p)
			if WorldMap.inside(c.x, c.y) and sim.map.is_open(c.x, c.y):
				continue
			if absf(sim.map.river_offset(p)) < WorldMap.CREEK_HALF + 1.2:
				continue
			var crowded := false
			for o: Transform3D in xf:
				crowded = crowded or o.origin.distance_to(p) < 4.5
			if crowded:
				continue
			var s := rng.randf_range(0.65, 0.9)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
			if xf.size() >= 9:
				break
	var palms := _multi(meshes["palm"], xf)
	palms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var entries := []
	for p in xf:
		var s := p.basis.get_scale().y
		entries.append(Shadows.entry(p.origin, Vector2(2.6, 2.6) * s, 0.0, 2.7 * s, 1.0, 0.5, true))
	add_child(Shadows.make_multimesh(entries, Shadows.make_material(false)))


# --- Bâtiments ---------------------------------------------------------------------------

func _multi(mesh: Mesh, xforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for n in xforms.size():
		mm.set_instance_transform(n, xforms[n])
		mm.set_instance_color(n, Color.WHITE)
		mm.set_instance_custom_data(n, Color(fposmod(n * 0.618, 1.0), 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = null if Models.is_model(mesh) else mat
	add_child(mmi)
	return mmi


static func mesh_key(b: Dictionary) -> String:
	match b["type"]:
		"maison":
			var h: int = (b["id"] * 7919) % 100
			return "house_tall" if h < 18 else ("house_white" if h < 34 else "house")
		"ferme":
			return "farm"
		"briqueterie":
			return "kiln"
		"puits":
			return "well"
		"mine":
			return "mine"
		"grenier":
			return "granary"
		"entrepot":
			return "warehouse"
		"loge":
			return "lodge"
		"temple":
			return "temple"
	return "house"


func building_xform(b: Dictionary) -> Transform3D:
	var size: int = Defs.B[b["type"]]["size"]
	var pos := WorldMap.footprint_center(b["i"], b["j"], size)
	var rot := 0.0
	var s := 1.0
	if b["type"] == "maison":
		rot = (b["id"] % 4) * PI * 0.5
		s = 0.94 + ((b["id"] * 31) % 10) * 0.012
	elif b["type"] == "briqueterie" or b["type"] == "puits" or b["type"] == "loge":
		rot = ((b["id"] * 3) % 4) * PI * 0.5
	elif b["type"] == "ferme" and Models.is_model(meshes.get("farm")):
		# La scierie fait une case de large : on la grandit pour remplir les 2 x 2 cases de la ferme.
		rot = ((b["id"] * 3) % 4) * PI * 0.5
		s = 1.6
	return Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(s, s, s)), pos)


func _buildings() -> void:
	for g in groups:
		g.queue_free()
	groups.clear()
	growing.clear()
	kilns.clear()
	var lists := {}
	var pending := {}
	for b: Dictionary in sim.buildings:
		var key := mesh_key(b)
		if not lists.has(key):
			lists[key] = []
			pending[key] = []
		var xf := building_xform(b)
		lists[key].append(xf)
		pending[key].append(b["ready_at"])
		if b["type"] == "briqueterie" and Sim.ready(b):
			kilns.append(xf.origin)
		if b["type"] == "temple":
			temple_pos = xf.origin
	for key: String in lists:
		var xf: Array[Transform3D] = []
		xf.assign(lists[key])
		var mmi := _multi(meshes[key], xf)
		groups.append(mmi)
		for n in xf.size():
			var ready_at: float = pending[key][n]
			if ready_at > 0.0:
				growing.append([mmi.multimesh, n, xf[n], ready_at])
	_ruins()


## Les bâtiments tombés laissent des ruines : un sol de poussière, des blocs épars, un pan de mur.
func _ruins() -> void:
	if ruin_models:
		ruin_models.queue_free()
		ruin_models = null
	if sim.ruins.is_empty():
		ruins_mi.mesh = null
		return
	# Une maison tombée devient la ruine modélisée (planche), les plus grands bâtiments des blocs épars.
	var model := Models.mesh("ruine", "ruine")
	var xforms: Array[Transform3D] = []
	var drawn := 0
	var st := Geo.begin()
	var bricks := [Geo.col("#c98d5e"), Geo.col("#a8724b"), Geo.col("#e2cdaa"), Geo.col("#b98a63")]
	for r: Dictionary in sim.ruins:
		var size: int = Defs.B[r["type"]]["size"]
		var c := WorldMap.footprint_center(r["i"], r["j"], size)
		var w := size * Defs.CELL
		var rng := RandomNumberGenerator.new()
		rng.seed = r["i"] * 92821 + r["j"] * 31 + size
		if model and size == 1:
			xforms.append(Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5), c))
			continue
		drawn += 1
		Geo.box(st, c + Vector3(0, 0.02, 0), Vector3(w * 0.82, 0.05, w * 0.82), Geo.col("#bfa27f"), 0.3, rng.randf() * 0.3)
		for k in 5 + size * 3:
			var o := Vector3(rng.randf_range(-0.36, 0.36) * w, 0, rng.randf_range(-0.36, 0.36) * w)
			var sz := Vector3(rng.randf_range(0.25, 0.55), rng.randf_range(0.12, 0.3), rng.randf_range(0.2, 0.45))
			Geo.box(st, c + o + Vector3(0, sz.y * 0.5, 0), sz, bricks[rng.randi() % bricks.size()], 0.06, rng.randf() * TAU)
		var stub := Vector3(rng.randf_range(0.6, 1.0) * w * 0.5, rng.randf_range(0.45, 0.8), 0.18)
		var so := Vector3(rng.randf_range(-0.2, 0.2) * w, 0, rng.randf_range(-0.2, 0.2) * w)
		Geo.box(st, c + so + Vector3(0, stub.y * 0.5, 0), stub, bricks[0], 0.05, rng.randf() * TAU)
	ruins_mi.mesh = st.commit() if drawn > 0 else null
	if not xforms.is_empty():
		ruin_models = _multi(model, xforms)


func _tower() -> void:
	tower = Tower.new(sim.floors)
	var model := Models.tower_body(tower)
	tower_body.mesh = model if model else tower.build_body()
	tower_body.material_override = null if model else mat
	site_wall.mesh = tower.build_site_wall()
	site_wall.position = Vector3(0, tower.top_y(), 0)
	var chantier := Models.mesh("tower", "chantier") if model else null
	scaffold.mesh = chantier if chantier else tower.build_scaffold()
	scaffold.material_override = null if chantier else mat
	scaffold.position = Vector3(0, tower.top_y(), 0)


func _shadows() -> void:
	for c in shadow_root.get_children():
		c.queue_free()
	var squares := []
	var rounds := []
	for b: Dictionary in sim.buildings:
		var xf := building_xform(b)
		var p := xf.origin
		var rot := xf.basis.get_euler().y
		match mesh_key(b):
			"house":
				squares.append(Shadows.entry(p, Vector2(1.95, 1.75), rot, 1.35, 0.9, 0.8))
			"house_white":
				squares.append(Shadows.entry(p, Vector2(1.95, 1.75), rot, 1.35, 0.9, 0.8))
			"house_tall":
				squares.append(Shadows.entry(p, Vector2(2.1, 1.95), rot, 2.0, 0.9, 0.8))
			"farm":
				if Models.is_model(meshes.get("farm")):
					squares.append(Shadows.entry(p, Vector2(3.3, 3.3), rot, 1.4, 0.9, 0.6))
				else:
					squares.append(Shadows.entry(p + Vector3(1.5, 0, -1.6), Vector2(1.5, 1.3), 0.0, 0.9, 0.9, 0.7))
			"kiln":
				rounds.append(Shadows.entry(p, Vector2(2.3, 2.3), 0.0, 1.7, 0.35, 0.75))
			"well":
				rounds.append(Shadows.entry(p, Vector2(1.6, 1.6), 0.0, 1.2, 0.5, 0.5))
			"mine":
				rounds.append(Shadows.entry(p, Vector2(2.4, 2.4), 0.0, 1.0, 0.5, 0.7))
			"granary":
				rounds.append(Shadows.entry(p, Vector2(4.6, 4.6), 0.0, 3.0, 0.45, 0.8))
			"warehouse":
				squares.append(Shadows.entry(p + Vector3(0, 0, -0.5), Vector2(4.5, 2.9), 0.0, 1.7, 0.9, 0.8))
			"lodge":
				squares.append(Shadows.entry(p, Vector2(1.7, 1.5), rot, 1.1, 0.9, 0.7))
			"temple":
				squares.append(Shadows.entry(p, Vector2(5.6, 5.6), 0.0, 3.0, 0.5, 0.8))
	rounds.append(Shadows.entry(Vector3.ZERO, Vector2.ONE * (Tower.R0 + 0.5) * 2.0, 0.0, tower.top_y() + 1.0, 0.6, 0.85))
	if not squares.is_empty():
		shadow_root.add_child(Shadows.make_multimesh(squares, Shadows.make_material(true)))
	shadow_root.add_child(Shadows.make_multimesh(rounds, Shadows.make_material(false)))


# --- Grille de construction et curseur -------------------------------------------------

func _overlay() -> void:
	overlay_img = Image.create(Defs.N, Defs.N, false, Image.FORMAT_RGBA8)
	overlay_tex = ImageTexture.create_from_image(overlay_img)
	var plane := PlaneMesh.new()
	plane.size = Vector2(Defs.N * Defs.CELL, Defs.N * Defs.CELL)
	overlay = MeshInstance3D.new()
	overlay.mesh = plane
	overlay.position = (WorldMap.cell_center(0, 0) + WorldMap.cell_center(Defs.N - 1, Defs.N - 1)) * 0.5 + Vector3(0, 0.07, 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grid.gdshader")
	m.set_shader_parameter("cells", overlay_tex)
	m.set_shader_parameter("cell", Defs.CELL)
	m.set_shader_parameter("center", float(Defs.CENTER))
	m.set_shader_parameter("n", float(Defs.N))
	overlay.material_override = m
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.visible = false
	add_child(overlay)


## Montre la grille pour un type de bâtiment (vert là où il peut aller), ou pour ouvrir une parcelle.
func show_grid(type: String) -> void:
	overlay.visible = type != ""
	if type == "":
		cursor.visible = false
		return
	for j in Defs.N:
		for i in Defs.N:
			var c := Color(0, 0, 0, 0)
			if not sim.map.is_open(i, j):
				c = Color(0.25, 0.2, 0.18, 0.35) if type != "parcelle" else Color(1.0, 0.85, 0.4, 0.22)
			elif type != "parcelle":
				var ok := _cell_ok(type, i, j) if Defs.B[type]["size"] > 1 else sim.map.check_place(type, i, j) == ""
				if ok:
					c = Color(0.44, 0.89, 0.7, 0.3)
			overlay_img.set_pixel(i, j, c)
	overlay_tex.update(overlay_img)


## Pour un bâtiment de 2 x 2 : la case peut-elle en faire partie ?
func _cell_ok(type: String, i: int, j: int) -> bool:
	for dj in [-1, 0]:
		for di in [-1, 0]:
			if sim.map.check_place(type, i + di, j + dj) == "":
				return true
	return false


func _cursor() -> void:
	cursor_mat = StandardMaterial3D.new()
	cursor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cursor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cursor_mat.albedo_color = Color(0.44, 0.89, 0.7, 0.5)
	var box := BoxMesh.new()
	box.size = Vector3(1, 0.12, 1)
	cursor = MeshInstance3D.new()
	cursor.mesh = box
	cursor.material_override = cursor_mat
	cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cursor.visible = false
	add_child(cursor)


## Place le curseur sur l'emprise d'un bâtiment (ou d'une parcelle), jade ou braise.
func show_cursor(center: Vector3, size_cells: Vector2, ok: bool) -> void:
	cursor.visible = true
	cursor.position = center + Vector3(0, 0.1, 0)
	cursor.scale = Vector3(size_cells.x * Defs.CELL - 0.15, 1, size_cells.y * Defs.CELL - 0.15)
	cursor_mat.albedo_color = Color(0.44, 0.89, 0.7, 0.5) if ok else Color(1.0, 0.5, 0.28, 0.5)


func set_shadows(on: bool) -> void:
	shadow_root.visible = on
