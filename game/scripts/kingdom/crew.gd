class_name Crew
extends Node3D
## La vie de la cité (lot 5) : les bâtisseurs sur le chantier pendant le focus, et quelques passants sur la
## place autour de la tour. Un nœud par personnage, pas de MultiMesh : sur le Pixel (PowerVR), un MultiMesh
## refait à chaque image reste figé ou se dessine de travers. Tout est approximatif, l'œil complète.
##
## Les bâtisseurs : deux ou trois qui tapent (ils se penchent en cadence), un ou deux qui portent une brique
## sur la tête, du tas au mur et retour. Posés du côté de la caméra, pour qu'on les voie.
## Les passants : quelques-uns font le tour de la place, les autres longent la ville juste au-delà des derniers
## bâtiments, du côté de la caméra (la place est souvent cachée par eux) ; ils s'arrêtent, repartent, font
## demi-tour devant un bâtiment ou au bout de leur côté.
## Le soir, la plupart rentrent ; deux restent dehors.

const SKIN := "#7a4e34"
## Des robes qui se détachent du sable et de l'argile : blanc cassé, indigo, terre cuite, un ocre vif.
const WORKER_ROBES := ["#f2ebdd", "#b4543a", "#3d5a8a", "#f2ebdd", "#d9a441"]
const ROBES := ["#f2ebdd", "#3d5a8a", "#b4543a", "#f2ebdd", "#d9a441", "#5e7a4a", "#f2ebdd", "#8c3f2e"]
## Le petit cône facetté (2026-12-09, Steven a choisi « facetté + bras ») : robe à 8 pans, tête ronde, deux
## bras qui se balancent. 0,8 m de haut : un peu plus grands que nature, comme des figurines de maquette.
const ROBE_R0 := 0.2
const ROBE_R1 := 0.082
const ROBE_H := 0.56
const HEAD_Y := 0.68
const HEAD_R := 0.125
const SHOULDER := Vector3(0.095, 0.5, 0)
const ARM_LEN := 0.27
const ARM_SWING := 0.5        ## radians, en marchant
const ARM_SPLAY := 0.16       ## les bras s'écartent un peu de la robe
const WOOD := "#7a5a3a"
const MALLET := "#8f6a45"
const BRICK := "#b37856"
const BRICK_TOP := "#c98a66"
const N_WALKERS := 10
const FRONT_ARC := 1.3        ## les passants du tour de la ville restent du côté de la caméra (± 75°)
const STAY_OUT := 2           ## passants qui restent dehors la nuit
const WALK_SPEED := 0.55      ## mètres par seconde
const CARRY_SPEED := 0.45
const HAMMER_PERIOD := 0.75   ## secondes entre deux coups
const SHADOW_SIZE := 0.75

var view: KingdomView
var mat: Material
var night := 0.0
var t := 0.0
var rng := RandomNumberGenerator.new()
var _shadow_mat: StandardMaterial3D
var _meshes := {}             ## robe → mesh d'un corps, « bras:robe:maillet » → mesh d'un bras
var _brick: Mesh

# Les passants.
var _walkers: Array[Node3D] = []
var _w_ang := PackedFloat32Array()
var _w_r := PackedFloat32Array()
var _w_dir := PackedFloat32Array()     ## +1 ou -1 : le sens du tour
var _w_speed := PackedFloat32Array()
var _w_pause := PackedFloat32Array()   ## secondes d'arrêt qui restent
var _w_next := PackedFloat32Array()    ## secondes avant le prochain arrêt
var _w_thr := PackedFloat32Array()     ## nuit à partir de laquelle il rentre
var _blockers := KingdomMap.Footprints.new()
var _list: Array = []

# Les bâtisseurs.
var _site := Node3D.new()
## Finish joue la fin d'un chantier : les passants trop près s'effacent le temps de la scène.
var quiet_at := Vector3.INF
var quiet_r := 0.0
var _quiet := 0.0
var _builders: Array[Node3D] = []
var _b_carry := PackedByteArray()      ## 1 : il porte, 0 : il tape
var _b_a := PackedVector3Array()       ## où il tape, ou le tas de briques
var _b_b := PackedVector3Array()       ## le mur, pour celui qui porte
var _b_face := PackedFloat32Array()
var _b_phase := PackedFloat32Array()
var _site_key := ""

# Les scieurs : un par scierie de la maquette (KingdomView.saws), au bout de la lame du côté de la caméra ;
# il pousse une grume dans la lame, en va-et-vient. Il rentre le soir, quand la lame s'arrête ; si la scierie
# est abîmée, la lame ne tourne pas et il attend, debout.
const SAW_STROKE := 2.6        ## secondes d'un aller-retour de la grume
const SAW_GAP := 0.55          ## de lui au bord de la lame
const SAW_HOME := 0.45         ## nuit à partir de laquelle il rentre
var _saw_root := Node3D.new()
var _sawyers: Array[Dictionary] = []   ## personnage, grume, la lame tourne ou non, phase
var _saw_key := ""
var _log: Mesh


func setup(p_view: KingdomView, p_mat: Material) -> void:
	view = p_view
	mat = p_mat
	rng.seed = 2026
	_shadow_mat = StandardMaterial3D.new()
	_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_mat.albedo_color = Color(0.12, 0.08, 0.05, 0.32)
	_shadow_mat.albedo_texture = Shadows.soft_mask(false)
	_shadow_mat.no_depth_test = false
	_brick = _brick_stack()
	add_child(_site)
	_site.visible = false
	add_child(_saw_root)
	for k in N_WALKERS:
		var p := _person(ROBES[k % ROBES.size()], false)
		add_child(p)
		_walkers.append(p)
		_w_ang.append(rng.randf() * TAU)
		_w_r.append(0.0)   # posé par _rings
		_w_dir.append(1.0 if rng.randf() < 0.5 else -1.0)
		_w_speed.append(WALK_SPEED * rng.randf_range(0.75, 1.2))
		_w_pause.append(0.0)
		_w_next.append(rng.randf_range(3.0, 9.0))
		_w_thr.append(2.0 if k < STAY_OUT else rng.randf_range(0.25, 0.7))
	_rings()   # avant le premier royaume reçu : la place et un tour par défaut


## Les bâtiments posés (rn_show) : les passants ne marchent pas au travers.
func set_buildings(list: Array) -> void:
	_list = list
	_blockers = KingdomMap.Footprints.of(list, 0.35)
	_rings()
	for k in _walkers.size():
		# Un passant tombé dans un bâtiment (il vient d'être posé) repart d'un endroit libre de la place.
		for tries in 12:
			if not _blocked(_w_ang[k], _w_r[k]):
				break
			_w_ang[k] = rng.randf() * TAU if k % 3 == 0 else _front() + rng.randf_range(-FRONT_ARC, FRONT_ARC)
	_place_sawyers()


## Un scieur par lame posée (KingdomView.saws, déjà à jour : rn_show dessine la cité avant de nous appeler).
func _place_sawyers() -> void:
	var saws := view.saws()
	var key := ""
	for s in saws:
		key += "%s:%s;" % [(s["rest"] as Transform3D).origin, s["spins"]]
	if key == _saw_key:
		return
	_saw_key = key
	for c in _saw_root.get_children():
		c.queue_free()
	_sawyers.clear()
	if _log == null:
		var st := Geo.begin()
		Geo.cylinder(st, Vector3(0, -0.32, 0), 0.1, 0.1, 0.64, 8, Geo.col("#8d6f56"), true, true, Geo.col("#cfb28f"))
		_log = st.commit()
	var cam := Vector3(sin(KingdomView.HOME_YAW), 0, cos(KingdomView.HOME_YAW))
	for s in saws:
		var rest: Transform3D = s["rest"]
		# Le plan de la lame, à l'horizontale : il se tient à son bout tourné vers la caméra, face à elle.
		var along := Vector3(rest.basis.x.x, 0, rest.basis.x.z).normalized()
		if along.dot(cam) > 0.0:
			along = -along
		var root := Node3D.new()
		root.position = Vector3(rest.origin.x, 0, rest.origin.z) + along * (KingdomView.SAW_RADIUS + SAW_GAP)
		root.rotation = Vector3(0, atan2(-along.x, -along.z), 0)
		_saw_root.add_child(root)
		var man := _person(WORKER_ROBES[_sawyers.size() % WORKER_ROBES.size()], false)
		root.add_child(man)
		var wood := _part(_log)
		wood.rotation = Vector3(PI * 0.5, 0, 0)   # couchée, vers la lame
		root.add_child(wood)
		_sawyers.append({"root": root, "man": man, "log": wood, "spins": s["spins"], "phase": rng.randf() * SAW_STROKE})


## Le cercle de chaque passant : un sur trois sur la place, les autres autour de la ville (built_r : le bord des
## bâtiments les plus loin de la tour), dans l'arc tourné vers la caméra.
func _rings() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var outer := maxf(view.built_r, KingdomView.PLAZA_R) + 0.9
	# Sur les parcelles en éventail, les rues font le tour de la tour : les passants les suivent, du côté de
	# la caméra. Le plan (rules/fan.ts) donne les bouts de rue ronde tracés : x, z, x, z, demi-largeur, classe 1.
	var streets: Array[float] = []
	if view.map.is_fan():
		for e: Array in view.map.plan.get("edges", []):
			var m := Vector2(float(e[0]) + float(e[2]), float(e[1]) + float(e[3])) * 0.5
			var at := snappedf(Vector2(float(e[0]), float(e[1])).length(), 0.1)
			if int(e[5]) == 1 and at > KingdomView.PLAZA_R + 1.0 and not streets.has(at) \
					and absf(wrapf(atan2(m.y, m.x) - _front(), -PI, PI)) < FRONT_ARC:
				streets.append(at)
		streets.sort()
	var n := 0
	for k in _walkers.size():
		if k % 3 == 0:
			_w_r[k] = r.randf_range(KingdomView.PLAZA_IN + 0.5, KingdomView.PLAZA_R - 0.6)
		else:
			if streets.is_empty():
				_w_r[k] = outer + r.randf_range(0.0, 1.4)
			else:
				_w_r[k] = streets[n % streets.size()] + r.randf_range(-0.45, 0.45)
				n += 1
			# rn_show revient souvent : on ne déplace que celui qui n'est pas encore de son côté.
			if _outside_arc(k, _w_ang[k]):
				_w_ang[k] = _front() + rng.randf_range(-FRONT_ARC, FRONT_ARC)


## L'angle, autour de la tour, du côté où se tient la caméra de l'accueil.
func _front() -> float:
	return atan2(cos(KingdomView.HOME_YAW), sin(KingdomView.HOME_YAW))


func _outside_arc(k: int, a: float) -> bool:
	return k % 3 != 0 and absf(wrapf(a - _front(), -PI, PI)) > FRONT_ARC


## Le focus montre son chantier (rn_site) : l'étage de la tour ou le bâtiment en (i, j).
func show_site(is_floor: bool, i: int, j: int, size: int, depth: int) -> void:
	var key := "%s:%d:%d:%d:%d:%.2f" % [is_floor, i, j, size, depth, view.tower.top_y()]
	_site.visible = true
	if key == _site_key:
		return
	_site_key = key
	for b in _builders:
		b.queue_free()
	_builders.clear()
	_b_carry.clear()
	_b_a.clear()
	_b_b.clear()
	_b_face.clear()
	_b_phase.clear()
	# Vers la caméra de l'accueil : les bâtisseurs se tiennent de ce côté-là.
	var yaw := KingdomView.HOME_YAW
	var toward := Vector3(sin(yaw), 0, cos(yaw))
	var side := toward.cross(Vector3.UP)
	if is_floor:
		var y := view.tower.top_y()
		var room := view.tower.top_room()
		var base_a := atan2(toward.z, toward.x)
		# Ceux qui tapent, en arc devant (trois s'il y a la place, deux sur le sommet fin d'une haute tour), sans
		# se toucher ; un qui porte, le long du bord.
		var rb := room * 0.6
		var n := 3 if room > 0.95 else 2
		var da := clampf(2.0 * asin(minf(0.23 / rb, 1.0)), 0.75, 1.2)
		for k in n:
			var a := base_a + (k - (n - 1) * 0.5) * da
			var p := Vector3(cos(a) * rb, y, sin(a) * rb)
			_add_builder(false, p, p, atan2(-p.x, -p.z))
		var a0 := base_a - 1.3
		var a1 := base_a + 1.3
		var rc := room * 0.9
		_add_builder(true, Vector3(cos(a0) * rc, y, sin(a0) * rc), Vector3(cos(a1) * rc, y, sin(a1) * rc), 0.0)
	else:
		var dp := maxi(depth if depth > 0 else size, 1)
		var c := view.spot_center(i, j, maxi(size, 1), dp)
		var hx := maxi(size, 1) * KingdomMap.CELL * 0.5
		var hz := dp * KingdomMap.CELL * 0.5
		# Sur une parcelle en éventail, le chantier est tourné : son tour aussi.
		var turn := Basis()
		var here := view.building_in(i, j)
		if here.has("arc"):
			var f := KingdomMap.frame_of(here)
			var h := KingdomMap.half_of(here)
			turn = f.basis
			hx = h.x
			hz = h.y
		# Les autres bâtiments : personne ne se tient dedans.
		var others: Array = []
		for b: Dictionary in _list:
			if int(b["i"]) != i or int(b["j"]) != j:
				others.append(b)
		var walls := KingdomMap.Footprints.of(others, 0.25)
		# Le tour du chantier, juste devant l'échafaudage (dedans, ses planches les cacheraient), les places
		# du côté de la caméra d'abord ; les bâtisseurs y tapent, à un mètre au moins l'un de l'autre.
		var spots: Array = []
		for k in 32:
			var a := TAU * k / 32.0
			var d := Vector3(cos(a), 0, sin(a))
			var reach := 1.0 / maxf(absf(d.x) / (hx + 0.45), absf(d.z) / (hz + 0.45))
			d = turn * d
			spots.append([d.dot(toward), c + d * reach, d])
		spots.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		var n := 2 if size <= 1 else 3
		var taken: Array[Vector3] = []
		var out := toward
		for sp in spots:
			var p: Vector3 = sp[1]
			if _in(walls, p) or taken.any(func(q: Vector3) -> bool: return q.distance_to(p) < 1.0):
				continue
			if taken.is_empty():
				out = sp[2]
			taken.append(p)
			_add_builder(false, p, p, atan2(c.x - p.x, c.z - p.z))
			if taken.size() >= n:
				break
		# Celui qui porte : d'un tas un peu plus loin jusqu'au premier qui tape.
		if not taken.is_empty():
			var to := taken[0] + out * 0.2 + side * 0.6
			var pile := to + out * 1.6
			if not _in(walls, pile) and not _in(walls, to):
				_add_builder(true, pile, to, 0.0)


func hide_site() -> void:
	_site.visible = false


func _add_builder(carry: bool, a: Vector3, b: Vector3, face: float) -> void:
	var p := _person(WORKER_ROBES[_builders.size() % WORKER_ROBES.size()], carry, not carry)
	_site.add_child(p)
	p.position = a
	_builders.append(p)
	_b_carry.append(1 if carry else 0)
	_b_a.append(a)
	_b_b.append(b)
	_b_face.append(face)
	_b_phase.append(rng.randf() * 10.0)


func _process(delta: float) -> void:
	t += delta
	_walk(delta)
	if _site.visible:
		_work()
	if not _sawyers.is_empty():
		_saw_work()


## Le scieur penché sur sa grume, les deux mains dessus : il la pousse dans la lame (son bout y entre),
## la ramène, recommence.
func _saw_work() -> void:
	for sw in _sawyers:
		var root: Node3D = sw["root"]
		root.visible = night < SAW_HOME
		if not root.visible:
			continue
		var man: Node3D = sw["man"]
		var al := man.get_node("arm_l") as Node3D
		var ar := man.get_node("arm_r") as Node3D
		var s := 0.0
		if sw["spins"]:
			s = 0.5 - 0.5 * cos(TAU * fposmod((t + float(sw["phase"])) / SAW_STROKE, 1.0))
			man.rotation = Vector3(0.34 + 0.14 * s, 0, 0)
			al.rotation = Vector3(-0.95 - 0.25 * s, 0, ARM_SPLAY * 0.5)
			ar.rotation = Vector3(-0.95 - 0.25 * s, 0, -ARM_SPLAY * 0.5)
		else:
			man.rotation = Vector3.ZERO
			_arms(man, 0.0)
		man.position = Vector3(0, 0, 0.12 * s)
		(sw["log"] as Node3D).position = Vector3(0, 0.1, 0.5 + 0.12 * s)


func _walk(delta: float) -> void:
	_quiet = move_toward(_quiet, 1.0 if quiet_at != Vector3.INF else 0.0, delta * 2.5)
	for k in _walkers.size():
		var w := _walkers[k]
		if _quiet > 0.0 and quiet_at != Vector3.INF:
			w.scale = Vector3.ONE * maxf(lerpf(1.0, smoothstep(quiet_r, quiet_r + 1.0, w.position.distance_to(quiet_at)), _quiet), 0.001)
		elif w.scale.x < 1.0:
			w.scale = Vector3.ONE * minf(w.scale.x + delta * 2.5, 1.0)
		w.visible = night < _w_thr[k]
		if not w.visible:
			continue
		if _w_pause[k] > 0.0:
			_w_pause[k] -= delta
			_place(w, _w_ang[k], _w_r[k], 0.0, false)
			continue
		_w_next[k] -= delta
		if _w_next[k] <= 0.0:
			_w_next[k] = rng.randf_range(4.0, 11.0)
			_w_pause[k] = rng.randf_range(1.0, 3.5)
			if rng.randf() < 0.35:
				_w_dir[k] = -_w_dir[k]
		var step := _w_dir[k] * _w_speed[k] * delta / _w_r[k]
		if _blocked(_w_ang[k] + step * 6.0, _w_r[k]) or _outside_arc(k, _w_ang[k] + step * 6.0):
			# Un bâtiment devant : un temps d'arrêt, puis demi-tour.
			_w_dir[k] = -_w_dir[k]
			_w_pause[k] = rng.randf_range(0.6, 1.6)
			continue
		_w_ang[k] += step
		_place(w, _w_ang[k], _w_r[k], _w_dir[k], true)


## Un passant sur son cercle : debout (il regarde la tour) ou en marche (il regarde où il va).
func _place(w: Node3D, a: float, r: float, dir: float, walking: bool) -> void:
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	var face: float
	if walking:
		var tangent := Vector3(-sin(a), 0, cos(a)) * dir
		face = atan2(tangent.x, tangent.z)
	else:
		face = atan2(-p.x, -p.z)
	var bob := absf(sin(t * 9.0 + a * 13.0)) * 0.04 if walking else 0.0
	w.position = p + Vector3(0, bob, 0)
	w.rotation = Vector3(0, face, 0)
	_arms(w, sin(t * 4.5 + a * 6.5) if walking else 0.0)


func _in(walls: KingdomMap.Footprints, p: Vector3) -> bool:
	return walls.has3(p)


func _blocked(a: float, r: float) -> bool:
	return _blockers.has(Vector2(cos(a) * r, sin(a) * r))


func _work() -> void:
	for k in _builders.size():
		var b := _builders[k]
		var ph := t + _b_phase[k]
		if _b_carry[k] == 0:
			# Il tape : il se penche d'un coup, puis se redresse lentement.
			var u := fposmod(ph / HAMMER_PERIOD, 1.0)
			var lean := (1.0 - u) * (1.0 - u) * 0.45
			b.position = _b_a[k] - Vector3(0, lean * 0.1, 0)
			b.rotation = Vector3(lean, _b_face[k], 0)
			_arms(b, 0.0, u)
		else:
			# Il porte : du tas au mur et retour, la brique sur la tête à l'aller seulement.
			var span := _b_a[k].distance_to(_b_b[k])
			var lap := span * 2.0 / CARRY_SPEED + 1.6
			var u := fposmod(ph, lap)
			var go := span / CARRY_SPEED
			var s: float
			var going := true
			if u < go:
				s = u / go
			elif u < go + 0.8:
				s = 1.0
			elif u < go * 2.0 + 0.8:
				s = 1.0 - (u - go - 0.8) / go
				going = false
			else:
				s = 0.0
			var p := _b_a[k].lerp(_b_b[k], s)
			var d := (_b_b[k] - _b_a[k]) * (1.0 if going else -1.0)
			var moving := (u < go) or (u > go + 0.8 and u < go * 2.0 + 0.8)
			var bob := absf(sin(ph * 9.0)) * 0.04 if moving else 0.0
			b.position = p + Vector3(0, bob, 0)
			b.rotation = Vector3(0, atan2(d.x, d.z), 0)
			var brick: Node3D = b.get_node_or_null("brick")
			var holding := going and u < go + 0.4
			if brick:
				brick.visible = holding
			_arms(b, sin(ph * 4.5) if moving else 0.0, -1.0, holding)


## Un personnage : robe, tête, deux bras, une ombre douce au sol ; une brique sur la tête s'il porte, un
## maillet dans la main droite s'il tape.
func _person(robe: String, carry: bool, hammer := false) -> Node3D:
	var root := Node3D.new()
	if not _meshes.has(robe):
		var st := Geo.begin()
		Geo.cylinder(st, Vector3.ZERO, ROBE_R0, ROBE_R1, ROBE_H, 8, Geo.col(robe), true, false)
		Geo.sphere(st, Vector3(0, HEAD_Y, 0), HEAD_R, 6, 10, Geo.col(SKIN))
		_meshes[robe] = st.commit()
	root.add_child(_part(_meshes[robe]))
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "arm_l" if side > 0.0 else "arm_r"
		arm.position = Vector3(side * SHOULDER.x, SHOULDER.y, 0)
		arm.add_child(_part(_arm(robe, hammer and side < 0.0)))
		root.add_child(arm)
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(SHADOW_SIZE, SHADOW_SIZE)
	shadow.mesh = plane
	shadow.material_override = _shadow_mat
	shadow.position = Vector3(0, 0.02, 0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shadow)
	if carry:
		var brick := _part(_brick)
		brick.name = "brick"
		brick.position = Vector3(0, HEAD_Y + HEAD_R - 0.005, 0)
		root.add_child(brick)
	_arms(root, 0.0)
	return root


func _part(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Un bras qui pend sous l'épaule : manche à 5 pans, la main au bout, le maillet tenu vers l'avant.
func _arm(robe: String, mallet: bool) -> Mesh:
	var key := "bras:%s:%s" % [robe, mallet]
	if not _meshes.has(key):
		var st := Geo.begin()
		var hand := Vector3(0, -ARM_LEN, 0)
		Geo.cylinder(st, Vector3(0, -0.25, 0), 0.026, 0.036, 0.26, 5, Geo.col(robe), true, true)
		Geo.sphere(st, hand, 0.034, 3, 6, Geo.col(SKIN))
		if mallet:
			Geo.box(st, hand + Vector3(0, 0, 0.07), Vector3(0.018, 0.018, 0.16), Geo.col(WOOD))
			Geo.box(st, hand + Vector3(0, 0, 0.16), Vector3(0.06, 0.06, 0.08), Geo.col(MALLET), 0.008)
		_meshes[key] = st.commit()
	return _meshes[key]


## Deux briques l'une sur l'autre, la seconde un peu tournée.
func _brick_stack() -> Mesh:
	var st := Geo.begin()
	var size := Vector3(0.21, 0.062, 0.11)
	Geo.box(st, Vector3(0, 0.031, 0), size, Geo.col(BRICK), 0.007, 0.0, Geo.col(BRICK_TOP))
	Geo.box(st, Vector3(0.012, 0.094, 0), size, Geo.col(BRICK), 0.007, 0.35, Geo.col(BRICK_TOP))
	return st.commit()


## Les bras d'une image. swing : le pas (-1 à 1), ils se balancent à contretemps ; hammer (0 à 1, 0 = l'impact)
## : il lève le maillet jusqu'à 0,8 puis frappe, l'autre main tient la pièce ; hold : les deux bras levés sous
## la brique. Vers l'avant, c'est une rotation négative autour de x.
func _arms(p: Node3D, swing: float, hammer := -1.0, hold := false) -> void:
	var al := p.get_node("arm_l") as Node3D
	var ar := p.get_node("arm_r") as Node3D
	if hold:
		al.rotation = Vector3(-2.85, 0, 0.28)
		ar.rotation = Vector3(-2.85, 0, -0.28)
	elif hammer >= 0.0:
		var up := smoothstep(0.0, 0.8, hammer) if hammer < 0.8 else 1.0 - smoothstep(0.8, 1.0, hammer)
		ar.rotation = Vector3(-0.45 - 1.95 * up, 0, -ARM_SPLAY * 0.5)
		al.rotation = Vector3(-0.75, 0, ARM_SPLAY)
	else:
		al.rotation = Vector3(-swing * ARM_SWING, 0, ARM_SPLAY)
		ar.rotation = Vector3(swing * ARM_SWING, 0, -ARM_SPLAY)
