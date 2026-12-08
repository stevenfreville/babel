class_name KingdomView
extends Node3D
## Le royaume à l'écran, tel que l'appli l'envoie (draw_state) : l'île, le ruisseau, les bâtiments, les
## chantiers qui montent, les ruines, la tour et son étage en chantier, les ombres, et la grille de pose.
## Aucune règle ici : tout vient de l'état reçu. Chaque partie n'est refaite que si elle a changé.

signal rebuilt          ## bâtiments redessinés (la fumée des fours suit)
signal tower_changed    ## la tour a changé de hauteur
signal island_changed   ## l'île a grandi

const CELL := KingdomMap.CELL
## Un chantier passe par trois étapes à égalité de focus : fondations, murs, toit.
const SITE_STAGES := 3
## À l'étape des murs, le modèle est coupé à cette part de sa hauteur : le toit n'est pas encore là.
const WALLS_CUT := 0.55

var map := KingdomMap.new()
var mat: ShaderMaterial
var water_mat: ShaderMaterial
var meshes := {}
var island: Island
var tower := Tower.new(1)
var floor_site := -1.0          ## avancée de l'étage en chantier, -1 s'il n'y en a pas
var kilns: Array[Vector3] = []
var bank_points := PackedVector3Array()
var centers := {}               ## id du bâtiment -> centre, pour la poussière des calamités
var tops := {}                  ## id du bâtiment -> hauteur de son toit, pour les flèches d'amélioration
var placing_size := 0           ## côté du bâtiment en cours de pose, 0 hors pose

var _ground: MeshInstance3D
var _skirt: MeshInstance3D
var _falls: MeshInstance3D
var _water: MeshInstance3D
var _deco: Node3D               ## palmiers et leurs ombres
var _tower_body: MeshInstance3D
var _site_wall: MeshInstance3D
var _scaffold: MeshInstance3D
var _groups: Array[Node] = []
var _pads: MeshInstance3D       ## terre battue sous les chantiers
var _ruins: MeshInstance3D
var _ruin_models: MultiMeshInstance3D
var _shadows: Node3D
var _overlay: MeshInstance3D
var _overlay_mat: ShaderMaterial
var _cursor: MeshInstance3D
var _cursor_mat: StandardMaterial3D
var _cursor_frame: MeshInstance3D   ## filet doré autour de la case choisie
var _ghost: MeshInstance3D          ## le bâtiment en transparence sur la case choisie
var _ghost_mat: StandardMaterial3D
var _marks: Array[Dictionary] = []  ## flèches d'amélioration : sprite, case d'origine, position de repos
var _mark_tex: Texture2D
var _cols := {}

var _shown_ground := ""
var _shown_buildings := ""
var _shown_floors := -1


func setup(city_mat: ShaderMaterial, p_water: ShaderMaterial) -> void:
	mat = city_mat
	water_mat = p_water
	meshes = {
		"house": Buildings.house(false), "house_white": Buildings.house(true), "house_tall": Buildings.house_tall(),
		"farm": Buildings.farm(), "kiln": Buildings.brickworks(), "mine": Buildings.copper_mine(),
		"warehouse": Buildings.warehouse(), "temple": Buildings.temple(), "palm": Buildings.palm(),
	}
	# Les modèles 3D quand ils existent (les mêmes que l'ancien jeu), sinon les formes en code.
	for key: String in MapView.MODELS:
		for src: Array in MapView.MODELS[key]:
			var m := Models.mesh(src[0], src[1])
			if m:
				meshes[key] = m
				break
	island = Island.new(map)
	# Une place ronde en terre battue claire autour de la tour.
	var st := Geo.begin()
	var half := (2 + 0.5) * CELL - 0.1
	Geo.cylinder(st, Vector3(0, -0.06, 0), half + 0.3, half + 0.3, 0.09, 64, Geo.col("#e6d8bd"), true)
	_add(st.commit(), false)
	_tower_body = _add(null, true)
	_site_wall = _add(null, false)
	_scaffold = _add(null, false)
	_pads = _add(null, false)
	_ruins = _add(null, false)
	_shadows = Node3D.new()
	add_child(_shadows)
	_make_overlay()
	_make_cursor()


func _add(mesh: Mesh, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Dessine l'état reçu de l'appli (voir CitySnapshot dans app/src/city/snapshot.ts).
func draw_state(d: Dictionary) -> void:
	var ground_key := "%s:%s:%s" % [d.get("seed", 0), d.get("radius", 5), JSON.stringify(d.get("creek", {}))]
	if ground_key != _shown_ground:
		_shown_ground = ground_key
		map.load_from(d)
		_island()
		island_changed.emit()
	var list: Array = d.get("buildings", [])
	var key := JSON.stringify(list)
	if key != _shown_buildings:
		_shown_buildings = key
		_buildings(list)
		_shadows_all(list)
		rebuilt.emit()
	var floors := int(d.get("floors", 0)) + 1   # l'étage 0, le socle, est toujours là
	var site = d.get("floorSite", null)
	floor_site = float(site) if site != null else -1.0
	if floors != _shown_floors:
		_shown_floors = floors
		_tower(floors)
		_shadows_all(list)
		tower_changed.emit()
	_site_wall.visible = floor_site >= 0.0
	_scaffold.visible = floor_site >= 0.0
	_site_wall.scale = Vector3(1, maxf(floor_site, 0.03), 1)


# --- L'île ---------------------------------------------------------------------------------

func _island() -> void:
	island.radius = island.compute_radius()
	_cols.clear()
	for mi in [_ground, _skirt, _falls, _water]:
		if mi:
			mi.queue_free()
	if _deco:
		_deco.queue_free()
	_ground = _add(island.top_mesh(_color_at), false)
	_skirt = _add(island.skirt_mesh(), false)
	_falls = _add(island.fall_mesh(), false)
	var fall_mat := ShaderMaterial.new()
	fall_mat.shader = load("res://shaders/waterfall.gdshader")
	_falls.material_override = fall_mat
	_water = _make_water()
	_deco = Node3D.new()
	add_child(_deco)
	_palms()


## Une herbe tendre, de la terre battue autour de la tour, plus vert le long du ruisseau.
func _cell_color(i: int, j: int) -> Color:
	var p := KingdomMap.cell_center(i, j)
	var c := Color("#c4c493")
	c = c.lerp(Color("#e2cfa6"), (1.0 - smoothstep(6.5, 10.0, Vector2(p.x, p.z).length())) * 0.55)
	var wave := sin(p.x * 0.11 + 1.3) * sin(p.z * 0.13 - 0.7) * 0.5 + 0.5
	return c.darkened(wave * 0.05)


func _cell_col(i: int, j: int) -> Color:
	var k := Vector2i(i, j)
	if not _cols.has(k):
		_cols[k] = _cell_color(i, j)
	return _cols[k]


func _color_at(p: Vector3) -> Color:
	var u := p.x / CELL
	var v := p.z / CELL
	var i := floori(u)
	var j := floori(v)
	var fu := u - i
	var fv := v - j
	var c := _cell_col(i, j).lerp(_cell_col(i + 1, j), fu).lerp(_cell_col(i, j + 1).lerp(_cell_col(i + 1, j + 1), fu), fv)
	var off := absf(map.river_offset(p))
	var h := KingdomMap.CREEK_HALF
	c = c.lerp(Color("#a9bf68"), (1.0 - smoothstep(h + 0.6, h + 3.5, off)) * 0.8)
	c = c.lerp(Color("#8a9d55"), 1.0 - smoothstep(h + 0.05, h + 0.6, off))
	c.a = 1.0
	return c


## L'eau du ruisseau, coupée net au bord de l'île où la cascade commence.
func _make_water() -> MeshInstance3D:
	var st := Geo.begin()
	var w := KingdomMap.CREEK_HALF
	var down := Vector3(0, -0.12, 0)
	var reach := island.radius + 8.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var s := -reach
	bank_points.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 5
	while s <= reach:
		var c := map.river_point(s)
		var n := map.river_normal(s)
		var l := c - n * w + down
		var r := c + n * w + down
		if s > -reach and island.inside((prev_l + prev_r + l + r) * 0.25, -2.0):
			Geo.quad(st, island.clamp_in(prev_l, 0.15), island.clamp_in(l, 0.15), island.clamp_in(r, 0.15),
					island.clamp_in(prev_r, 0.15), Color.WHITE, Vector3.UP)
			if rng.randf() < 0.3:
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				bank_points.append(c + n * side * rng.randf_range(w + 0.6, w + 2.5) + Vector3(0, rng.randf_range(0.3, 1.6), 0))
		prev_l = l
		prev_r = r
		s += 0.5
	var mi := _add(st.commit(), false)
	mi.material_override = water_mat
	return mi


## Ligne du ruisseau sur l'île, pour les lanternes.
func river_points() -> PackedVector3Array:
	var kept := PackedVector3Array()
	for p in map.river_line(island.radius + 8.0):
		if island.inside(p, 2.0):
			kept.append(p)
	return kept


## Des palmiers au bord de l'île, hors de la zone constructible et loin de l'eau.
func _palms() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 7
	var xf: Array[Transform3D] = []
	var wanted := 9 + int(island.radius / 6.0)
	for k in 120:
		var a := rng.randf() * TAU
		var p := island.center + Vector3(cos(a), 0, sin(a)) * (island.edge(a) - rng.randf_range(0.9, 1.7))
		var c := KingdomMap.origin_for(p, 1)
		if map.in_zone(c.x, c.y):
			continue
		if absf(map.river_offset(p)) < KingdomMap.CREEK_HALF + 1.2:
			continue
		var crowded := false
		for o: Transform3D in xf:
			crowded = crowded or o.origin.distance_to(p) < 4.5
		if crowded:
			continue
		var s := rng.randf_range(0.65, 0.9)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))
		if xf.size() >= wanted:
			break
	if xf.is_empty():
		return
	var palms := _multi(meshes["palm"], xf)
	palms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	palms.reparent(_deco)
	var entries := []
	for p in xf:
		var s := p.basis.get_scale().y
		entries.append(Shadows.entry(p.origin, Vector2(2.6, 2.6) * s, 0.0, 2.7 * s, 1.0, 0.5, true))
	_deco.add_child(Shadows.make_multimesh(entries, Shadows.make_material(false)))


# --- Bâtiments -----------------------------------------------------------------------------

## Quelle forme pour quel bâtiment. Les modèles manquants (villa, carrière, palais) prennent
## en attendant des formes de l'ancien jeu.
static func mesh_key(type: String, id: int) -> String:
	match type:
		"house":
			return "house_white" if (id * 7919) % 100 < 30 else "house"
		"sawmill":
			return "farm"
		"brickworks":
			return "kiln"
		"brickHouse":
			return "house_tall"
		"villa":
			return "warehouse"
		"quarry":
			return "mine"
		"palace":
			return "temple"
	return "house"


func _xform(b: Dictionary) -> Transform3D:
	var id := int(b["id"])
	var size := int(b["size"])
	var pos := KingdomMap.footprint_center(int(b["i"]), int(b["j"]), size)
	var key := mesh_key(b["type"], id)
	var rot := 0.0
	var s := 1.0
	match key:
		"house", "house_white", "house_tall":
			rot = (id % 4) * PI * 0.5
			s = 0.94 + ((id * 31) % 10) * 0.012
		"kiln", "farm":
			rot = ((id * 3) % 4) * PI * 0.5
		"mine":
			s = 1.8   # la mine de l'ancien jeu faisait une case : la carrière en fait deux
	return Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(s, s, s)), pos)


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


func _buildings(list: Array) -> void:
	for g in _groups:
		g.queue_free()
	_groups.clear()
	kilns.clear()
	centers.clear()
	tops.clear()
	var lists := {}
	var pads := Geo.begin()
	var any_pad := false
	var ruins: Array = []
	for b: Dictionary in list:
		var xf := _xform(b)
		centers[int(b["id"])] = xf.origin
		var model: Mesh = meshes[mesh_key(b["type"], int(b["id"]))]
		tops[int(b["id"])] = model.get_aabb().end.y * xf.basis.get_scale().y
		match b["state"]:
			"ruin":
				ruins.append(b)
				continue
			"site":
				# Le chantier passe par trois étapes, sur un carré de terre battue, dans son échafaudage :
				# les fondations, les murs (le modèle coupé sous le toit), puis le toit.
				var stage := site_stage(float(b.get("progress", 0.0)))
				var full_h := model.get_aabb().end.y * xf.basis.get_scale().y
				var w := int(b["size"]) * CELL
				Geo.box(pads, xf.origin + Vector3(0, 0.02, 0), Vector3(w * 0.9, 0.05, w * 0.9), Geo.col("#d9c49e"), 0.2)
				any_pad = true
				if stage == 0:
					_footing_at(pads, xf.origin, w, int(b["id"]))
					_scaffold_at(pads, xf.origin, w * 0.84, maxf(full_h * 0.5, 1.0))
					tops[int(b["id"])] = maxf(full_h * 0.5, 1.0)
					continue
				_scaffold_at(pads, xf.origin, w * 0.84, maxf(full_h * 1.04, 1.6))
				if stage == 1:
					var cut := Models.cut(model, WALLS_CUT)
					if cut:
						model = cut
					else:
						xf = Transform3D(xf.basis.scaled(Vector3(1, WALLS_CUT, 1)), xf.origin)
			_:
				if b["type"] == "brickworks":
					kilns.append(xf.origin)
		var key := str(model.get_instance_id())
		if not lists.has(key):
			lists[key] = {"mesh": model, "xf": []}
		lists[key]["xf"].append(xf)
	for key: String in lists:
		var xf: Array[Transform3D] = []
		xf.assign(lists[key]["xf"])
		_groups.append(_multi(lists[key]["mesh"], xf))
	_pads.mesh = pads.commit() if any_pad else null
	_draw_ruins(ruins)


## L'étape d'un chantier selon son avancée : 0 les fondations, 1 les murs, 2 le toit.
static func site_stage(progress: float) -> int:
	return clampi(int(clampf(progress, 0.0, 1.0) * SITE_STAGES), 0, SITE_STAGES - 1)


## Les fondations d'un chantier : un muret de pierre au ras du sol, une pile de planches et une de briques.
func _footing_at(st: SurfaceTool, c: Vector3, w: float, id: int) -> void:
	var stone := Geo.col("#cbb796")
	var o := w * 0.36
	var t := 0.16
	var h := 0.24
	for s: float in [-1.0, 1.0]:
		Geo.box(st, c + Vector3(0, h * 0.5, s * o), Vector3(o * 2.0 + t, h, t), stone, 0.04)
		Geo.box(st, c + Vector3(s * o, h * 0.5, 0), Vector3(t, h, o * 2.0 - t), stone, 0.04)
	var side := 1.0 if id % 2 == 0 else -1.0
	var planks := c + Vector3(side * o * 0.35, 0, -o * 0.3)
	for k in 3:
		Geo.box(st, planks + Vector3(0, 0.06 + k * 0.1, 0), Vector3(w * 0.32, 0.08, 0.16), Geo.col("#b88550"), 0.02, 0.1 * k)
	var bricks := c + Vector3(-side * o * 0.35, 0, o * 0.3)
	for k in 2:
		Geo.box(st, bricks + Vector3(0, 0.08 + k * 0.15, 0), Vector3(0.36 - k * 0.1, 0.14, 0.28 - k * 0.06), Geo.col("#c47a52"), 0.03)


## Un échafaudage de bois autour d'un chantier : quatre poteaux, deux rangs de traverses, un plancher
## à mi-hauteur et une échelle, comme l'icône du chantier (art/ui/planches/planche-v1.jpg).
func _scaffold_at(st: SurfaceTool, c: Vector3, w: float, h: float) -> void:
	var wood := Geo.col("#a8763f")
	var dark := Geo.col("#7d5430")
	var o := w * 0.5
	var t := 0.12
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Geo.box(st, c + Vector3(sx * o, h * 0.5, sz * o), Vector3(t, h, t), wood)
	for y: float in [h * 0.5, h * 0.97]:
		for s: float in [-1.0, 1.0]:
			Geo.box(st, c + Vector3(0, y, s * o), Vector3(w + t, t * 0.75, t * 0.75), dark)
			Geo.box(st, c + Vector3(s * o, y, 0), Vector3(t * 0.75, t * 0.75, w + t), dark)
	Geo.box(st, c + Vector3(0, h * 0.5 + t * 0.55, o + 0.24), Vector3(w + t, 0.07, 0.46), wood)
	var lad := c + Vector3(o + 0.3, 0, -o * 0.35)
	for s: float in [-0.2, 0.2]:
		Geo.box(st, lad + Vector3(0, h * 0.3, s), Vector3(0.07, h * 0.6, 0.07), wood)
	var rungs := int(h * 0.6 / 0.32)
	for r in rungs:
		Geo.box(st, lad + Vector3(0, 0.25 + r * 0.32, 0), Vector3(0.06, 0.06, 0.44), dark)


## Les ruines : la ruine modélisée pour une case, des blocs épars et un pan de mur pour les grands.
func _draw_ruins(ruins: Array) -> void:
	if _ruin_models:
		_ruin_models.queue_free()
		_ruin_models = null
	if ruins.is_empty():
		_ruins.mesh = null
		return
	var model := Models.mesh("ruine", "ruine")
	var xforms: Array[Transform3D] = []
	var drawn := 0
	var st := Geo.begin()
	var bricks := [Geo.col("#c98d5e"), Geo.col("#a8724b"), Geo.col("#e2cdaa"), Geo.col("#b98a63")]
	for r: Dictionary in ruins:
		var size := int(r["size"])
		var c := KingdomMap.footprint_center(int(r["i"]), int(r["j"]), size)
		var w := size * CELL
		var rng := RandomNumberGenerator.new()
		rng.seed = int(r["i"]) * 92821 + int(r["j"]) * 31 + size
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
	_ruins.mesh = st.commit() if drawn > 0 else null
	if not xforms.is_empty():
		_ruin_models = _multi(model, xforms)


# --- La tour -------------------------------------------------------------------------------

func _tower(floors: int) -> void:
	tower = Tower.new(floors)
	var model := Models.tower_body(floors)
	_tower_body.mesh = model if model else tower.build_body()
	_tower_body.material_override = null if model else mat
	_site_wall.mesh = tower.build_site_wall()
	_site_wall.position = Vector3(0, tower.top_y(), 0)
	var chantier := Models.mesh("tower", "chantier") if model else null
	_scaffold.mesh = chantier if chantier else tower.build_scaffold()
	_scaffold.material_override = null if chantier else mat
	_scaffold.position = Vector3(0, tower.top_y(), 0)


# --- Ombres douces -------------------------------------------------------------------------

func _shadows_all(list: Array) -> void:
	for c in _shadows.get_children():
		c.queue_free()
	var squares := []
	var rounds := []
	for b: Dictionary in list:
		if b["state"] == "ruin":
			continue
		var xf := _xform(b)
		var p := xf.origin
		var rot := xf.basis.get_euler().y
		var h := 1.0 if b["state"] == "built" else [0.2, WALLS_CUT, 1.0][site_stage(float(b.get("progress", 0.0)))]
		match mesh_key(b["type"], int(b["id"])):
			"house", "house_white":
				squares.append(Shadows.entry(p, Vector2(1.95, 1.75), rot, 1.35 * h, 0.9, 0.8))
			"house_tall":
				squares.append(Shadows.entry(p, Vector2(2.1, 1.95), rot, 2.0 * h, 0.9, 0.8))
			"farm":
				squares.append(Shadows.entry(p, Vector2(2.1, 2.1), rot, 1.4 * h, 0.9, 0.6))
			"kiln":
				rounds.append(Shadows.entry(p, Vector2(2.3, 2.3), 0.0, 1.7 * h, 0.35, 0.75))
			"mine":
				rounds.append(Shadows.entry(p, Vector2(4.3, 4.3), 0.0, 1.8 * h, 0.5, 0.7))
			"warehouse":
				squares.append(Shadows.entry(p + Vector3(0, 0, -0.5), Vector2(4.5, 2.9), 0.0, 1.7 * h, 0.9, 0.8))
			"temple":
				squares.append(Shadows.entry(p, Vector2(5.6, 5.6), 0.0, 3.0 * h, 0.5, 0.8))
	rounds.append(Shadows.entry(Vector3.ZERO, Vector2.ONE * (Tower.R0 + 0.5) * 2.0, 0.0, tower.top_y() + 1.0, 0.6, 0.85))
	if not squares.is_empty():
		_shadows.add_child(Shadows.make_multimesh(squares, Shadows.make_material(true)))
	_shadows.add_child(Shadows.make_multimesh(rounds, Shadows.make_material(false)))


# --- Grille de pose et curseur -------------------------------------------------------------

func _make_overlay() -> void:
	_overlay = MeshInstance3D.new()
	_overlay_mat = ShaderMaterial.new()
	_overlay_mat.shader = load("res://shaders/zone_grid.gdshader")
	_overlay_mat.set_shader_parameter("cell", CELL)
	_overlay.material_override = _overlay_mat
	_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_overlay.visible = false
	add_child(_overlay)


## Montre la grille : `cells` a une lettre par case du carré de côté 2r + 1 centré sur la tour,
## 'o' là où le bâtiment peut aller, 'x' ailleurs dans la zone, '.' hors zone. size 0 : cache tout.
func show_grid(size: int, r: int, cells: String) -> void:
	placing_size = size
	_overlay.visible = size > 0 and cells != ""
	if not _overlay.visible:
		show_cursor(0, 0, 0, false)
		return
	var n := 2 * r + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j in n:
		for i in n:
			var k := j * n + i
			var ch := cells[k] if k < cells.length() else "."
			var c := Color(0, 0, 0, 0)
			if ch == "o":
				c = Color(0.44, 0.89, 0.7, 0.3)
			elif ch == "x":
				c = Color(0.25, 0.2, 0.18, 0.28)
			img.set_pixel(i, j, c)
	_overlay_mat.set_shader_parameter("cells", ImageTexture.create_from_image(img))
	_overlay_mat.set_shader_parameter("center", float(r))
	_overlay_mat.set_shader_parameter("n", float(n))
	var plane := PlaneMesh.new()
	plane.size = Vector2(n * CELL, n * CELL)
	_overlay.mesh = plane
	_overlay.position = Vector3(0, 0.07, 0)


func _make_cursor() -> void:
	_cursor_mat = StandardMaterial3D.new()
	_cursor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var box := BoxMesh.new()
	box.size = Vector3(1, 0.12, 1)
	_cursor = _plain(box, _cursor_mat)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame_mat.vertex_color_use_as_albedo = true
	_cursor_frame = _plain(null, frame_mat)
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.albedo_color = Color(0.62, 1.0, 0.8, 0.68)
	_ghost_mat.emission_enabled = true
	_ghost_mat.emission = Color(0.12, 0.3, 0.22)
	_ghost = _plain(null, _ghost_mat)


func _plain(mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


## L'emprise d'un bâtiment de côté `size` posé en (i, j) : un filet doré et le bâtiment en
## transparence s'il tient, un filet braise sinon. size 0 : cache tout.
func show_cursor(i: int, j: int, size: int, ok: bool, type := "") -> void:
	var on := size > 0
	_cursor.visible = on
	_cursor_frame.visible = on
	_ghost.visible = on and ok and type != ""
	if not on:
		return
	var c := KingdomMap.footprint_center(i, j, size)
	var w := size * CELL - 0.15
	_cursor.position = c + Vector3(0, 0.1, 0)
	_cursor.scale = Vector3(w, 1, w)
	_cursor_mat.albedo_color = Color(0.55, 1.0, 0.8, 0.45) if ok else Color(1.0, 0.45, 0.25, 0.55)
	var st := Geo.begin()
	Geo.frame(st, Vector3.ZERO, w + 0.1, w + 0.1, 0.22, 0.24, Color(1.0, 0.8, 0.36) if ok else Color(1.0, 0.4, 0.2))
	_cursor_frame.mesh = st.commit()
	_cursor_frame.position = c + Vector3(0, 0.04, 0)
	if _ghost.visible:
		_ghost.mesh = meshes[mesh_key(type, 0)]
		_ghost.transform = _xform({"id": 0, "type": type, "i": i, "j": j, "size": size})


# --- Flèches d'amélioration ----------------------------------------------------------------

## Taille d'une flèche à l'écran : environ 4,5 % de la hauteur (fixed_size compte une unité à la distance 1).
const MARK_PIXEL := 0.0002
## Deux bâtiments voisins à moins de ce nombre de cases n'ont qu'une flèche : sinon elles se chevauchent.
## On peut toujours toucher l'autre bâtiment directement.
const MARK_SPACING := 1.5
## Un toucher à moins de cette part de la hauteur d'écran du centre d'une flèche la touche.
const MARK_TAP := 0.045

## Les flèches dorées au-dessus des bâtiments qu'on peut améliorer : [{id, i, j, size}].
## Elles restent visibles par-dessus tout (pas de test de profondeur) et flottent doucement.
## Une seule par groupe de voisins (MARK_SPACING).
func show_marks(list: Array) -> void:
	for m in _marks:
		(m["sprite"] as Node).queue_free()
	_marks.clear()
	if list.is_empty():
		return
	if _mark_tex == null:
		_mark_tex = load("res://ui/fleche-amelioration.png")
	for b: Dictionary in list:
		var id := int(b["id"])
		var i := int(b["i"])
		var j := int(b["j"])
		var size := int(b["size"])
		var c: Vector3 = centers.get(id, KingdomMap.footprint_center(i, j, size))
		var crowded := false
		for m in _marks:
			var o: Vector3 = m["at"]
			if Vector2(o.x - c.x, o.z - c.z).length() < MARK_SPACING * CELL:
				crowded = true
				break
		if crowded:
			continue
		var s := Sprite3D.new()
		s.texture = _mark_tex
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.no_depth_test = true
		s.fixed_size = true
		s.shaded = false
		s.pixel_size = MARK_PIXEL
		s.render_priority = 10
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var rest := c + Vector3(0, float(tops.get(id, 1.5)) + 0.5, 0)
		s.position = rest
		add_child(s)
		_marks.append({"sprite": s, "i": i, "j": j, "at": c, "rest": rest, "phase": fposmod(id * 0.618, 1.0) * TAU})


## La case d'origine du bâtiment dont la flèche est sous le doigt, ou (-9999, -9999) s'il n'y en a pas.
func mark_at(camera: Camera3D, screen_pos: Vector2) -> Vector2i:
	var h := camera.get_viewport().get_visible_rect().size.y
	var best := MARK_TAP * h
	var out := Vector2i(-9999, -9999)
	for m in _marks:
		var p: Vector3 = (m["sprite"] as Node3D).global_position
		if camera.is_position_behind(p):
			continue
		var d := camera.unproject_position(p).distance_to(screen_pos)
		if d < best:
			best = d
			out = Vector2i(int(m["i"]), int(m["j"]))
	return out


## Le bâtiment fantôme respire doucement, les flèches flottent.
func _process(_delta: float) -> void:
	if _ghost and _ghost.visible:
		_ghost_mat.albedo_color.a = 0.6 + 0.12 * sin(Time.get_ticks_msec() * 0.004)
	if not _marks.is_empty():
		var t := Time.get_ticks_msec() * 0.001
		for m in _marks:
			(m["sprite"] as Node3D).position = (m["rest"] as Vector3) + Vector3(0, 0.18 * sin(t * 2.4 + float(m["phase"])), 0)
