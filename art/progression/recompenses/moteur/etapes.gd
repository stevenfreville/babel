extends RefCounted
## Maquette (pas le jeu) : le décor des 12 étapes, aux vraies places. n : l'étape, 0 à 11.

static var n := -1
static func on(k: int) -> bool:
	return n >= k

const E_EAU := 1
const E_POUSSES := 2
const E_CUIVRE := 3
const E_CANAL := 4
const E_CHAMPS := 5
const E_LAPIS := 6
const E_VERGERS := 7
const E_FORET := 8
const E_OR := 9
const E_COLLINES := 10
const E_JARDINS := 11

const CUIVRE := "#d9a17c"
const CUIVRE2 := "#5fa596"
const LAPIS := "#8799c0"
const LAPIS2 := "#5f8fd0"
const OR := "#e8d6a6"
const PIERRE := "#efe0c2"

static func age() -> int:
	return 3 if n >= E_OR else (2 if n >= E_LAPIS else (1 if n >= E_CUIVRE else 0))
static func metal() -> Color:
	return Geo.col([CUIVRE, CUIVRE, LAPIS, OR][age()])

## L'herbe : [dans les murs, autour, portée autour (m), berges (m), partout, terre craquelée, fraîcheur]
const HERBE := [
	[0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0],
	[0.0, 0.0, 0.0, 3.0, 0.0, 0.55, 0.05],
	[0.36, 0.34, 6.0, 6.0, 0.0, 0.16, 0.15],
	[0.46, 0.42, 7.0, 7.0, 0.0, 0.0, 0.22],
	[0.56, 0.95, 8.0, 9.0, 0.0, 0.0, 0.34],
	[0.62, 0.92, 12.0, 12.0, 0.1, 0.0, 0.42],
	[0.76, 0.95, 14.0, 14.0, 0.2, 0.0, 0.5],
	[0.96, 1.0, 19.0, 19.0, 0.46, 0.0, 0.62],
	[1.0, 1.0, 26.0, 26.0, 0.56, 0.0, 0.72],
	[1.0, 1.0, 30.0, 30.0, 0.66, 0.0, 0.8],
	[1.0, 1.0, 60.0, 60.0, 1.0, 0.0, 0.92],
	[1.0, 1.0, 60.0, 60.0, 1.0, 0.0, 1.0],
]
static func h(k: int) -> float:
	return HERBE[clampi(n, 0, 11)][k] if n >= 0 else 0.0
static func fresh() -> float:
	return h(6)

static func sand(m: ShaderMaterial, map) -> void:
	m.set_shader_parameter("et_on", 1.0 if n >= 0 else 0.0)
	m.set_shader_parameter("g_in", h(0))
	m.set_shader_parameter("g_out", h(1))
	m.set_shader_parameter("g_reach", h(2))
	m.set_shader_parameter("g_bank", h(3))
	m.set_shader_parameter("g_far", h(4))
	m.set_shader_parameter("arid", h(5))
	m.set_shader_parameter("g_fresh", h(6))
	m.set_shader_parameter("g_wall", map.wall_r())
	m.set_shader_parameter("riv_p", Vector4(map.r_p0.x, map.r_p0.y, map.r_dir.x, map.r_dir.y))
	m.set_shader_parameter("riv_n", map.r_n)
	m.set_shader_parameter("riv_w", Vector4(map.r_a, map.r_f, map.r_ph, map.r_b))


# --- Le décor hors des murs et sur la place -------------------------------------------------------

static func pol(r: float, a: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)

static func near_exit(a: float, r: float, exits: Array, w: float) -> bool:
	for e: float in exits:
		if absf(angle_difference(a, e)) * r < w:
			return true
	return false

## Un feuillage : une boule aux normales douces penchées vers le ciel, plus sombre dessous.
static func blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, rings := 6, seg := 10) -> void:
	for i in rings:
		var p0 := PI * float(i) / rings - PI * 0.5
		var p1 := PI * float(i + 1) / rings - PI * 0.5
		for k in seg:
			var t0 := TAU * k / seg
			var t1 := TAU * (k + 1) / seg
			var v := []
			for q: Vector2 in [Vector2(p0, t0), Vector2(p0, t1), Vector2(p1, t1), Vector2(p1, t0)]:
				v.append(Vector3(cos(q.x) * cos(q.y), sin(q.x), cos(q.x) * sin(q.y)))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for m in tri:
					var d: Vector3 = v[m]
					st.set_color(col.lightened(0.1).darkened(clampf(0.2 - 0.26 * d.y, 0.0, 0.3)))
					st.set_normal((d * 0.8 + Vector3.UP * 1.1).normalized())
					st.add_vertex(c + d * r)

static func tree(kind: int) -> ArrayMesh:
	var st := Geo.begin()
	var bark := Geo.col("#7d6248")
	match kind:
		0:   # arbre rond (verger)
			Geo.cylinder(st, Vector3.ZERO, 0.13, 0.09, 0.8, 6, bark, false)
			var g := Geo.col("#aebb84")
			blob(st, Vector3(0, 1.35, 0), Vector3(0.82, 0.7, 0.82), g)
			blob(st, Vector3(0.45, 1.1, 0.22), Vector3(0.5, 0.44, 0.5), g.darkened(0.07))
			blob(st, Vector3(-0.4, 1.15, -0.25), Vector3(0.52, 0.46, 0.52), g.lightened(0.05))
			for k in 9:
				var a := k * 2.4
				blob(st, Vector3(cos(a) * 0.72, 1.15 + 0.35 * sin(k * 1.7), sin(a) * 0.72), Vector3.ONE * 0.1, Geo.col("#d99a70"), 3, 5)
		1:   # cyprès
			Geo.cylinder(st, Vector3.ZERO, 0.08, 0.07, 0.3, 6, bark, false)
			blob(st, Vector3(0, 1.75, 0), Vector3(0.42, 1.6, 0.42), Geo.col("#8ea77a"), 8, 9)
		2:   # bosquet : trois boules inégales
			Geo.cylinder(st, Vector3(0.1, 0, 0), 0.16, 0.11, 0.9, 6, bark, false)
			var g2 := Geo.col("#a2b57e")
			blob(st, Vector3(0, 1.6, 0), Vector3(1.05, 0.95, 1.05), g2)
			blob(st, Vector3(0.8, 1.2, 0.3), Vector3(0.7, 0.62, 0.7), g2.darkened(0.08))
			blob(st, Vector3(-0.65, 1.15, 0.45), Vector3(0.66, 0.58, 0.66), g2.lightened(0.06))
		3:   # arbre mort
			Geo.cylinder(st, Vector3.ZERO, 0.14, 0.07, 1.3, 6, Geo.col("#8d7760"), false)
			for k in 5:
				var a2 := k * 1.35
				var p := Vector3(0, 0.75 + k * 0.14, 0)
				var tip := p + Vector3(cos(a2) * 0.62, 0.5 - k * 0.03, sin(a2) * 0.62)
				limb(st, p, tip, 0.05, Geo.col("#8d7760"))
				limb(st, p.lerp(tip, 0.6), p.lerp(tip, 0.6) + Vector3(cos(a2 + 1.0) * 0.3, 0.3, sin(a2 + 1.0) * 0.3), 0.03, Geo.col("#947e66"))
		4:   # buisson fleuri
			var g3 := Geo.col("#aebc88")
			blob(st, Vector3(0, 0.24, 0), Vector3(0.42, 0.32, 0.42), g3, 5, 8)
			blob(st, Vector3(0.34, 0.16, 0.1), Vector3(0.28, 0.22, 0.28), g3.darkened(0.08), 4, 7)
			for k in 6:
				blob(st, Vector3(cos(k * 1.9) * 0.3, 0.42 + 0.06 * (k % 3), sin(k * 1.9) * 0.3), Vector3.ONE * 0.055, Geo.col(["#e9a7a0", "#f3e3c0", "#d98f74"][k % 3]), 3, 5)
		5:   # touffe d'herbe haute
			for k in 16:
				var a3 := k * 2.4
				var rr := 0.05 + 0.02 * k
				var b0 := Vector3(cos(a3) * rr, 0, sin(a3) * rr)
				var sd := Vector3(-sin(a3), 0, cos(a3)) * 0.03
				var tp := b0 * 1.9 + Vector3(0, 0.34 + 0.12 * (k % 3), 0)
				Geo.tri_lit(st, b0 - sd, b0 + sd, tp, Geo.col(["#a9bd72", "#95ad62", "#bcc884"][k % 3]), Vector3.UP, 2.0)
		6:   # palmier vert
			var p2 := Vector3.ZERO
			for k in 3:
				var nx := p2 + Vector3(0.08 * k, 0.9, 0.03 * k)
				Geo.cylinder(st, p2, 0.13 - k * 0.025, 0.11 - k * 0.025, 0.92, 6, Geo.col("#9a7b58"), false)
				p2 = nx
			for k in 9:
				Geo.leaf(st, p2 + Vector3(0, 0.05, 0), TAU * k / 9.0 + 0.3, 1.45, 0.27, 0.55, Geo.col("#a6b884"))
			for k in 5:
				Geo.leaf(st, p2 + Vector3(0, 0.1, 0), TAU * k / 5.0, 1.0, 0.22, 0.1, Geo.col("#b8c894"))
	return st.commit()

static func limb(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	for k in 4:
		var t0 := TAU * k / 4.0
		var t1 := TAU * (k + 1) / 4.0
		var o0 := u * cos(t0) + w * sin(t0)
		var o1 := u * cos(t1) + w * sin(t1)
		Geo.quad(st, a + o0 * r, a + o1 * r, b + o1 * r * 0.5, b + o0 * r * 0.5, c, o0 + o1)


## Tout le décor d'une étape, dans un nœud. `view` : KingdomView, déjà à jour.
static func make(view) -> Node3D:
	var root := Node3D.new()
	if n < 0:
		return root
	var map = view.map
	var island = view.island
	var exits: Array = view.town.exits
	var w: float = map.wall_r()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var st := Geo.begin()
	var wet := Geo.begin()
	var spots := {}          # sorte -> Array[Transform3D]
	for k in 7:
		spots[k] = [] as Array[Transform3D]
	var feet: Array[Vector3] = []
	var put := func(kind: int, p: Vector3, s: float, gap := 1.0) -> bool:
		if absf(map.river_offset(p)) < island.river_half(p) + 0.9:
			return false
		for f in feet:
			if Vector2(f.x - p.x, f.z - p.z).length_squared() < gap * gap:
				return false
		feet.append(p)
		p.y = island.height(p) if Vector2(p.x, p.z).length() > w else 0.0
		spots[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.12), s)), p))
		return true
	var main: float = exits[0]

	# 0, 1 : des arbres morts, rares, jamais devant la porte.
	if n <= 1:
		for e: Array in [[w + 5.0, main + 0.42, 1.5], [w + 9.5, main - 0.3, 1.9], [w + 4.0, main - 0.75, 1.3], [w + 7.0, main + 1.3, 1.6], [w + 12.0, main + 0.16, 1.5]]:
			put.call(3, pol(e[0], e[1]), e[2])
	# Les berges : des roseaux et des touffes dès que l'eau revient, puis des palmiers en bouquets.
	if n >= E_EAU:
		for k in 130:
			var s := rng.randf_range(-60.0, 60.0)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var c: Vector3 = map.river_point(s)
			put.call(5, c + map.river_normal(s) * side * (island.river_half(c) + rng.randf_range(0.9, 2.6)), rng.randf_range(0.9, 1.6), 0.5)
	if n >= E_POUSSES:
		for g in [0, 0, 5, 8, 12, 14, 16, 20, 34, 34, 46, 46][n]:
			var s2 := rng.randf_range(-58.0, 58.0)
			var side2 := 1.0 if rng.randf() < 0.45 else -1.0
			var c2: Vector3 = map.river_point(s2)
			var base: Vector3 = c2 + map.river_normal(s2) * side2 * (island.river_half(c2) + rng.randf_range(2.2, 5.0 + n * 0.8))
			if Vector2(base.x, base.z).length() < w + (6.5 if n >= E_CANAL else 2.0):
				continue
			for k in rng.randi_range(2, 4):
				put.call(6 if (n < E_FORET or rng.randf() < 0.5) else 2, base + Vector3(rng.randf_range(-2.2, 2.2), 0, rng.randf_range(-2.2, 2.2)), rng.randf_range(1.0, 1.5), 1.3)
		# Des touffes au pied du mur, en petits groupes irréguliers.
		for g in 9 + n * 4:
			var a := rng.randf() * TAU
			var r := w + rng.randf_range(0.9, 2.0 if n >= E_CANAL else 9.0)
			if near_exit(a, r, exits, 2.2):
				continue
			for k in rng.randi_range(2, 5):
				put.call(5 if n < E_CUIVRE or rng.randf() < 0.55 else 4, pol(r, a) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8)), rng.randf_range(0.8, 1.3), 0.45)

	var intake := INF
	# Le canal : un anneau d'eau entre deux quais, au pied du rempart, trois ponts devant les portes.
	if n >= E_CANAL:
		var r0 := w + 2.2
		var r1 := w + 4.8
		var quay := Geo.col(["#d9bd92", "#d9bd92", "#e6d6b6", PIERRE][age()])
		Geo.arc_wall(st, Vector3(0, -0.1, 0), r0 - 0.45, r0, 0.34, 0.0, TAU, 160, quay.darkened(0.05), quay)
		Geo.arc_wall(st, Vector3(0, -0.1, 0), r1, r1 + 0.45, 0.34, 0.0, TAU, 160, quay.darkened(0.05), quay)
		for k in 160:
			var a0 := TAU * k / 160.0
			var a1 := TAU * (k + 1) / 160.0
			Geo.quad(wet, pol(r0, a0, 0.12), pol(r1, a0, 0.12), pol(r1, a1, 0.12), pol(r0, a1, 0.12), Color.WHITE, Vector3.UP)
		# La prise d'eau : du fleuve au canal, par le plus court.
		var best := 0.0
		var bd := INF
		for k in range(-60, 60):
			var q: Vector3 = map.river_point(float(k))
			if q.length() < bd:
				bd = q.length()
				best = atan2(q.z, q.x)
		intake = best
		var nrm := pol(1.0, best + PI * 0.5)
		for s3: float in [-1.0, 1.0]:
			var m0 := pol(r1 + 0.1, best) + nrm * s3 * 1.5
			Geo.box(st, pol((r1 + bd - 3.6) * 0.5, best) + nrm * s3 * 1.5 + Vector3(0, 0.06, 0), Vector3(bd - 3.6 - r1, 0.3, 0.4), quay, 0.0, -best)
		Geo.quad(wet, pol(r1 - 0.1, best, 0.125) - nrm * 1.4, pol(r1 - 0.1, best, 0.125) + nrm * 1.4, pol(bd - 2.0, best, 0.125) + nrm * 1.4, pol(bd - 2.0, best, 0.125) - nrm * 1.4, Color.WHITE, Vector3.UP)
		for e: float in exits:
			var c3 := pol((r0 + r1) * 0.5, e)
			var rot := -e
			Geo.box(st, c3 + Vector3(0, 0.22, 0), Vector3(r1 - r0 + 1.7, 0.16, 2.7), quay.lightened(0.03), 0.0, rot)
			for s4: float in [-1.0, 1.0]:
				var o := pol(1.0, e + PI * 0.5) * 1.3 * s4
				Geo.box(st, c3 + o + Vector3(0, 0.42, 0), Vector3(r1 - r0 + 1.5, 0.28, 0.2), quay, 0.0, rot)
				for s5: float in [-1.0, 1.0]:
					var post := c3 + o + pol(1.0, e) * s5 * ((r1 - r0) * 0.5 + 0.7)
					Geo.box(st, post + Vector3(0, 0.45, 0), Vector3(0.36, 0.8, 0.36), quay, 0.0, rot)
					blob(st, post + Vector3(0, 0.98, 0), Vector3.ONE * 0.2, metal(), 5, 8)
		# Les lotus.
		if n >= E_FORET:
			for k in 70:
				var a4 := rng.randf() * TAU
				if near_exit(a4, w + 3.5, exits, 2.0):
					continue
				for j in rng.randi_range(2, 4):
					var q4 := pol(rng.randf_range(r0 + 0.35, r1 - 0.35), a4 + rng.randf_range(-0.03, 0.03), 0.14)
					Geo.cylinder(st, q4, 0.2, 0.2, 0.015, 8, Geo.col("#7f9f58"), true)
					if j == 0:
						blob(st, q4 + Vector3(0, 0.1, 0), Vector3(0.12, 0.12, 0.12), Geo.col("#f0c4c6"), 4, 6)

	# Les champs : des parts d'anneau de l'autre côté du canal, séparées par des rigoles, hors des trois routes.
	if n >= E_CHAMPS:
		var f0 := w + 6.4
		var rows := 2
		var depth := 3.8
		for row in rows:
			var ra := f0 + row * (depth + 1.0)
			var rb := ra + depth
			var cnt := int(TAU * ra / 7.5 / 3.0) * 3
			for k in cnt:
				# Les parts partent de la route de la porte : elle passe dans un espace entre deux champs.
				var a5 := main + TAU * k / cnt + 1.9 / ra * (1.0 if k % (cnt / 3) == 0 else 0.28)
				var a6 := main + TAU * (k + 1) / cnt - 1.9 / ra * (1.0 if (k + 1) % (cnt / 3) == 0 else 0.28)
				var mid := (a5 + a6) * 0.5
				var bad := near_exit(a5, ra, exits, 1.7) or near_exit(a6, ra, exits, 1.7) or near_exit(mid, ra, exits, 3.0)
				for aa: float in [a5, a6, mid]:
					bad = bad or absf(angle_difference(aa, intake)) * ra < 2.6
				for q5: Vector3 in [pol(rb, a5), pol(rb, a6), pol(rb, mid)]:
					bad = bad or absf(map.river_offset(q5)) < island.river_half(q5) + 2.0
				if bad:
					continue
				var orchard: bool = n >= E_VERGERS and (k + row) % 2 == 0
				if orchard:
					Geo.arc_wall(st, Vector3(0, 0.0, 0), ra, rb, 0.05, a5, a6, 6, Geo.col("#a3ab7e"), Geo.col("#a9b184"))
					for rr in 2:
						for tt in 3:
							put.call(0, pol(lerpf(ra, rb, 0.26 + rr * 0.48), lerpf(a5, a6, 0.18 + tt * 0.32) + (0.012 if rr == 1 else 0.0)), rng.randf_range(0.95, 1.2), 0.8)
					continue
				var crop: Array = [["#e0cb9a", "#eadbb2"], ["#bcc49a", "#c8cea6"], ["#d8cb9e", "#e2d8b0"], ["#aab58e", "#b6c09a"]][(k * 3 + row) % 4]
				Geo.arc_wall(st, Vector3.ZERO, ra, rb, 0.05, a5, a6, 6, Geo.col("#a98658"), Geo.col("#b08d5e"))
				for ln in 6:
					var la := ra + (ln + 0.14) * depth / 6.0
					Geo.arc_wall(st, Vector3.ZERO, la, la + depth / 6.0 * 0.74, 0.34, a5 + 0.006, a6 - 0.006, 6, Geo.col(crop[0]), Geo.col(crop[1]))

	# La forêt et les collines : des bosquets semés par plaques, plus denses vers le fleuve, jamais en rangs.
	if n >= E_FORET:
		var want: int = [0, 0, 0, 0, 0, 0, 0, 0, 260, 320, 620, 700][n]
		var far: float = 62.0 if n < E_COLLINES else 150.0
		var noise := FastNoiseLite.new()
		noise.seed = 5
		noise.frequency = 0.035
		var tries := 0
		while want > 0 and tries < 9000:
			tries += 1
			var a7 := rng.randf() * TAU
			var r7 := sqrt(lerpf(pow(w + 17.0, 2.0), pow(w + far, 2.0), pow(rng.randf(), 1.25)))
			if near_exit(a7, r7, exits, 5.0):
				continue
			var p7 := pol(r7, a7)
			if noise.get_noise_2d(p7.x, p7.z) < 0.02:
				continue
			if put.call([2, 2, 1, 6, 2, 0][rng.randi() % 6], p7, rng.randf_range(1.1, 2.0) * (1.0 + r7 / 220.0), 1.5):
				want -= 1

	# Dans les murs : le long des trois avenues, puis en fond de parcelle.
	if n >= E_VERGERS:
		for e: float in exits:
			var side5 := pol(1.0, e + PI * 0.5)
			var r8 := 11.6
			while r8 < w - 2.0:
				for s6: float in [-1.0, 1.0]:
					var p8 := pol(r8, e) + side5 * s6 * 1.75
					if not view._decor_free.any(func(q: Rect2) -> bool: return q.has_point(Vector2(p8.x, p8.z))):
						put.call(1, p8, 0.72, 1.2)
				r8 += 2.6
		for k in 70 + n * 14:
			var p9 := pol(rng.randf_range(10.5, w - 1.4), rng.randf() * TAU)
			if near_exit(atan2(p9.z, p9.x), p9.length(), exits, 1.6):
				continue
			if not view._decor_free.any(func(q: Rect2) -> bool: return q.grow(0.35).has_point(Vector2(p9.x, p9.z))):
				put.call([0, 4, 4, 6][k % 4], p9, 0.7, 1.4)
	elif n >= E_POUSSES:
		for k in 10 + n * 9:
			var p10 := pol(rng.randf_range(10.3, w - 1.2), rng.randf() * TAU)
			if near_exit(atan2(p10.z, p10.x), p10.length(), exits, 1.5):
				continue
			if not view._decor_free.any(func(q: Rect2) -> bool: return q.grow(0.3).has_point(Vector2(p10.x, p10.z))):
				put.call(5 if n < E_CANAL else [5, 4, 5, 6, 4][k % 5], p10, rng.randf_range(0.6, 0.95), 0.9)

	# La fontaine, sur la place, dans l'axe de la porte.
	if n >= E_CUIVRE:
		fountain(st, wet, pol(7.75, main), main)
	# La ligne de la rampe : un filet de métal sur toute la spirale, et la couronne de la tour.
	if n >= E_CUIVRE:
		ramp_line(st, view.tower)
	if n >= E_JARDINS:
		hanging(st, spots, view.tower, rng)

	if not _empty(st):
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = view.mat
		root.add_child(mi)
	if not _empty(wet):
		var mw := MeshInstance3D.new()
		mw.mesh = wet.commit()
		mw.material_override = view.water_mat
		root.add_child(mw)
	var blur := []
	for k: int in spots:
		if spots[k].is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = tree(k)
		mm.instance_count = spots[k].size()
		for i in spots[k].size():
			var xf: Transform3D = spots[k][i]
			mm.set_instance_transform(i, xf)
			var j := fposmod(i * 0.618, 1.0)
			mm.set_instance_color(i, Color(0.9 + 0.2 * j, 0.94 + 0.1 * j, 0.86 + 0.16 * fposmod(i * 0.37, 1.0)))
			mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
			if k != 5 and xf.origin.y < 3.0:
				var sc := xf.basis.get_scale().y
				var sz: float = [2.0, 1.1, 2.6, 0.7, 0.9, 0.4, 1.9][k] * sc
				blur.append(Shadows.entry(xf.origin, Vector2(sz, sz), 0.0, [1.4, 2.4, 1.7, 1.2, 0.3, 0.2, 2.5][k] * sc, 0.9, 0.5, k == 6))
				blur[-1][0].origin.y = xf.origin.y + 0.09
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = view.mat
		mmi.custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 260, 600))
		root.add_child(mmi)
	if not blur.is_empty():
		root.add_child(Shadows.make_multimesh(blur, Shadows.make_material(false)))
	return root

static func _empty(st: SurfaceTool) -> bool:
	return st.commit_to_arrays()[Mesh.ARRAY_VERTEX] == null or (st.commit_to_arrays()[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty()


## La fontaine d'un âge : 3,6 m de large, posée sur la place. Cuivre : un bassin rond et sa vasque. Lapis : un
## bassin en étoile à huit branches et deux vasques. Or : trois vasques d'ivoire et d'or, une fleur au sommet.
static func fountain(st: SurfaceTool, wet: SurfaceTool, c: Vector3, main: float) -> void:
	var g := age()
	var stone := Geo.col(["#d9bd92", "#dcc39a", "#ecdfc4", "#f4ead6"][g])
	var m := metal()
	var y := 0.06
	var R: float = [0.0, 1.45, 1.7, 1.85][g]
	var water := Geo.col("#cfdcda")
	if g == 2:
		# Deux carrés croisés : l'étoile à huit branches.
		for rot: float in [0.0, PI * 0.25]:
			Geo.box(st, c + Vector3(0, y + 0.16, 0), Vector3(R * 1.5, 0.34, R * 1.5), m, 0.0, rot - main, stone)
		for rot: float in [0.0, PI * 0.25]:
			Geo.box(st, c + Vector3(0, y + 0.2, 0), Vector3(R * 1.5 - 0.4, 0.3, R * 1.5 - 0.4), m, 0.0, rot - main, water)
	else:
		Geo.cylinder(st, c + Vector3(0, y, 0), R, R, 0.34, 28, stone.darkened(0.03), true, false, water)
		Geo.arc_wall(st, c + Vector3(0, y, 0), R - 0.2, R, 0.46, 0.0, TAU, 28, stone)
		Geo.arc_wall(st, c + Vector3(0, y + 0.46, 0), R - 0.25, R + 0.05, 0.08, 0.0, TAU, 28, m)
	var tiers: Array = [[], [[0.75, 0.8]], [[0.85, 0.95], [1.55, 0.55]], [[0.9, 1.15], [1.65, 0.75], [2.25, 0.42]]][g]
	var y0 := y + 0.3
	for t: Array in tiers:
		Geo.cylinder(st, c + Vector3(0, y0, 0), 0.2, 0.14, y + t[0] - y0, 10, stone)
		Geo.cylinder(st, c + Vector3(0, y + t[0], 0), 0.16, t[1], 0.16, 22, stone, true, false, water)
		Geo.arc_wall(st, c + Vector3(0, y + t[0] + 0.12, 0), t[1] - 0.1, t[1] + 0.03, 0.09, 0.0, TAU, 22, m)
		# L'eau qui tombe de la vasque : huit filets.
		for k in 8:
			var a := TAU * k / 8.0 + 0.2
			var p := c + Vector3(cos(a) * (t[1] + 0.04), y + t[0] + 0.14, sin(a) * (t[1] + 0.04))
			var q := c + Vector3(cos(a) * (t[1] + 0.2), y0, sin(a) * (t[1] + 0.2))
			limb(st, p, q, 0.035, Geo.col("#e4f0ee"))
		y0 = y + t[0] + 0.1
	if g == 3:
		blob(st, c + Vector3(0, y0 + 0.28, 0), Vector3(0.2, 0.26, 0.2), m, 6, 10)
	Geo.cylinder(st, c + Vector3(0, y0, 0), 0.05, 0.015, 0.55 + 0.1 * g, 6, Geo.col("#e4f0ee"))


static func ramp_line(st: SurfaceTool, tower: Tower) -> void:
	var m := metal()
	var g := age()
	var steps := tower.floors * 14
	var wd: float = [0.0, 0.26, 0.26, 0.3][g]
	var th: float = [0.0, 0.1, 0.12, 0.15][g]
	var prev := []
	for k in steps + 1:
		var s := float(k) / steps
		var y := s * tower.top_y()
		var a := Tower.A0 + s * tower.turns() * TAU
		var ro := tower.radius_at(y) + tower.ramp_width(y)
		var yy := y + Tower.H / Tower.STEPS + Tower.PARAPET_H + Tower.PARAPET_CAP - 0.02
		var cur := [pol(ro - wd + 0.06, a, yy + th), pol(ro + 0.06, a, yy + th), pol(ro + 0.06, a, yy - th * 0.6), pol(ro - wd + 0.06, a, yy - th * 0.6)]
		if not prev.is_empty():
			Geo.quad(st, prev[0], prev[1], cur[1], cur[0], m.lightened(0.06), Vector3.UP)
			_lit(st, prev[1], prev[2], cur[2], cur[1], m, pol(1.0, a))
			Geo.quad(st, prev[3], prev[0], cur[0], cur[3], m.darkened(0.15), -pol(1.0, a))
		prev = cur
	# L'or : un anneau au pied de chaque tambour et une coiffe au sommet.
	if g >= 1:
		for i in range(1, tower.floors):
			if g < 3 and i % 3 != 2:
				continue
			var r := tower.floor_radius(i) * 1.014 + 0.1
			Geo.arc_wall(st, Vector3(0, i * Tower.H + 1.38, 0), r - 0.14, r + 0.06, 0.16, 0.0, TAU, 40, m, m.lightened(0.08))


static func _lit(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, out: Vector3) -> void:
	Geo.tri_lit(st, a, b, c, col, out, 0.6)
	Geo.tri_lit(st, a, c, d, col, out, 0.6)


## Les jardins suspendus : la rampe devient une pente plantée. Une haie continue sur le parapet, des lianes et des
## fleurs qui pendent, un arbre tous les quelques mètres ; l'eau descend de rampe en rampe, en chutes courtes.
static func hanging(st: SurfaceTool, spots: Dictionary, tower: Tower, rng: RandomNumberGenerator) -> void:
	var top := minf(tower.top_y(), 75.0)
	var steps := int(top / Tower.H) * 30
	var greens := ["#cbd5a4", "#b9c894", "#d8deb4", "#c0ce9c"]
	for k in steps:
		var y := (k + rng.randf() * 0.6) / steps * top
		if y < 2.2:
			continue
		var a := Tower.A0 + y / Tower.H * Tower.TURNS_PER_FLOOR * TAU
		var ro := tower.radius_at(y) + tower.ramp_width(y)
		var yy := y + Tower.H / Tower.STEPS + Tower.PARAPET_H + 0.12
		var tone := Geo.col(greens[rng.randi() % 4])
		blob(st, pol(ro + 0.03, a, yy + 0.06), Vector3(0.46, 0.34, 0.46) * rng.randf_range(0.8, 1.35), tone, 4, 6)
		var ln := rng.randf_range(0.4, 1.25) * (1.9 if k % 5 == 0 else 1.0)
		if rng.randf() < 0.3:
			ln *= 0.35
		var cnt := 2 if ln < 0.7 else 5
		for j in cnt:
			blob(st, pol(ro + 0.13, a, yy - 0.06 - ln * (j + 0.4) / cnt), Vector3(0.38 - j * 0.055, ln / cnt * 1.0, 0.26 - j * 0.035), tone.darkened(0.04 * j), 4, 6)
		if k % 4 == 1:
			blob(st, pol(ro + 0.28, a, yy + 0.1 - rng.randf() * ln * 0.8), Vector3.ONE * 0.1, Geo.col(["#f0b3aa", "#f8ead0", "#eb9a78"][k % 3]), 3, 5)
		if k % 11 == 0:
			var kind: int = [0, 6, 1, 4][(k / 11) % 4]
			spots[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * [0.85, 0.78, 0.66, 1.4][(k / 11) % 4]), pol(ro - 0.35, a, y + 0.12)))
	# Deux filets d'eau. Chacun tombe d'un tour de rampe au suivant, se décale un peu, mousse en touchant le mur.
	var face := PI * 0.5 - KingdomView.HOME_YAW
	for sd: float in [-0.62, 0.5]:
		var a2 := face + sd
		var u := fposmod(a2 - Tower.A0, TAU) / (Tower.TURNS_PER_FLOOR * TAU)
		while u * Tower.H < top:
			var y1 := u * Tower.H + 0.42
			var y0 := maxf(y1 - Tower.H / Tower.TURNS_PER_FLOOR, 0.15)
			var r1 := tower.radius_at(y1) + tower.ramp_width(y1) + 0.2
			var wob := sin(u * 2.3) * 0.12
			var parts := 7
			for strand in 4:
				var off := wob + (strand - 1.5) * 0.22 / r1
				var wd := (0.16 + 0.04 * sin(u * 5.0 + strand * 2.0)) / r1
				for j in parts:
					var ya := lerpf(y1, y0, float(j) / parts)
					var yb := lerpf(y1, y0, float(j + 1) / parts)
					var sw := sin(j * 1.3 + strand * 1.9 + u) * 0.035
					var sw2 := sin((j + 1) * 1.3 + strand * 1.9 + u) * 0.035
					var c := Geo.col(["#e9f4f2", "#cfe5e6", "#dceeee", "#bfdcdf"][strand])
					_lit(st, pol(r1 + 0.01 * strand, a2 + off - wd + sw, ya), pol(r1 + 0.01 * strand, a2 + off + wd + sw, ya), pol(r1 + 0.05, a2 + off + wd + sw2, yb), pol(r1 + 0.05, a2 + off - wd + sw2, yb), c, pol(1.0, a2))
			for q in 6:
				blob(st, pol(r1 + 0.12, a2 + wob + (q - 2.5) * 0.14 / r1, y0 + 0.08 + 0.1 * (q % 2)), Vector3(0.2, 0.15, 0.2), Geo.col("#f2f8f6"), 4, 6)
			u += 1.0 / Tower.TURNS_PER_FLOOR
