class_name Life
extends Node3D
## Les petits détails qui font vivre la scène : oiseaux, barques, lanternes du quai
## et leurs reflets, fanions, rayons de soleil. Tout est approximatif et léger.

const BIRDS := 16
const BOATS := 5
const WIND := Vector3(0.958, 0, 0.287)   ## même vent que la fumée des fours

var t := 0.0
var birds_node: MultiMeshInstance3D
var birds_mm: MultiMesh
var b_ang := PackedFloat32Array()
var b_rad := PackedFloat32Array()
var b_h := PackedFloat32Array()
var b_speed := PackedFloat32Array()
var b_ph := PackedFloat32Array()

var boats_mm: MultiMesh
var streaks_mm: MultiMesh
var boat_x := PackedFloat32Array()
var boat_v := PackedFloat32Array()
var boat_lane := PackedFloat32Array()
var boat_ph := PackedFloat32Array()
var fixed_streaks := 0

var rays_mat: ShaderMaterial
var rng := RandomNumberGenerator.new()


func build(city: City, tower: Tower, city_mat: ShaderMaterial) -> void:
	rng.seed = 21
	_birds()
	_river(city_mat)
	_flags(city, tower)
	_rays()
	_process(0.0)


func update_day(night: float, sun_color: Color) -> void:
	birds_node.visible = night < 0.6
	rays_mat.set_shader_parameter("color", sun_color)


func _process(delta: float) -> void:
	t += delta
	for i in BIRDS:
		b_ang[i] += b_speed[i] * delta
		var a := b_ang[i]
		var r := b_rad[i] + sin(t * 0.3 + b_ph[i]) * 1.5
		var p := Vector3(cos(a) * r, b_h[i] + sin(t * 0.5 + b_ph[i]) * 0.8, sin(a) * r)
		var fwd := Vector3(-sin(a), 0, cos(a)) * signf(b_speed[i])
		birds_mm.set_instance_transform(i, Transform3D(Basis.looking_at(fwd, Vector3.UP), p))
	for i in BOATS:
		boat_x[i] += boat_v[i] * delta
		if boat_x[i] > 70.0:
			boat_x[i] -= 140.0
		elif boat_x[i] < -70.0:
			boat_x[i] += 140.0
		var x := boat_x[i]
		var slope := 0.18 * cos(x * 0.06) - 0.15
		var fwd := Vector3(1, 0, slope).normalized() * signf(boat_v[i])
		var p := Vector3(x, -0.2 + sin(t * 1.4 + boat_ph[i]) * 0.025, City.river_z(x) + boat_lane[i])
		var basis := Basis(Vector3.UP, atan2(fwd.x, fwd.z)) * Basis(Vector3.FORWARD, sin(t * 1.1 + boat_ph[i]) * 0.04)
		boats_mm.set_instance_transform(i, Transform3D(basis, p))
		var lamp := p + basis * Vector3(0, 0, -0.85)
		streaks_mm.set_instance_transform(fixed_streaks + i, Transform3D(Basis(), Vector3(lamp.x, -0.1, lamp.z)))


func _multi(mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-150, -2, -150), Vector3(300, 120, 300))
	add_child(mmi)
	return mmi


func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


# --- Oiseaux : deux groupes qui tournent autour de la tour en sens contraires ------

func _birds() -> void:
	var st := Geo.begin()
	var dark := Geo.col("#151214")
	Geo.box(st, Vector3(0, 0, 0), Vector3(0.09, 0.07, 0.36), dark)
	for s in [-1.0, 1.0]:
		var root_front := Vector3(s * 0.04, 0, -0.1)
		var root_back := Vector3(s * 0.04, 0, 0.1)
		var tip := Vector3(s * 0.55, 0.02, 0.08)
		Geo.tri(st, root_front, root_back, tip, dark, Vector3.UP)
	birds_node = _multi(st.commit(), _shader("res://shaders/bird.gdshader"), BIRDS)
	birds_mm = birds_node.multimesh
	for i in BIRDS:
		var group := i % 2
		b_ang.append(rng.randf() * 0.7 + group * PI)
		b_rad.append((15.0 if group == 0 else 25.0) + rng.randf_range(-2.0, 2.0))
		b_h.append((25.0 if group == 0 else 19.0) + rng.randf_range(-1.5, 1.5))
		b_speed.append((0.15 if group == 0 else -0.1) * rng.randf_range(0.95, 1.05))
		b_ph.append(rng.randf() * TAU)
		birds_mm.set_instance_custom_data(i, Color(b_ph[i], 0, 0, 0))


# --- Fleuve : barques, lanternes du quai et reflets ---------------------------------

func _boat_mesh() -> ArrayMesh:
	var st := Geo.begin()
	Geo.box(st, Vector3(0, 0.14, 0), Vector3(0.6, 0.26, 2.0), Geo.col("#7a5233"), 0.12, 0.0, Geo.col("#9a6c40"))
	Geo.box(st, Vector3(0, 0.3, 0.95), Vector3(0.36, 0.2, 0.3), Geo.col("#7a5233"), 0.08)
	Geo.box(st, Vector3(0, 0.3, -0.95), Vector3(0.36, 0.2, 0.3), Geo.col("#7a5233"), 0.08)
	Geo.cylinder(st, Vector3(0, 0.25, 0.2), 0.03, 0.025, 1.4, 5, Geo.col(Buildings.WOOD))
	var sail := Geo.col("#f2ead8")
	var a := Vector3(0, 1.62, 0.2)
	var b := Vector3(0, 0.45, 0.2)
	var c := Vector3(0, 0.5, -0.7)
	Geo.tri(st, a, b, c, sail, Vector3.RIGHT)
	Geo.tri(st, a, b, c, sail, Vector3.LEFT)
	Geo.cylinder(st, Vector3(0, 0.27, -0.45), 0.1, 0.05, 0.28, 6, Geo.col("#c99a4a"))
	Geo.sphere(st, Vector3(0, 0.62, -0.45), 0.07, 3, 6, Geo.col("#b07850"))
	Geo.box(st, Vector3(0, 0.5, -0.85), Vector3(0.1, 0.12, 0.1), Geo.lamp("#ffb35a", 0.0))
	return st.commit()


func _river(city_mat: ShaderMaterial) -> void:
	# Lanternes du quai, côté ville, et quelques-unes en face.
	var st := Geo.begin()
	var spots: Array[Vector3] = []
	var x := -38.0
	while x < 38.0:
		spots.append(Vector3(x, 0, City.river_z(x) - 5.0))
		if rng.randf() < 0.4:
			spots.append(Vector3(x + 3.0, 0, City.river_z(x + 3.0) + 5.0))
		x += 6.5
	for p in spots:
		Geo.cylinder(st, p, 0.06, 0.05, 1.0, 5, Geo.col(Buildings.WOOD))
		Geo.box(st, p + Vector3(0, 1.08, 0), Vector3(0.16, 0.18, 0.16), Geo.lamp("#ffb35a", 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = city_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	boats_mm = _multi(_boat_mesh(), city_mat, BOATS).multimesh
	for i in BOATS:
		boat_x.append(rng.randf_range(-60.0, 60.0))
		boat_v.append(rng.randf_range(0.5, 0.9) * (1.0 if i % 2 == 0 else -1.0))
		boat_lane.append(-1.6 if i % 2 == 0 else 1.6)
		boat_ph.append(rng.randf() * TAU)

	# Reflets : une traînée par lanterne, plus une par barque.
	fixed_streaks = spots.size()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	streaks_mm = _multi(plane, _shader("res://shaders/streak.gdshader"), fixed_streaks + BOATS).multimesh
	for i in fixed_streaks:
		var p := spots[i]
		streaks_mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, -0.1, p.z)))
		streaks_mm.set_instance_custom_data(i, Color(rng.randf_range(4.0, 6.0), 0.55, rng.randf_range(0.7, 1.0), 0))
	for i in BOATS:
		streaks_mm.set_instance_custom_data(fixed_streaks + i, Color(3.0, 0.4, 0.8, 0))


# --- Fanions au sommet de la tour et sur le temple ---------------------------------

func _flags(city: City, tower: Tower) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	var y := tower.top_y()
	var r := tower.radius_at(y) + 0.3
	var cols := ["#2a62b5", "#e3b54d", "#b9633d", "#2a62b5", "#e3b54d"]
	var poles := [0, 2, 5, 7, 9]
	for n in poles.size():
		var a := TAU * float(poles[n]) / 10.0
		_flag(st, Vector3(cos(a) * r, y + 2.2, sin(a) * r), 1.0, 1.5, 0.5, cols[n])
	var rot := Basis(Vector3.UP, PI * 0.5)
	for lx in [-1.05, 1.05]:
		_flag(st, city.temple_pos + rot * Vector3(lx, 2.5, 0.55), 1.1, 0.9, 0.32, "#2a62b5")
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _shader("res://shaders/flag.gdshader")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _flag(st: SurfaceTool, base: Vector3, mast: float, length: float, height: float, hex: String) -> void:
	st.set_uv(Vector2.ZERO)
	Geo.cylinder(st, base, 0.035, 0.03, mast, 5, Geo.col(Buildings.WOOD))
	var top := base + Vector3(0, mast - 0.02, 0)
	var normal := Vector3(-WIND.z, 0, WIND.x)
	var col := Geo.col(hex)
	var seg := 6
	for k in seg:
		var u0 := float(k) / seg
		var u1 := float(k + 1) / seg
		var t0 := top + WIND * u0 * length
		var t1 := top + WIND * u1 * length
		var b0 := t0 - Vector3(0, height * (1.0 - u0), 0)
		var b1 := t1 - Vector3(0, height * (1.0 - u1), 0)
		for v: Array in [[t0, u0], [t1, u1], [b1, u1], [t0, u0], [b1, u1], [b0, u0]]:
			st.set_uv(Vector2(v[1], 0))
			st.set_color(col)
			st.set_normal(normal)
			st.add_vertex(v[0])


# --- Rayons de soleil ---------------------------------------------------------------

func _rays() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	rays_mat = _shader("res://shaders/sunray.gdshader")
	var count := 7
	var mm := _multi(plane, rays_mat, count).multimesh
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(8.0, 34.0)
		mm.set_instance_transform(i, Transform3D(Basis(), p))
		mm.set_instance_custom_data(i, Color(rng.randf_range(50.0, 80.0), rng.randf_range(3.0, 7.0), rng.randf_range(0.5, 1.0), 0))
