class_name Walkers
extends Node3D
## Les habitants à l'écran, d'après la simulation (« tout ce qu'on voit est vrai ») :
## porteurs qui montent les matériaux, bâtisseurs au sommet, ouvriers entre leur maison
## et leur travail, prêtres vers le temple. Au-delà de MAX figurines, une figurine
## représente plusieurs habitants. Ils marchent entre les bâtiments, par les cases libres.

const MAX := 260
const STRIDE_P := 20
const STRIDE_B := 16
const STRIDE_S := 20
const LANE_UP := 0.2
const LANE_DOWN := 0.8
const Y := 0.04

const ROBES := ["#efe6d3", "#e6d8bb", "#c99a4a", "#b9633d", "#d9c7a0", "#8a9a5b", "#a8743f", "#efe6d3"]
const WORKER_ROBES := ["#d9c7a0", "#c99a4a", "#a8743f", "#e6d8bb"]
const PRIEST_ROBES := ["#2a62b5", "#f4efe4"]

var sim: Sim
var view: MapView
var astar := AStarGrid2D.new()
var rng := RandomNumberGenerator.new()
var t := 0.0
var night := 0.0

var mm_p: MultiMesh
var mm_b: MultiMesh
var mm_s: MultiMesh
var shadow_node: MultiMeshInstance3D
var buf_p := PackedFloat32Array()
var buf_b := PackedFloat32Array()
var buf_s := PackedFloat32Array()

# Un habitant affiché : son rôle, son trajet, où il en est.
var kind := PackedStringArray()    ## "porter", "top", "work", "priest"
var paths: Array[PackedVector3Array] = []
var lens := PackedFloat32Array()
var offs := PackedFloat32Array()
var speeds := PackedFloat32Array()
var phase := PackedFloat32Array()
var side := PackedFloat32Array()
var count := 0

var up_len := 0.0
var down_len := 0.0
var target := {}   ## nombres voulus par rôle, pour savoir quand refaire les trajets
var _check := 0.0


func setup(p_sim: Sim, p_view: MapView, person_mat: Material, brick_mat: Material) -> void:
	sim = p_sim
	view = p_view
	rng.seed = 5
	buf_p.resize(MAX * STRIDE_P)
	buf_b.resize(MAX * STRIDE_B)
	buf_s.resize(MAX * STRIDE_S)
	buf_p.fill(1.0)
	buf_b.fill(1.0)
	buf_s.fill(1.0)
	for i in MAX:
		var o := i * STRIDE_S + 16
		buf_s[o] = 0.45
		buf_s[o + 1] = 1.0
		buf_s[o + 2] = 0.6
		buf_s[o + 3] = 0.0
	mm_p = _make_mm(Buildings.person(), person_mat, true)
	mm_b = _make_mm(Buildings.brick(), brick_mat, false)
	mm_s = _make_mm(Shadows.plane(), Shadows.make_material(false), true)
	shadow_node = get_child(get_child_count() - 1)
	astar.region = Rect2i(0, 0, Defs.N, Defs.N)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	view.rebuilt.connect(_rebuild)
	view.tower_changed.connect(_rebuild)
	_rebuild()


func _make_mm(mesh: Mesh, material: Material, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = MAX
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.custom_aabb = AABB(Vector3(-80, -2, -80), Vector3(160, 120, 160))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm


# --- Qui marche où ------------------------------------------------------------------------

func _wanted() -> Dictionary:
	var site_on := not sim.site_paused and not sim.wavering and sim.site_heads > 0
	var top := mini(sim.site_heads, 20) if site_on else 0
	var porters := clampi(roundi(sim.site_flow / 8.0), 2, 100) if sim.site_flow > 1.0 else 0
	var priests := mini(sim.trained_count(sim.priests), 30)
	var work := mini(roundi(sim.employed), MAX - top - porters - priests)
	return {"top": top, "porter": porters, "priest": priests, "work": maxi(work, 0)}


## Une case libre contre le bâtiment, côté porte si possible.
func _door(b: Dictionary) -> Vector2i:
	var size: int = Defs.B[b["type"]]["size"]
	var tries: Array[Vector2i] = []
	for di in size:
		tries.append(Vector2i(b["i"] + di, b["j"] + size))
	for dj in size:
		tries.append(Vector2i(b["i"] + size, b["j"] + dj))
		tries.append(Vector2i(b["i"] - 1, b["j"] + dj))
	for di in size:
		tries.append(Vector2i(b["i"] + di, b["j"] - 1))
	for c in tries:
		if astar.is_in_boundsv(c) and not astar.is_point_solid(c):
			return c
	return Vector2i(-1, -1)


## Case libre la plus proche du pied de la rampe, devant la tour.
func _foot() -> Vector2i:
	var row := Defs.CENTER + Defs.TOWER_HALF + 1
	for r in 8:
		for c in [Vector2i(Defs.CENTER - r, row), Vector2i(Defs.CENTER + r, row), Vector2i(Defs.CENTER - r, row + 1), Vector2i(Defs.CENTER + r, row + 1)]:
			if astar.is_in_boundsv(c) and not astar.is_point_solid(c):
				return c
	return Vector2i(-1, -1)


func _path(a: Vector2i, b: Vector2i) -> PackedVector3Array:
	var out := PackedVector3Array()
	if a.x < 0 or b.x < 0:
		return out
	for c in astar.get_id_path(a, b):
		out.append(WorldMap.cell_center(c.x, c.y) + Vector3(0, Y, 0))
	return out


func _rebuild() -> void:
	# Obstacles : fleuve, bâtiments, tour.
	for j in Defs.N:
		for i in Defs.N:
			var solid := sim.map.cell_type(i, j) == Defs.T.RIVER or sim.map.occ[WorldMap.idx(i, j)] != -1
			astar.set_point_solid(Vector2i(i, j), solid)
	var tower := view.tower
	up_len = _ramp_len(tower, LANE_UP)
	down_len = _ramp_len(tower, LANE_DOWN)
	target = _wanted()

	var houses: Array = []
	var jobs: Array = []
	var sources: Array = []
	var temple := {}
	for b: Dictionary in sim.buildings:
		if not Sim.ready(b):
			continue
		match b["type"]:
			"maison":
				houses.append(b)
			"temple":
				temple = b
		if Defs.B[b["type"]].has("jobs"):
			jobs.append(b)
		if b["type"] in ["briqueterie", "puits", "entrepot"]:
			sources.append(b)
	if sources.is_empty():
		sources = jobs.duplicate()

	kind.clear()
	paths.clear()
	lens.clear()
	offs.clear()
	speeds.clear()
	phase.clear()
	side.clear()
	count = 0
	var foot := _foot()
	var ramp0 := tower.ramp_point(0.0, LANE_UP)

	for k in target["top"]:
		var r := tower.radius_at(tower.top_y()) - 0.9
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * maxf(r, 0.3)
		_add("top", PackedVector3Array([Vector3(cos(a) * d, tower.top_y() + 0.03, sin(a) * d)]), ["#a8743f", "#efe6d3"][k % 2])
	for k in target["porter"]:
		if sources.is_empty():
			break
		var src: Dictionary = sources[k % sources.size()]
		var p := _path(_door(src), foot)
		p.append(Vector3(ramp0.x, Y, ramp0.z + 0.6))
		if p.size() < 2:
			continue
		_add("porter", p, WORKER_ROBES[rng.randi() % WORKER_ROBES.size()])
	if not temple.is_empty():
		for k in target["priest"]:
			if houses.is_empty():
				break
			var h: Dictionary = houses[rng.randi() % houses.size()]
			var p := _path(_door(h), _door(temple))
			if p.size() >= 2:
				_add("priest", p, PRIEST_ROBES[rng.randi() % 2])
	for k in target["work"]:
		if houses.is_empty() or jobs.is_empty():
			break
		var h: Dictionary = houses[rng.randi() % houses.size()]
		var w: Dictionary = jobs[rng.randi() % jobs.size()]
		var p := _path(_door(h), _door(w))
		if p.size() >= 2:
			_add("work", p, ROBES[rng.randi() % ROBES.size()])
	# Les figurines en trop disparaissent sous le sol.
	for i in range(count, MAX):
		_hide(i)


func _add(role: String, path: PackedVector3Array, robe: String) -> void:
	if count >= MAX:
		return
	var i := count
	count += 1
	kind.append(role)
	paths.append(path)
	var length := 0.0
	for k in path.size() - 1:
		length += path[k].distance_to(path[k + 1])
	lens.append(length)
	offs.append(rng.randf() * 1000.0)
	speeds.append(rng.randf_range(0.7, 1.0))
	phase.append(rng.randf() * TAU)
	side.append(rng.randf_range(-0.5, 0.5))
	var c := Color(robe)
	var o := i * STRIDE_P + 16
	buf_p[o] = c.r
	buf_p[o + 1] = c.g
	buf_p[o + 2] = c.b
	buf_p[o + 3] = 0.0


func _ramp_len(tower: Tower, lane: float) -> float:
	var total := 0.0
	var prev := tower.ramp_point(0.0, lane)
	for k in range(1, 201):
		var p := tower.ramp_point(k / 200.0, lane)
		total += prev.distance_to(p)
		prev = p
	return total


# --- À chaque image ----------------------------------------------------------------------

func _process(delta: float) -> void:
	t += delta
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		if _wanted() != target:
			_rebuild()
	var tower := view.tower
	for i in count:
		match kind[i]:
			"top":
				var h: Vector3 = paths[i][0]
				var ph := phase[i]
				var p := h + Vector3(sin(t * 0.4 + ph) * 0.5, 0, cos(t * 0.31 + ph) * 0.4)
				_place(i, p, Vector3(cos(t * 0.4 + ph), 0, -sin(t * 0.31 + ph)), i % 2 == 0)
			"porter":
				_porter(i, tower)
			_:
				_commuter(i)
	RenderingServer.multimesh_set_buffer(mm_p.get_rid(), buf_p)
	RenderingServer.multimesh_set_buffer(mm_b.get_rid(), buf_b)
	if shadow_node.visible:
		RenderingServer.multimesh_set_buffer(mm_s.get_rid(), buf_s)


func _porter(i: int, tower: Tower) -> void:
	var fwd_len := lens[i]
	var loop := fwd_len * 2.0 + up_len + down_len
	var u := fposmod(offs[i] + t * speeds[i] * 0.9, loop)
	var path := paths[i]
	if u < fwd_len:
		var p := _along(path, u, side[i])
		_place(i, p, _along(path, u + 0.2, side[i]) - p, true)
	elif u < fwd_len + up_len:
		var s := (u - fwd_len) / up_len
		var p := tower.ramp_point(s, LANE_UP)
		_place(i, p, tower.ramp_point(s + 0.004, LANE_UP) - p, true)
	elif u < fwd_len + up_len + down_len:
		var s := 1.0 - (u - fwd_len - up_len) / down_len
		var p := tower.ramp_point(s, LANE_DOWN)
		_place(i, p, tower.ramp_point(s - 0.004, LANE_DOWN) - p, false)
	else:
		var d := fwd_len - (u - fwd_len - up_len - down_len)
		var p := _along(path, d, -side[i])
		_place(i, p, _along(path, d - 0.2, -side[i]) - p, false)


## Aller-retour avec une pause à chaque bout (dans le bâtiment : on ne le voit pas).
func _commuter(i: int) -> void:
	if kind[i] == "work" and night > 0.6:
		_hide(i)
		return
	var length := lens[i]
	var wait := 6.0
	var u := fposmod(offs[i] + t * speeds[i] * 0.8, length * 2.0 + wait * 2.0)
	var path := paths[i]
	if u < wait or (u >= wait + length and u < wait * 2.0 + length):
		_hide(i)
	elif u < wait + length:
		var d := u - wait
		var p := _along(path, d, side[i])
		_place(i, p, _along(path, d + 0.2, side[i]) - p, false)
	else:
		var d := length - (u - wait * 2.0 - length)
		var p := _along(path, d, -side[i])
		_place(i, p, _along(path, d - 0.2, -side[i]) - p, false)


## Point du trajet à la distance d, décalé sur le côté pour que tous ne marchent pas sur la même ligne.
func _along(path: PackedVector3Array, d: float, lateral: float) -> Vector3:
	if path.size() == 1:
		return path[0]
	for k in path.size() - 1:
		var seg := path[k].distance_to(path[k + 1])
		if d <= seg or k == path.size() - 2:
			var dir := (path[k + 1] - path[k]) / maxf(seg, 0.001)
			return path[k].lerp(path[k + 1], clampf(d / maxf(seg, 0.001), 0.0, 1.0)) + Vector3(dir.z, 0, -dir.x) * lateral
		d -= seg
	return path[path.size() - 1]


func _hide(i: int) -> void:
	var o := i * STRIDE_P
	buf_p[o + 7] = -50.0
	o = i * STRIDE_B
	buf_b[o + 7] = -50.0
	o = i * STRIDE_S
	buf_s[o + 7] = -50.0


## Écrit la position d'un habitant (et de sa brique) dans les tampons des MultiMesh.
func _place(i: int, p: Vector3, dir: Vector3, carry: bool) -> void:
	var yaw := atan2(dir.x, dir.z)
	var o := i * STRIDE_S
	buf_s[o] = 0.5
	buf_s[o + 1] = 0.0
	buf_s[o + 2] = 0.0
	buf_s[o + 3] = p.x
	buf_s[o + 4] = 0.0
	buf_s[o + 5] = 1.0
	buf_s[o + 6] = 0.0
	buf_s[o + 7] = p.y + 0.09
	buf_s[o + 8] = 0.0
	buf_s[o + 9] = 0.0
	buf_s[o + 10] = 0.5
	buf_s[o + 11] = p.z
	p.y += absf(sin(t * 9.0 + phase[i])) * 0.04
	var c := cos(yaw)
	var s := sin(yaw)
	o = i * STRIDE_P
	buf_p[o] = c
	buf_p[o + 1] = 0.0
	buf_p[o + 2] = s
	buf_p[o + 3] = p.x
	buf_p[o + 4] = 0.0
	buf_p[o + 5] = 1.0
	buf_p[o + 6] = 0.0
	buf_p[o + 7] = p.y
	buf_p[o + 8] = -s
	buf_p[o + 9] = 0.0
	buf_p[o + 10] = c
	buf_p[o + 11] = p.z
	o = i * STRIDE_B
	buf_b[o] = c
	buf_b[o + 1] = 0.0
	buf_b[o + 2] = s
	buf_b[o + 3] = p.x
	buf_b[o + 4] = 0.0
	buf_b[o + 5] = 1.0
	buf_b[o + 6] = 0.0
	buf_b[o + 7] = p.y + 0.49 if carry else -50.0
	buf_b[o + 8] = -s
	buf_b[o + 9] = 0.0
	buf_b[o + 10] = c
	buf_b[o + 11] = p.z
