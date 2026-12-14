class_name Rampart
extends MeshInstance3D
## Le rempart (art/progression/simulations, levier 5) : un mur bas de terre crue, crénelé, juste au-delà
## de la zone constructible. Une porte entre deux tours rondes à chaque piste qui sort de la ville
## (TownGround.exits), une ouverture où passe le fleuve. Il donne un bord à la cité dès le premier jour ;
## à chaque palier, il est refait plus loin et monte du sable (rise), pendant la fête.
## Il s'embellit avec la tour (KingdomView.EMB_*, art/progression/embellissements) : des fanions, puis la
## pierre (blocs en deux rangs, créneaux sur les tours, vantaux de bois ouverts), puis des coupoles dorées.

const H := 1.0            ## hauteur du mur
const T := 0.5            ## épaisseur
const MARGIN := 0.78      ## en cases, au-delà de la dernière case constructible
const GATE := 1.7         ## demi-largeur d'une porte, en mètres
const MUD := "#d2ad82"
const MUD_TOP := "#e2c59d"
## La pierre (EMB_STONE_WALL) : un grès chaud, de la couleur de la tour, pas un gris de château.
const STONE := "#d8bc93"
const STONE_TOP := "#e6d2ae"
const JOINT := "#b29573"
const WOOD := "#76604d"
const LEAF_WOOD := "#9a7c60"   ## les vantaux des portes de pierre, un bois plus clair que les hampes
const GOLD := "#dcc084"   ## vieille dorure (EMB_GOLD), jamais un jaune vif
## Les fanions (EMB_PENNANTS) : les peintures éteintes de la cité (TownGround.PAINTS).
const PENNANTS := ["#b9775a", "#86996c", "#61789c", "#c49a4f"]
const PENNANT_EVERY := 3  ## un fanion tous les tant de créneaux

var fires := PackedVector3Array()   ## la flamme des braseros en haut des tours des portes (Glows)
var built_emb := -1                 ## les embellissements avec lesquels il a été fait


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func build(map: KingdomMap, island, exits: Array[float], built_r: float, emb := 0) -> void:
	built_emb = emb
	var stone := emb >= KingdomView.EMB_STONE_WALL
	var r := map.wall_r()
	var wall := Geo.col(STONE if stone else MUD)
	var top := Geo.col(STONE_TOP if stone else MUD_TOP)
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 61
	var st := Geo.begin()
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
		else:
			Geo.arc_wall(st, Vector3(0, -0.05, 0), r - T * 0.5, r + T * 0.5, H + 0.05, a0, a1, maxi(run, 1), wall, top)
		# Des créneaux un pas sur deux ; un fanion sur certains.
		for m in run:
			if (idx + m) % 2 == 0:
				var am := a0 + TAU * (m + 0.5) / n
				var p := Vector3(cos(am) * r, H, sin(am) * r)
				var tone := wall.darkened(rng.randf_range(0.0, 0.06)) if stone else wall
				_merlon(st, p, Vector3(0.54, 0.3, T * 0.92), -(am + PI * 0.5), tone, top)
				if emb >= KingdomView.EMB_PENNANTS and ((idx + m) / 2) % PENNANT_EVERY == 0:
					_pennant(st, p + Vector3(0, 0.3, 0), am, 0.95, Geo.col(PENNANTS[((idx + m) / 2 / PENNANT_EVERY) % PENNANTS.size()]))
		# Une tour ronde de chaque côté d'une porte ; la porte est du côté `side` (le long du mur).
		for end in [[a0, (idx - 1 + n) % n, -1.0], [a1, (idx + run) % n, 1.0]]:
			if is_gate[end[1]]:
				_gate_tower(st, r, end[0], end[2], emb, wall, top)
		k += run
	mesh = st.commit()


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
## Terre : un brasero dessus. Pierre : des créneaux tout autour et un vantail de bois ouvert vers dehors.
## Or : une coupole dorée et sa flèche à la place du brasero, le vantail doré.
func _gate_tower(st: SurfaceTool, r: float, a: float, side: float, emb: int, wall: Color, top: Color) -> void:
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	var out := Vector3(cos(a), 0, sin(a))
	var along := Vector3(-sin(a), 0, cos(a)) * side
	var stone := emb >= KingdomView.EMB_STONE_WALL
	var gold := emb >= KingdomView.EMB_GOLD
	Geo.cylinder(st, p + Vector3(0, -0.05, 0), 0.78, 0.68, H + 0.8, 12, wall, true, false, top)
	Geo.cylinder(st, p + Vector3(0, H + 0.75, 0), 0.76, 0.76, 0.14, 12, top, true)
	if stone:
		for m in 8:
			var t := TAU * (m + 0.5) / 8.0
			_merlon(st, p + Vector3(cos(t) * 0.64, H + 0.88, sin(t) * 0.64), Vector3(0.28, 0.24, 0.18), -(t + PI * 0.5), wall, top)
		# Le vantail, à demi ouvert vers dehors (70° depuis la porte fermée) : de face, il se voit de la vue
		# d'accueil ; ses faces penchent vers le ciel (Geo.tri_lit), sinon, le soleil derrière, il fait un trait noir.
		var hinge := p + along * 0.72 + out * 0.08
		var dir := along * cos(deg_to_rad(70.0)) + out * sin(deg_to_rad(70.0))
		var nrm := Vector3(-dir.z, 0, dir.x)
		var leaf := Geo.col(GOLD if gold else LEAF_WOOD)
		var lh := H + 0.25
		for s: float in [1.0, -1.0]:
			var o := nrm * 0.035 * s
			var q0 := hinge + o + Vector3(0, -0.04, 0)
			var q1 := hinge + o + dir * 0.8 + Vector3(0, -0.04, 0)
			Geo.tri_lit(st, q0, q1, q1 + Vector3(0, lh, 0), leaf, nrm * s, 0.7)
			Geo.tri_lit(st, q0, q1 + Vector3(0, lh, 0), q0 + Vector3(0, lh, 0), leaf, nrm * s, 0.7)
		Geo.box(st, hinge + dir * 0.4 + Vector3(0, lh - 0.04, 0), Vector3(0.8, 0.05, 0.08), leaf.darkened(0.12), 0.0, -atan2(dir.z, dir.x))
	if gold:
		var c := p + Vector3(0, H + 0.89, 0)
		_dome(st, c, 0.62, Geo.col(GOLD))
		Geo.cylinder(st, c + Vector3(0, 0.54, 0), 0.05, 0.02, 0.32, 6, Geo.col(GOLD).lightened(0.08))
		Geo.cylinder(st, c + Vector3(0, 0.86, 0), 0.07, 0.07, 0.08, 6, Geo.lamp("#ffc070", 0.0))
		fires.append(c + Vector3(0, 0.95, 0))
	else:
		# Un brasero sur la tour : une coupe de terre, sa braise s'allume la nuit.
		Geo.cylinder(st, p + Vector3(0, H + 0.89, 0), 0.1, 0.2, 0.18, 8, Geo.col("#8f6f55"), true, false, Geo.lamp("#ffc070", 0.0))
		fires.append(p + Vector3(0, H + 1.2, 0))
		if emb >= KingdomView.EMB_PENNANTS:
			_pennant(st, p + Vector3(0, H + 0.89, 0) - along * 0.5, a, 1.4, Geo.col(PENNANTS[0]))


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
	scale = Vector3(1, 0.02, 1)
	var tw := create_tween()
	tw.tween_property(self, "scale:y", 1.0, 2.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
