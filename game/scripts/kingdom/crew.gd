class_name Crew
extends Node3D
## La vie de la cité (lot 5) : les bâtisseurs sur le chantier pendant le blocage, et quelques passants sur la
## place autour de la tour. Un nœud par personnage, pas de MultiMesh : sur le Pixel (PowerVR), un MultiMesh
## refait à chaque image reste figé ou se dessine de travers. Tout est approximatif, l'œil complète.
##
## Les bâtisseurs (2026-12-14, Steven : « la chaîne » pour les bâtiments, « chacun son métier » pour la tour) :
## - un bâtiment : quatre en file, du tas de briques au pied du mur. La brique passe de main en main, le dernier
##   la pose sur le mur. Côté rue si la caméra la voit, sinon sur la face la mieux vue où il y a la place.
## - un étage de la tour : un maçon au bout du mur de briques (il pose, cale au maillet), et trois porteurs sur
##   la rampe, les briques sur la tête à la montée, les bras ballants à la descente.
## Chaque brique va quelque part, personne ne tape dans le vide, et l'on marche par petits sauts de pion.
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
const STEP := 0.24            ## un pas de pion : un petit saut tous les 24 cm
const CHAIN := 4              ## maillons de la chaîne d'un chantier
const CHAIN_GAP := 0.84       ## d'un maillon au suivant, en mètres
const CHAIN_PERIOD := 1.5     ## secondes entre deux briques reçues par le même maillon
const MASON_PERIOD := 2.6     ## secondes pour une brique posée et calée
const CARRIERS := 3           ## porteurs sur la rampe de la tour
const RAMP_SPEED := 0.55      ## mètres par seconde sur la rampe
const RAMP_PAUSE := 1.2       ## secondes en bas (il charge) et en haut (il donne)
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
## Dans les rues rondes, deux passants sur trois vont de rue en rue : chaque coin de rue et ses voisins (_streets), et
## pour chaque passant, le bout de rue où il marche, de `from` vers `to`, `at` mètres parcourus.
var _ways := {}
var _legs: Array[Dictionary] = []
var _list: Array = []

# Les bâtisseurs.
var _site := Node3D.new()
## Finish joue la fin d'un chantier : les passants trop près s'effacent le temps de la scène.
var quiet_at := Vector3.INF
var quiet_r := 0.0
var _quiet := 0.0
var _acts: Array[Callable] = []        ## un par équipe du chantier, appelé à chaque image avec l'heure `t`
var _site_key := ""
var _one: Mesh                         ## une brique seule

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
		_legs.append({})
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
	_streets()
	for k in _walkers.size():
		if k % 3 == 0:
			_w_r[k] = r.randf_range(KingdomView.PLAZA_IN + 0.5, KingdomView.PLAZA_R - 0.6)
		else:
			_w_r[k] = outer + r.randf_range(0.0, 1.4)
			# rn_show revient souvent : on ne déplace que celui qui n'est pas encore de son côté.
			if _outside_arc(k, _w_ang[k]):
				_w_ang[k] = _front() + rng.randf_range(-FRONT_ARC, FRONT_ARC)


## Les rues que donne le plan (rules/streets.ts), du côté de la caméra : chaque coin, au décimètre, et ceux où il mène.
## Un passant dont la rue est toujours là continue ; les autres repartent d'un coin au hasard.
func _streets() -> void:
	_ways.clear()
	for e: Array in view.map.plan.get("edges", []):
		var ends: Array[Vector2] = [Vector2(float(e[0]), float(e[1])).snappedf(0.1), Vector2(float(e[2]), float(e[3])).snappedf(0.1)]
		if ends.any(_off_street):
			continue
		for s in 2:
			(_ways.get_or_add(ends[s], []) as Array).append(ends[1 - s])
	for k in _legs.size():
		var leg := _legs[k]
		if k % 3 == 0 or _ways.is_empty():
			_legs[k] = {}
		elif leg.is_empty() or not (_ways.get(leg["from"], []) as Array).has(leg["to"]):
			var from: Vector2 = _ways.keys()[rng.randi() % _ways.size()]
			_legs[k] = {"from": from, "to": (_ways[from] as Array).pick_random(), "at": 0.0, "lane": rng.randf_range(0.1, 0.26), "new": true}


## Un coin où les passants ne vont pas : contre le rempart, derrière la tour, ou dans la fontaine de la place.
func _off_street(q: Vector2) -> bool:
	return q.length() > view.map.wall - 1.8 or absf(wrapf(q.angle() - _front(), -PI, PI)) > FRONT_ARC \
			or (view.town != null and view.town.in_fountain(q.x, q.y, 0.3))


## Un passant dans les rues : il va au bout de la sienne, prend une autre rue au coin, et revient sur ses pas dans une
## impasse. Il tient sa droite, et tourne en marchant.
func _stroll(k: int, delta: float, walking: bool) -> void:
	var w := _walkers[k]
	var leg := _legs[k]
	var from: Vector2 = leg["from"]
	var to: Vector2 = leg["to"]
	var length := maxf(from.distance_to(to), 0.01)
	if walking:
		leg["at"] = float(leg["at"]) + _w_speed[k] * delta
		if float(leg["at"]) >= length:
			var next := (_ways.get(to, [from]) as Array).filter(func(q: Vector2) -> bool: return q != from)
			leg["at"] = float(leg["at"]) - length
			leg["from"] = to
			leg["to"] = from if next.is_empty() else next.pick_random()
			from = leg["from"]
			to = leg["to"]
			length = maxf(from.distance_to(to), 0.01)
	var dir := (to - from) / length
	var q := from + dir * minf(float(leg["at"]), length) + Vector2(-dir.y, dir.x) * float(leg["lane"])
	var ease_in := 1.0 if leg.has("new") else 1.0 - exp(-7.0 * delta)
	leg.erase("new")
	var bob := absf(sin(t * 9.0 + k * 1.7)) * 0.04 if walking else 0.0
	w.position = Vector3(lerpf(w.position.x, q.x, ease_in), bob, lerpf(w.position.z, q.y, ease_in))
	w.rotation = Vector3(0, lerp_angle(w.rotation.y, atan2(dir.x, dir.y), ease_in), 0)
	_arms(w, sin(t * 4.5 + k * 0.8) if walking else 0.0)


## L'angle, autour de la tour, du côté où se tient la caméra de l'accueil.
func _front() -> float:
	return atan2(cos(KingdomView.HOME_YAW), sin(KingdomView.HOME_YAW))


func _outside_arc(k: int, a: float) -> bool:
	return k % 3 != 0 and absf(wrapf(a - _front(), -PI, PI)) > FRONT_ARC


## Le focus montre son chantier (rn_site) : l'étage de la tour ou le bâtiment en (i, j). `yaw` : l'angle d'où
## la caméra le regarde (elle tourne autour d'un chantier que la tour cacherait), pour poser l'équipe là où on la voit.
func show_site(is_floor: bool, i: int, j: int, size: int, depth: int, yaw := KingdomView.HOME_YAW) -> void:
	var here := {} if is_floor else view.building_in(i, j)
	var stage := KingdomView.site_stage(float(here.get("progress", 0.0)))
	var key := "%s:%d:%d:%d:%d:%.2f:%.2f:%d" % [is_floor, i, j, size, depth, view.tower.top_y(), yaw, stage]
	_site.visible = true
	if key == _site_key:
		return
	# Tout se calcule depuis l'heure `t` : refaire l'équipe (le chantier change d'étape) ne casse aucun geste.
	_site_key = key
	for c in _site.get_children():
		c.queue_free()
	_acts.clear()
	var toward := Vector3(sin(yaw), 0, cos(yaw))
	if is_floor:
		_floor_site(toward)
	else:
		_building_site(here, view.spot_center(i, j, maxi(size, 1), maxi(depth if depth > 0 else size, 1)), toward)


func hide_site() -> void:
	_site.visible = false


## Le chantier d'un bâtiment : la chaîne, du tas de briques au pied du mur. On essaie les quatre faces de
## l'échafaudage et les deux sens, et on garde la file la mieux vue de la caméra (`toward` : du chantier vers elle)
## qui ne marche ni dans un voisin, ni dans la tour, ni dans le rempart. La rue d'abord : c'est la face de
## l'échelle (+z du modèle), où il y a la place ; la file s'y tient du côté sans échelle.
func _building_site(b: Dictionary, at: Vector3, toward: Vector3) -> void:
	var id := int(b.get("id", -1))
	var c: Vector3 = view.centers.get(id, at)
	var cage := Basis(Vector3.UP, float(b["pol"][2]) if b.has("pol") else 0.0)
	var halves := KingdomView.cage_of(b) * 0.5   # la demi-cage (KingdomView._scaffold_at)
	# Où va la brique : le haut du mur d'aujourd'hui (fondations, murs à mi-hauteur, toit).
	var top: float = view.tops.get(id, 1.6)
	var wall: float = [0.24, top * KingdomView.WALLS_CUT, top][KingdomView.site_stage(float(b.get("progress", 0.0)))]
	var pit := not b.is_empty() and view._is_pit(b)
	if pit:
		# La carrière creusée : la file s'arrête au bord de la fosse, la brique descend sur son premier gradin.
		c = KingdomView._core(b)
		cage = Basis(Vector3.UP, KingdomView._pit_turn(b) if b.has("pol") else 0.0)
		halves = Vector2.ONE * KingdomView.PIT_HALF
		wall = -KingdomView.PIT_STEP_H
	elif not b.is_empty() and b["type"] == "garden":
		wall = minf(wall, 0.3)   # ni murs ni échafaudage : la brique se pose au bord
	var walls := KingdomMap.Footprints.of(_list.filter(func(o: Dictionary) -> bool: return int(o["id"]) != id), 0.25)
	var best := -INF
	var pts: Array[Vector3] = []     # le tas, puis les maillons, du tas au mur
	var dst := c
	for k in 4:
		var n: Vector3 = [cage.z, cage.x, -cage.z, -cage.x][k]
		var half := halves.y if k % 2 == 0 else halves.x
		var l := Vector3.UP.cross(n)
		for dir: float in [-1.0, 1.0]:
			# Le dernier maillon au pied du mur, les autres en biais vers la rue.
			var d := (n * 0.44 + l * dir * 0.9).normalized()
			var e := c + l * dir * 0.45 + n * (half + 0.45)
			var line: Array[Vector3] = [e + d * ((CHAIN - 1) * CHAIN_GAP + 0.52)]
			for m in CHAIN:
				line.append(e + d * (CHAIN - 1 - m) * CHAIN_GAP)
			var score := n.dot(toward) + (0.5 if k == 0 else 0.0) - (0.3 if k == 0 and dir > 0.0 else 0.0)
			for p in line:
				var r := Vector2(p.x, p.z).length()
				if _in(walls, p) or r < Tower.R0 + 0.9 or (view.map.planned() and r > view.map.wall - 0.7):
					score -= 10.0
					break
			if score > best:
				best = score
				pts = line
				dst = c + l * dir * 0.45 + n * (half - 0.14) + Vector3(0, wall, 0)
	var pile: Vector3 = pts.pop_front()
	var d := (pts[0] - pts[1]).normalized()
	_pile(pile, _yaw(d) + PI * 0.5)
	# Personne ne tourne le dos à la caméra : chacun lui fait face, en travers de la file.
	var q := Vector3(-d.z, 0, d.x)
	if q.dot(toward) < 0.0:
		q = -q
	var ch := {"men": [], "bricks": [], "pts": pts, "yr": [], "yg": [], "dst": dst}
	for m in pts.size():
		ch["men"].append(_man(m))
		ch["bricks"].append(_brick_node())
		var prev: Vector3 = pile if m == 0 else pts[m - 1]
		var next: Vector3 = dst if m == pts.size() - 1 else pts[m + 1]
		ch["yr"].append(_yaw(q) + clampf(angle_difference(_yaw(q), _yaw(prev - pts[m])), -1.2, 1.2))
		ch["yg"].append(_yaw(q) + clampf(angle_difference(_yaw(q), _yaw(next - pts[m])), -1.2, 1.2))
	_acts.append(_chain_run.bind(ch))


## L'étage de la tour : le maçon au bout du mur qui monte, les porteurs sur la rampe.
func _floor_site(toward: Vector3) -> void:
	var tw := view.tower
	var y := tw.top_y()
	# Le maçon, sur la terrasse, face au bout du mur de briques : celui des modèles Blender finit toujours du même
	# côté (vers -0,09 rad), en gradins, son premier rang long de 15 cm. Sur une tour large il se tient en dedans du
	# mur, de trois quarts face à la caméra ; sur une tour fine, entre le mur et le parapet, où il reste de la place.
	# Seul là-haut : le sommet d'une haute tour n'a pas la place pour deux.
	var rw := Models._wall_r(tw) - 0.1
	var a_end := -0.09 - 0.08 / rw
	var end := Vector3(cos(a_end) * rw, y + 0.155, sin(a_end) * rw)
	var at := end + (Vector3(-0.45, 0, 0.12) if rw > 1.3 else Vector3(0, 0, 0.45))
	var flat := Vector2(at.x, at.z).limit_length(maxf(tw.top_room() - 0.18, 0.2))
	at = Vector3(flat.x, y, flat.y)
	_acts.append(_mason_run.bind({"man": _man(1, true), "at": at, "yaw": _yaw(end - at), "lay": end, "brick": _brick_node()}))
	# Les porteurs partent de derrière la tour, là où on ne les voit pas charger. Une tour trop basse pour ça :
	# du pied de la rampe, où un tas de briques les attend.
	var base_a := atan2(toward.z, toward.x)
	var span := tw.turns() * TAU
	var a0 := base_a + PI + TAU * floorf((Tower.A0 + span - 2.6 - base_a - PI) / TAU)
	var s0 := maxf((a0 - Tower.A0) / span, 0.0)
	if s0 <= 0.0:
		var foot := tw.ramp_point(0.0, 0.5)
		var along := (foot - tw.ramp_point(0.02, 0.5)).normalized()
		_pile(Vector3(foot.x, foot.y, foot.z) + along * 0.55, _yaw(along))
	var length := 0.0
	var before := tw.ramp_point(s0, 0.5)
	for k in range(1, 33):
		var p := tw.ramp_point(lerpf(s0, 1.0, k / 32.0), 0.5)
		length += before.distance_to(p)
		before = p
	for k in CARRIERS:
		var stack := _part(_brick)
		_site.add_child(stack)
		_acts.append(_ramp_run.bind({"man": _man(k + 2, false, true), "s0": s0, "len": length,
				"phase": float(k) / CARRIERS, "stack": stack}))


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
			if _legs[k].is_empty():
				_place(w, _w_ang[k], _w_r[k], 0.0, false)
			else:
				_stroll(k, delta, false)
			continue
		_w_next[k] -= delta
		if _w_next[k] <= 0.0:
			_w_next[k] = rng.randf_range(4.0, 11.0)
			_w_pause[k] = rng.randf_range(1.0, 3.5)
			if rng.randf() < 0.35:
				_w_dir[k] = -_w_dir[k]
		if not _legs[k].is_empty():
			_stroll(k, delta, true)
			continue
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
	if view.town and view.town.in_fountain(cos(a) * r, sin(a) * r, 0.35):
		return true
	return _blockers.has(Vector2(cos(a) * r, sin(a) * r))


func _work() -> void:
	for a in _acts:
		a.call(t)


## La chaîne. Chaque maillon reçoit la brique d'un côté, pivote, la lance au suivant, revient les mains vides :
## un sur deux a les mains pleines. Le premier la prend sur le tas, le dernier la pose sur le mur.
func _chain_run(now: float, ch: Dictionary) -> void:
	var pts: Array[Vector3] = ch["pts"]
	var count := pts.size()
	for m in count:
		var f := fposmod(now / CHAIN_PERIOD - 0.5 * m, 1.0)
		var pose := _chain_pose(ch["yr"][m], ch["yg"][m], m == 0, f)
		var man: Node3D = ch["men"][m]
		_put(man, pts[m], pose[0], pose[2], pose[3])
		_arm2(man, pose[1], pose[1], 0.05)
		var brick: MeshInstance3D = ch["bricks"][m]
		brick.visible = true
		brick.scale = Vector3.ONE
		if f < 0.32:
			brick.position = _grip(pts[m], pose[0], pose[1], pose[2])
			brick.rotation = Vector3(0, pose[0], 0)
			continue
		var yg: float = ch["yg"][m]
		var from := _grip(pts[m], yg, -1.25)
		brick.rotation = Vector3(minf((f - 0.32) / 0.18, 1.0) * PI, yg, 0)
		if m < count - 1:
			# En l'air, vers les mains tendues du suivant, qui la reçoit à f = 0,5.
			var u := (f - 0.32) / 0.18
			var to := _grip(pts[m + 1], ch["yr"][m + 1], -1.25)
			brick.visible = u < 1.0
			brick.position = from.lerp(to, u) + Vector3(0, (0.16 + 0.12 * from.distance_to(to)) * 4.0 * u * (1.0 - u), 0)
		else:
			# Le dernier la pose sur le mur : elle y reste un instant, puis le mur l'avale.
			var u := minf((f - 0.32) / 0.2, 1.0)
			var to: Vector3 = ch["dst"]
			brick.position = from.lerp(to, u) + Vector3(0, 0.3 * 4.0 * u * (1.0 - u), 0)
			brick.scale = Vector3.ONE * (1.0 - smoothstep(0.82, 1.0, f))


## La pose d'un maillon à l'instant f de son tour (0 : il reçoit) : [angle, bras, penché, tassé]. `yr` : tourné
## vers celui qui lui donne, `yg` : vers celui à qui il donne. `first` : il se penche sur le tas.
func _chain_pose(yr: float, yg: float, first: bool, f: float) -> Array:
	if f < 0.32:
		# Il a la brique : il pivote vers le suivant, la ramène contre lui en route.
		var w := _ease(f / 0.32)
		return [lerp_angle(yr, yg, w), -1.25 + 0.42 * sin(PI * w), 0.62 * (1.0 - smoothstep(0.0, 0.16, f)) if first else 0.0,
				0.08 * maxf(0.0, 1.0 - f / 0.08)]
	if f < 0.5:
		# Il la lance : les bras partent, il suit le geste.
		var u := (f - 0.32) / 0.18
		return [yg, -1.25 - 0.6 * sin(PI * minf(u * 1.3, 1.0)), 0.12 * sin(PI * u), 0.0]
	if f < 0.8:
		# Les mains vides, il revient vers celui d'avant.
		var w := _ease((f - 0.5) / 0.3)
		return [lerp_angle(yg, yr, w), lerpf(-1.25, -0.35, sin(PI * w)), 0.0, 0.0]
	# Il tend les bras (le premier se penche sur le tas).
	var w := _ease((f - 0.8) / 0.2)
	return [yr, lerpf(-1.25, -0.8, w) if first else -1.25 - 0.12 * w, 0.62 * w if first else -0.05 * w, 0.0]


## Le maçon : il se tourne vers sa réserve, en revient une brique dans les mains, se penche et la pose au bout
## du mur, la cale de deux coups de maillet, se redresse. Le mur avale la brique avant la suivante.
func _mason_run(now: float, d: Dictionary) -> void:
	var f := fposmod(now / MASON_PERIOD, 1.0)
	var at: Vector3 = d["at"]
	var yaw: float = d["yaw"]
	var spot: Vector3 = d["lay"]
	var turn := 0.0
	var lean := 0.0
	var squash := 0.0
	var l := -0.3
	var r := -0.3
	if f < 0.2:
		turn = -sin(PI * f / 0.2) * 1.1
		l = -1.15
		r = -1.15
	elif f < 0.38:
		var w := _ease((f - 0.2) / 0.18)
		lean = 0.34 * w
		l = -1.15 + 0.2 * w
		r = l
	elif f < 0.8:
		# Deux coups de maillet, l'autre main sur la brique.
		var beat := fposmod((f - 0.38) / 0.21, 1.0)
		var up := smoothstep(0.0, 0.62, beat) if beat < 0.62 else 1.0 - smoothstep(0.62, 0.8, beat)
		lean = 0.34 - 0.16 * up
		l = -0.95
		r = -0.7 - 1.75 * up
		squash = 0.06 * maxf(0.0, 1.0 - absf(beat - 0.84) / 0.1)
	elif f < 0.86:
		lean = 0.34 * (1.0 - _ease((f - 0.8) / 0.06))
	var man: Node3D = d["man"]
	_put(man, at, yaw + turn, lean, squash)
	_arm2(man, l, r, 0.08)
	var brick: MeshInstance3D = d["brick"]
	brick.visible = f > 0.1
	brick.scale = Vector3.ONE * (1.0 - smoothstep(0.86, 1.0, f))
	brick.rotation = Vector3(0, yaw + (turn if f < 0.38 else 0.0) + PI * 0.5, 0)
	brick.position = _grip(at, yaw + turn, l, lean).lerp(spot, _ease(clampf((f - 0.24) / 0.14, 0.0, 1.0)))


## Un porteur sur la rampe de la tour : il charge en bas, monte les briques sur la tête (du côté du parapet),
## les donne en haut, redescend les bras ballants (du côté du mur).
func _ramp_run(now: float, d: Dictionary) -> void:
	var tw := view.tower
	var man: Node3D = d["man"]
	var length: float = d["len"]
	var s0: float = d["s0"]
	var t_walk := length / RAMP_SPEED
	var half := RAMP_PAUSE + t_walk
	var u := fposmod(now + float(d["phase"]) * half * 2.0, half * 2.0)
	var going := u < half
	if not going:
		u -= half
	# w : son avancée sur le trajet (0 pendant la pause du départ), de bas en haut puis de haut en bas.
	var w := clampf((u - RAMP_PAUSE) / t_walk, 0.0, 1.0)
	var s := lerpf(s0, 1.0, w if going else 1.0 - w)
	var lane := 0.68 if going else 0.3
	var p := tw.ramp_point(s, lane)
	var ahead := tw.ramp_point(clampf(s + (0.004 if going else -0.004), 0.0, 1.0), lane)
	var pause := u < RAMP_PAUSE
	var k := u / RAMP_PAUSE
	var head := man.get_node("brick") as Node3D
	var stack: MeshInstance3D = d["stack"]
	stack.visible = false
	if pause and going:
		# En bas : il se penche, se relève les briques sur la tête.
		head.visible = k > 0.45
		_put(man, p, _yaw(ahead - p), 0.6 * sin(PI * minf(k * 1.6, 1.0)))
		var arm := lerpf(-0.9, -2.85, _ease((k - 0.45) / 0.4)) if k > 0.45 else -0.9
		_arm2(man, arm, arm, 0.2)
	elif pause:
		# En haut : les briques passent de sa tête à la terrasse, où le maçon les prendra.
		var top := tw.ramp_point(1.0, lane)
		head.visible = k < 0.25
		var g := clampf((k - 0.25) / 0.35, 0.0, 1.0)
		var arm := lerpf(-2.85, -1.2, g)
		_put(man, top, _yaw(top - tw.ramp_point(0.996, lane)), 0.18 * sin(PI * minf(k * 2.0, 1.0)))
		_arm2(man, arm, arm, 0.2)
		if k >= 0.25:
			var to := top - Vector3(top.x, 0, top.z).normalized() * 0.5 + Vector3(0, 0.05, 0)
			stack.visible = true
			stack.position = (top + Vector3(0, HEAD_Y + HEAD_R, 0)).lerp(to, _ease(g)) + Vector3(0, 0.12 * sin(PI * g), 0)
			stack.rotation = Vector3(0, man.rotation.y, 0)
			stack.scale = Vector3.ONE * (1.0 - smoothstep(0.7, 1.0, k))
	else:
		head.visible = going
		_put(man, p + Vector3(0, _hop(w * length), 0), _yaw(ahead - p), 0.07)
		if going:
			_arm2(man, -2.85, -2.85, 0.2)
		else:
			var swing := sin(w * length / STEP * PI) * ARM_SWING
			_arm2(man, -swing, swing)


# --- Les pièces du chantier ---------------------------------------------------------------------

func _man(k: int, mallet := false, carry := false) -> Node3D:
	var p := _person(WORKER_ROBES[k % WORKER_ROBES.size()], carry, mallet)
	_site.add_child(p)
	return p


func _brick_node() -> MeshInstance3D:
	if _one == null:
		var st := Geo.begin()
		Geo.box(st, Vector3(0, 0.035, 0), Vector3(0.2, 0.07, 0.11), Geo.col(BRICK), 0.007, 0.0, Geo.col(BRICK_TOP))
		_one = st.commit()
	var mi := _part(_one)
	_site.add_child(mi)
	return mi


## Un tas de briques rangées, posé en p.
func _pile(p: Vector3, turn: float) -> void:
	var st := Geo.begin()
	var b := Basis(Vector3.UP, turn)
	for y in 3:
		for x in (2 if y == 2 else 3):
			for z in 2:
				var at := Vector3((x - (0.5 if y == 2 else 1.0)) * 0.23, 0.04 + y * 0.075, (z - 0.5) * 0.13)
				Geo.box(st, b * at, Vector3(0.21, 0.07, 0.115), Geo.col(BRICK), 0.006, turn, Geo.col(BRICK_TOP))
	var mi := _part(st.commit())
	mi.position = p
	_site.add_child(mi)


## Pose un personnage : où, tourné de `yaw`, penché en avant de `lean`, tassé de `squash` (il s'élargit d'autant).
func _put(p: Node3D, pos: Vector3, yaw: float, lean := 0.0, squash := 0.0) -> void:
	p.position = pos
	p.rotation = Vector3(lean, yaw, 0)
	p.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6)


## Les deux bras, chacun à son angle (négatif : vers l'avant, -2,85 : au-dessus de la tête).
func _arm2(p: Node3D, l: float, r: float, splay := ARM_SPLAY) -> void:
	(p.get_node("arm_l") as Node3D).rotation = Vector3(l, 0, splay)
	(p.get_node("arm_r") as Node3D).rotation = Vector3(r, 0, -splay)


## Où sont les mains d'un personnage debout en `pos`, tourné de `yaw`, les deux bras à l'angle `arm`.
func _grip(pos: Vector3, yaw: float, arm: float, lean := 0.0) -> Vector3:
	return pos + Basis.from_euler(Vector3(lean, yaw, 0)) * Vector3(0, SHOULDER.y - ARM_LEN * cos(arm), 0.07 - ARM_LEN * sin(arm))


func _yaw(d: Vector3) -> float:
	return atan2(d.x, d.z)


func _ease(x: float) -> float:
	return smoothstep(0.0, 1.0, x)


## Le petit saut du pion qui marche, selon la distance parcourue.
func _hop(dist: float) -> float:
	return absf(sin(dist / STEP * PI)) * 0.05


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


## Les bras d'un personnage qui marche. swing : le pas (-1 à 1), ils se balancent à contretemps. Vers l'avant,
## c'est une rotation négative autour de x.
func _arms(p: Node3D, swing: float) -> void:
	_arm2(p, -swing * ARM_SWING, swing * ARM_SWING)
