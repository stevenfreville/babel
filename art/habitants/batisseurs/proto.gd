extends Crew
## Les bâtisseurs d'un chantier : trois essais (2026-12-14), filmés par film.gd. Rien de ceci n'est dans le jeu.
##   a « La chaîne »         : les briques passent de main en main, du tas au mur (sur la rampe, pour la tour).
##   b « Chacun son métier » : un maçon pose et tape, un porteur monte les briques, un gâcheur remue le mortier.
##   c « Ho ! Hisse ! »      : l'équipe tire la corde en cadence, le plateau de briques monte par à-coups.
## Dans les trois : personne ne tape dans le vide, personne n'est caché derrière un autre, chaque brique va
## quelque part, et on marche par petits sauts de pion au lieu de glisser.

const STEP := 0.24            ## un pas de pion, en mètres
const ROPE := "#e9dcc0"
const TIMBER := "#b98a55"
const TROUGH := "#9a8468"
const MORTAR := "#d8cdb8"

var variant := "a"
var _acts: Array[Callable] = []
var _toward := Vector3.BACK   ## du chantier vers la caméra, à plat
var _right := Vector3.RIGHT   ## la droite de l'écran, à plat
var _one: Mesh
var _units := {}


func show_site(is_floor: bool, i: int, j: int, size: int, depth: int) -> void:
	var key := "%s:%d:%d:%d:%d:%.2f:%s" % [is_floor, i, j, size, depth, view.tower.top_y(), variant]
	_site.visible = true
	if key == _site_key:
		return
	_site_key = key
	for c in _site.get_children():
		c.queue_free()
	_acts.clear()
	var yaw: float = get_parent()._site_yaw
	_toward = Vector3(sin(yaw), 0, cos(yaw))
	_right = Vector3.UP.cross(_toward)
	if is_floor:
		call("_floor_" + variant)
	else:
		call("_house_" + variant, _measure(view.building_in(i, j)))


func _work() -> void:
	for a in _acts:
		a.call(t)


# --- Les pièces ---------------------------------------------------------------------------------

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


## Une boîte d'un mètre, de y = 0 à 1 : une poutre ou une corde, une fois tendue par _aim.
func _stick(hex: String) -> MeshInstance3D:
	if not _units.has(hex):
		var st := Geo.begin()
		Geo.box(st, Vector3(0, 0.5, 0), Vector3.ONE, Geo.col(hex))
		_units[hex] = st.commit()
	var mi := _part(_units[hex])
	_site.add_child(mi)
	return mi


func _aim(n: Node3D, a: Vector3, b: Vector3, thick: float) -> void:
	var d := b - a
	var length := maxf(d.length(), 0.001)
	var y := d / length
	var x := y.cross(Vector3.BACK)
	if x.length() < 0.05:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	n.transform = Transform3D(Basis(x * thick, y * length, x.cross(y) * thick), a)


func _beam(a: Vector3, b: Vector3, thick: float, hex := TIMBER) -> MeshInstance3D:
	var s := _stick(hex)
	_aim(s, a, b, thick)
	return s


## Un tas de briques rangées, posé en p.
func _pile(p: Vector3, turn: float, rows := 3) -> void:
	var st := Geo.begin()
	var b := Basis(Vector3.UP, turn)
	for y in rows:
		var last := y == rows - 1
		for x in (2 if last else 3):
			for z in 2:
				var at := Vector3((x - (0.5 if last else 1.0)) * 0.23, 0.04 + y * 0.075, (z - 0.5) * 0.13)
				Geo.box(st, b * at, Vector3(0.21, 0.07, 0.115), Geo.col(BRICK), 0.006, turn, Geo.col(BRICK_TOP))
	var mi := _part(st.commit())
	mi.position = p
	_site.add_child(mi)


func _put(p: Node3D, pos: Vector3, yaw: float, lean := 0.0, squash := 0.0, roll := 0.0) -> void:
	p.position = pos
	p.rotation = Vector3(lean, yaw, roll)
	p.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6)


func _arm2(p: Node3D, l: float, r: float, splay := ARM_SPLAY) -> void:
	(p.get_node("arm_l") as Node3D).rotation = Vector3(l, 0, splay)
	(p.get_node("arm_r") as Node3D).rotation = Vector3(r, 0, -splay)


## Où sont les mains d'un personnage debout en `pos`, tourné de `yaw`, les deux bras à l'angle `arm`.
func _grip(pos: Vector3, yaw: float, arm: float, lean := 0.0, out := 0.07) -> Vector3:
	var l := Vector3(0, SHOULDER.y - ARM_LEN * cos(arm), -ARM_LEN * sin(arm) + out)
	return pos + Basis.from_euler(Vector3(lean, yaw, 0)) * l


func _yaw(d: Vector3) -> float:
	return atan2(d.x, d.z)


func _ease(x: float) -> float:
	return smoothstep(0.0, 1.0, x)


## Le petit saut du pion qui marche, selon la distance parcourue.
func _hop(dist: float) -> float:
	return absf(sin(dist / STEP * PI)) * 0.05


## Le chantier d'un bâtiment : son centre, la hauteur de ses murs aujourd'hui, et le côté où l'on travaille :
## n vers la rue (la face de l'échelle de la cage, +z), l le long de la rue (l'échelle est du côté +l). Si la rue
## tourne le dos à la caméra, la face la plus tournée vers elle.
func _measure(b: Dictionary) -> Dictionary:
	var id := int(b["id"])
	var cage := Basis(Vector3.UP, float(b["pol"][2]) if b.has("pol") else 0.0)
	var stage := KingdomView.site_stage(float(b.get("progress", 0.0)))
	var top: float = view.tops[id]
	var wall: float = [0.24, top * KingdomView.WALLS_CUT, top][stage]
	var dm := KingdomMap.dims(b)
	var n := cage.z
	if n.dot(_toward) < 0.1:
		for cand: Vector3 in [cage.x, -cage.x, -cage.z]:
			if cand.dot(_toward) > n.dot(_toward):
				n = cand
	return {"c": view.centers[id], "cage": cage, "stage": stage, "wall": wall,
			"scaf": top if stage == 0 else maxf(top * 1.04, 1.6), "n": n, "l": Vector3.UP.cross(n),
			"half": mini(dm.x, dm.y) * KingdomMap.CELL * 0.42}


## Un point du chantier : x le long de la rue, z vers la rue, depuis le centre du bâtiment.
func _spot(h: Dictionary, x: float, z: float, y := 0.0) -> Vector3:
	return (h["c"] as Vector3) + (h["l"] as Vector3) * x + (h["n"] as Vector3) * z + Vector3(0, y, 0)


# --- A · La chaîne ------------------------------------------------------------------------------
# Chacun reçoit la brique d'un côté, pivote, la lance au suivant : un sur deux a les mains pleines.

func _house_a(h: Dictionary) -> void:
	var half: float = h["half"]
	# La chaîne longe la rue, du tas jusqu'au pied du mur, à l'écart de l'échelle.
	var e := _spot(h, -0.45, half + 0.45)
	var d := ((h["n"] as Vector3) * 0.44 - (h["l"] as Vector3) * 0.9).normalized()
	var q := Vector3(-d.z, 0, d.x)
	if q.dot(_toward) < 0.0:
		q = -q
	var pts: Array[Vector3] = []
	var faces: Array[float] = []
	for k in 4:
		pts.append(e + d * (3 - k) * 0.84)
		faces.append(_yaw(q))
	var pile := pts[0] + d * 0.52
	_pile(pile, _yaw(d) + PI * 0.5)
	_chain(pts, faces, pile + Vector3(0, 0.2, 0), _spot(h, -0.45, half - 0.14, h["wall"]), 1.5, true)


func _floor_a() -> void:
	var tw := view.tower
	var base_a := atan2(_toward.z, _toward.x)
	var span := tw.turns() * TAU
	var a1 := Tower.A0 + span
	# Le passage de la rampe devant la caméra, le plus haut : la chaîne s'y tient, d'un bord de la tour à l'autre.
	var ac := base_a + TAU * floorf((a1 - 1.4 - base_a) / TAU)
	var mid := tw.ramp_point((ac - Tower.A0) / span, 0.5)
	var da := clampf(1.0 / Vector2(mid.x, mid.z).length(), 0.4, 0.6)
	var pts: Array[Vector3] = []
	var faces: Array[float] = []
	var count := 6
	for k in range(-1, count + 1):
		var s := (ac + (k - (count - 1) * 0.5) * da - Tower.A0) / span
		var p := tw.ramp_point(clampf(s, 0.0, 1.0), 0.5)
		pts.append(p)
		faces.append(_yaw(Vector3(p.x, 0, p.z)))
	# Le premier et le dernier point sont ceux d'avant et d'après, derrière la tour : la brique en vient, y repart.
	var src: Vector3 = pts.pop_front() + Vector3(0, 0.42, 0)
	var dst: Vector3 = pts.pop_back() + Vector3(0, 0.42, 0)
	faces.pop_front()
	faces.pop_back()
	_chain(pts, faces, src, dst, 1.5, false)
	_top_mason(0)


## pts : de la source (le tas) au mur. `bend` : le premier se penche sur le tas, le dernier pose sur le mur ;
## sinon la brique arrive de `src` en volant et repart vers `dst` (la chaîne continue hors de vue).
func _chain(pts: Array[Vector3], faces: Array[float], src: Vector3, dst: Vector3, period: float, bend: bool) -> void:
	var ch := {"men": [], "bricks": [], "pts": pts, "yr": [], "yg": [], "src": src, "dst": dst, "p": period, "bend": bend}
	for j in pts.size():
		ch["men"].append(_man(j))
		ch["bricks"].append(_brick_node())
		var prev: Vector3 = src if j == 0 else pts[j - 1]
		var next: Vector3 = dst if j == pts.size() - 1 else pts[j + 1]
		ch["yr"].append(faces[j] + clampf(angle_difference(faces[j], _yaw(prev - pts[j])), -1.2, 1.2))
		ch["yg"].append(faces[j] + clampf(angle_difference(faces[j], _yaw(next - pts[j])), -1.2, 1.2))
	if not bend:
		ch["first"] = _brick_node()
	_acts.append(_chain_run.bind(ch))


## La pose d'un maillon à l'instant f de son tour (0 : il reçoit) : [angle, bras, penché, tassé].
func _chain_pose(ch: Dictionary, j: int, f: float) -> Array:
	var yr: float = ch["yr"][j]
	var yg: float = ch["yg"][j]
	var bend: bool = ch["bend"] and j == 0
	if f < 0.32:
		# Il a la brique : il pivote vers le suivant, la ramène contre lui en route.
		var w := _ease(f / 0.32)
		return [lerp_angle(yr, yg, w), -1.25 + 0.42 * sin(PI * w), (0.62 * (1.0 - smoothstep(0.0, 0.16, f)) if bend else 0.0),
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
	return [yr, lerpf(-1.25, -0.8, w) if bend else -1.25 - 0.12 * w, 0.62 * w if bend else -0.05 * w, 0.0]


func _chain_run(now: float, ch: Dictionary) -> void:
	var pts: Array[Vector3] = ch["pts"]
	var count := pts.size()
	var period: float = ch["p"]
	for j in count:
		var f := fposmod(now / period - 0.5 * j, 1.0)
		var pose := _chain_pose(ch, j, f)
		var man: Node3D = ch["men"][j]
		_put(man, pts[j], pose[0], pose[2], pose[3])
		_arm2(man, pose[1], pose[1], 0.05)
		var brick: MeshInstance3D = ch["bricks"][j]
		var last := j == count - 1
		brick.scale = Vector3.ONE
		if f < 0.32:
			brick.visible = true
			brick.position = _grip(pts[j], pose[0], pose[1], pose[2])
			brick.rotation = Vector3(0, pose[0], 0)
		elif not last or not ch["bend"]:
			# En l'air, vers les mains tendues du suivant.
			var u := (f - 0.32) / 0.18
			brick.visible = u < 1.0
			var from := _grip(pts[j], ch["yg"][j], -1.25)
			var to: Vector3 = ch["dst"] if last else _grip(pts[j + 1], ch["yr"][j + 1], -1.25)
			brick.position = from.lerp(to, u) + Vector3(0, (0.16 + 0.12 * from.distance_to(to)) * 4.0 * u * (1.0 - u), 0)
			brick.rotation = Vector3(u * PI, ch["yg"][j], 0)
		else:
			# Le dernier la pose sur le mur : elle y reste un instant, puis le mur l'avale.
			var u := minf((f - 0.32) / 0.2, 1.0)
			var from := _grip(pts[j], ch["yg"][j], -1.25)
			var to: Vector3 = ch["dst"]
			brick.visible = true
			brick.position = from.lerp(to, u) + Vector3(0, 0.3 * 4.0 * u * (1.0 - u), 0)
			brick.rotation = Vector3(u * PI, ch["yg"][j], 0)
			brick.scale = Vector3.ONE * (1.0 - smoothstep(0.82, 1.0, f))
	if ch.has("first"):
		# La brique qui arrive de derrière la tour, lancée par un maillon qu'on ne voit pas.
		var f := fposmod(now / period + 0.5, 1.0)
		var u := (f - 0.32) / 0.18
		var b: MeshInstance3D = ch["first"]
		b.visible = u >= 0.0 and u < 1.0
		if b.visible:
			var to := _grip(pts[0], ch["yr"][0], -1.25)
			var from: Vector3 = ch["src"]
			b.position = from.lerp(to, u) + Vector3(0, (0.16 + 0.12 * from.distance_to(to)) * 4.0 * u * (1.0 - u), 0)
			b.rotation = Vector3(u * PI, ch["yr"][0], 0)


# --- B · Chacun son métier ----------------------------------------------------------------------

func _house_b(h: Dictionary) -> void:
	var half: float = h["half"]
	var wall: float = h["wall"]
	var n: Vector3 = h["n"]
	# Le maçon, debout sur le mur côté rue : il pose la brique devant ses pieds, la cale, recule d'un pas.
	var l: Vector3 = h["l"]
	_mason(1, _spot(h, 0.0, half - 0.13, wall), _yaw(-l), l, 0.36, _spot(h, -0.36, half - 0.13, wall), 2.6, -1.0, true)
	# Le porteur : du tas à l'échelle, il monte, passe ses briques par-dessus le mur, redescend.
	var pile := _spot(h, 0.55, 3.0)
	_pile(_spot(h, 1.05, 3.0), _yaw(n))
	var up := clampf(wall - 0.42, 0.0, 1.0)
	_acts.append(_ladder_run.bind({"man": _man(2, false, true), "pile": pile, "foot": _spot(h, 0.55, 1.56),
			"top": _spot(h, 0.55, 1.56 - 0.27 * up / 1.09, up), "face": _yaw(-n),
			"over": _spot(h, 0.55, half - 0.13, wall), "brick": _stack_node()}))
	# Le gâcheur : il remue le mortier dans son auge, et s'essuie le front de temps en temps.
	var trough := _spot(h, -1.0, 2.6)
	var st := Geo.begin()
	Geo.box(st, Vector3(0, 0.07, 0), Vector3(0.62, 0.14, 0.38), Geo.col(TROUGH), 0.02, _yaw(_right))
	Geo.box(st, Vector3(0, 0.125, 0), Vector3(0.52, 0.04, 0.28), Geo.col(MORTAR), 0.0, _yaw(_right))
	var mi := _part(st.commit())
	mi.position = trough
	_site.add_child(mi)
	_acts.append(_mix_run.bind({"man": _man(0), "at": trough - _toward * 0.46, "trough": trough, "pole": _stick(WOOD)}))


func _floor_b() -> void:
	_top_mason(1)
	# Les porteurs montent la rampe, les briques sur la tête, et redescendent les bras ballants.
	var tw := view.tower
	var base_a := atan2(_toward.z, _toward.x)
	var span := tw.turns() * TAU
	var a1 := Tower.A0 + span
	var a0 := maxf(base_a + PI + TAU * floorf((a1 - 2.6 - base_a - PI) / TAU), Tower.A0 + 0.3)
	var s0 := (a0 - Tower.A0) / span
	var length := 0.0
	var before := tw.ramp_point(s0, 0.5)
	for k in range(1, 33):
		var p := tw.ramp_point(lerpf(s0, 1.0, k / 32.0), 0.5)
		length += before.distance_to(p)
		before = p
	for k in 3:
		_acts.append(_ramp_run.bind({"man": _man(k + 2, false, true), "s0": s0, "len": length, "phase": k / 3.0}))


## Le maçon du sommet de la tour : au bout du mur de briques qui monte, côté caméra.
func _top_mason(k: int) -> void:
	var tw := view.tower
	var y := tw.top_y()
	var r := minf(tw.top_room() - 0.2, 0.74)
	var at := Vector3(cos(0.5) * r, y, sin(0.5) * r)
	var end := Vector3(0.64, y, -0.05)
	var rows := clampf(ceilf(maxf(view.floor_site, 0.0) * 13.0), 1.0, 2.0)
	_mason(k, at, _yaw(end - at), Vector3.ZERO, 0.0, end + Vector3(0, rows * 0.155, 0), 2.6, -1.0)


## Un maçon : il prend une brique à côté de lui, la pose sur le mur, deux coups de maillet, un pas de côté.
## `lat` et `reach` : le long du mur, et jusqu'où il va de chaque côté. `lay` : où va la brique, face à son départ.
## `deep` : il est debout sur le mur et pose à ses pieds, la brique dans le sens du mur.
func _mason(k: int, at: Vector3, yaw: float, lat: Vector3, reach: float, lay: Vector3, period: float, pick := 1.0, deep := false) -> void:
	var bricks: Array = []
	for q in 4:
		bricks.append(_brick_node())
	_acts.append(_mason_run.bind({"man": _man(k, true), "at": at, "yaw": yaw, "lat": lat, "reach": reach,
			"lay": lay, "p": period, "bricks": bricks, "pick": pick, "deep": deep}))


## Où il se tient au tour m : un aller-retour le long du mur, une brique de large à chaque fois.
func _mason_x(m: int, reach: float) -> float:
	if reach <= 0.0:
		return 0.0
	var steps := maxi(int(round(reach * 2.0 / 0.24)), 1)
	var k := posmod(m, steps * 2)
	return (k if k <= steps else steps * 2 - k) * 0.24 - reach


func _mason_run(now: float, d: Dictionary) -> void:
	var period: float = d["p"]
	var m := int(floor(now / period))
	var f := fposmod(now / period, 1.0)
	var lat: Vector3 = d["lat"]
	var x := _mason_x(m, d["reach"])
	var hop := 0.0
	if f > 0.86:
		var w := (f - 0.86) / 0.14
		x = lerpf(x, _mason_x(m + 1, d["reach"]), _ease(w))
		hop = sin(PI * w) * 0.06
	var at: Vector3 = d["at"] + lat * x + Vector3(0, hop, 0)
	var spot: Vector3 = d["lay"] + lat * _mason_x(m, d["reach"])
	var yaw: float = d["yaw"]
	var man: Node3D = d["man"]
	var turn := 0.0
	var lean := 0.0
	var squash := 0.0
	var l := -0.3
	var r := -0.3
	var held := false
	var deep: bool = d["deep"]
	var bow := 0.66 if deep else 0.34      # jusqu'où il se penche pour poser
	var side := 0.0 if deep else PI * 0.5   # la brique en travers devant lui, ou dans le sens du mur
	if f < 0.2:
		# Il se tourne vers sa réserve, en revient une brique dans les mains.
		turn = sin(PI * f / 0.2) * 1.1 * float(d["pick"])
		l = -1.15
		r = -1.15
		held = f > 0.1
	elif f < 0.38:
		# Il se penche et la pose.
		var w := _ease((f - 0.2) / 0.18)
		lean = bow * w
		l = -1.15 + (0.45 if deep else 0.2) * w
		r = l
		held = true
	elif f < 0.8:
		# Deux coups de maillet, l'autre main sur la brique.
		var u := (f - 0.38) / 0.42
		var beat := fposmod(u * 2.0, 1.0)
		var up := smoothstep(0.0, 0.62, beat) if beat < 0.62 else 1.0 - smoothstep(0.62, 0.8, beat)
		lean = bow - 0.16 * up
		l = -0.7 if deep else -0.95
		r = (-0.45 if deep else -0.7) - 1.75 * up
		squash = 0.06 * maxf(0.0, 1.0 - absf(beat - 0.84) / 0.1)
	elif f < 0.86:
		lean = bow * (1.0 - _ease((f - 0.8) / 0.06))
	_put(man, at, yaw + turn, lean, squash)
	_arm2(man, l, r, 0.08)
	# Ses quatre dernières briques : celle qu'il tient, deux posées, la plus vieille que le mur avale.
	var bricks: Array = d["bricks"]
	for q in 4:
		var b: MeshInstance3D = bricks[posmod(m - q, 4)]
		var where: Vector3 = d["lay"] + lat * _mason_x(m - q, d["reach"])
		b.visible = true
		b.scale = Vector3.ONE
		b.rotation = Vector3(0, yaw + side, 0)
		if q == 0:
			if f < 0.1:
				b.visible = false
			elif f < 0.38:
				var w := _ease(clampf((f - 0.24) / 0.14, 0.0, 1.0))
				b.position = _grip(at, yaw + turn, l, lean).lerp(spot, w)
				b.rotation = Vector3(0, yaw + turn + side, 0)
			else:
				b.position = spot
		else:
			b.position = where
			if q == 3:
				b.scale = Vector3.ONE * (1.0 - _ease(f))
		if not held and q == 0 and f < 0.1:
			b.visible = false


## Deux briques l'une sur l'autre, que le porteur passe au maçon.
func _stack_node() -> MeshInstance3D:
	var mi := _part(_brick)
	_site.add_child(mi)
	return mi


## Le porteur à l'échelle : il charge au tas, marche, grimpe, passe les briques, redescend, revient.
func _ladder_run(now: float, d: Dictionary) -> void:
	var man: Node3D = d["man"]
	var pile: Vector3 = d["pile"]
	var foot: Vector3 = d["foot"]
	var top: Vector3 = d["top"]
	var face: float = d["face"]
	var walk := pile.distance_to(foot)
	var climb := maxf(top.y - foot.y, 0.01)
	var t_load := 1.0
	var t_walk := walk / 0.5
	var t_climb := climb / 0.3
	var t_give := 1.1
	var u := fposmod(now, t_load + 2.0 * (t_walk + t_climb) + t_give)
	var head: Node3D = man.get_node("brick")
	var flying: MeshInstance3D = d["brick"]
	flying.visible = false
	var pos := pile
	var yaw := face
	var lean := 0.0
	var squash := 0.0
	var l := -2.85
	var r := -2.85
	var loaded := true
	if u < t_load:
		# Au tas : il se penche, se relève les briques sur la tête.
		var w := u / t_load
		yaw = face + PI * 0.5
		lean = 0.6 * sin(PI * minf(w * 1.6, 1.0))
		loaded = w > 0.45
		l = lerpf(-0.9, -2.85, _ease((w - 0.45) / 0.4)) if loaded else -0.9
		r = l
	elif u < t_load + t_walk:
		var w := (u - t_load) / t_walk
		pos = pile.lerp(foot, w) + Vector3(0, _hop(w * walk), 0)
		lean = 0.06
	elif u < t_load + t_walk + t_climb:
		# Il grimpe, un barreau par saut, une main sur l'échelle.
		var w := (u - t_load - t_walk) / t_climb
		pos = foot.lerp(top, w) + Vector3(0, absf(sin(w * climb / 0.16 * PI)) * 0.03, 0)
		lean = 0.2
		l = -1.35 + 0.3 * sin(w * climb / 0.16 * PI)
	elif u < t_load + t_walk + t_climb + t_give:
		# En haut : les briques passent de sa tête au mur.
		var w := (u - t_load - t_walk - t_climb) / t_give
		pos = top
		lean = 0.2 + 0.18 * sin(PI * minf(w * 2.0, 1.0))
		loaded = w < 0.25
		if not loaded:
			var g := clampf((w - 0.25) / 0.3, 0.0, 1.0)
			var from := top + Vector3(0, HEAD_Y + HEAD_R, 0)
			var over: Vector3 = d["over"]
			flying.visible = true
			flying.position = from.lerp(over, _ease(g)) + Vector3(0, 0.12 * sin(PI * g), 0)
			flying.rotation = Vector3(0, face, 0)
			flying.scale = Vector3.ONE * (1.0 - smoothstep(0.75, 1.0, w))
			l = lerpf(-2.85, -1.3, g)
			r = l
	elif u < t_load + t_walk + 2.0 * t_climb + t_give:
		var w := (u - t_load - t_walk - t_climb - t_give) / t_climb
		pos = top.lerp(foot, w) + Vector3(0, absf(sin(w * climb / 0.16 * PI)) * 0.03, 0)
		lean = 0.2
		loaded = false
		l = -1.35 + 0.3 * sin(w * climb / 0.16 * PI)
		r = -1.35 - 0.3 * sin(w * climb / 0.16 * PI)
	else:
		var w := (u - t_load - t_walk - 2.0 * t_climb - t_give) / t_walk
		pos = foot.lerp(pile, w) + Vector3(0, _hop(w * walk), 0)
		yaw = lerp_angle(face, face + PI, _ease(minf(w * 5.0, 1.0)))
		if w > 0.85:
			yaw = lerp_angle(face + PI, face + PI * 0.5, _ease((w - 0.85) / 0.15))
		loaded = false
		l = -sin(w * walk / STEP * PI) * ARM_SWING
		r = -l
		lean = 0.05
	head.visible = loaded
	_put(man, pos, yaw, lean, squash)
	_arm2(man, l, r, 0.2 if loaded else ARM_SPLAY)


## Le gâcheur : le bâton tourne dans l'auge, lui se balance ; toutes les huit secondes, il s'essuie le front.
func _mix_run(now: float, d: Dictionary) -> void:
	var man: Node3D = d["man"]
	var at: Vector3 = d["at"]
	var trough: Vector3 = d["trough"]
	var yaw := _yaw(trough - at)
	var u := fposmod(now, 8.0)
	var rest := smoothstep(6.2, 6.6, u) - smoothstep(7.5, 7.9, u)
	var a := now * 4.2
	var stir := Vector3(cos(a) * 0.15, 0, sin(a) * 0.08) * (1.0 - rest)
	var lean := lerpf(0.3 + 0.05 * sin(a), 0.0, rest)
	var arm := lerpf(-0.82 + 0.12 * sin(a), -0.5, rest)
	_put(man, at, yaw + 0.12 * cos(a) * (1.0 - rest), lean, 0.0, 0.05 * cos(a) * (1.0 - rest))
	_arm2(man, lerpf(arm, -2.75, rest), arm, lerpf(0.05, 0.35, rest))
	var pole: MeshInstance3D = d["pole"]
	var hand := _grip(at, yaw, arm, lean, 0.03)
	_aim(pole, trough + stir + Vector3(0, 0.1, 0), hand + (hand - trough - stir).normalized() * 0.16, 0.028)


## Un porteur sur la rampe de la tour.
func _ramp_run(now: float, d: Dictionary) -> void:
	var tw := view.tower
	var man: Node3D = d["man"]
	var length: float = d["len"]
	var s0: float = d["s0"]
	var t_walk := length / 0.55
	var u := fposmod(now + float(d["phase"]) * (t_walk + 1.2) * 2.0, (t_walk + 1.2) * 2.0)
	var going := u < t_walk + 1.2
	var w := clampf((u if going else u - t_walk - 1.2) / t_walk, 0.0, 1.0)
	var s := lerpf(s0, 1.0, w if going else 1.0 - w)
	var lane := 0.68 if going else 0.3
	var p := tw.ramp_point(s, lane)
	var q := tw.ramp_point(clampf(s + (0.004 if going else -0.004), 0.0, 1.0), lane)
	var moving := w > 0.0 and w < 1.0
	var swing := sin(w * length / STEP * PI) * ARM_SWING
	_put(man, p + Vector3(0, _hop(w * length) if moving else 0.0, 0), _yaw(q - p), 0.07 if moving else 0.0)
	(man.get_node("brick") as Node3D).visible = going and w < 1.0
	if going and w < 1.0:
		_arm2(man, -2.85, -2.85, 0.2)
	else:
		_arm2(man, -swing, swing)


# --- C · Ho ! Hisse ! ---------------------------------------------------------------------------
# Une chèvre (deux perches en A) ou la flèche du derrick, une poulie, un plateau de briques. L'équipe tire
# ensemble : le plateau monte d'un cran à chaque coup. En haut on décharge, il redescend, on recharge.

const PULLS := 5
const PULL := 1.2             ## secondes par coup
const UNLOAD := 2.2
const LOWER := 1.8
const LOAD := 1.6

func _house_c(h: Dictionary) -> void:
	var n: Vector3 = h["n"]
	var l: Vector3 = h["l"]
	var half: float = h["half"]
	var wall: float = h["wall"]
	# La chèvre, à cheval sur le chemin du plateau, côté rue, à gauche de l'échelle.
	var x0 := -0.42
	var out := half + 0.42
	var apex := _spot(h, x0, out, float(h["scaf"]) + 0.85)
	var feet: Array[Vector3] = [_spot(h, x0 - 0.66, out + 0.12), _spot(h, x0 + 0.66, out + 0.12)]
	for p in feet:
		_beam(p, apex + (apex - p).normalized() * 0.22, 0.075)
	_beam(feet[0].lerp(apex, 0.55), feet[1].lerp(apex, 0.55), 0.05)
	# La corde redescend le long d'une perche jusqu'à la poulie de son pied, puis file à plat vers l'équipe.
	var pulls := -l
	var foot := feet[0] + Vector3(0, 0.4, 0)
	_beam(apex, foot, 0.022, ROPE)
	var men: Array = []
	var at: Array[Vector3] = []
	for k in 2:
		men.append(_man(k))
		at.append(feet[0] + pulls * (0.75 + 0.5 * k) + n * 0.1)
	# En bas, celui qui charge ; en haut, le maçon qui reçoit, dans les murs.
	_pile(_spot(h, x0 + 0.3, out + 1.15), _yaw(n))
	var loader_at := _spot(h, x0 + 0.5, out + 0.55)
	var drops: Array[Vector3] = []
	for k in 3:
		drops.append(_spot(h, x0 - 0.3 + (k - 1) * 0.23, half - 0.13, wall))
	_hoist({"tip": apex, "y0": 0.05, "y1": maxf(wall + 0.22, 1.1), "foot": foot, "pull": pulls, "men": men, "at": at,
			"drops": drops, "sway": l, "loader": _man(2), "loader_at": loader_at,
			"loader_yaw": _yaw(_spot(h, x0, out) - loader_at), "mason": _man(3, true),
			"mason_at": _spot(h, x0 + 0.42, half - 0.13, wall), "mason_yaw": _yaw(-l)})


func _floor_c() -> void:
	var tw := view.tower
	var y := tw.top_y()
	var base_a := atan2(_toward.z, _toward.x)
	# La flèche monte en pente du pied du derrick jusqu'au-dessus du vide, côté caméra, tenue par un hauban
	# depuis le haut du derrick (une flèche de grue, pas une potence) : le plateau monte le long du flanc.
	var mast := Vector3(-0.12, y + 1.84, 0.07)
	var a := base_a + 0.8
	var reach := tw.ramp_outer(y - 2.6) + 0.32
	var out := Vector3(cos(a), 0, sin(a))
	var heel := Vector3(mast.x, y + 0.35, mast.z) + out * 0.3
	var tip := Vector3(out.x * reach, y + 2.7, out.z * reach)
	_beam(heel, tip + (tip - heel).normalized() * 0.12, 0.075)
	_beam(mast, tip, 0.02, ROPE)
	_beam(mast, heel - out * 0.75 + Vector3(0, -0.25, 0), 0.02, ROPE)
	var foot := Vector3(mast.x, y + 0.4, mast.z) + _toward * 0.34
	_beam(tip, foot, 0.02, ROPE)
	var men: Array = []
	var at: Array[Vector3] = []
	var room := minf(tw.top_room() - 0.2, 0.75)
	for k in 2:
		men.append(_man(k))
		var p := Vector3(foot.x, y, foot.z) + _right * (0.3 + 0.37 * k)
		var flat := Vector2(p.x, p.z).limit_length(room)
		at.append(Vector3(flat.x, y, flat.y))
	var drops: Array[Vector3] = []
	for k in 3:
		var da := a + (k - 1) * 0.28
		drops.append(Vector3(cos(da) * (tw.top_room() + 0.02), y + 0.1, sin(da) * (tw.top_room() + 0.02)))
	_hoist({"tip": tip, "y0": y - 2.6, "y1": y + 0.4, "foot": foot, "pull": _right, "men": men, "at": at,
			"drops": drops, "sway": Vector3(-sin(a), 0, cos(a))})


func _hoist(d: Dictionary) -> void:
	# Le plateau : une planche, ses trois briques, deux brins jusqu'au nœud.
	var tray := Node3D.new()
	_site.add_child(tray)
	var st := Geo.begin()
	Geo.box(st, Vector3(0, -0.02, 0), Vector3(0.56, 0.04, 0.34), Geo.col(WOOD), 0.0)
	tray.add_child(_part(st.commit()))
	tray.rotation.y = _yaw(d["sway"]) + PI * 0.5
	var bricks: Array = []
	for k in 3:
		bricks.append(_brick_node())
	d["tray"] = tray
	d["bricks"] = bricks
	d["rope"] = _stick(ROPE)
	d["sling"] = [_stick(ROPE), _stick(ROPE)]
	d["pull_rope"] = _stick(ROPE)
	_acts.append(_hoist_run.bind(d))


func _hoist_run(now: float, d: Dictionary) -> void:
	var lift := PULLS * PULL
	var total := lift + UNLOAD + LOWER + LOAD
	var u := fposmod(now, total)
	var tip: Vector3 = d["tip"]
	var y0: float = d["y0"]
	var y1: float = d["y1"]
	var pull: Vector3 = d["pull"]
	var men: Array = d["men"]
	var at: Array[Vector3] = d["at"]
	var yaw := _yaw(-pull)
	var h := 0.0                      # la montée du plateau, de 0 à 1
	var jerk := 0.0                   # l'à-coup, pour le balancement
	# L'équipe.
	for k in men.size():
		var man: Node3D = men[k]
		var lean := 0.0
		var back := 0.0
		var arm := -0.25
		var squash := 0.0
		var shake := 0.0
		if u < lift:
			var f := fposmod(u / PULL - 0.035 * k, 1.0)
			if f < 0.36:
				var w := 1.0 - pow(1.0 - f / 0.36, 2.0)
				lean = lerpf(0.14, -0.36, w)
				back = 0.13 * w
				arm = lerpf(-1.35, -0.85, w)
			elif f < 0.52:
				lean = -0.36
				back = 0.13
				arm = -0.85
			elif f < 0.9:
				var w := _ease((f - 0.52) / 0.38)
				lean = lerpf(-0.36, 0.14, w)
				back = 0.13 * (1.0 - w)
				arm = lerpf(-0.85, -1.35, w)
			else:
				lean = 0.14
				arm = -1.35
				squash = 0.05 * sin(PI * (f - 0.9) / 0.1)
		elif u < lift + UNLOAD:
			# Ils tiennent : arc-boutés, ça tremble un peu.
			lean = -0.33
			back = 0.13
			arm = -0.85
			shake = sin(now * 38.0 + k) * 0.008
		elif u < lift + UNLOAD + LOWER:
			# Ils laissent filer la corde, main après main.
			var w := (u - lift - UNLOAD) / LOWER
			lean = lerpf(-0.33, 0.05, _ease(minf(w * 3.0, 1.0)))
			back = 0.13 * (1.0 - _ease(minf(w * 3.0, 1.0)))
			arm = -1.0
		else:
			# On recharge : ils soufflent, puis se ramassent avant le premier coup.
			var w := (u - lift - UNLOAD - LOWER) / LOAD
			arm = lerpf(-0.3, -1.35, smoothstep(0.75, 1.0, w))
			lean = 0.14 * smoothstep(0.75, 1.0, w)
			squash = 0.03 * maxf(sin(now * 3.0 + k * 1.7), 0.0) * (1.0 - smoothstep(0.6, 0.8, w))
		_put(man, at[k] + pull * (back + shake), yaw, lean, squash)
		if u >= lift + UNLOAD and u < lift + UNLOAD + LOWER:
			var pay := sin(now * 9.0 + k * 0.8) * 0.3
			_arm2(man, arm + pay, arm - pay, 0.05)
		else:
			_arm2(man, arm, arm, 0.05)
	# Le plateau.
	if u < lift:
		var k := floorf(u / PULL)
		var f := fposmod(u / PULL, 1.0)
		var w := 1.0 - pow(1.0 - minf(f / 0.36, 1.0), 2.0)
		h = (k + w) / PULLS
		jerk = sin(PI * minf(f / 0.5, 1.0)) * 0.6
	elif u < lift + UNLOAD:
		h = 1.0
	elif u < lift + UNLOAD + LOWER:
		h = 1.0 - _ease((u - lift - UNLOAD) / LOWER)
	var tray: Node3D = d["tray"]
	var hang := tip.y - lerpf(y0, y1, h)
	var sway: Vector3 = d["sway"]
	var swing := sin(now * 2.3) * 0.02 * hang * (0.4 + jerk)
	var at_tray := Vector3(tip.x, lerpf(y0, y1, h), tip.z) + sway * swing
	tray.position = at_tray
	var knot := at_tray + Vector3(0, 0.36, 0)
	_aim(d["rope"], knot, tip, 0.02)
	var across := Basis(Vector3.UP, tray.rotation.y) * Vector3(0.26, 0, 0)
	_aim(d["sling"][0], at_tray + across, knot, 0.016)
	_aim(d["sling"][1], at_tray - across, knot, 0.016)
	# La corde de l'équipe : de la poulie du pied aux mains du dernier.
	var last: Node3D = men[men.size() - 1]
	var hands := _grip(last.position, yaw, (last.get_node("arm_l") as Node3D).rotation.x, last.rotation.x, 0.0)
	_aim(d["pull_rope"], d["foot"], hands - pull * -0.12, 0.02)
	# Les briques : sur le plateau pendant la montée, elles sautent sur le mur une à une, puis il les avale.
	var bricks: Array = d["bricks"]
	var drops: Array[Vector3] = d["drops"]
	for k in bricks.size():
		var b: MeshInstance3D = bricks[k]
		var on_tray := at_tray + Basis(Vector3.UP, tray.rotation.y) * Vector3((k - 1) * 0.17, 0.0, 0.0)
		b.visible = true
		b.scale = Vector3.ONE
		b.rotation = Vector3(0, tray.rotation.y + PI * 0.5, 0)
		if u < lift + 0.35 + k * 0.42:
			b.position = on_tray
		elif u < lift + UNLOAD + LOWER:
			var w := clampf((u - lift - 0.35 - k * 0.42) / 0.34, 0.0, 1.0)
			b.position = on_tray.lerp(drops[k], w) + Vector3(0, 0.22 * 4.0 * w * (1.0 - w), 0)
			b.rotation.x = w * PI
			b.scale = Vector3.ONE * (1.0 - smoothstep(0.55, 1.0, (u - lift - UNLOAD) / LOWER))
		else:
			# Rechargées une à une.
			var w := (u - lift - UNLOAD - LOWER) / LOAD
			b.position = on_tray
			b.scale = Vector3.ONE * smoothstep(0.0, 0.12, w - 0.12 - k * 0.22)
			b.visible = b.scale.x > 0.01
	# Celui qui charge, en bas : il se penche à chaque brique, puis regarde le plateau monter.
	if d.has("loader"):
		var man: Node3D = d["loader"]
		var lean := 0.0
		var arm := -0.3
		if u >= lift + UNLOAD + LOWER:
			var w := (u - lift - UNLOAD - LOWER) / LOAD
			var beat := clampf((w - 0.05) / 0.22, 0.0, 2.999)
			var f := fposmod(beat, 1.0)
			lean = 0.5 * sin(PI * f) if w < 0.72 else 0.0
			arm = -0.9 if w < 0.72 else -0.3
		elif u < lift + UNLOAD:
			# Il recule la tête pour suivre le plateau des yeux.
			lean = -0.14 * _ease(minf(u / 0.8, 1.0))
		_put(man, d["loader_at"], d["loader_yaw"], lean)
		_arm2(man, arm, arm, 0.12)
	# Le maçon, en haut : il reçoit chaque brique, puis les cale au maillet pendant que le plateau redescend.
	if d.has("mason"):
		var man: Node3D = d["mason"]
		var lean := 0.0
		var l := -0.4
		var r := -0.4
		if u >= lift and u < lift + UNLOAD:
			var beat := clampf((u - lift - 0.35) / 0.42, 0.0, 2.999)
			var f := fposmod(beat, 1.0)
			l = -1.5 + 0.5 * sin(PI * f)
			r = l
			lean = 0.45 * sin(PI * f)
		elif u >= lift + UNLOAD and u < lift + UNLOAD + LOWER * 0.55:
			var beat := fposmod((u - lift - UNLOAD) / 0.45, 1.0)
			var up := smoothstep(0.0, 0.62, beat) if beat < 0.62 else 1.0 - smoothstep(0.62, 0.8, beat)
			lean = 0.6 - 0.16 * up
			l = -0.7
			r = -0.45 - 1.75 * up
		_put(man, d["mason_at"], d["mason_yaw"], lean)
		_arm2(man, l, r, 0.1)
