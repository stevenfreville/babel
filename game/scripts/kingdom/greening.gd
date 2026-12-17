class_name Greening
extends RefCounted
## Le désert qui reverdit avec la tour (Steven, 16 décembre, art/progression/recompenses) : on part d'une terre
## morte et craquelée, le fleuve revient, l'herbe pousse, un canal fait le tour du rempart, des champs l'entourent,
## puis des vergers et une forêt (Plants), et les collines deviennent vertes. Les marches sont celles d'EMBELLISH (app/src/rules/defs.ts), dans le même
## ordre : KingdomView.EMB_*.
##
## Le sol est peint par le sable (city.gdshader, green_*) : ici, la table de ce qu'il montre à chaque marche. Passer
## d'une marche à l'autre ne change que des nombres, on voit donc l'herbe gagner du terrain (KingdomView._grow).
## Le canal et les champs sont deux maillages faits une fois par marche. Rien ne bouge, rien n'est refait quand on
## bâtit.

## Ce que montre le sol, par marche : la part d'herbe dans les murs, puis autour d'eux ; jusqu'où elle va autour
## (en mètres) ; la largeur des berges vertes (en mètres) ; la part d'herbe partout ailleurs ; la terre craquelée ;
## la fraîcheur (0 sec, 1 printemps : la teinte de l'herbe, du ciel, de l'eau) ; la brume du fond ; le lit à sec.
enum { IN, OUT, REACH, BANK, FAR, ARID, FRESH, HAZE, BED }
const ROWS := [
	[0.0, 0.0, 4.0, 0.0, 0.0, 1.0, 0.0, 1.0, 1.0],
	[0.0, 0.0, 4.0, 3.0, 0.0, 0.55, 0.05, 0.95, 0.0],
	[0.32, 0.26, 6.0, 6.0, 0.0, 0.16, 0.15, 0.92, 0.0],
	[0.66, 0.5, 7.0, 7.0, 0.0, 0.0, 0.22, 0.9, 0.0],
	[0.86, 0.94, 8.0, 9.0, 0.0, 0.0, 0.34, 0.86, 0.0],
	[0.92, 0.97, 12.0, 12.0, 0.04, 0.0, 0.42, 0.82, 0.0],
	[0.97, 1.0, 14.0, 14.0, 0.14, 0.0, 0.5, 0.78, 0.0],
	[1.0, 1.0, 19.0, 19.0, 0.62, 0.0, 0.62, 0.72, 0.0],
	[1.0, 1.0, 26.0, 26.0, 0.84, 0.0, 0.72, 0.66, 0.0],
	[1.0, 1.0, 30.0, 30.0, 0.92, 0.0, 0.8, 0.63, 0.0],
	[1.0, 1.0, 60.0, 60.0, 1.0, 0.0, 0.92, 0.46, 0.0],
	[1.0, 1.0, 60.0, 60.0, 1.0, 0.0, 1.0, 0.42, 0.0],
]

## Le canal : un anneau d'eau entre deux quais, à ces distances du milieu du rempart, en mètres.
const CANAL_IN := 2.2
const CANAL_OUT := 4.8
const QUAY := 0.45           ## largeur d'un quai
const QUAY_H := 0.24         ## sa hauteur au-dessus du sol
const CANAL_Y := 0.12        ## hauteur de l'eau du canal
## Les champs : deux rangs de parts d'anneau au-delà du canal.
const FIELD_FROM := 6.4
const FIELD_DEPTH := 3.8
const FIELD_GAP := 1.0
const FIELD_LEN := 7.5       ## longueur d'un champ le long de l'anneau, en mètres
const FIELD_ROWS := 2
## La ceinture cultivée éloigne les dunes d'autant (Desert.open).
const DUNES_BACK := 16.0

const DEAD_WOOD := "#8d7760"
const FIELD_SOIL := "#b08d5e"
const GROVE_SOIL := "#a9b184"   ## l'herbe rase sous les arbres d'un verger
const CROPS := [["#e0cb9a", "#eadbb2"], ["#bcc49a", "#c8cea6"], ["#d8cb9e", "#e2d8b0"], ["#aab58e", "#b6c09a"]]


static func row(level: int) -> PackedFloat32Array:
	return PackedFloat32Array(ROWS[clampi(level, 0, ROWS.size() - 1)])


static func blend(a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(a.size())
	for n in a.size():
		out[n] = lerpf(a[n], b[n], k)
	return out


## Donne au sable ce qu'il montre. Seulement des nombres : rien n'est refait.
static func paint(sand: ShaderMaterial, look: PackedFloat32Array) -> void:
	sand.set_shader_parameter("green_cov", Vector3(look[IN], look[OUT], look[FAR]))
	sand.set_shader_parameter("green_reach", Vector2(look[REACH], look[BANK]))
	sand.set_shader_parameter("green_arid", look[ARID])
	sand.set_shader_parameter("green_fresh", look[FRESH])
	sand.set_shader_parameter("green_bed", look[BED])


## Donne au sable le tracé du fleuve et du rempart (à chaque nouvelle carte).
static func place(sand: ShaderMaterial, map: KingdomMap) -> void:
	sand.set_shader_parameter("green_on", 1.0)
	sand.set_shader_parameter("ground_noise", load("res://textures/ground_noise.png"))
	sand.set_shader_parameter("green_wall", map.wall_r())
	sand.set_shader_parameter("riv_line", Vector4(map.r_p0.x, map.r_p0.y, map.r_dir.x, map.r_dir.y))
	sand.set_shader_parameter("riv_side", map.r_n)
	sand.set_shader_parameter("riv_wave", Vector4(map.r_a, map.r_f, map.r_ph, map.r_b))


## Ce qui entoure le rempart à une marche donnée, et les places qu'il prend : les palmiers et le décor l'évitent.
class Grounds:
	var level := 0
	var map: KingdomMap
	var island
	var w := 0.0                     ## le milieu du rempart
	var exits: Array[float] = []     ## les angles des trois portes
	var canal := false
	var fields := false
	var intake := 0.0                ## l'angle de la prise d'eau : le fleuve y passe au plus près
	var intake_r := 0.0              ## la distance de la tour au milieu du fleuve, là


	func _init(p_map: KingdomMap, p_island, p_level: int) -> void:
		map = p_map
		island = p_island
		level = p_level
		w = map.wall_r()
		for e in map.plan.get("exits", []):
			exits.append(float(e))
		# Sans plan de rues (un vieil état), pas de portes connues : pas de canal non plus.
		canal = level >= KingdomView.EMB_CANAL and not exits.is_empty()
		fields = level >= KingdomView.EMB_FIELDS and not exits.is_empty()
		intake_r = INF
		for k in range(-60, 60):
			var q := map.river_point(float(k))
			var d := Vector2(q.x, q.z).length()
			if d < intake_r:
				intake_r = d
				intake = atan2(q.z, q.x)


	## L'angle `a`, à la distance r de la tour, est-il à moins de `gap` mètres d'une route qui sort d'une porte ?
	func near_exit(a: float, r: float, gap: float) -> bool:
		for e in exits:
			if absf(angle_difference(a, e)) * r < gap:
				return true
		return false


	## Le bord extérieur de ce que la cité cultive, en mètres.
	func edge() -> float:
		if fields:
			return w + FIELD_FROM + FIELD_ROWS * (FIELD_DEPTH + FIELD_GAP)
		return w + CANAL_OUT + QUAY if canal else w


	## Le point est-il dans le canal, sa prise d'eau ou la ceinture des champs, élargis de `gap` ?
	func taken(p: Vector3, gap := 0.4) -> bool:
		if not canal:
			return false
		var d := Vector2(p.x, p.z).length()
		if d < w + CANAL_IN - QUAY - gap:
			return false
		if d < edge() + gap:
			return true
		return d < intake_r and absf(angle_difference(atan2(p.z, p.x), intake)) * d < 2.0 + gap


# --- Les maillages ----------------------------------------------------------------------------

## Ce que la marche pose autour des murs : le canal et ses ponts, les champs, ou les arbres morts du début. Un nœud,
## refait quand la marche ou la carte change. L'eau est à part (enfant « Eau ») : elle monte quand le canal s'ouvre.
## `palms` : les pieds des palmiers, que la forêt évite.
static func scene(g: Grounds, mat: Material, water_mat: Material, palms := PackedVector3Array()) -> Node3D:
	var root := Node3D.new()
	root.name = "Greening"
	var st := Geo.begin()
	var any := false
	if g.level < KingdomView.EMB_GRASS:
		any = _dead_trees(st, root, g)
	if g.canal:
		var wet := Geo.begin()
		_canal(st, wet, g)
		any = true
		var water := MeshInstance3D.new()
		water.name = "Eau"
		water.mesh = wet.commit()
		water.material_override = water_mat
		water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(water)
	var trees := {}   # sorte (Plants) -> ses places
	if g.fields:
		_fields(st, g, trees)
	if g.canal and g.level >= KingdomView.EMB_FOREST:
		Plants.lotus(st, g)
		Plants.forest(trees, g, palms)
	if not trees.is_empty():
		root.add_child(Plants.build(trees, mat))
	if any:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	return root


static func _at(r: float, a: float, y := 0.0) -> Vector3:
	return Vector3(cos(a) * r, y, sin(a) * r)


## La pierre des quais et la boule des ponts suivent l'âge de la cité : cuivre, lapis, or.
static func _stone(level: int) -> Color:
	if level >= KingdomView.EMB_GOLD:
		return Geo.col("#efe0c2")
	return Geo.col("#e6d6b6" if level >= KingdomView.EMB_LAPIS else "#d9bd92")


static func _metal(level: int) -> Color:
	if level >= KingdomView.EMB_GOLD:
		return Geo.col("#e8d6a6")
	return Geo.col("#8799c0" if level >= KingdomView.EMB_LAPIS else "#d9a17c")


static func _canal(st: SurfaceTool, wet: SurfaceTool, g: Grounds) -> void:
	const SEG := 120
	var r0 := g.w + CANAL_IN
	var r1 := g.w + CANAL_OUT
	var stone := _stone(g.level)
	var side := stone.darkened(0.06)
	# Le quai du dehors s'ouvre sur la prise d'eau.
	var mouth := 1.2 / r1
	Geo.arc_wall(st, Vector3(0, -0.1, 0), r0 - QUAY, r0, QUAY_H + 0.1, 0.0, TAU, SEG, side, stone)
	Geo.arc_wall(st, Vector3(0, -0.1, 0), r1, r1 + QUAY, QUAY_H + 0.1, g.intake + mouth, g.intake + TAU - mouth, SEG, side, stone)
	for k in SEG:
		var a0 := TAU * k / SEG
		var a1 := TAU * (k + 1) / SEG
		Geo.quad(wet, _at(r0, a0, CANAL_Y), _at(r1, a0, CANAL_Y), _at(r1, a1, CANAL_Y), _at(r0, a1, CANAL_Y), Color.WHITE, Vector3.UP)
	# La prise d'eau : du fleuve au canal, par le plus court, entre deux murets. L'eau s'y penche vers le fleuve.
	var far := g.intake_r - KingdomMap.CREEK_HALF + 0.6
	var across := _at(1.0, g.intake + PI * 0.5)
	if far > r1 + 0.5:
		for s: float in [-1.0, 1.0]:
			var mid := _at((r1 + far) * 0.5, g.intake) + across * s * 1.35
			Geo.box(st, mid + Vector3(0, QUAY_H * 0.5 - 0.25, 0), Vector3(far - r1 + 0.1, QUAY_H + 0.5, 0.36), side, 0.0, -g.intake, stone)
	var y1 := Desert.WATER_Y + 0.01
	Geo.quad(wet, _at(r1 - 0.2, g.intake, CANAL_Y + 0.005) - across * 1.25, _at(r1 - 0.2, g.intake, CANAL_Y + 0.005) + across * 1.25,
			_at(far + 0.4, g.intake, y1) + across * 1.25, _at(far + 0.4, g.intake, y1) - across * 1.25, Color.WHITE, Vector3.UP)
	# Un pont devant chaque porte : un tablier au ras des quais, deux garde-corps, quatre bornes.
	var metal := _metal(g.level)
	var reach := (r1 - r0) * 0.5 + QUAY
	for e in g.exits:
		var c := _at((r0 + r1) * 0.5, e)
		var out := _at(1.0, e)
		var along := _at(1.0, e + PI * 0.5)
		Geo.box(st, c + Vector3(0, QUAY_H + 0.02, 0), Vector3(reach * 2.0 + 0.3, 0.14, 2.7), side, 0.0, -e, stone.lightened(0.04))
		# Une marche de chaque côté : le chemin monte sur le pont.
		for s: float in [-1.0, 1.0]:
			Geo.box(st, c + out * s * (reach + 0.36) + Vector3(0, 0.07, 0), Vector3(0.42, 0.14, 2.3), side, 0.0, -e, stone)
			Geo.box(st, c + along * s * 1.3 + Vector3(0, QUAY_H + 0.22, 0), Vector3(reach * 2.0, 0.28, 0.2), side, 0.0, -e, stone)
			for t: float in [-1.0, 1.0]:
				var post := c + along * s * 1.3 + out * t * reach
				Geo.box(st, post + Vector3(0, 0.42, 0), Vector3(0.36, 0.84, 0.36), side, 0.0, -e, stone)
				DesertDecor._blob(st, post + Vector3(0, 0.98, 0), Vector3.ONE * 0.2, metal, 0.0, 4, 8)


## Les champs : des parts d'anneau égales, séparées par des allées, hors des trois routes, de la prise d'eau et des
## berges. Les parts partent des routes : chacune passe dans un espace entre deux champs. À la marche des vergers, une
## part sur deux, en damier, est plantée d'arbres (`trees`).
static func _fields(st: SurfaceTool, g: Grounds, trees: Dictionary) -> void:
	var main := g.exits[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = g.map.seed_value + 53
	for n in FIELD_ROWS:
		var ra := g.w + FIELD_FROM + n * (FIELD_DEPTH + FIELD_GAP)
		var rb := ra + FIELD_DEPTH
		var third := maxi(int(TAU * ra / FIELD_LEN / 3.0), 1)
		var cnt := third * 3
		for k in cnt:
			var a0 := main + TAU * k / cnt + 1.9 / ra * (1.0 if k % third == 0 else 0.28)
			var a1 := main + TAU * (k + 1) / cnt - 1.9 / ra * (1.0 if (k + 1) % third == 0 else 0.28)
			var mid := (a0 + a1) * 0.5
			if g.near_exit(a0, ra, 1.7) or g.near_exit(a1, ra, 1.7) or g.near_exit(mid, ra, 3.0):
				continue
			var bad := false
			for a: float in [a0, mid, a1]:
				var p := _at(rb, a)
				bad = bad or absf(angle_difference(a, g.intake)) * ra < 2.6 and ra < g.intake_r
				bad = bad or absf(g.map.river_offset(p)) < float(g.island.river_half(p)) + 2.0
			if bad:
				continue
			if g.level >= KingdomView.EMB_ORCHARDS and (k + n) % 2 == 0:
				Geo.arc_wall(st, Vector3.ZERO, ra, rb, 0.05, a0, a1, 4, Geo.col(GROVE_SOIL).darkened(0.05), Geo.col(GROVE_SOIL))
				Plants.orchard(trees, rng, ra, rb, a0, a1)
				continue
			var crop: Array = CROPS[(k * 3 + n) % CROPS.size()]
			var soil := Geo.col(FIELD_SOIL)
			Geo.arc_wall(st, Vector3.ZERO, ra, rb, 0.05, a0, a1, 4, soil.darkened(0.06), soil)
			# Six sillons, qui suivent la courbe du champ.
			for m in 6:
				var r := ra + (m + 0.14) * FIELD_DEPTH / 6.0
				Geo.arc_wall(st, Vector3.ZERO, r, r + FIELD_DEPTH / 6.0 * 0.74, 0.34, a0 + 0.006, a1 - 0.006, 4, Geo.col(crop[0]), Geo.col(crop[1]))


## La terre stérile : quelques arbres morts autour des murs, jamais devant la porte, et leur ombre.
static func _dead_trees(st: SurfaceTool, root: Node3D, g: Grounds) -> bool:
	var main := g.exits[0] if not g.exits.is_empty() else PI * 0.5 - KingdomView.HOME_YAW
	var blur := []
	for t: Array in [[5.0, 0.42, 1.5], [9.5, -0.3, 1.9], [4.0, -0.75, 1.3], [7.0, 1.3, 1.6], [12.0, 0.16, 1.5]]:
		var p := _at(g.w + t[0], main + t[1])
		if absf(g.map.river_offset(p)) < float(g.island.river_half(p)) + 1.0:
			continue
		p.y = g.island.height(p) - 0.05
		_dead_tree(st, p, t[2], float(t[1]) * 9.0)
		var e := Shadows.entry(p, Vector2(0.7, 0.7) * t[2], 0.0, 1.4 * t[2], 0.9, 0.35)
		var xf: Transform3D = e[0]
		xf.origin.y = p.y + 0.14
		e[0] = xf
		blur.append(e)
	if blur.is_empty():
		return false
	root.add_child(Shadows.make_multimesh(blur, Shadows.make_material(false)))
	return true


static func _dead_tree(st: SurfaceTool, base: Vector3, s: float, turn: float) -> void:
	var bark := Geo.col(DEAD_WOOD)
	Geo.cylinder(st, base, 0.14 * s, 0.07 * s, 1.3 * s, 6, bark, false)
	for k in 5:
		var a := turn + k * 1.35
		var p := base + Vector3(0, (0.75 + k * 0.14) * s, 0)
		var tip := p + Vector3(cos(a) * 0.62, 0.5 - k * 0.03, sin(a) * 0.62) * s
		_limb(st, p, tip, 0.05 * s, bark)
		var fork := p.lerp(tip, 0.6)
		_limb(st, fork, fork + Vector3(cos(a + 1.0) * 0.3, 0.3, sin(a + 1.0) * 0.3) * s, 0.03 * s, bark.lightened(0.05))


## Une branche : un fuseau à quatre faces.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for k in 4:
		var t0 := TAU * k / 4.0
		var t1 := TAU * (k + 1) / 4.0
		var o0 := u * cos(t0) + v * sin(t0)
		var o1 := u * cos(t1) + v * sin(t1)
		Geo.quad(st, a + o0 * r, a + o1 * r, b + o1 * r * 0.5, b + o0 * r * 0.5, c, o0 + o1)
