class_name Plants
extends RefCounted
## Ce qui pousse aux dernières marches (Steven, 16 décembre, art/progression/recompenses) : des vergers parmi les champs,
## une forêt au-delà, puis jusqu'en haut des collines, et les jardins suspendus à la rampe de la tour, avec leur eau.
##
## Des MultiMesh remplis une fois et jamais retouchés (phone-perf : pas de MultiMesh animé sur le Pixel), des arbres de
## moins de deux cents triangles. Rien ne pousse dans les murs : le sol libre y reste à bâtir.

enum { FRUIT, GROVE, CYPRESS, FAR }

const BARK := "#7d6248"
const LEAF := {FRUIT: "#aebb84", GROVE: "#a2b57e", CYPRESS: "#8ea77a", FAR: "#a2b57e"}
const FRUITS := "#d99a70"
## L'ombre au sol de chaque sorte : sa taille, sa hauteur.
const SHADE := {FRUIT: [2.0, 1.4], GROVE: [2.6, 1.7], CYPRESS: [1.1, 2.4], FAR: [2.6, 1.7]}

## Les arbres de la forêt par marche : combien, et jusqu'à quelle distance de la ceinture des champs.
const FOREST := {KingdomView.EMB_FOREST: [190, 46.0], KingdomView.EMB_GOLD: [230, 52.0],
		KingdomView.EMB_HILLS: [400, 125.0], KingdomView.EMB_HANGING: [440, 125.0]}
const FRONT_CLEAR := 1.25    ## rien devant la vue d'accueil, de ce côté-ci (radians) : les arbres cacheraient la ville
const FAR_FROM := 44.0       ## au-delà, des arbres plus simples, sans ombre (la brume les prend)
const SECTORS := 4           ## la forêt en quartiers d'anneau : seuls ceux à l'écran sont dessinés

static var _trees := {}


# --- Les arbres ---------------------------------------------------------------------------------

static func tree(kind: int) -> ArrayMesh:
	if _trees.has(kind):
		return _trees[kind]
	var st := Geo.begin()
	var bark := Geo.col(BARK)
	var leaf := Geo.col(LEAF[kind])
	match kind:
		FRUIT:
			Geo.cylinder(st, Vector3.ZERO, 0.13, 0.09, 0.8, 5, bark, false)
			_ball(st, Vector3(-0.06, 1.32, -0.04), Vector3(0.86, 0.72, 0.86), leaf, 5, 8)
			_ball(st, Vector3(0.46, 1.08, 0.24), Vector3(0.5, 0.44, 0.5), leaf.darkened(0.07), 4, 6)
			for k in 7:
				var a := k * 2.4
				_ball(st, Vector3(cos(a) * 0.78, 1.16 + 0.34 * sin(k * 1.7), sin(a) * 0.78), Vector3.ONE * 0.1, Geo.col(FRUITS), 2, 4)
		GROVE:
			Geo.cylinder(st, Vector3.ZERO, 0.15, 0.1, 0.9, 5, bark, false)
			_ball(st, Vector3(-0.1, 1.55, 0), Vector3(1.05, 0.95, 1.05), leaf, 5, 8)
			_ball(st, Vector3(0.72, 1.2, 0.3), Vector3(0.7, 0.62, 0.7), leaf.darkened(0.08), 4, 6)
		CYPRESS:
			Geo.cylinder(st, Vector3.ZERO, 0.08, 0.07, 0.3, 4, bark, false)
			_ball(st, Vector3(0, 1.75, 0), Vector3(0.42, 1.6, 0.42), leaf, 6, 7)
		FAR:
			Geo.cylinder(st, Vector3.ZERO, 0.15, 0.1, 0.9, 3, bark, false)
			_ball(st, Vector3(0, 1.5, 0), Vector3(1.15, 0.95, 1.1), leaf, 4, 6)
	st.index()
	_trees[kind] = st.commit()
	return _trees[kind]


## Un feuillage : une boule plus sombre dessous, aux normales penchées vers le ciel (à la vue d'accueil le soleil est
## derrière : avec ses vraies normales, le côté tourné vers nous tomberait dans un vert presque noir).
## `half` : seulement la moitié tournée vers +z, pour ce qui est plaqué contre un mur.
static func _ball(st: SurfaceTool, c: Vector3, r: Vector3, color: Color, rings: int, seg: int, half := false) -> void:
	var span := PI if half else TAU
	for i in rings:
		var p0 := PI * float(i) / rings - PI * 0.5
		var p1 := PI * float(i + 1) / rings - PI * 0.5
		for k in seg:
			var t0 := span * k / seg
			var t1 := span * (k + 1) / seg
			var v: Array[Vector3] = [_dir(p0, t0), _dir(p0, t1), _dir(p1, t1), _dir(p1, t0)]
			for tri: Array in [[0, 1, 2], [0, 2, 3]]:
				if v[tri[0]].is_equal_approx(v[tri[1]]) or v[tri[1]].is_equal_approx(v[tri[2]]) or v[tri[0]].is_equal_approx(v[tri[2]]):
					continue   # le bout d'une boule : un triangle plat
				for m: int in tri:
					var d := v[m]
					st.set_color(color.lightened(0.1).darkened(clampf(0.2 - 0.26 * d.y, 0.0, 0.3)))
					st.set_normal((d * 0.8 + Vector3.UP * 1.1).normalized())
					st.add_vertex(c + d * r)


static func _dir(lat: float, lon: float) -> Vector3:
	return Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))


# --- Les vergers et la forêt --------------------------------------------------------------------

## Les arbres d'un verger planté sur une part d'anneau : cinq en quinconce.
static func orchard(out: Dictionary, rng: RandomNumberGenerator, ra: float, rb: float, a0: float, a1: float) -> void:
	for q: Vector2 in [Vector2(0.24, 0.2), Vector2(0.24, 0.8), Vector2(0.5, 0.5), Vector2(0.76, 0.2), Vector2(0.76, 0.8)]:
		var r := lerpf(ra, rb, q.x) + rng.randf_range(-0.15, 0.15)
		var a := lerpf(a0, a1, q.y) + rng.randf_range(-0.2, 0.2) / r
		_plant(out, FRUIT, Vector3(cos(a) * r, 0.04, sin(a) * r), rng.randf_range(1.05, 1.35), rng)


static func _plant(out: Dictionary, kind: int, p: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	if not out.has(kind):
		out[kind] = [] as Array[Transform3D]
	out[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.12), s)), p))


## La forêt : des bosquets par plaques, derrière la ville et sur ses côtés, hors de l'eau, des routes et des palmiers.
static func forest(out: Dictionary, g: Greening.Grounds, palms: PackedVector3Array) -> void:
	var plan: Array = FOREST.get(g.level, [])
	if plan.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = g.map.seed_value + 77
	var noise := FastNoiseLite.new()
	noise.seed = g.map.seed_value + 5
	noise.frequency = 0.035
	var front := PI * 0.5 - KingdomView.HOME_YAW
	var from := g.edge() + 4.0
	var left := int(plan[0])
	var cells := {}   # les pieds déjà posés, par case de 2 m
	for q in palms:
		cells[Vector2i(roundi(q.x * 0.5), roundi(q.z * 0.5))] = true
	for n in 6000:
		if left <= 0:
			break
		# Plus serré près de la ville, plus clair au loin ; toujours le même nombre de tirages par essai.
		var a := front + rng.randf_range(FRONT_CLEAR, TAU - FRONT_CLEAR)
		var r := sqrt(lerpf(from * from, pow(from + float(plan[1]), 2.0), pow(rng.randf(), 1.25)))
		var pick := rng.randi() % 8
		var s := rng.randf_range(1.1, 2.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var cell := Vector2i(roundi(p.x * 0.5), roundi(p.z * 0.5))
		if cells.has(cell) or noise.get_noise_2d(p.x, p.z) < 0.02 or g.near_exit(a, r, 5.0):
			continue
		if absf(g.map.river_offset(p)) < float(g.island.river_half(p)) + 2.0:
			continue
		cells[cell] = true
		p.y = float(g.island.height(p)) - 0.06
		var far := r > from + FAR_FROM
		_plant(out, CYPRESS if pick == 0 else FAR if far else GROVE, p, s * (1.0 + r / 260.0), rng)
		left -= 1


## Les arbres posés, en MultiMesh par sorte et par quartier, et leurs ombres.
static func build(spots: Dictionary, mat: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "Plantes"
	var blur := []
	for kind: int in spots:
		var parts := {}
		for xf: Transform3D in spots[kind]:
			var sector := floori((atan2(xf.origin.z, xf.origin.x) / TAU + 0.5) * SECTORS) % SECTORS
			if not parts.has(sector):
				parts[sector] = [] as Array[Transform3D]
			parts[sector].append(xf)
			if kind == FAR:
				continue
			var s := xf.basis.get_scale().y
			var e := Shadows.entry(xf.origin, Vector2.ONE * float(SHADE[kind][0]) * s, 0.0, float(SHADE[kind][1]) * s, 0.9, 0.5)
			e[0].origin.y = xf.origin.y + 0.12
			blur.append(e)
		for sector: int in parts:
			root.add_child(multi(tree(kind), parts[sector], mat))
	if not blur.is_empty():
		root.add_child(Shadows.make_multimesh(blur, Shadows.make_material(false)))
	return root


## Un MultiMesh qui ne fait pas d'ombre portée (KingdomView.casters) ; chaque plante a sa teinte, à peine.
static func multi(mesh: Mesh, at: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	var mmi := MultiMeshInstance3D.new()
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.set_meta("no_cast", true)
	fill(mmi, mesh, at)
	return mmi


static func fill(mmi: MultiMeshInstance3D, mesh: Mesh, at: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = at.size()
	for k in at.size():
		var j := fposmod(k * 0.618, 1.0)
		mm.set_instance_transform(k, at[k])
		mm.set_instance_color(k, Color(0.9 + 0.2 * j, 0.94 + 0.1 * j, 0.86 + 0.16 * fposmod(k * 0.37, 1.0)))
		mm.set_instance_custom_data(k, Color(0, 0, 0, 0))
	mmi.multimesh = mm


## Les nénuphars du canal, par petits groupes : des feuilles à plat, une fleur dans chaque groupe.
static func lotus(st: SurfaceTool, g: Greening.Grounds) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = g.map.seed_value + 31
	var r0 := g.w + Greening.CANAL_IN + 0.35
	var r1 := g.w + Greening.CANAL_OUT - 0.35
	for k in int(g.w * 1.4):
		var a := TAU * (k + rng.randf()) / int(g.w * 1.4)
		if g.near_exit(a, g.w + 3.5, 2.2):
			continue
		for j in rng.randi_range(2, 4):
			var b := a + rng.randf_range(-1.0, 1.0) / r0
			var r := rng.randf_range(r0, r1)
			var p := Vector3(cos(b) * r, Greening.CANAL_Y + 0.03, sin(b) * r)
			var size := rng.randf_range(0.17, 0.25)
			for m in 6:
				var t0 := TAU * m / 6.0
				var t1 := TAU * (m + 1) / 6.0
				Geo.tri(st, p, p + Vector3(cos(t0), 0, sin(t0)) * size, p + Vector3(cos(t1), 0, sin(t1)) * size, Geo.col("#7f9f58"), Vector3.UP)
			if j == 0:
				_ball(st, p + Vector3(0, 0.1, 0), Vector3.ONE * 0.13, Geo.col("#f0c4c6"), 2, 5)


# --- Les jardins suspendus ----------------------------------------------------------------------

enum { VINE, BLOOM, SHRUB }

const HEDGE := ["#cbd5a4", "#b9c894", "#c0ce9c"]
const PETALS := ["#f0b3aa", "#f8ead0", "#eb9a78"]
const CLUMP_STEP := 0.78      ## une touffe tous les tant de mètres de parapet
const CLUMP_FROM := 1.5       ## pas au pied de la tour, devant sa porte, en mètres de haut
## Deux filets d'eau tombent de rampe en rampe, de part et d'autre de la face que montre la vue d'accueil.
const FALLS := [-0.62, 0.5]
const FALL_PARTS := 5
const FALL_W := 0.42

static var _clumps := {}


## Une touffe posée sur le parapet, tournée vers +z : une haie, et ce qui en pend le long du mur.
static func clump(kind: int) -> ArrayMesh:
	if _clumps.has(kind):
		return _clumps[kind]
	var st := Geo.begin()
	var leaf := Geo.col(HEDGE[kind])
	_ball(st, Vector3(0, 0.1, 0.02), Vector3(0.56, 0.33, 0.42), leaf, 4, 7)
	match kind:
		VINE:
			_vine(st, Vector3(-0.24, 0.05, 0.1), 0.95, 0.25, leaf.darkened(0.05), 0)
			_vine(st, Vector3(0.17, 0.05, 0.1), 1.6, 0.23, leaf.darkened(0.09), 1)
		BLOOM:
			_vine(st, Vector3(0.1, 0.05, 0.12), 0.75, 0.36, leaf.darkened(0.05), 1)
			for k in 4:
				_ball(st, Vector3(-0.36 + 0.24 * k, [0.12, -0.2, 0.2, -0.36][k], 0.4 - 0.05 * (k % 2)), Vector3.ONE * 0.09, Geo.col(PETALS[k % 3]), 2, 4)
		SHRUB:
			Geo.cylinder(st, Vector3(0, 0.2, -0.05), 0.06, 0.05, 0.5, 4, Geo.col(BARK), false)
			_ball(st, Vector3(0, 1.0, -0.05), Vector3(0.48, 0.5, 0.48), leaf.darkened(0.04), 5, 7)
			_vine(st, Vector3(0, 0.05, 0.12), 0.85, 0.28, leaf.darkened(0.07), 0)
	st.index()
	_clumps[kind] = st.commit()
	return _clumps[kind]


## Une liane pendue contre le mur, de `long` mètres : des renflements inégaux, comme des touffes l'une sous l'autre, qui
## s'amincissent vers un bout rond. Seulement sa moitié visible, tournée vers +z.
const BUMPS := [[0.75, 1.0, 0.62, 0.86, 0.5, 0.6, 0.3], [0.7, 0.95, 1.0, 0.6, 0.78, 0.42, 0.5]]

static func _vine(st: SurfaceTool, top: Vector3, long: float, wide: float, color: Color, shape: int) -> void:
	const SEG := 4
	var bumps: Array = BUMPS[shape]
	var rows := bumps.size()
	var pts := []
	for i in rows + 1:
		var w: float = wide * float(bumps[i]) if i < rows else 0.0
		var y := -long * (float(i) / rows if i < rows else 1.0 - 0.35 / rows)
		var sway := 0.05 * sin(i * 1.7 + shape)
		var row := []
		for k in SEG + 1:
			var t := PI * k / SEG
			row.append(top + Vector3(cos(t) * w + sway, y, sin(t) * w * 0.75))
		pts.append(row)
	for i in rows:
		# Plus clair sur le haut d'un renflement, plus sombre dessous : c'est ce qui dessine les touffes.
		for k in SEG:
			var quad := [pts[i][k], pts[i][k + 1], pts[i + 1][k + 1], pts[i + 1][k]]
			var under: bool = i == rows - 1 or float(bumps[i + 1]) < float(bumps[i])
			for tri: Array in [[0, 2, 1], [0, 3, 2]]:
				if quad[tri[0]].is_equal_approx(quad[tri[1]]) or quad[tri[1]].is_equal_approx(quad[tri[2]]):
					continue
				for m: int in tri:
					var t := PI * (k + (1 if m == 1 or m == 2 else 0)) / SEG
					var low: bool = m >= 2
					st.set_color(color.lightened(0.07 if low != under else 0.0).darkened(0.22 if under and low else 0.06 * i / rows))
					st.set_normal((Vector3(cos(t), 0, sin(t)) * 0.7 + Vector3.UP * (0.7 if under else 1.2)).normalized())
					st.add_vertex(quad[m])


## Où sont les touffes entre les étages `from` et `to` (exclu) : [VINE, BLOOM, SHRUB]. Le tirage de chaque étage est à
## lui : la tour peut monter, les touffes du bas restent les mêmes. On saute des places : le filet d'or se voit entre elles.
static func hanging(tower: Tower, from: int, to: int) -> Array:
	var out := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var rng := RandomNumberGenerator.new()
	for i in range(from, to):
		rng.seed = 900 + i
		var n := maxi(roundi(tower.ramp_outer((i + 0.5) * Tower.H) * TAU * Tower.TURNS_PER_FLOOR / CLUMP_STEP), 3)
		for k in n:
			var f := i + (k + rng.randf_range(0.2, 0.8)) / n
			var skip := rng.randf() < 0.1
			var pick := rng.randf()
			var s := rng.randf_range(1.2, 1.8)
			var long := rng.randf_range(0.7, 1.4)
			var y := f * Tower.H
			if skip or y < CLUMP_FROM:
				continue
			var a := Tower.A0 + f * Tower.TURNS_PER_FLOOR * TAU
			var ro := tower.ramp_outer(y)
			s *= lerpf(0.7, 1.0, clampf((ro - 1.0) / 4.0, 0.0, 1.0))
			var kind := SHRUB if (i * 7 + k) % 9 == 0 else VINE if pick < 0.6 else BLOOM
			var at := Vector3(cos(a) * (ro + 0.02), y + Tower.H / Tower.STEPS + Tower.PARAPET_H + Tower.PARAPET_CAP, sin(a) * (ro + 0.02))
			out[kind].append(Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis.from_scale(Vector3(s, s * (long if kind == VINE else 1.0), s)), at))
	return out


## L'eau des jardins entre les étages `from` et `to` (exclu), en tableaux : elle tombe d'un tour de rampe sur le suivant,
## trois étages plus bas, et mousse où elle touche. Une chute appartient à l'étage d'où elle part. La couleur dit au
## shader (tower_fall) ce qui est mousse ; l'UV y file vers le bas.
static func falls(tower: Tower, from: int, to: int) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := false
	var face := PI * 0.5 - KingdomView.HOME_YAW
	for side: float in FALLS:
		var u := fposmod(face + side - Tower.A0, TAU) / (Tower.TURNS_PER_FLOOR * TAU)
		while u < to:
			if u >= from and u > 0.8:
				_fall(st, tower, face + side, u)
				any = true
			u += 1.0 / Tower.TURNS_PER_FLOOR
	return st.commit_to_arrays() if any else []


static func _fall(st: SurfaceTool, tower: Tower, a: float, u: float) -> void:
	var y1 := u * Tower.H + 0.46
	var y0 := maxf(y1 - Tower.H / Tower.TURNS_PER_FLOOR, 0.12)
	var out := Vector3(cos(a), 0, sin(a))
	var along := Vector3(-sin(a), 0, cos(a))
	var r := tower.ramp_outer(y1) + 0.16
	var wide := FALL_W * lerpf(0.6, 1.0, clampf((r - 1.0) / 4.0, 0.0, 1.0))
	for strand in 3:
		var off := (strand - 1) * wide * 0.8 + sin(u * 2.3) * 0.1
		var half := wide * (0.5 + 0.14 * sin(u * 5.0 + strand * 2.0))
		var row: Array[Vector3] = []
		for j in FALL_PARTS + 1:
			var f := float(j) / FALL_PARTS
			var c := out * (r + 0.02 * strand + 0.12 * sqrt(f)) + along * (off + sin(j * 1.3 + strand * 1.9 + u) * 0.05) + Vector3(0, lerpf(y1, y0, f), 0)
			row.append(c - along * half * (1.0 - 0.15 * f))
			row.append(c + along * half * (1.0 - 0.15 * f))
		st.set_normal(out)
		st.set_color(Color(0.0, 0.33 * strand, 0.0))
		for j in FALL_PARTS:
			for m: int in [0, 1, 3, 0, 3, 2]:
				st.set_uv(Vector2(m % 2, (j + m / 2) * (y1 - y0) / FALL_PARTS))
				st.add_vertex(row[j * 2 + m])
	# La mousse : quelques boules blanches au pied de la chute.
	st.set_uv(Vector2.ZERO)
	for k in 4:
		var c := out * (r + 0.2) + along * (k - 1.5) * wide * 0.7 + Vector3(0, y0 + 0.06 + 0.07 * (k % 2), 0)
		_ball(st, c, Vector3(0.2, 0.14, 0.2) * (0.6 + wide), Color(1, 0, 0), 2, 5)
