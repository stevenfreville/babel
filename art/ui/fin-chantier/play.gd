extends SceneTree
# Prototype de la fin d'un chantier, joué dans la vraie cité. SCENE=a ou b. Rien n'est écrit dans game/.
const I := 1
const J := 4
var city
var scene := ""
var t := 0.0
var base: Dictionary
var panels: Array = []      # [pivot, axe, angle max]
var house: MultiMeshInstance3D
var house_k := -1
var house_xf: Transform3D
var men: Array = []         # nos maçons
var folk: Array = []        # les habitants qui emménagent
var brick: MeshInstance3D
var halo: MeshInstance3D
var palm: Node3D
var roofman: Node3D
var roof := Vector3.ZERO
var rng := RandomNumberGenerator.new()


var fr := 0
func grab() -> void:
	root.get_texture().get_image().save_png("%s/f%08d.png" % [OS.get_environment("FRAMES"), fr])
	fr += 1

func _initialize() -> void:
	RenderingServer.frame_post_draw.connect(grab)
	scene = OS.get_environment("SCENE")
	rng.seed = 4
	city = load("res://kingdom.tscn").instantiate()
	root.add_child(city)
	run()

func state(built: bool) -> String:
	var d: Dictionary = base.duplicate(true)
	for x in d["buildings"]:
		if int(x["id"]) == 19 and built:
			x["state"] = "built"
			x.erase("progress")
	return JSON.stringify(d)

func wait(n: int) -> void:
	for k in n: await process_frame

func ease_io(x: float) -> float:
	x = clampf(x, 0, 1)
	return x * x * (3 - 2 * x)

func make_person(robe: String, pos: Vector3, look: Vector3, hammer := false) -> Node3D:
	var p: Node3D = city.crew._person(robe, false, hammer)
	city.add_child(p)
	p.position = pos
	p.rotation.y = atan2(look.x - pos.x, look.z - pos.z)
	return p

# Les quatre pans de l'échafaudage : le même modèle, coupé en quatre, chacun tourne sur son bord du bas.
func split_cage() -> void:
	var cage: ArrayMesh = Models.mesh("chantier", "chantier")
	var xf: Transform3D = city.view._cages[0]
	var c: Vector3 = xf.origin
	var half := cage.get_aabb().size.x * 0.5
	var dirs := [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]
	var tools: Array = []
	for k in 4:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools.append(st)
	var arr := cage.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var cl = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for f in range(0, idx.size(), 3):
		var m := (v[idx[f]] + v[idx[f + 1]] + v[idx[f + 2]]) / 3.0
		var best := 0
		for k in 4:
			if m.dot(dirs[k]) > m.dot(dirs[best]) + 0.001: best = k
		for e in 3:
			var a := idx[f + e]
			var st: SurfaceTool = tools[best]
			st.set_normal(n[a]); st.set_uv(uv[a])
			if cl != null and cl.size() > 0: st.set_color(cl[a])
			st.add_vertex(v[a] - dirs[best] * half)
	for k in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[k] as SurfaceTool).commit()
		mi.mesh.surface_set_material(0, cage.surface_get_material(0))
		var pivot := Node3D.new()
		city.view.add_child(pivot)
		pivot.position = c + xf.basis * (dirs[k] * half)
		mi.basis = xf.basis
		pivot.add_child(mi)
		panels.append([pivot, Vector3.UP.cross(dirs[k]), pivot.position, dirs[k]])

func find_house() -> void:
	for g in city.view._groups:
		if g is MultiMeshInstance3D and g.multimesh and g != null:
			for k in g.multimesh.instance_count:
				var x: Transform3D = g.multimesh.get_instance_transform(k)
				if x.origin.distance_to(Vector3(2.5, 0, 10)) < 0.1 and not city.view._cages.has(x):
					house = g
					house_k = k
					house_xf = x

func dust(pos: Vector3, r: float, amount := 46, size := 1.0, life := 1.7, speed := 1.5) -> void:
	var pts := PackedVector3Array()
	for k in 40:
		var a := TAU * k / 40.0
		pts.append(Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.8, 1.05))
	city.fx.burst({
		"kind": "poussiere", "amount": amount, "life": life, "size": size, "pos": pos + Vector3(0, 0.25, 0),
		"points": pts, "radial": true, "lift": 0.35, "vmin": speed * 0.4, "vmax": speed, "smin": 0.6, "smax": 1.3,
		"gravity": Vector3(0.1, 0.12, 0), "damping": 1.6, "from": 0.45, "to": 1.5,
		"ramp": city.fx._ramp([Color(0.96, 0.84, 0.66, 0), Color(0.96, 0.84, 0.66, 0.62), Color(0.95, 0.83, 0.66, 0.35), Color(0.95, 0.83, 0.66, 0)] as Array[Color], [0.0, 0.1, 0.45, 1.0] as Array[float]),
	}, 0.0, 0.12, life + 0.3)

func sparks(pos: Vector3, amount := 46) -> void:
	city.fx.burst({
		"kind": "etincelle", "amount": amount, "life": 1.5, "size": 0.15, "pos": pos, "sphere": 0.3,
		"dir": Vector3.UP, "spread": 75.0, "vmin": 1.6, "vmax": 4.2, "smin": 0.5, "smax": 1.3,
		"gravity": Vector3(0, -3.4, 0), "damping": 0.7, "from": 1.0, "to": 0.4,
		"ramp": city.fx._ramp([Color(1.5, 1.2, 0.6, 1), Color(1.25, 0.86, 0.3, 1), Color(1.1, 0.7, 0.2, 0)] as Array[Color], [0.0, 0.5, 1.0] as Array[float]),
	}, 0.0, 0.05, 1.8)

func reveal() -> void:   # le bâtiment fini prend la place du chantier, dans les pans encore debout
	split_cage()
	city.rn_show(state(true))
	find_house()

var fall0 := -1.0
var landed := false
func step_fall() -> void:
	if fall0 < 0: return
	var u := t - fall0
	for k in panels.size():
		var p: Array = panels[k]
		var x := clampf((u - 0.06 * k) / 0.72, 0, 1)
		var a := 1.50 * x * x * x
		if x >= 1.0:
			var r := (u - 0.06 * k - 0.72)
			a = 1.50 - 0.10 * absf(sin(r * 16.0)) * exp(-r * 8.0)
		(p[0] as Node3D).basis = Basis(p[1], a)
		var sink := clampf((u - 1.5) / 0.9, 0, 1)
		(p[0] as Node3D).position = p[2] - Vector3(0, sink * sink * 0.5, 0)
		(p[0] as Node3D).visible = sink < 1.0
		if x >= 1.0 and p.size() == 4:
			p.append(true)
			dust(p[2] + p[3] * 1.1, 0.75, 26, 0.95, 1.5, 1.2)
	if house:
		var s := 1.0
		if u > 0.0: s = 1.0 + 0.10 * sin(u * 15.0) * exp(-u * 5.0)
		house.multimesh.set_instance_transform(house_k, Transform3D(house_xf.basis.scaled(Vector3(2.0 - s if s < 1 else 1.0 - (s - 1.0) * 0.4, s, 2.0 - s if s < 1 else 1.0 - (s - 1.0) * 0.4)), house_xf.origin))

func cheer(p: Node3D, ph: float, y0 := 0.0, on := 1.0) -> void:
	var j := absf(sin((t + ph) * 6.2)) * on
	p.position.y = y0 + j * 0.34
	var al := p.get_node("arm_l") as Node3D
	var ar := p.get_node("arm_r") as Node3D
	var w := sin((t + ph) * 12.4) * 0.25
	al.rotation = Vector3(lerpf(0.0, -2.75, on), 0, 0.35 + w * on)
	ar.rotation = Vector3(lerpf(0.0, -2.75, on), 0, -0.35 + w * on)

func walk(p: Node3D, path: Array, u: float, speed: float, ph: float) -> float:
	# u : secondes depuis le départ ; rend la part du chemin faite
	var total := 0.0
	for k in path.size() - 1: total += (path[k] as Vector3).distance_to(path[k + 1])
	var d := clampf(u * speed, 0, total)
	var part := d / total
	for k in path.size() - 1:
		var l := (path[k] as Vector3).distance_to(path[k + 1])
		if d <= l or k == path.size() - 2:
			var q: Vector3 = (path[k] as Vector3).lerp(path[k + 1], clampf(d / l, 0, 1))
			var dir: Vector3 = path[k + 1] - path[k]
			var going := u > 0 and part < 1.0
			p.position = q + Vector3(0, absf(sin((t + ph) * 9.0)) * 0.05 if going else 0.0, 0)
			p.rotation.y = lerp_angle(p.rotation.y, atan2(dir.x, dir.z), 0.25)
			city.crew._arms(p, sin((t + ph) * 9.0) if going else 0.0)
			return part
		d -= l
	return part

func roof_spot() -> Vector3:
	var m: Mesh = house.multimesh.mesh
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var top := m.get_aabb().end.y
	for s in m.get_surface_count():
		for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if v.y > top * 0.93:
				lo = lo.min(v); hi = hi.max(v)
	var a := house_xf * Vector3((lo.x + hi.x) * 0.5, top, (lo.z + hi.z) * 0.5)
	print("toit ", a, " taille ", hi - lo)
	return a

func make_brick() -> void:
	var st := Geo.begin()
	Geo.box(st, Vector3.ZERO, Vector3(0.62, 0.22, 0.34), Geo.col("#a9816a"), 0.03, 0.0, Geo.col("#c9a68c"))
	brick = MeshInstance3D.new()
	brick.mesh = st.commit()
	brick.material_override = city.city_mat
	city.add_child(brick)
	halo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	halo.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = false
	m.albedo_color = Color(1.0, 0.93, 0.72, 0.75)
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	g.gradient = gr
	m.albedo_texture = g
	halo.material_override = m
	city.add_child(halo)

func make_palm() -> void:   # la palme des maçons : une hampe, un bouquet de palmes, un ruban
	palm = Node3D.new()
	var st := Geo.begin()
	Geo.cylinder(st, Vector3.ZERO, 0.028, 0.02, 0.85, 6, Geo.col("#7d5430"))
	for k in 9:
		Geo.leaf(st, Vector3(0, 0.83, 0), TAU * k / 9.0 + 0.2, 0.46 + 0.06 * (k % 3), 0.075, 0.12 + 0.1 * (k % 2), Geo.col("#868f6c" if k % 2 else "#98a07c"))
	for k in 4:
		Geo.leaf(st, Vector3(0, 0.85, 0), TAU * k / 4.0, 0.2, 0.06, -0.26, Geo.col("#a5ab8a"))
	Geo.box(st, Vector3(0, 0.72, 0), Vector3(0.12, 0.09, 0.12), Geo.col("#a8654f"), 0.02)
	Geo.box(st, Vector3(0.1, 0.56, 0.02), Vector3(0.07, 0.3, 0.015), Geo.col("#a8654f"), 0.0, 0.3)
	Geo.box(st, Vector3(-0.05, 0.54, 0.07), Vector3(0.06, 0.34, 0.015), Geo.col("#b87862"), 0.0, -0.6)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = city.city_mat
	palm.add_child(mi)
	city.add_child(palm)

func hide_walkers(h: bool) -> void:
	for w in city.crew._walkers:
		w.scale = Vector3.ONE * (0.001 if h else 1.0)

func run() -> void:
	base = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("CITY")))
	await wait(30)
	city.rn_hour(0.34)
	# Une fois bâtie puis remise en chantier : on connaît son toit avant de commencer.
	city.rn_show(state(true))
	await wait(3)
	find_house()
	roof = roof_spot()
	house = null
	city.rn_show(state(false))
	city._home_band = Vector2(0.19, 0.14)
	await wait(6)
	if scene == "a":
		await play_a()
	elif scene == "b":
		await play_b()
	else:
		await play_c()
	quit()

var f0 := 0
func mark(n: String) -> void:
	print("MARK ", n, " ", fr)

const C := Vector3(2.5, 0, 10)

func play_a() -> void:
	city.rn_site(false, I, J, 1, 0.2, 0.34, 1)
	city.crew.hide_site()
	hide_walkers(true)
	make_brick()
	var robes := ["#f2ebdd", "#b4543a", "#3d5a8a"]
	var spots := [Vector3(2.3, 0, 12.15), Vector3(4.35, 0, 11.6), Vector3(1.1, 0, 12.0)]
	for k in 3: men.append(make_person(robes[k], spots[k], C, k == 1))
	var high := roof + Vector3(0, 1.25, 0)
	var low := roof + Vector3(0, 0.02, 0)
	# La caméra arrive, puis la boucle d'attente (5,2 s : deux tours du scieur)
	for k in 45:
		t = k / 30.0
		idle(high)
		await process_frame
	mark("idle")
	for k in 156:
		t = k / 30.0
		idle(high)
		await process_frame
	mark("hold")
	var d0: float = city.cam.dist
	for k in 36:
		t = k / 30.0
		var x := k / 35.0
		var y := x * x * (3.0 - 2.0 * x)
		brick.position = high.lerp(low, y)
		brick.rotation = Vector3(0, 0.25 * (1.0 - y), 0)
		halo.position = brick.position
		halo.scale = Vector3.ONE * (1.0 + 0.5 * y)
		city.cam.dist = d0 * (1.0 - 0.11 * y)
		city.cam.apply()
		for m in men:
			look_up(m, 0.0, y)
		await process_frame
	mark("win")
	reveal()
	city.cam.shake(0.42, 16.0)
	dust(C, 1.2, 60, 1.25, 1.9, 2.2)
	sparks(low + Vector3(0, 0.15, 0), 60)
	halo.visible = false
	brick.visible = false
	fall0 = 0.12
	var robes2 := ["#d9a441", "#f2ebdd", "#5e7a4a", "#8c3f2e", "#3d5a8a"]
	for k in 5: folk.append(make_person(robes2[k], Vector3(9.4, 0, 10.5), C))
	for k in 285:
		t = k / 30.0
		step_fall()
		for m in 3:
			cheer(men[m], m * 0.37, 0.0, ease_io((t - 0.25) / 0.2) * (1.0 - ease_io((t - 3.0) / 0.5)))
		for q in 5:
			move_in(folk[q], q, t - 0.8 - q * 0.42, 2.1)
		if k == 126:
			mark("retour")
			hide_walkers(false)
			city._home_camera(1.9)
		await process_frame
	mark("fin")

func idle(high: Vector3) -> void:
	brick.position = high + Vector3(0, sin(t / 2.6 * TAU) * 0.09, 0)
	brick.rotation = Vector3(0, 0.25 + sin(t / 2.6 * TAU) * 0.2, 0)
	halo.position = brick.position
	halo.scale = Vector3.ONE * (1.0 + 0.08 * sin(t / 1.3 * TAU))
	for k in men.size():
		look_up(men[k], k * 0.9, 0.0)

func look_up(m: Node3D, ph: float, y: float) -> void:
	m.rotation.x = -0.10 - 0.03 * sin(t / 2.6 * TAU + ph)
	var al := m.get_node("arm_l") as Node3D
	var ar := m.get_node("arm_r") as Node3D
	al.rotation = Vector3(-0.12 - 0.5 * y, 0, 0.16)
	ar.rotation = Vector3(-0.12 - 0.5 * y, 0, -0.16)

func move_in(p: Node3D, q: int, u: float, speed: float) -> void:
	var path := [Vector3(9.4, 0, 10.5), Vector3(5.4, 0, 10.15), Vector3(3.75, 0, 10.0), Vector3(2.95, 0, 9.95), Vector3(2.35, 0, 9.95)]
	var part := walk(p, path, u, speed, q * 0.31)
	var s := 1.0 - ease_io((part - 0.93) / 0.07)
	p.scale = Vector3.ONE * maxf(s, 0.001)
	p.visible = u > -0.3 and s > 0.01

func play_b() -> void:
	# Le plan de cinéma : la caméra au ras du sol, elle tourne, puis s'envole sur toute la cité.
	hide_walkers(true)
	city._at_home = false
	city.cam.orbit = true
	city.crew.show_site(false, I, J, 1, 1)
	make_palm()
	roofman = make_person("#f2ebdd", roof + Vector3(-0.1, -0.13, 0.1), C + Vector3(4, 0, 6))
	var seq := 290
	for k in 30:
		t = -1.0 + k / 30.0
		b_cam(0.0)
		hold_palm(0.0)
		await process_frame
	mark("b")
	var folk0 := 4.0
	var robes2 := ["#d9a441", "#f2ebdd", "#5e7a4a", "#8c3f2e", "#3d5a8a"]
	for k in seq:
		t = k / 30.0
		if k < 198:
			b_cam(clampf(t / 6.6, 0, 1))
		if k == 45:    # ils reculent
			city.crew.hide_site()
			for q in city.crew._builders.size():
				var b: Node3D = city.crew._builders[q]
				men.append([make_person(Crew.WORKER_ROBES[q], b.position, C, city.crew._b_carry[q] == 0), b.position])
		if k >= 45:
			for q in men.size():
				var m: Node3D = men[q][0]
				var from: Vector3 = men[q][1]
				from.y = 0
				var out := (from - C).normalized()
				var back := ease_io((t - 1.5) / 0.7)
				m.position = from + out * 0.55 * back
				m.rotation = Vector3(-0.12 * back, atan2(C.x - from.x, C.z - from.z), 0)
				if t > 3.2:
					cheer(m, q * 0.37, 0.0, ease_io((t - 3.2) / 0.2) * (1.0 - ease_io((t - 5.2) / 0.5)))
				else:
					city.crew._arms(m, sin(t * 9.0) * (1.0 - back) if back > 0 else 0.0)
		if k == 72:
			mark("chute")
			reveal()
			fall0 = t
			dust(C, 1.25, 46, 1.1, 1.8, 1.5)
		step_fall()
		hold_palm(clampf((t - 3.3) / 0.35, 0, 1))
		if k == 109:
			sparks(roof + Vector3(0.25, 0.4, 0.2), 40)
			city.cam.shake(0.16, 18.0)
		if t > folk0 - 0.4 and folk.is_empty():
			for q in 5: folk.append(make_person(robes2[q], Vector3(9.4, 0, 10.5), C))
		for q in folk.size():
			move_in(folk[q], q, t - folk0 - q * 0.42, 2.2)
		if k == 198:
			mark("envol")
			hide_walkers(false)
			city._home_camera(2.3)
		await process_frame
	mark("fin")

func b_cam(x: float) -> void:
	var e := ease_io(x) * 0.35 + x * 0.65
	city.cam.show_view({"target": C + Vector3(0.15, 1.05, 0), "dist": lerpf(10.6, 12.2, e), "pitch": lerpf(11.0, 19.0, e), "fov": 42.0,
		"shift": 0.0, "yaw": lerpf(0.12, 0.86, e)}, 0.0)

func hold_palm(x: float) -> void:
	# Tenue à bout de bras, puis plantée au bord du toit.
	var plant := roof + Vector3(0.28, -0.1, 0.22)
	var up := roofman.position + Vector3(0.05, 0.72, 0.1) if roofman else plant
	var y := 1.0 - pow(1.0 - x, 3.0)
	palm.position = up.lerp(plant, y)
	palm.rotation = Vector3(0, 0, (1.0 - y) * 0.22 * sin(t * 3.4))
	if x >= 1.0:
		palm.rotation.z = 0.16 * sin((t - 3.65) * 15.0) * exp(-(t - 3.65) * 4.0)
		cheer(roofman, 0.2, roof.y - 0.13, 1.0 - ease_io((t - 5.0) / 0.4))
		roofman.scale = Vector3.ONE * maxf(1.0 - ease_io((t - 5.9) / 0.3), 0.001)
	else:
		(roofman.get_node("arm_l") as Node3D).rotation = Vector3(-2.75, 0, 0.1)
		(roofman.get_node("arm_r") as Node3D).rotation = Vector3(-2.75, 0, -0.1)


func play_c() -> void:   # la maison finie, de nuit : le temps d'un plan, avant la brique
	city.rn_hour(0.93)
	hide_walkers(true)
	city.rn_show(state(true))
	city._at_home = false
	for k in 40:
		c_cam(0.0)
		await process_frame
	mark("c")
	for k in 75:
		t = k / 30.0
		c_cam(t / 2.5)
		await process_frame
	mark("maison")
	hide_walkers(false)
	city.cam.orbit = false
	city._home_camera(0.0)
	for k in 60: await process_frame
	mark("accueil")
	for k in 30: await process_frame
	mark("fin")

func c_cam(x: float) -> void:
	city.cam.show_view({"target": C + Vector3(0.3, 0.9, 0), "dist": lerpf(13.0, 10.8, x), "pitch": 24.0, "fov": 42.0, "shift": 0.0, "yaw": lerpf(0.85, 0.75, x)}, 0.0)
