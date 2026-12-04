class_name City
extends Node3D
## Le décor : sol, fleuve, champs, place, tour, maisons, temple, fours, grenier et palmiers.
## Les maisons suivent une grille. Une rangée de cases sur quatre reste libre : ce sont les rues.

const CELL := 2.5
const SPAN := 13
const R_MIN := 9.5
const R_MAX := 30.0
const PLAZA_R := 8.6

var tower: Tower
var mat: ShaderMaterial
var rng := RandomNumberGenerator.new()

var temple_pos := Vector3(-16.25, 0, -6.25)
var granary_pos := Vector3(13.75, 0, -6.25)
var kiln_yard := Vector3(3.75, 0, 13.75)
var kilns: Array[Vector3] = []
var brick_path: Array[Vector3] = []     ## chemin des porteurs, du four vers le pied de la rampe
var nodes: Array[Vector3] = []          ## carrefours des rues
var links: Array[PackedInt32Array] = [] ## carrefours voisins
var houses: Array[Vector3] = []
var house_info: Array = []              ## [position, rotation, échelle, échelle en hauteur, type] pour les ombres
var palm_xf: Array[Transform3D] = []
var bank_points := PackedVector3Array() ## berges, pour les lucioles
var brazier := Vector3.ZERO
var house_count := 0


static func river_z(x: float) -> float:
	return 22.0 + 3.0 * sin(x * 0.06) - 0.15 * x


static func river_dist(p: Vector3) -> float:
	return absf(p.z - river_z(p.x))


static func flat_r(p: Vector3) -> float:
	return Vector2(p.x, p.z).length()


func ground_y(p: Vector3) -> float:
	var r := flat_r(p)
	if r < Tower.R0 + 1.5:
		return Tower.BASE_Y
	if r < PLAZA_R:
		return 0.06
	return 0.0


func build(p_tower: Tower, material: ShaderMaterial, water: ShaderMaterial) -> void:
	tower = p_tower
	mat = material
	rng.seed = 2026
	kilns = [kiln_yard + Vector3(-2.4, 0, -0.4), kiln_yard + Vector3(2.4, 0, -0.7), kiln_yard + Vector3(0.3, 0, 2.3)]
	brick_path = [kiln_yard + Vector3(0, 0, 0.6), Vector3(3.75, 0, 8.75), Vector3(1.4, 0.06, 6.9)]
	brazier = temple_pos + Basis(Vector3.UP, PI * 0.5) * Vector3(0.7, 2.75, 0.3)

	_ground()
	_river(water)
	_fields()
	var st := Geo.begin()
	Geo.cylinder(st, Vector3(0, -0.1, 0), PLAZA_R, PLAZA_R, 0.16, 40, Geo.col("#e2cdaa"))
	Geo.cylinder(st, Vector3(0, -0.1, 0), Tower.R0 + 2.3, Tower.R0 + 2.3, 0.17, 40, Geo.col("#cdb08a"))
	_add(st.commit(), Vector3.ZERO, 0.0, false)
	_add(tower.build(), Vector3.ZERO, 0.0)
	_add(Buildings.temple(), temple_pos, PI * 0.5)
	_add(Buildings.granary(), granary_pos, 0.0)
	var kxf: Array[Transform3D] = []
	var krot: Array[float] = [0.4, -0.5, PI]
	for k in kilns.size():
		kxf.append(Transform3D(Basis(Vector3.UP, krot[k]), kilns[k]))
	_multi(Buildings.kiln(), kxf, false)
	_blocks()
	_houses()
	_streets()
	_palms()


func _add(mesh: Mesh, pos: Vector3, rot: float, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation.y = rot
	mi.material_override = mat
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _multi(mesh: Mesh, xforms: Array[Transform3D], random_lamps := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# Couleurs d'instance blanches : sans elles, le rendu Compatibilité lit mal les données propres.
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for n in xforms.size():
		mm.set_instance_transform(n, xforms[n])
		mm.set_instance_color(n, Color.WHITE)
		mm.set_instance_custom_data(n, Color(rng.randf() if random_lamps else 0.0, 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mmi


# --- Sol ---------------------------------------------------------------------

func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 3.0
	var n := 84
	var half := n * step * 0.5
	for j in n + 1:
		for i in n + 1:
			var p := Vector3(-half + i * step, 0, -half + j * step)
			p.y = -0.8 * (1.0 - smoothstep(2.6, 5.2, river_dist(p)))
			st.set_color(_ground_col(p))
			st.add_vertex(p)
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var c := a + n + 1
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(c + 1)
			st.add_index(a)
			st.add_index(c + 1)
			st.add_index(c)
	st.generate_normals()
	_add(st.commit(), Vector3.ZERO, 0.0, false)


func _ground_col(p: Vector3) -> Color:
	var r := flat_r(p)
	var d := river_dist(p)
	var c := Color("#cfae84").lerp(Color("#d8b796"), 1.0 - smoothstep(26.0, 38.0, r))
	c = c.lerp(Color("#93a85c"), (1.0 - smoothstep(5.0, 11.0, d)) * 0.85)
	c = c.lerp(Color("#6f7d4a"), 1.0 - smoothstep(3.5, 5.0, d))
	var wave := sin(p.x * 0.11 + 1.3) * sin(p.z * 0.13 - 0.7) * 0.5 + 0.5
	c = c.darkened(wave * 0.05)
	c.a = 1.0
	return c


func _river(water: ShaderMaterial) -> void:
	var st := Geo.begin()
	var w := 5.2
	var x := -140.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	while x <= 140.0:
		var z := river_z(x)
		var l := Vector3(x, -0.12, z - w)
		var r := Vector3(x, -0.12, z + w)
		if x > -140.0:
			Geo.quad(st, prev_l, l, r, prev_r, Color.WHITE, Vector3.UP)
		prev_l = l
		prev_r = r
		x += 3.0
	var mi := _add(st.commit(), Vector3.ZERO, 0.0, false)
	mi.material_override = water


func _fields() -> void:
	var st := Geo.begin()
	var cols := ["#9db65f", "#b5c26a", "#d3c07a", "#8cab57", "#a9b863"]
	var x0 := -112.0
	while x0 < 112.0:
		var slope := (river_z(x0 + 0.5) - river_z(x0 - 0.5))
		var rot := -atan(slope)
		for side in [-1.0, 1.0]:
			for row in 4:
				if rng.randf() < 0.22:
					continue
				var d := 8.2 + row * 4.3
				var p := Vector3(x0 + rng.randf_range(-0.4, 0.4), 0, river_z(x0) + side * d)
				if flat_r(p) < R_MAX + 7.0:
					continue
				var h := 0.05 + rng.randf() * 0.03
				Geo.box(st, p + Vector3(0, h * 0.5 - 0.02, 0), Vector3(6.2, h, 3.6), Geo.col(cols[rng.randi() % cols.size()]), 0.0, rot)
		x0 += 7.0
	_add(st.commit(), Vector3.ZERO, 0.0, false)


# --- Îlots : un carré de jardin bordé d'un trottoir, entre les rues ---------------

func _blocks() -> void:
	var st := Geo.begin()
	var greens := ["#a4ac6f", "#9ca668", "#acb376"]
	for b in range(-4, 4):
		for a in range(-4, 4):
			var c := Vector3(10.0 * a + 3.75, 0, 10.0 * b + 3.75)
			if flat_r(c) > R_MAX + 4.0:
				continue
			var ok := true
			for corner: Vector3 in [Vector3(-3.7, 0, -3.7), Vector3(3.7, 0, -3.7), Vector3(-3.7, 0, 3.7), Vector3(3.7, 0, 3.7)]:
				var q := c + corner
				if flat_r(q) < PLAZA_R + 0.4 or river_dist(q) < 5.4:
					ok = false
			if not ok:
				continue
			Geo.box(st, c + Vector3(0, 0.01, 0), Vector3(7.5, 0.06, 7.5), Geo.col("#e2c8a4"))
			var inner := Geo.col("#c9a57e") if c.distance_to(kiln_yard) < 1.0 else Geo.col(greens[(a * 7 + b * 3) % 3])
			Geo.box(st, c + Vector3(0, 0.02, 0), Vector3(6.9, 0.07, 6.9), inner)
	_add(st.commit(), Vector3.ZERO, 0.0, false)


# --- Maisons -----------------------------------------------------------------

func _near_path(p: Vector3, margin: float) -> bool:
	var pts: Array[Vector3] = []
	pts.append_array(brick_path)
	pts.append(Vector3(0, 0, Tower.R0))
	for k in pts.size() - 1:
		var a := Vector2(pts[k].x, pts[k].z)
		var b := Vector2(pts[k + 1].x, pts[k + 1].z)
		var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), a, b)
		if q.distance_to(Vector2(p.x, p.z)) < margin:
			return true
	return false


func _houses() -> void:
	var lists: Array = [[], [], []]
	for j in range(-SPAN, SPAN):
		for i in range(-SPAN, SPAN):
			if posmod(i, 4) == 3 or posmod(j, 4) == 3:
				continue
			var c := Vector3((i + 0.5) * CELL, 0, (j + 0.5) * CELL)
			var r := flat_r(c)
			if r < R_MIN or r > R_MAX + 3.0:
				continue
			if river_dist(c) < 6.8:
				continue
			if c.distance_to(temple_pos) < 5.0 or c.distance_to(granary_pos) < 3.9:
				continue
			if c.distance_to(kiln_yard) < 4.2 or _near_path(c, 2.2):
				continue
			var dens := lerpf(0.88, 0.28, clampf((r - R_MIN) / (R_MAX - R_MIN), 0.0, 1.0))
			if r > R_MAX:
				dens *= 0.4
			if rng.randf() > dens:
				continue
			var u := rng.randf()
			var kind := 0
			if u < 0.16:
				kind = 1
			elif u < 0.34:
				kind = 2
			var rot := rng.randi_range(0, 3) * PI * 0.5 + rng.randf_range(-0.05, 0.05)
			var s := rng.randf_range(0.9, 1.06)
			var sy := s * rng.randf_range(0.9, 1.15)
			var pos := c + Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
			var basis := Basis(Vector3.UP, rot).scaled(Vector3(s, sy, s))
			lists[kind].append(Transform3D(basis, pos))
			houses.append(pos)
			house_info.append([pos, rot, s, sy, kind])
	var meshes := [Buildings.house(false), Buildings.house(true), Buildings.house_tall()]
	for k in 3:
		var xf: Array[Transform3D] = []
		xf.assign(lists[k])
		_multi(meshes[k], xf)
	house_count = houses.size()


# --- Rues (pour les passants) ------------------------------------------------

func _streets() -> void:
	var idx := {}
	for b in range(-4, 4):
		for a in range(-4, 4):
			var p := Vector3((4 * a + 3.5) * CELL, 0, (4 * b + 3.5) * CELL)
			var r := flat_r(p)
			if r < PLAZA_R + 0.1 or r > R_MAX + 2.0 or river_dist(p) < 5.5:
				continue
			idx[Vector2i(a, b)] = nodes.size()
			nodes.append(p)
	links.resize(nodes.size())
	for key: Vector2i in idx:
		var list := PackedInt32Array()
		for dv: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var other := key + dv
			if not idx.has(other):
				continue
			var m := (nodes[idx[key]] + nodes[idx[other]]) * 0.5
			if flat_r(m) > PLAZA_R + 0.1 and river_dist(m) > 5.5:
				list.append(idx[other])
		links[idx[key]] = list


func on_street(p: Vector3) -> bool:
	var dx := absf(fposmod(p.x - 8.75 + 5.0, 10.0) - 5.0)
	var dz := absf(fposmod(p.z - 8.75 + 5.0, 10.0) - 5.0)
	return dx < 1.4 or dz < 1.4


# --- Palmiers ----------------------------------------------------------------

func _palm_free(p: Vector3) -> bool:
	var r := flat_r(p)
	if r < PLAZA_R + 1.0:
		return false
	if p.distance_to(kiln_yard) < 4.0 or p.distance_to(temple_pos) < 4.6 or p.distance_to(granary_pos) < 3.0:
		return false
	if _near_path(p, 1.5):
		return false
	if r < R_MAX + 3.0 and on_street(p):
		return false
	for h in houses:
		if absf(h.x - p.x) < 1.6 and absf(h.z - p.z) < 1.6:
			return false
	return true


func _palm_xf(p: Vector3) -> Transform3D:
	var s := rng.randf_range(0.8, 1.25)
	var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.12))
	return Transform3D(tilt * Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p)


func _palms() -> void:
	var xf: Array[Transform3D] = []
	var x := -95.0
	while x < 95.0:
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var p := Vector3(x + rng.randf_range(-1, 1), 0, river_z(x) + side * rng.randf_range(5.6, 9.5))
				if _palm_free(p):
					xf.append(_palm_xf(p))
					if absf(x) < 50.0:
						for k in 3:
							bank_points.append(p + Vector3(rng.randf_range(-2, 2), rng.randf_range(0.3, 1.8), rng.randf_range(-2, 2)))
		x += rng.randf_range(1.8, 3.4)
	var tries := 0
	var placed := 0
	while placed < 18 and tries < 400:
		tries += 1
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(R_MIN, R_MAX + 6.0)
		if river_dist(p) > 6.0 and _palm_free(p):
			xf.append(_palm_xf(p))
			placed += 1
	for corner: Vector3 in [Vector3(-3.4, 0, -3.4), Vector3(3.4, 0, -3.4), Vector3(-3.4, 0, 3.4), Vector3(3.4, 0, 3.4)]:
		xf.append(_palm_xf(temple_pos + corner))
	palm_xf = xf
	_multi(Buildings.palm(), xf, false)
