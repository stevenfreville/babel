class_name Geo
extends RefCounted
## Briques de géométrie low-poly : facettes plates et couleurs de sommets.
## Les couleurs restent en sRGB, le shader les convertit.
## Alpha 1 : surface normale. Alpha sous 0,5 : surface qui s'allume la nuit (fenêtres, torches),
## l'alpha donne alors l'ordre d'allumage.


static func col(hex: String) -> Color:
	var c := Color(hex)
	c.a = 1.0
	return c


## Surface qui s'allume la nuit. order : 0 s'allume en premier, 1 en dernier (ou jamais).
static func lamp(hex: String, order := 0.0) -> Color:
	var c := Color(hex)
	c.a = clampf(order, 0.0, 1.0) * 0.48
	return c


## Couleur d'habitant : alpha 1 = remplacée par la couleur propre à chaque habitant.
static func marker(hex: String, a: float) -> Color:
	var c := Color(hex)
	c.a = a
	return c


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Godot affiche la face avant quand les sommets tournent dans le sens horaire vu de l'extérieur.
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot(outward) > 0.0:
		var t := b
		b = c
		c = t
		n = -n
	st.set_color(color)
	st.set_normal(-n.normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, outward: Vector3) -> void:
	tri(st, a, b, c, color, outward)
	tri(st, a, c, d, color, outward)


## Un triangle d'étoffe (fanion, bannière) : sa normale penche vers le ciel. À la vue d'accueil le soleil est
## derrière ; avec sa vraie normale, une étoffe tournée vers la caméra tombe presque noire.
static func tri_lit(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, outward: Vector3, up := 0.9) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	if n.dot(outward) > 0.0:
		var t := b
		b = c
		c = t
	st.set_color(color)
	st.set_normal((outward.normalized() * 0.5 + Vector3.UP * up).normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## Un pavé, avec des arêtes chanfreinées si bevel > 0, tourné de rot autour de l'axe vertical.
static func box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, bevel := 0.0, rot := 0.0, top_color = null) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	var basis := Basis(Vector3.UP, rot)
	var top: Color = color if top_color == null else top_color
	# Trois sommets par coin : décalés sur x, sur y ou sur z.
	# Sans chanfrein, les arêtes et les coins sont plats et tri() les ignore.
	var v := {}
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			for sz in [-1, 1]:
				v[Vector3i(sx, sy, sz)] = [
					center + basis * Vector3(sx * h.x, sy * (h.y - b), sz * (h.z - b)),
					center + basis * Vector3(sx * (h.x - b), sy * h.y, sz * (h.z - b)),
					center + basis * Vector3(sx * (h.x - b), sy * (h.y - b), sz * h.z),
				]
	for s in [-1, 1]:
		_face(st, [v[Vector3i(s, -1, -1)][0], v[Vector3i(s, 1, -1)][0], v[Vector3i(s, 1, 1)][0], v[Vector3i(s, -1, 1)][0]], color, center)
		_face(st, [v[Vector3i(-1, s, -1)][1], v[Vector3i(1, s, -1)][1], v[Vector3i(1, s, 1)][1], v[Vector3i(-1, s, 1)][1]], top if s > 0 else color, center)
		_face(st, [v[Vector3i(-1, -1, s)][2], v[Vector3i(1, -1, s)][2], v[Vector3i(1, 1, s)][2], v[Vector3i(-1, 1, s)][2]], color, center)
	for a in [-1, 1]:
		for c in [-1, 1]:
			# Arêtes le long de z, de x et de y.
			_face(st, [v[Vector3i(a, c, -1)][0], v[Vector3i(a, c, -1)][1], v[Vector3i(a, c, 1)][1], v[Vector3i(a, c, 1)][0]], top if c > 0 else color, center)
			_face(st, [v[Vector3i(-1, a, c)][1], v[Vector3i(-1, a, c)][2], v[Vector3i(1, a, c)][2], v[Vector3i(1, a, c)][1]], top if a > 0 else color, center)
			_face(st, [v[Vector3i(a, -1, c)][0], v[Vector3i(a, -1, c)][2], v[Vector3i(a, 1, c)][2], v[Vector3i(a, 1, c)][0]], color, center)
	for k in v:
		var p: Array = v[k]
		_face(st, [p[0], p[1], p[2]], top if k.y > 0 else color, center)


## Pavé aux arêtes arrondies et à l'ombrage doux, comme de l'argile (maisons de la bible).
## seg : facettes par moitié d'arrondi (1 ou 2). puff : faces qui semblent bombées, par la lumière seulement.
## Pas de face du dessous, on ne la voit jamais.
static func round_box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color, radius: float, top_color = null, seg := 1, puff := 0.3) -> void:
	var h := size * 0.5
	var r := clampf(radius, 0.005, minf(h.x, minf(h.y, h.z)))
	var inner := h - Vector3.ONE * r
	var top: Color = color if top_color == null else top_color
	# Abscisses sur chaque axe : arrondi, partie plate, arrondi. tan() répartit les facettes à angles égaux.
	var axes := []
	for a in 3:
		var side := PackedFloat32Array()
		for j in seg + 1:
			side.append(inner[a] + r * tan(PI * 0.25 * j / seg))
		var list := PackedFloat32Array()
		for j in range(seg, -1, -1):
			list.append(-side[j])
		list.append_array(side)
		axes.append(list)
	for a in 3:
		for s in [-1, 1]:
			if a == 1 and s < 0:
				continue
			var u := (a + 1) % 3
			var v := (a + 2) % 3
			var su: PackedFloat32Array = axes[u]
			var sv: PackedFloat32Array = axes[v]
			var grid := []
			for i in su.size():
				var row := []
				for j in sv.size():
					var q := Vector3.ZERO
					q[a] = s * h[a]
					q[u] = su[i]
					q[v] = sv[j]
					var c := q.clamp(-inner, inner)
					var n := (q - c).normalized()
					var p := c + n * r
					var bulge := Vector3(p.x / h.x, p.y / h.y, p.z / h.z)
					row.append([center + p, (n + bulge * puff).normalized(), top if n.y > 0.6 else color])
				grid.append(row)
			for i in su.size() - 1:
				for j in sv.size() - 1:
					_smooth_tri(st, grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], center)
					_smooth_tri(st, grid[i][j], grid[i + 1][j + 1], grid[i][j + 1], center)


## Triangle aux normales par sommet ([position, normale, couleur]).
static func _smooth_tri(st: SurfaceTool, a: Array, b: Array, c: Array, center: Vector3) -> void:
	var n: Vector3 = (b[0] - a[0]).cross(c[0] - a[0])
	if n.length_squared() < 1e-12:
		return
	var out: Vector3 = (a[0] + b[0] + c[0]) / 3.0 - center
	if n.dot(out) > 0.0:
		var t := b
		b = c
		c = t
	for vtx in [a, b, c]:
		st.set_color(vtx[2])
		st.set_normal(vtx[1])
		st.add_vertex(vtx[0])


## Rebord bas d'un toit en terrasse : un cadre posé en base, sans dessous.
static func frame(st: SurfaceTool, base: Vector3, w: float, d: float, t: float, h: float, color: Color) -> void:
	var ox := w * 0.5
	var oz := d * 0.5
	var ix := ox - t
	var iz := oz - t
	var up := Vector3(0, h, 0)
	var outer := [Vector3(-ox, 0, -oz), Vector3(ox, 0, -oz), Vector3(ox, 0, oz), Vector3(-ox, 0, oz)]
	var inn := [Vector3(-ix, 0, -iz), Vector3(ix, 0, -iz), Vector3(ix, 0, iz), Vector3(-ix, 0, iz)]
	for k in 4:
		var o0: Vector3 = base + outer[k]
		var o1: Vector3 = base + outer[(k + 1) % 4]
		var i0: Vector3 = base + inn[k]
		var i1: Vector3 = base + inn[(k + 1) % 4]
		var mid := ((o0 + o1) * 0.5 - base) * Vector3(1, 0, 1)
		quad(st, o0, o1, o1 + up, o0 + up, color, mid)
		quad(st, i0, i1, i1 + up, i0 + up, color, -mid)
		quad(st, o0 + up, o1 + up, i1 + up, i0 + up, color, Vector3.UP)


static func _face(st: SurfaceTool, pts: Array, color: Color, center: Vector3) -> void:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var out := c - center
	if pts.size() == 3:
		tri(st, pts[0], pts[1], pts[2], color, out)
	else:
		quad(st, pts[0], pts[1], pts[2], pts[3], color, out)


## Cylindre ou cône à facettes, entre les angles a0 et a1.
static func cylinder(st: SurfaceTool, base: Vector3, r0: float, r1: float, height: float, seg: int, color: Color, cap_top := true, cap_bottom := false, top_color = null) -> void:
	var top: Color = color if top_color == null else top_color
	var up := base + Vector3(0, height, 0)
	for k in seg:
		var t0 := TAU * k / seg
		var t1 := TAU * (k + 1) / seg
		var d0 := Vector3(cos(t0), 0, sin(t0))
		var d1 := Vector3(cos(t1), 0, sin(t1))
		var mid := Vector3(cos((t0 + t1) * 0.5), 0, sin((t0 + t1) * 0.5))
		quad(st, base + d0 * r0, base + d1 * r0, up + d1 * r1, up + d0 * r1, color, mid)
		if cap_top and r1 > 0.0:
			tri(st, up, up + d0 * r1, up + d1 * r1, top, Vector3.UP)
		if cap_bottom and r0 > 0.0:
			tri(st, base, base + d0 * r0, base + d1 * r0, color, Vector3.DOWN)


## Mur épais en arc de cercle (pour l'étage en chantier).
static func arc_wall(st: SurfaceTool, base: Vector3, r_in: float, r_out: float, height: float, a0: float, a1: float, seg: int, color: Color, top_color = null) -> void:
	var top: Color = color if top_color == null else top_color
	var up := Vector3(0, height, 0)
	for k in seg:
		var t0 := lerpf(a0, a1, float(k) / seg)
		var t1 := lerpf(a0, a1, float(k + 1) / seg)
		var d0 := Vector3(cos(t0), 0, sin(t0))
		var d1 := Vector3(cos(t1), 0, sin(t1))
		var mid := (d0 + d1).normalized()
		quad(st, base + d0 * r_out, base + d1 * r_out, base + d1 * r_out + up, base + d0 * r_out + up, color, mid)
		quad(st, base + d0 * r_in, base + d1 * r_in, base + d1 * r_in + up, base + d0 * r_in + up, color, -mid)
		quad(st, base + d0 * r_in + up, base + d1 * r_in + up, base + d1 * r_out + up, base + d0 * r_out + up, top, Vector3.UP)
	for t in [a0, a1]:
		var d := Vector3(cos(t), 0, sin(t))
		var side := Vector3(-sin(t), 0, cos(t)) * (-1.0 if t == a0 else 1.0)
		quad(st, base + d * r_in, base + d * r_out, base + d * r_out + up, base + d * r_in + up, top, side)


## Sphère ou dôme (rings_from = moitié des anneaux pour un dôme).
static func sphere(st: SurfaceTool, center: Vector3, radius: float, rings: int, seg: int, color: Color, dome := false) -> void:
	var r_start := rings / 2 if dome else 0
	for i in range(r_start, rings):
		var p0 := PI * float(i) / rings - PI * 0.5
		var p1 := PI * float(i + 1) / rings - PI * 0.5
		for k in seg:
			var t0 := TAU * k / seg
			var t1 := TAU * (k + 1) / seg
			var a := center + radius * Vector3(cos(p0) * cos(t0), sin(p0), cos(p0) * sin(t0))
			var b := center + radius * Vector3(cos(p0) * cos(t1), sin(p0), cos(p0) * sin(t1))
			var c := center + radius * Vector3(cos(p1) * cos(t1), sin(p1), cos(p1) * sin(t1))
			var d := center + radius * Vector3(cos(p1) * cos(t0), sin(p1), cos(p1) * sin(t0))
			var out := (a + c) * 0.5 - center
			if i == 0:
				tri(st, a, c, d, color, out)
			elif i == rings - 1:
				tri(st, a, b, c, color, out)
			else:
				quad(st, a, b, c, d, color, out)


## Une feuille de palmier : un losange courbé, visible des deux côtés.
static func leaf(st: SurfaceTool, root: Vector3, angle: float, length: float, width: float, droop: float, color: Color) -> void:
	var d := Vector3(cos(angle), 0, sin(angle))
	var side := Vector3(-sin(angle), 0, cos(angle))
	var mid := root + d * length * 0.5 + Vector3(0, length * 0.12, 0)
	var tip := root + d * length + Vector3(0, -droop, 0)
	var l := mid + side * width
	var r := mid - side * width
	for out in [Vector3.UP, Vector3.DOWN]:
		tri(st, root, l, mid, color, out)
		tri(st, root, mid, r, color, out)
		tri(st, mid, l, tip, color, out)
		tri(st, mid, tip, r, color, out)
