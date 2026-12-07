class_name Island
extends RefCounted
## La cité flotte sur une île de terre au-dessus d'une mer de nuages (direction artistique « île dans
## les nuages »). L'île est ronde et un peu irrégulière ; elle couvre la zone ouverte à la construction,
## avec une marge pour la rive et les palmiers, et grandit quand de nouvelles parcelles s'ouvrent.
## Dessous, des couches de terre et de roche, puis une pointe qui se perd dans les nuages.

const ON := true            ## false : retour au sol plat qui s'étend à perte de vue
const MARGIN := 6.0         ## marge autour de la zone ouverte, en mètres
const SEG := 120            ## découpage du tour de l'île
const RINGS := 40           ## anneaux du dessus de l'île
const RIVER_W := 3.4        ## demi-largeur du fleuve (comme MapView._water)

## Couches sous l'île : [hauteur du bas de la couche, rétrécissement, couleur].
const LAYERS := [
	[-0.45, 1.0, "#8ea458"],    # la pelouse qui déborde
	[-2.3, 0.975, "#a9744c"],   # terre
	[-3.4, 0.95, "#d2c3a9"],    # roche claire
	[-5.6, 0.89, "#80583e"],    # terre sombre
	[-6.9, 0.8, "#b5a795"],     # roche
	[-9.8, 0.55, "#8d6a52"],    # la pointe
	[-12.6, 0.24, "#7a5a45"],
	[-14.5, 0.0, "#6e5140"],
]

var radius := 25.0
var center := Vector3.ZERO   ## un peu décalé vers le fleuve, pour garder une rive de l'autre côté
var sim: Sim


func _init(p_sim: Sim) -> void:
	sim = p_sim
	radius = compute_radius()


## L'île couvre la zone ouverte (les coins carrés de la zone peuvent dépasser : on ne construit
## que sur l'île) et le fleuve avec une rive au-delà. Calcule le centre et renvoie le rayon.
func compute_radius() -> float:
	var lo := INF
	var hi := -INF
	var side := 0.0
	for j in Defs.N:
		for i in Defs.N:
			if sim.map.is_open(i, j):
				var c := WorldMap.cell_center(i, j)
				lo = minf(lo, c.z - Defs.CELL * 0.5)
				hi = maxf(hi, c.z + Defs.CELL * 0.5)
				side = maxf(side, absf(c.x) + Defs.CELL * 0.5)
	lo -= MARGIN * 0.4
	hi = maxf(hi, sim.map.river_z(0.0) + RIVER_W + MARGIN * 0.75)
	center = Vector3(0, 0, (lo + hi) * 0.5)
	return maxf((hi - lo) * 0.5, side + MARGIN * 0.4)


## Rayon du bord dans la direction `a` : un cercle un peu bosselé, toujours le même pour une carte.
func edge(a: float) -> float:
	var s := float(sim.map.seed_value % 97)
	return radius * (1.0 + 0.045 * sin(a * 3.0 + s) + 0.03 * sin(a * 7.0 + s * 1.7) + 0.015 * sin(a * 13.0 + s * 0.3))


func inside(p: Vector3, inset := 0.0) -> bool:
	var v := Vector2(p.x - center.x, p.z - center.z)
	return v.length() < edge(atan2(v.y, v.x)) - inset


## Ramène un point au bord de l'île s'il dépasse (moins `inset`).
func clamp_in(p: Vector3, inset := 0.0) -> Vector3:
	var v := Vector2(p.x - center.x, p.z - center.z)
	var lim := edge(atan2(v.y, v.x)) - inset
	if v.length() <= lim:
		return p
	v = v.normalized() * lim
	return Vector3(center.x + v.x, p.y, center.z + v.y)


## Creux du lit du fleuve, comme sur le sol d'origine.
func ground_y(p: Vector3) -> float:
	return -0.8 * (1.0 - smoothstep(2.0, 3.4, absf(sim.map.river_offset(p))))


## Dessus de l'île : des anneaux autour du centre, couleurs du sol lissées entre les cases.
func top_mesh(color_at: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_color(color_at.call(center))
	st.add_vertex(Vector3(center.x, ground_y(center), center.z))
	for k in range(1, RINGS + 1):
		var f := float(k) / RINGS
		for m in SEG:
			var a := TAU * m / SEG
			var r := edge(a) * f
			var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = ground_y(p)
			st.set_color(color_at.call(p))
			st.add_vertex(p)
	# Le centre et le premier anneau, puis les anneaux deux à deux.
	for m in SEG:
		var n := (m + 1) % SEG
		st.add_index(0)
		st.add_index(1 + m)
		st.add_index(1 + n)
	for k in range(1, RINGS):
		var a0 := 1 + (k - 1) * SEG
		var a1 := 1 + k * SEG
		for m in SEG:
			var n := (m + 1) % SEG
			st.add_index(a0 + m)
			st.add_index(a1 + n)
			st.add_index(a0 + n)
			st.add_index(a0 + m)
			st.add_index(a1 + m)
			st.add_index(a1 + n)
	st.generate_normals()
	return st.commit()


## Dessous de l'île : des bandes de terre et de roche en facettes, de moins en moins larges.
func skirt_mesh() -> ArrayMesh:
	var st := Geo.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.map.seed_value + 11
	var rings: Array = []   # pour chaque couche, les points du tour
	var top := PackedVector3Array()
	for m in SEG:
		var a := TAU * m / SEG
		var r := edge(a)
		var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = ground_y(p)
		top.append(p)
	rings.append(top)
	for l in LAYERS.size():
		var ring := PackedVector3Array()
		var y0: float = LAYERS[l][0]
		var shrink: float = LAYERS[l][1]
		for m in SEG:
			var a := TAU * m / SEG
			var wobble := 0.18 * sin(a * 2.0 + l * 1.3) + 0.12 * sin(a * 5.0 - l)
			var r := edge(a) * shrink * rng.randf_range(0.97, 1.0)
			var y := y0 + wobble + rng.randf_range(-0.08, 0.08)
			if l == 0:
				y = minf(y, top[m].y - 0.25)
			ring.append(center + Vector3(cos(a) * r, y, sin(a) * r))
		rings.append(ring)
	for l in LAYERS.size():
		var c := Geo.col(LAYERS[l][2])
		var hi: PackedVector3Array = rings[l]
		var lo: PackedVector3Array = rings[l + 1]
		for m in SEG:
			var n := (m + 1) % SEG
			var shade := 1.0 - 0.06 * float(m % 3 == 0)
			var out := (hi[m] + hi[n]) * 0.5 - center
			out.y = 0.0
			Geo.quad(st, hi[m], hi[n], lo[n], lo[m], c * Color(shade, shade, shade, 1.0), out.normalized() + Vector3(0, -0.3, 0))
	# Quelques racines qui pendent sous la terre.
	for k in 9:
		var a := rng.randf() * TAU
		var r := edge(a) * rng.randf_range(0.6, 0.8)
		var p := center + Vector3(cos(a) * r, -6.0 - rng.randf() * 2.0, sin(a) * r)
		var h := 2.5 + rng.randf() * 2.0
		Geo.cylinder(st, p - Vector3(0, h, 0), 0.03, 0.12, h, 4, Geo.col("#5b4030"), false)
		Geo.cylinder(st, p + Vector3(cos(a) * 0.5, -h * 0.6 - 1.2, sin(a) * 0.5), 0.02, 0.06, 1.2, 3, Geo.col("#5b4030"), false)
	return st.commit()


## Points du bord où le fleuve tombe dans le vide : [point, direction vers l'extérieur].
func falls() -> Array:
	var found := []
	for m in SEG:
		var a0 := TAU * m / SEG
		var a1 := TAU * (m + 1) / SEG
		var p0 := center + Vector3(cos(a0), 0, sin(a0)) * edge(a0)
		var p1 := center + Vector3(cos(a1), 0, sin(a1)) * edge(a1)
		var o0 := sim.map.river_offset(p0)
		var o1 := sim.map.river_offset(p1)
		if signf(o0) != signf(o1):
			var k := o0 / (o0 - o1)
			var p := p0.lerp(p1, k)
			found.append([p, Vector3(p.x - center.x, 0, p.z - center.z).normalized()])
	return found


## Cascade : un rideau d'eau qui part du bord et se perd dans les nuages.
func fall_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in falls():
		var p: Vector3 = f[0]
		var out: Vector3 = f[1]
		var side := Vector3(-out.z, 0, out.x) * RIVER_W * 0.9
		var steps := 8
		for s in steps:
			var t0 := float(s) / steps
			var t1 := float(s + 1) / steps
			var c0 := p + out * (0.2 + 1.6 * t0 * t0) + Vector3(0, -0.12 - 11.0 * t0, 0)
			var c1 := p + out * (0.2 + 1.6 * t1 * t1) + Vector3(0, -0.12 - 11.0 * t1, 0)
			var w0 := 1.0 - t0 * 0.35
			var w1 := 1.0 - t1 * 0.35
			var v := [c0 - side * w0, c0 + side * w0, c1 + side * w1, c1 - side * w1]
			var uv := [Vector2(0, t0), Vector2(1, t0), Vector2(1, t1), Vector2(0, t1)]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(out)
				st.set_uv(uv[idx])
				st.add_vertex(v[idx])
	return st.commit()
