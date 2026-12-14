class_name Life
extends Node3D
## Les petits détails qui font vivre la scène : oiseaux, barques, lanternes du quai
## et leurs reflets, fanions, rayons de soleil. Tout est approximatif et léger.
## Le fleuve est donné par sa ligne médiane : la démo et le jeu ont chacun le leur.

const FLOCKS: Array[int] = [5, 4, 6, 3]   ## nombre d'oiseaux de chaque volée
const PERCH_TIME := 6.0        ## secondes pour rentrer se poser, ou pour repartir
var boats := 5   ## barques sur le fleuve (aucune sur le ruisseau de l'île)
const WIND := Vector3(0.958, 0, 0.287)   ## même vent que la fumée des fours

var t := 0.0
var night := 0.0
var _last_night := -1.0
var birds := 0
## Un nœud par oiseau, pas de MultiMesh : sur le Pixel (PowerVR), un MultiMesh refait à chaque image
## reste figé ou se dessine de travers.
var bird_nodes: Array[MeshInstance3D] = []
var bird_mats: Array[ShaderMaterial] = []
## Vers où les volées partent au loin (la vue d'accueil regarde par là) : elles passent derrière la
## ville, dans la brume, plutôt que devant la caméra.
var far_dir := Vector3(0, 0, -1)
var f_c := PackedVector3Array()     ## centre de la grande boucle de la volée
var f_r1 := PackedFloat32Array()    ## grande boucle de la volée
var f_w1 := PackedFloat32Array()
var f_r2 := PackedFloat32Array()    ## petite boucle qui la fait onduler
var f_w2 := PackedFloat32Array()
var f_h := PackedFloat32Array()
var f_ph := PackedFloat32Array()
var b_flock := PackedInt32Array()
var b_lag := PackedFloat32Array()   ## retard sur la tête de la volée, en secondes
var b_side := PackedFloat32Array()  ## écart sur le côté, en V
var b_up := PackedFloat32Array()
var b_ph := PackedFloat32Array()
var b_thr := PackedFloat32Array()   ## nuit à partir de laquelle il rentre se poser
var b_home := PackedFloat32Array()  ## 0 en vol, 1 posé
var perches := PackedVector3Array() ## places sur la plus haute traverse de l'échafaudage
var bird_lift := 0.0   ## les oiseaux montent avec la tour

var river := PackedVector3Array()      ## ligne médiane du fleuve
var river_len := PackedFloat32Array()  ## longueur cumulée le long de la ligne
var boats_mm: MultiMesh
var streaks_mm: MultiMesh
var boat_s := PackedFloat32Array()
var boat_v := PackedFloat32Array()
var boat_lane := PackedFloat32Array()
var boat_ph := PackedFloat32Array()
var fixed_streaks := 0

var rays_mat: ShaderMaterial
var flag_mat: ShaderMaterial
var tower_flags: MeshInstance3D
var summit: MeshInstance3D    ## l'étendard du sommet, quand aucun étage n'est en chantier (set_summit)
var _summit_at := -1.0        ## la hauteur où il est planté, -1 s'il est rangé
var _summit_tw: Tween
var rng := RandomNumberGenerator.new()


## Démo : le fleuve suit City.river_z.
func build(city: City, tower: Tower, city_mat: ShaderMaterial) -> void:
	var pts := PackedVector3Array()
	var x := -140.0
	while x <= 140.0:
		pts.append(Vector3(x, 0, City.river_z(x)))
		x += 2.0
	build_all(pts, 5.0, 1.6, 38.0, tower, city.temple_pos, city_mat)


## river_pts : ligne médiane ; bank : distance du quai au milieu du fleuve ;
## lane : écart des barques au milieu ; reach : les lanternes restent dans ce carré autour du centre.
func build_all(river_pts: PackedVector3Array, bank: float, lane: float, reach: float, tower: Tower,
		temple_pos: Vector3, city_mat: ShaderMaterial, boat_count := 5) -> void:
	rng.seed = 21
	boats = boat_count
	_birds()
	_river(river_pts, bank, lane, reach, city_mat)
	flag_mat = _shader("res://shaders/flag.gdshader")
	_temple_flags(temple_pos)
	set_tower(tower)
	_rays()
	_process(0.0)


func update_day(p_night: float, sun_color: Color) -> void:
	night = p_night
	rays_mat.set_shader_parameter("color", sun_color)


func _process(delta: float) -> void:
	t += delta
	# Heure changée d'un coup (captures, accélération) : chaque oiseau est tout de suite à sa place.
	if absf(night - _last_night) > 0.2:
		for i in birds:
			b_home[i] = 1.0 if night > b_thr[i] else 0.0
	_last_night = night
	for i in birds:
		_bird(i, delta)
	if river.size() < 2:
		return
	var total := river_len[river_len.size() - 1]
	for i in boats:
		boat_s[i] = fposmod(boat_s[i] + boat_v[i] * delta, total)
		var c := _river_at(boat_s[i])
		var tangent: Vector3 = c[1]
		var normal := Vector3(-tangent.z, 0, tangent.x)
		var fwd := tangent * signf(boat_v[i])
		var p: Vector3 = c[0] + normal * boat_lane[i]
		p.y = -0.2 + sin(t * 1.4 + boat_ph[i]) * 0.025
		var basis := Basis(Vector3.UP, atan2(fwd.x, fwd.z)) * Basis(Vector3.FORWARD, sin(t * 1.1 + boat_ph[i]) * 0.04)
		boats_mm.set_instance_transform(i, Transform3D(basis, p))
		var lamp := p + basis * Vector3(0, 0, -0.85)
		streaks_mm.set_instance_transform(fixed_streaks + i, Transform3D(Basis(), Vector3(lamp.x, -0.1, lamp.z)))


## Point du fleuve à une distance donnée depuis le début de la ligne : [position, direction].
func _river_at(s: float) -> Array:
	var lo := 0
	var hi := river_len.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if river_len[mid] <= s:
			lo = mid
		else:
			hi = mid
	var seg := maxf(river_len[hi] - river_len[lo], 0.001)
	var k := clampf((s - river_len[lo]) / seg, 0.0, 1.0)
	return [river[lo].lerp(river[hi], k), (river[hi] - river[lo]).normalized()]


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
	mmi.custom_aabb = AABB(Vector3(-150, -2, -150), Vector3(300, 160, 300))
	add_child(mmi)
	return mmi


func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


# --- Oiseaux : petites volées qui errent autour de la tour et au loin, et s'y posent le soir -----

func _birds() -> void:
	var st := Geo.begin()
	var dark := Geo.col("#151214")
	Geo.box(st, Vector3(0, 0, 0), Vector3(0.09, 0.07, 0.36), dark)
	for s in [-1.0, 1.0]:
		var root_front := Vector3(s * 0.04, 0, -0.1)
		var root_back := Vector3(s * 0.04, 0, 0.1)
		var tip := Vector3(s * 0.55, 0.02, 0.08)
		Geo.tri(st, root_front, root_back, tip, dark, Vector3.UP)
	var mesh := st.commit()
	var shader: Shader = load("res://shaders/bird.gdshader")
	for n in FLOCKS:
		birds += n
	var r := RandomNumberGenerator.new()
	r.seed = 33
	var side := far_dir.cross(Vector3.UP).normalized()
	for f in FLOCKS.size():
		# La première volée tourne autour de la tour ; les autres font de grandes boucles qui vont
		# loin derrière la ville (jusqu'à une centaine de mètres) et reviennent sur ses côtés.
		var r1 := r.randf_range(17.0, 27.0)
		var c := Vector3.ZERO
		if f > 0:
			r1 = r.randf_range(22.0, 34.0)
			c = far_dir.normalized() * r.randf_range(28.0, 55.0) + side * r.randf_range(-15.0, 15.0)
		f_c.append(c)
		var w1 := r.randf_range(0.09, 0.13) * (1.0 if f % 2 == 0 else -1.0) * 24.0 / maxf(r1, 24.0)
		var w2 := r.randf_range(0.16, 0.24) * (1.0 if r.randf() < 0.5 else -1.0)
		# La petite boucle reste plus lente que la grande : la volée ne fait jamais du sur-place.
		var r2 := minf(r.randf_range(4.0, 7.0), 0.6 * r1 * absf(w1) / absf(w2))
		f_r1.append(r1)
		f_w1.append(w1)
		f_r2.append(r2)
		f_w2.append(w2)
		f_h.append(r.randf_range(17.0, 25.0))
		f_ph.append(r.randf() * TAU)
		var size: int = FLOCKS[f]
		for k in size:
			var row := (k + 1) >> 1
			b_flock.append(f)
			b_lag.append(row * 0.3 + r.randf_range(0.0, 0.15))
			b_side.append(row * 0.75 * (1.0 if k % 2 == 1 else -1.0) + r.randf_range(-0.2, 0.2))
			b_up.append(r.randf_range(-0.4, 0.4))
			b_ph.append(r.randf() * TAU)
			b_thr.append(r.randf_range(0.2, 0.55))
			b_home.append(0.0)
	for i in birds:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("phase", b_ph[i])
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		bird_nodes.append(node)
		bird_mats.append(m)


## Places des oiseaux posés : sur la plus haute traverse de l'échafaudage du sommet, deux par travée.
func _perches(tower: Tower) -> void:
	perches.clear()
	if Models.mesh("tower", "chantier") != null:
		# Chantier modélisé (tools/blender/models.py, scaffold) : les oiseaux se posent sur les bords
		# du plancher de l'échafaudage, étroit (0,54 × 0,5 m, à 0,14 m de l'axe), et sur le rebord du dernier étage.
		var top := tower.top_y()
		var c := Vector3(-0.12, top + 1.45, 0.07)   # le dessus du plancher (py de models.py)
		for x: float in [-0.13, 0.13]:
			perches.append(c + Vector3(x, 0, -0.25))
			perches.append(c + Vector3(x, 0, 0.25))
		var rim := tower.top_room() + 0.12
		for k in 8:
			var a := TAU * (k + 0.5) / 8.0
			perches.append(Vector3(cos(a) * rim, top + 0.02, sin(a) * rim))
		return
	var y := tower.top_y() + 2.22
	var r := tower.radius_at(tower.top_y()) + 0.3
	for k in 10:
		var p0 := Vector3(cos(TAU * k / 10.0) * r, y, sin(TAU * k / 10.0) * r)
		var p1 := Vector3(cos(TAU * (k + 1) / 10.0) * r, y, sin(TAU * (k + 1) / 10.0) * r)
		perches.append(p0.lerp(p1, 0.3))
		perches.append(p0.lerp(p1, 0.7))


## Trajet de la tête d'une volée : une grande boucle (autour de la tour, ou au loin derrière la
## ville), ondulée par une petite, et dont le centre dérive lentement. Jamais à moins de 8 m de l'axe
## de la tour.
func _flock_pos(f: int, time: float) -> Vector3:
	var ph := f_ph[f]
	var a1 := f_w1[f] * time + ph
	var a2 := f_w2[f] * time + ph * 2.3
	var x := f_c[f].x + cos(a1) * f_r1[f] + cos(a2) * f_r2[f] + sin(time * 0.021 + ph) * 4.0
	var z := f_c[f].z + sin(a1) * f_r1[f] + sin(a2) * f_r2[f] + cos(time * 0.017 + ph) * 4.0
	var d := maxf(sqrt(x * x + z * z), 0.01)
	var push := sqrt(d * d + 64.0) / d
	return Vector3(x * push, f_h[f] + bird_lift + sin(time * 0.13 + ph) * 2.5, z * push)


## Un oiseau suit la tête de sa volée avec un peu de retard, à sa place dans le V.
## Le soir, chacun à son heure rentre se poser au sommet de la tour ; il repart au matin.
func _bird(i: int, delta: float) -> void:
	var f := b_flock[i]
	var ph := b_ph[i]
	var tt := t - b_lag[i]
	var behind := _flock_pos(f, tt - 0.25)
	var p := _flock_pos(f, tt)
	var ahead := _flock_pos(f, tt + 0.25)
	var d0 := (p - behind).normalized()
	var fwd := (ahead - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	# Penche dans les virages.
	var roll := -clampf(fwd.dot(d0.cross(Vector3.UP).normalized()) * 10.0, -0.7, 0.7)
	var off := right * (b_side[i] + sin(t * 0.6 + ph) * 0.3) + Vector3(0, b_up[i] + sin(t * 0.9 + ph) * 0.25, 0)
	p += off
	ahead += off

	var perched := 0.0
	if not perches.is_empty():
		var target := 1.0 if night > b_thr[i] else 0.0
		b_home[i] = move_toward(b_home[i], target, delta / PERCH_TIME)
		var k := smoothstep(0.0, 1.0, b_home[i])
		if k > 0.0:
			var perch := perches[(i * 7) % perches.size()]
			var out := Vector3(perch.x, 0, perch.z).normalized()
			var k2 := smoothstep(0.0, 1.0, move_toward(b_home[i], target, 0.25 / PERCH_TIME))
			var p2 := ahead.lerp(perch, k2)
			p = p.lerp(perch, k)
			var d := p2 - p
			fwd = d.normalized() if d.length_squared() > 1e-6 else out
			fwd = fwd.lerp(out, smoothstep(0.8, 1.0, k))
			roll *= 1.0 - k
			perched = smoothstep(0.92, 1.0, k)
	# Jamais à la verticale : le cap reste à plat, la pente est limitée.
	var flat := Vector3(fwd.x, 0, fwd.z)
	if flat.length_squared() < 0.01:
		flat = Vector3(p.x, 0, p.z)
	fwd = flat.normalized() + Vector3(0, clampf(fwd.y, -0.6, 0.6), 0)
	var basis := Basis.looking_at(fwd.normalized(), Vector3.UP) * Basis(Vector3.BACK, roll)
	# Un oiseau qui frôle la caméra deviendrait une grosse tache noire : il s'efface.
	var cam := get_viewport().get_camera_3d()
	var near := 1.0
	if cam:
		near = smoothstep(18.0, 32.0, cam.global_position.distance_to(p))
	var node := bird_nodes[i]
	node.visible = near > 0.02
	if node.visible:
		node.transform = Transform3D(basis.scaled(Vector3(near, near, near)), p)
		bird_mats[i].set_shader_parameter("perched", perched)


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


func _river(pts: PackedVector3Array, bank: float, lane: float, reach: float, city_mat: ShaderMaterial) -> void:
	river = pts
	river_len.resize(pts.size())
	river_len[0] = 0.0
	for k in range(1, pts.size()):
		river_len[k] = river_len[k - 1] + pts[k - 1].distance_to(pts[k])
	var total := river_len[pts.size() - 1]

	# Lanternes du quai, côté ville, et quelques-unes en face.
	var st := Geo.begin()
	var spots: Array[Vector3] = []
	var s := 0.0
	while s < total:
		var c := _river_at(s)
		var p: Vector3 = c[0]
		var tangent: Vector3 = c[1]
		var normal := Vector3(-tangent.z, 0, tangent.x)
		if absf(p.x) < reach and absf(p.z) < reach + 30.0:
			spots.append(p - normal * bank)
			if rng.randf() < 0.4:
				var q: Vector3 = _river_at(s + 3.0)[0]
				spots.append(q + normal * bank)
		s += 6.5
	for p in spots:
		p.y = 0.0
		Geo.cylinder(st, p, 0.06, 0.05, 1.0, 5, Geo.col(Buildings.WOOD))
		Geo.box(st, p + Vector3(0, 1.08, 0), Vector3(0.16, 0.18, 0.16), Geo.lamp("#ffb35a", 0.0))
	if not spots.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = city_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	boats_mm = _multi(_boat_mesh(), city_mat, boats).multimesh
	for i in boats:
		boat_s.append(rng.randf() * total)
		boat_v.append(rng.randf_range(0.5, 0.9) * (1.0 if i % 2 == 0 else -1.0))
		boat_lane.append(-lane if i % 2 == 0 else lane)
		boat_ph.append(rng.randf() * TAU)

	# Reflets : une traînée par lanterne, plus une par barque.
	fixed_streaks = spots.size()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1, 1)
	streaks_mm = _multi(plane, _shader("res://shaders/streak.gdshader"), fixed_streaks + boats).multimesh
	for i in fixed_streaks:
		var p := spots[i]
		streaks_mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, -0.1, p.z)))
		streaks_mm.set_instance_custom_data(i, Color(rng.randf_range(4.0, 6.0), 0.55, rng.randf_range(0.7, 1.0), 0))
	for i in boats:
		streaks_mm.set_instance_custom_data(fixed_streaks + i, Color(3.0, 0.4, 0.8, 0))


# --- Fanions au sommet de la tour et sur le temple ---------------------------------

const SUMMIT_MAST := 2.5    ## la hampe de l'étendard : un étage et demi
const SUMMIT_WAIT := 1.2    ## le temps que l'échafaudage de la dernière brique tombe (Finish.FALL et ses retards)
const SUMMIT_BLUE := "#4a66b0"   ## le lapis de la ceinture aux lions, tel qu'on le voit sur la tour
const SUMMIT_GOLD := "#e6c98c"

## Fanions du sommet : à rappeler quand la tour grandit.
func set_tower(tower: Tower) -> void:
	if tower_flags:
		tower_flags.queue_free()
	var y := tower.top_y()
	tower_flags = null
	# Les drapeaux vont sur l'ancien échafaudage en anneau ; le chantier modélisé n'en a pas (planche).
	if Models.mesh("tower", "chantier") == null:
		var st := _flag_tool()
		var r := tower.radius_at(y) + 0.3
		var cols := ["#2a62b5", "#e3b54d", "#b9633d", "#2a62b5", "#e3b54d"]
		var poles := [0, 2, 5, 7, 9]
		for n in poles.size():
			var a := TAU * float(poles[n]) / 10.0
			_flag(st, Vector3(cos(a) * r, y + 2.2, sin(a) * r), 1.0, 1.5, 0.5, cols[n])
		tower_flags = _flag_node(st)
	bird_lift = maxf(0.0, y * 0.8 - 19.0)
	_perches(tower)


## L'étendard du sommet : planté au milieu de la dalle quand aucun étage n'est en chantier. Dès qu'un étage
## est en file, l'échafaudage prend sa place. `rise` : l'étage vient d'être posé (la dernière brique), il est
## hissé une fois l'échafaudage tombé.
func set_summit(tower: Tower, on: bool, rise := false) -> void:
	var y := tower.top_y() if on else -1.0
	if is_equal_approx(y, _summit_at):
		return
	_summit_at = y
	if _summit_tw:
		_summit_tw.kill()
	if summit == null:
		var st := _flag_tool()
		_standard(st)
		summit = _flag_node(st)
	summit.visible = on and not rise
	summit.scale = Vector3.ONE
	if not on:
		return
	summit.position = Vector3(0, y, 0)
	if rise:
		summit.scale = Vector3(1, 0.02, 1)
		_summit_tw = create_tween()
		_summit_tw.tween_interval(SUMMIT_WAIT)
		_summit_tw.tween_callback(func() -> void: summit.visible = true)
		_summit_tw.tween_property(summit, "scale:y", 1.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Une hampe de bois à pointe dorée et une bannière lapis bordée d'or : les couleurs de la ceinture aux lions.
func _standard(st: SurfaceTool) -> void:
	st.set_uv(Vector2.ZERO)
	Geo.cylinder(st, Vector3.ZERO, 0.05, 0.035, SUMMIT_MAST, 6, Geo.col(Buildings.WOOD))
	Geo.cylinder(st, Vector3(0, SUMMIT_MAST, 0), 0.065, 0.0, 0.2, 6, Geo.col(SUMMIT_GOLD))
	_cloth(st, Vector3(0, SUMMIT_MAST - 0.05, 0), 1.5, 0.85, 0.7,
			[[0.0, 0.13, SUMMIT_GOLD], [0.13, 0.87, SUMMIT_BLUE], [0.87, 1.0, SUMMIT_GOLD]])


## Une étoffe qui part du mât dans le vent, en bandes de couleur sur sa hauteur ([du haut, au bas, couleur],
## de 0 à 1). `taper` : ce qu'il reste de sa hauteur au bout. Sa normale penche vers le ciel, comme Geo.tri_lit.
func _cloth(st: SurfaceTool, top: Vector3, length: float, height: float, taper: float, bands: Array) -> void:
	var seg := 8
	st.set_normal((Vector3(-WIND.z, 0, WIND.x) * 0.5 + Vector3.UP * 0.9).normalized())
	for band: Array in bands:
		st.set_color(Geo.col(band[2]))
		for k in seg:
			var corners: Array[Vector3] = []
			var us: Array[float] = []
			for c: Array in [[k, 0], [k + 1, 0], [k + 1, 1], [k, 0], [k + 1, 1], [k, 1]]:
				var u := float(c[0]) / seg
				var h := height * lerpf(1.0, taper, u)
				# Le bout s'affine par le bas et par le haut : l'étoffe reste dans l'axe du mât.
				var y := (height - h) * 0.5 + h * float(band[c[1]])
				corners.append(top + WIND * u * length - Vector3(0, y, 0))
				us.append(u)
			for n in corners.size():
				st.set_uv(Vector2(us[n], 0))
				st.add_vertex(corners[n])


func _temple_flags(temple_pos: Vector3) -> void:
	if temple_pos == Vector3.ZERO:
		return   # pas de temple (captures de la v1)
	var st := _flag_tool()
	var rot := Basis(Vector3.UP, PI * 0.5)
	for lx in [-1.05, 1.05]:
		_flag(st, temple_pos + rot * Vector3(lx, 2.5, 0.55), 1.1, 0.9, 0.32, "#2a62b5")
	_flag_node(st)


func _flag_tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	return st


func _flag_node(st: SurfaceTool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = flag_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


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
