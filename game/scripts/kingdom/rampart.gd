class_name Rampart
extends MeshInstance3D
## Le rempart (art/progression/simulations, levier 5) : un mur bas de terre crue, crénelé, juste au-delà
## de la zone constructible. Une porte entre deux tours rondes à chaque piste qui sort de la ville
## (TownGround.exits), une ouverture où passe le fleuve. Il donne un bord à la cité dès le premier jour ;
## à chaque palier, il est refait plus loin et monte du sable (rise), pendant la fête.
## Il change d'âge avec la tour (Ages) : au cuivre, la pierre (blocs en deux rangs, fanions, un bandeau de cuivre) et des
## coupoles et vantaux de cuivre aux portes ; au lapis, un large bandeau bleu et deux grandes tours carrées aux lions à
## chaque porte ; à l'or, leurs frises et leurs coupoles sont dorées.

const H := 1.0            ## hauteur du mur
const T := 0.5            ## épaisseur
const MARGIN := 0.78      ## en cases, au-delà de la dernière case constructible
const GATE := 1.7         ## demi-largeur d'une porte, en mètres
const MUD := "#d2ad82"
const MUD_TOP := "#e2c59d"
## La pierre (Ages.COPPER) : un grès chaud, de la couleur de la tour, pas un gris de château.
const STONE := "#d8bc93"
const STONE_TOP := "#e6d2ae"
const JOINT := "#b29573"
const WOOD := "#76604d"
## Le bandeau de l'âge, sur toute la longueur du mur et sur ses deux faces : sa hauteur au-dessus du sol, son épaisseur.
const BAND_Y := [0.0, 0.72, 0.42, 0.7]
const BAND_H := [0.0, 0.14, 0.42, 0.2]
const BAND_OUT := 0.035
const GREAT_H := 3.3      ## hauteur des grandes tours des portes (Ages.LAPIS)
## Les fanions (Ages.COPPER) : les peintures éteintes de la cité (TownGround.PAINTS).
const PENNANTS := ["#b9775a", "#86996c", "#61789c", "#c49a4f"]
const PENNANT_EVERY := 3  ## un fanion tous les tant de créneaux

var fires := PackedVector3Array()   ## la flamme des braseros en haut des tours des portes (Glows)
var age := -1                       ## l'âge avec lequel il a été fait (Ages)
var lions: MeshInstance3D           ## les lions des grandes portes

var _rise_tw: Tween

signal risen                        ## il a fini de monter (rise)


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lions = MeshInstance3D.new()
	lions.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lions)


func build(map: KingdomMap, island, exits: Array[float], built_r: float, p_age := 0) -> void:
	age = p_age
	var stone := age >= Ages.COPPER
	var r := map.wall_r()
	var wall := Geo.col(STONE if stone else MUD)
	var top := Geo.col(STONE_TOP if stone else MUD_TOP)
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 61
	var st := Geo.begin()
	var pride := SurfaceTool.new()
	pride.begin(Mesh.PRIMITIVE_TRIANGLES)
	pride.set_color(Color.WHITE)
	fires.clear()
	# Les portes, à l'angle où chaque piste croise le mur.
	var gate_angles: Array[float] = []
	for e in exits:
		var q := TownGround.trail_point(e, r, built_r)
		gate_angles.append(atan2(q.y, q.x))
	var n := int(TAU * r / 0.8)
	var keep: Array[bool] = []
	var is_gate: Array[bool] = []
	for k in n:
		var am := TAU * (k + 0.5) / n
		var p := Vector3(cos(am) * r, 0, sin(am) * r)
		var gate := false
		for g in gate_angles:
			gate = gate or absf(angle_difference(am, g)) * r < GATE
		var water: bool = absf(map.river_offset(p)) < island.river_half(p) + 1.2
		keep.append(not gate and not water)
		is_gate.append(gate)
	# On part d'un trou pour que chaque pan soit fait d'un seul tenant.
	var start := keep.find(false)
	if start < 0:
		start = 0
	var k := 0
	while k < n:
		var idx := (start + k) % n
		if not keep[idx]:
			k += 1
			continue
		var run := 0
		while run < n and keep[(start + k + run) % n] and k + run < n:
			run += 1
		var a0 := TAU * idx / n
		var a1 := a0 + TAU * run / n
		if stone:
			_stone_run(st, r, a0, a1, run, wall, top, rng)
			_band(st, r, a0, a1, run)
		else:
			Geo.arc_wall(st, Vector3(0, -0.05, 0), r - T * 0.5, r + T * 0.5, H + 0.05, a0, a1, maxi(run, 1), wall, top)
		# Des créneaux un pas sur deux ; un fanion sur certains.
		for m in run:
			if (idx + m) % 2 == 0:
				var am := a0 + TAU * (m + 0.5) / n
				var p := Vector3(cos(am) * r, H, sin(am) * r)
				var tone := wall.darkened(rng.randf_range(0.0, 0.06)) if stone else wall
				_merlon(st, p, Vector3(0.54, 0.3, T * 0.92), -(am + PI * 0.5), tone, top)
				if stone and ((idx + m) / 2) % PENNANT_EVERY == 0:
					_pennant(st, p + Vector3(0, 0.3, 0), am, 0.95, Geo.col(PENNANTS[((idx + m) / 2 / PENNANT_EVERY) % PENNANTS.size()]))
		# Une tour ronde de chaque côté d'une porte ; la porte est du côté `side` (le long du mur).
		for end in [[a0, (idx - 1 + n) % n, -1.0], [a1, (idx + run) % n, 1.0]]:
			if is_gate[end[1]]:
				if age >= Ages.LAPIS:
					_great_tower(st, pride, r, end[0], end[2])
				else:
					_gate_tower(st, r, end[0], end[2], wall, top)
		k += run
	mesh = st.commit()
	lions.mesh = pride.commit() if age >= Ages.LAPIS else null
	lions.material_override = Models.lion_mat() if age >= Ages.LAPIS else null


## Le bandeau de l'âge le long d'un pan : sa face et son arête du haut, dehors et dedans.
func _band(st: SurfaceTool, r: float, a0: float, a1: float, run: int) -> void:
	var tone := Ages.metal(age)
	var low := Vector3(0, BAND_Y[age], 0)
	var up := low + Vector3(0, BAND_H[age], 0)
	for m in run:
		var t0 := lerpf(a0, a1, float(m) / run)
		var t1 := lerpf(a0, a1, float(m + 1) / run)
		var d0 := Vector3(cos(t0), 0, sin(t0))
		var d1 := Vector3(cos(t1), 0, sin(t1))
		for s: float in [1.0, -1.0]:
			var ri := r + s * T * 0.5
			var ro := ri + s * BAND_OUT
			Geo.quad(st, d0 * ro + low, d1 * ro + low, d1 * ro + up, d0 * ro + up, tone, (d0 + d1) * s)
			Geo.quad(st, d0 * ri + up, d1 * ri + up, d1 * ro + up, d0 * ro + up, tone, Vector3.UP)


## Un pan de pierre : un cœur couleur de joint, un peu en retrait, et par-dessus des blocs en deux rangs
## décalés d'un demi-bloc, chacun de sa teinte, séparés par un joint de quelques centimètres.
func _stone_run(st: SurfaceTool, r: float, a0: float, a1: float, run: int, wall: Color, top: Color, rng: RandomNumberGenerator) -> void:
	Geo.arc_wall(st, Vector3(0, -0.05, 0), r - T * 0.5 + 0.03, r + T * 0.5 - 0.03, H + 0.03, a0, a1, maxi(run, 1), Geo.col(JOINT))
	var da := (a1 - a0) / maxi(run, 1)
	var gap := 0.045 / r
	var course := (H + 0.05) * 0.5
	for row in 2:
		var y := -0.05 + row * course
		var shift := da * 0.5 * row
		for m in range(-1, run + 1):
			var b0 := maxf(a0 + m * da + shift + gap * 0.5, a0)
			var b1 := minf(a0 + (m + 1) * da + shift - gap * 0.5, a1)
			if b1 - b0 < gap:
				continue
			var tone := wall.darkened(rng.randf_range(0.0, 0.08))
			Geo.arc_wall(st, Vector3(0, y, 0), r - T * 0.5, r + T * 0.5, course - (0.04 if row == 0 else 0.0), b0, b1, 1,
				tone, top if row == 1 else tone)


## Une tour ronde au bord d'une porte, à l'angle `a` ; la porte est vers `side` (+1 : angles croissants).
## Terre : un brasero dessus. Cuivre : des créneaux tout autour, une coupole et sa flèche, un vantail ouvert vers dehors.
func _gate_tower(st: SurfaceTool, r: float, a: float, side: float, wall: Color, top: Color) -> void:
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	var out := Vector3(cos(a), 0, sin(a))
	var along := Vector3(-sin(a), 0, cos(a)) * side
	Geo.cylinder(st, p + Vector3(0, -0.05, 0), 0.78, 0.68, H + 0.8, 12, wall, true, false, top)
	Geo.cylinder(st, p + Vector3(0, H + 0.75, 0), 0.76, 0.76, 0.14, 12, top, true)
	if age < Ages.COPPER:
		_brazier(st, p + Vector3(0, H + 0.89, 0))
		return
	for m in 8:
		var t := TAU * (m + 0.5) / 8.0
		_merlon(st, p + Vector3(cos(t) * 0.64, H + 0.88, sin(t) * 0.64), Vector3(0.28, 0.24, 0.18), -(t + PI * 0.5), wall, top)
	# Le vantail, à demi ouvert vers dehors (70° depuis la porte fermée) : de face, il se voit de la vue
	# d'accueil ; ses faces penchent vers le ciel (Geo.tri_lit), sinon, le soleil derrière, il fait un trait noir.
	var hinge := p + along * 0.72 + out * 0.08
	var dir := along * cos(deg_to_rad(70.0)) + out * sin(deg_to_rad(70.0))
	var nrm := Vector3(-dir.z, 0, dir.x)
	var leaf := Ages.metal(age)
	var lh := H + 0.25
	for s: float in [1.0, -1.0]:
		var o := nrm * 0.035 * s
		var q0 := hinge + o + Vector3(0, -0.04, 0)
		var q1 := hinge + o + dir * 0.8 + Vector3(0, -0.04, 0)
		Geo.tri_lit(st, q0, q1, q1 + Vector3(0, lh, 0), leaf, nrm * s, 0.7)
		Geo.tri_lit(st, q0, q1 + Vector3(0, lh, 0), q0 + Vector3(0, lh, 0), leaf, nrm * s, 0.7)
	Geo.box(st, hinge + dir * 0.4 + Vector3(0, lh - 0.04, 0), Vector3(0.8, 0.05, 0.08), leaf.darkened(0.12), 0.0, -atan2(dir.z, dir.x))
	_cap(st, p + Vector3(0, H + 0.89, 0), 0.62)


## La porte des âges nobles : deux grandes tours carrées de briques lapis, frises et créneaux ivoire, un lion sur
## chaque face (`pride`) et un brasero en haut ; à l'âge d'or, des frises dorées et une coupole.
func _great_tower(st: SurfaceTool, pride: SurfaceTool, r: float, a: float, side: float) -> void:
	var out := Vector3(cos(a), 0, sin(a))
	var along := Vector3(-sin(a), 0, cos(a)) * side
	var c := out * r - along * 0.15
	var rot := -a
	var lapis := Geo.col(Ages.METAL[Ages.LAPIS])
	var ivory := Geo.col(Ages.IVORY)
	var h := GREAT_H
	Geo.box(st, c + Vector3(0, 0.25, 0), Vector3(1.75, 0.6, 1.75), ivory, 0.0, rot)
	Geo.box(st, c + Vector3(0, h * 0.5, 0), Vector3(1.5, h, 1.5), lapis, 0.0, rot, ivory)
	for y: float in [1.15, 2.05, 2.75]:
		Geo.box(st, c + Vector3(0, y, 0), Vector3(1.56, 0.13, 1.56), Ages.metal(age) if age == Ages.GOLD else ivory, 0.0, rot)
	Geo.box(st, c + Vector3(0, h, 0), Vector3(1.78, 0.18, 1.78), ivory, 0.0, rot)
	for u: float in [-1.0, 0.0, 1.0]:
		for v: float in [-1.0, 0.0, 1.0]:
			if u != 0.0 or v != 0.0:
				_merlon(st, c + out * u * 0.7 + along * v * 0.7 + Vector3(0, h + 0.09, 0), Vector3(0.4, 0.34, 0.3), rot + (PI * 0.5 if v == 0.0 else 0.0), ivory, ivory)
	for s: float in [1.0, -1.0]:
		_lion(pride, c + out * s * 0.765 + Vector3(0, 1.6, 0), out * s)
	if age == Ages.GOLD:
		Geo.cylinder(st, c + Vector3(0, h + 0.09, 0), 0.7, 0.66, 0.24, 14, ivory)
		_cap(st, c + Vector3(0, h + 0.3, 0), 0.66)
	else:
		_brazier(st, c + Vector3(0, h + 0.09, 0))
		_pennant(st, c - along * 0.42 - out * 0.42 + Vector3(0, h + 0.09, 0), a, 1.6, lapis)


## Un lion de la frise (Models.BAND_TEX) sur la face d'une grande tour, tourné vers `out`. Sa normale penche vers le
## ciel, comme les étoffes : à la vue d'accueil le soleil est derrière.
static func _lion(st: SurfaceTool, c: Vector3, out: Vector3) -> void:
	var right := Vector3.UP.cross(out) * 0.74
	var up := Vector3.UP * 0.37
	var q := [c - right - up, c + right - up, c + right + up, c - right + up]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.set_normal((out + Vector3.UP * 0.5).normalized())
		st.set_uv(uv[k])
		st.add_vertex(q[k])


## Un brasero en haut d'une tour : une coupe de terre, sa braise s'allume la nuit.
func _brazier(st: SurfaceTool, p: Vector3) -> void:
	Geo.cylinder(st, p, 0.1, 0.2, 0.18, 8, Geo.col("#8f6f55"), true, false, Geo.lamp("#ffc070", 0.0))
	fires.append(p + Vector3(0, 0.31, 0))


## La coiffe d'une tour : une coupole du métal de l'âge, sa flèche, et la flamme au bout.
func _cap(st: SurfaceTool, c: Vector3, r: float) -> void:
	var tone := Ages.metal(age)
	_dome(st, c, r, tone)
	var y := r * 0.87
	Geo.cylinder(st, c + Vector3(0, y, 0), 0.05, 0.02, 0.32, 6, tone.lightened(0.08))
	Geo.cylinder(st, c + Vector3(0, y + 0.32, 0), 0.07, 0.07, 0.08, 6, Geo.lamp("#ffc070", 0.0))
	fires.append(c + Vector3(0, y + 0.41, 0))


## Une coupole : une demi-sphère dont les normales penchent vers le ciel (le soleil de la vue d'accueil est
## derrière : avec ses vraies normales, l'or tourné vers la caméra paraît bronze).
static func _dome(st: SurfaceTool, c: Vector3, r: float, color: Color) -> void:
	const RINGS := 6
	const SEG := 16
	for i in RINGS:
		var p0 := PI * 0.5 * i / RINGS
		var p1 := PI * 0.5 * (i + 1) / RINGS
		for k in SEG:
			var t0 := TAU * k / SEG
			var t1 := TAU * (k + 1) / SEG
			var v := [
				Vector3(cos(p0) * cos(t0), sin(p0), cos(p0) * sin(t0)), Vector3(cos(p0) * cos(t1), sin(p0), cos(p0) * sin(t1)),
				Vector3(cos(p1) * cos(t1), sin(p1), cos(p1) * sin(t1)), Vector3(cos(p1) * cos(t0), sin(p1), cos(p1) * sin(t0)),
			]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				st.set_color(color)
				for m in tri:
					var d: Vector3 = v[m]
					st.set_normal((d + Vector3.UP * 0.7).normalized())
					st.add_vertex(c + d * r)


## Un fanion : une hampe et un triangle d'étoffe qui flotte le long du mur (le vent vient toujours du même côté).
static func _pennant(st: SurfaceTool, base: Vector3, am: float, h: float, color: Color) -> void:
	var out := Vector3(cos(am), 0, sin(am))
	var along := Vector3(-sin(am), 0, cos(am))
	Geo.cylinder(st, base, 0.03, 0.024, h, 5, Geo.col(WOOD))
	var q0 := base + Vector3(0, h - 0.02, 0)
	var q1 := base + Vector3(0, h - 0.36 - h * 0.08, 0)
	var tip := base + Vector3(0, h - 0.2, 0) + along * (0.5 + h * 0.12)
	Geo.tri_lit(st, q0, q1, tip, color, out)
	Geo.tri_lit(st, q0 - out * 0.004, q1 - out * 0.004, tip - out * 0.004, color.darkened(0.1), -out)


## Babylone émaillée : un merlon à trois marches, arêtes vives, comme ceux des toits (tools/blender/babylone.py).
## p : le milieu de sa base, size : sa largeur, sa hauteur, son épaisseur.
static func _merlon(st: SurfaceTool, p: Vector3, size: Vector3, rot: float, color: Color, top: Color) -> void:
	for k in 3:
		Geo.box(st, p + Vector3(0, size.y * (k + 0.5) / 3.0, 0), Vector3(size.x * (3 - k) / 3.0, size.y / 3.0, size.z), color, 0.0, rot, top)


## Monte du sable : le mur grandit en deux secondes et demie.
func rise() -> void:
	if _rise_tw:
		_rise_tw.kill()
	scale = Vector3(1, 0.02, 1)
	_rise_tw = create_tween()
	_rise_tw.tween_property(self, "scale:y", 1.0, 2.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rise_tw.tween_callback(risen.emit)
