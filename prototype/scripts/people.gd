class_name People
extends Node3D
## 300 habitants en deux MultiMesh (corps et briques), mis à jour chaque image :
## porteurs entre les fours et le sommet de la rampe, bâtisseurs au sommet, passants dans les rues.

const N_RAMP := 140
const N_TOP := 12
const N_CITY := 148
const LANE_UP := 0.2
const LANE_DOWN := 0.8
const WORKER_SPEED := 0.8
const STRIDE_P := 20   ## 12 nombres pour la position, 4 couleur d'instance (blanc), 4 couleur de robe
const STRIDE_B := 16

const ROBES := ["#efe6d3", "#e6d8bb", "#c99a4a", "#b9633d", "#d9c7a0", "#8a9a5b", "#a8743f", "#efe6d3"]
const WORKER_ROBES := ["#d9c7a0", "#c99a4a", "#a8743f", "#e6d8bb"]
const PRIEST_ROBES := ["#2a62b5", "#f4efe4"]

var tower: Tower
var city: City
var count := N_RAMP + N_TOP + N_CITY
var mm_p: MultiMesh
var mm_b: MultiMesh
var buf_p := PackedFloat32Array()
var buf_b := PackedFloat32Array()
var buf_s := PackedFloat32Array()   ## petites ombres rondes sous les pieds
var mm_s: MultiMesh
var shadow_node: MultiMeshInstance3D
const STRIDE_S := 20
var t := 0.0

var fwd := PackedVector3Array()    ## du four au pied de la rampe
var back := PackedVector3Array()   ## du pied de la rampe au four
var fwd_len := 0.0
var back_len := 0.0
var up_len := 0.0
var down_len := 0.0
var loop_len := 0.0
var w_pos := PackedFloat32Array()

var top_home := PackedVector3Array()

var c_from := PackedInt32Array()
var c_to := PackedInt32Array()
var c_prog := PackedFloat32Array()
var c_speed := PackedFloat32Array()
var c_side := PackedFloat32Array()
var c_carry := PackedByteArray()

var phase := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var cost_ms := 0.0   ## temps de calcul des habitants, moyenné


func setup(p_tower: Tower, p_city: City, person_mat: Material, brick_mat: Material) -> void:
	tower = p_tower
	city = p_city
	rng.seed = 11
	buf_p.resize(count * STRIDE_P)
	buf_b.resize(count * STRIDE_B)
	buf_s.resize(count * STRIDE_S)
	buf_p.fill(1.0)
	buf_b.fill(1.0)
	buf_s.fill(1.0)
	for i in count:
		var o := i * STRIDE_S + 16
		buf_s[o] = 0.45     # hauteur : l'ombre s'étire un peu avec le soleil
		buf_s[o + 1] = 1.0
		buf_s[o + 2] = 0.6  # opacité
		buf_s[o + 3] = 0.0
	phase.resize(count)
	for i in count:
		phase[i] = rng.randf() * TAU

	# Porteurs : une boucle four → rampe → sommet → rampe → four.
	var bp := city.brick_path
	var off := Vector3(0.35, 0, 0)
	fwd = PackedVector3Array([bp[0] - off, bp[1] - off, bp[2] - off, tower.ramp_point(0.0, LANE_UP)])
	back = PackedVector3Array([tower.ramp_point(0.0, LANE_DOWN), bp[2] + off, bp[1] + off, bp[0] + off])
	fwd_len = _poly_len(fwd)
	back_len = _poly_len(back)
	up_len = _ramp_len(LANE_UP)
	down_len = _ramp_len(LANE_DOWN)
	loop_len = fwd_len + up_len + down_len + back_len
	w_pos.resize(N_RAMP)
	for k in N_RAMP:
		w_pos[k] = loop_len * (k + rng.randf_range(-0.25, 0.25)) / N_RAMP
		_set_color(k, WORKER_ROBES[rng.randi() % WORKER_ROBES.size()])

	# Bâtisseurs sur l'étage en chantier.
	var top_r := tower.radius_at(tower.top_y()) - 0.9
	for k in N_TOP:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * top_r
		top_home.append(Vector3(cos(a) * d, tower.top_y() + 0.03, sin(a) * d))
		_set_color(N_RAMP + k, "#a8743f" if k % 3 else "#efe6d3")

	# Passants : de carrefour en carrefour.
	var starts: Array[int] = []
	for n in city.nodes.size():
		if city.links[n].size() > 0:
			starts.append(n)
	for k in N_CITY:
		var i := N_RAMP + N_TOP + k
		var a: int = starts[rng.randi() % starts.size()]
		var l := city.links[a]
		c_from.append(a)
		c_to.append(l[rng.randi() % l.size()])
		c_prog.append(rng.randf())
		c_speed.append(rng.randf_range(0.55, 0.95))
		c_side.append(rng.randf_range(0.35, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0))
		c_carry.append(1 if rng.randf() < 0.2 else 0)
		var near_temple := city.nodes[a].distance_to(city.temple_pos) < 14.0
		if near_temple and rng.randf() < 0.35:
			_set_color(i, PRIEST_ROBES[rng.randi() % 2])
		else:
			_set_color(i, ROBES[rng.randi() % ROBES.size()])

	mm_p = _make_mm(Buildings.person(), person_mat, true)
	mm_b = _make_mm(Buildings.brick(), brick_mat, false)
	mm_s = _make_mm(Shadows.plane(), Shadows.make_material(false), true)
	shadow_node = get_child(get_child_count() - 1)
	_process(0.0)


func _make_mm(mesh: Mesh, material: Material, custom: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(120, 40, 120))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mm


func _set_color(i: int, hex: String) -> void:
	var c := Color(hex)
	var o := i * STRIDE_P + 16
	buf_p[o] = c.r
	buf_p[o + 1] = c.g
	buf_p[o + 2] = c.b
	buf_p[o + 3] = 0.0


func _poly_len(pts: PackedVector3Array) -> float:
	var total := 0.0
	for k in pts.size() - 1:
		total += pts[k].distance_to(pts[k + 1])
	return total


func _poly_at(pts: PackedVector3Array, d: float) -> Vector3:
	for k in pts.size() - 1:
		var seg := pts[k].distance_to(pts[k + 1])
		if d <= seg or k == pts.size() - 2:
			return pts[k].lerp(pts[k + 1], clampf(d / seg, 0.0, 1.0))
		d -= seg
	return pts[pts.size() - 1]


func _ramp_len(lane: float) -> float:
	var total := 0.0
	var prev := tower.ramp_point(0.0, lane)
	for k in range(1, 401):
		var p := tower.ramp_point(k / 400.0, lane)
		total += prev.distance_to(p)
		prev = p
	return total


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	t += delta
	for k in N_RAMP:
		var u := fposmod(w_pos[k] + t * WORKER_SPEED, loop_len)
		var p: Vector3
		var ahead: Vector3
		var carry := true
		if u < fwd_len:
			p = _poly_at(fwd, u)
			ahead = _poly_at(fwd, u + 0.2)
		elif u < fwd_len + up_len:
			var s := (u - fwd_len) / up_len
			p = tower.ramp_point(s, LANE_UP)
			ahead = tower.ramp_point(s + 0.003, LANE_UP)
		elif u < fwd_len + up_len + down_len:
			var s := 1.0 - (u - fwd_len - up_len) / down_len
			p = tower.ramp_point(s, LANE_DOWN)
			ahead = tower.ramp_point(s - 0.003, LANE_DOWN)
			carry = false
		else:
			var d := u - fwd_len - up_len - down_len
			p = _poly_at(back, d)
			ahead = _poly_at(back, d + 0.2)
			carry = false
		_place(k, p, ahead - p, carry)

	for k in N_TOP:
		var i := N_RAMP + k
		var h := top_home[k]
		var ph := phase[i]
		var p := h + Vector3(sin(t * 0.4 + ph) * 0.5, 0, cos(t * 0.31 + ph) * 0.4)
		_place(i, p, Vector3(cos(t * 0.4 + ph), 0, -sin(t * 0.31 + ph)), k % 2 == 0)

	for k in N_CITY:
		var i := N_RAMP + N_TOP + k
		var a := city.nodes[c_from[k]]
		var b := city.nodes[c_to[k]]
		c_prog[k] += delta * c_speed[k] / maxf(a.distance_to(b), 0.1)
		if c_prog[k] >= 1.0:
			c_prog[k] -= 1.0
			var l := city.links[c_to[k]]
			var nxt := l[rng.randi() % l.size()]
			if nxt == c_from[k] and l.size() > 1:
				nxt = l[rng.randi() % l.size()]
			c_from[k] = c_to[k]
			c_to[k] = nxt
			a = b
			b = city.nodes[nxt]
		var dir := (b - a).normalized()
		var p := a.lerp(b, c_prog[k]) + Vector3(dir.z, 0, -dir.x) * c_side[k]
		_place(i, p, dir, c_carry[k] == 1)

	RenderingServer.multimesh_set_buffer(mm_p.get_rid(), buf_p)
	RenderingServer.multimesh_set_buffer(mm_b.get_rid(), buf_b)
	if shadow_node.visible:
		RenderingServer.multimesh_set_buffer(mm_s.get_rid(), buf_s)
	cost_ms = lerpf(cost_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)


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
	# Sans brique, on la cache sous le sol (une échelle nulle donne des reflets parasites).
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
