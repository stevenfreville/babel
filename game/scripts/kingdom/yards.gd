class_name Yards
extends RefCounted
## Le pied des bâtiments (Steven, 18 décembre : « pas une intégration propre visuellement » entre les bâtiments et le
## sol ; il a pris A, la terre battue, art/progression/pied-batiments). Une carte que lit le sable (city.gdshader,
## yard_map) : rouge, la distance à l'emprise de chaque bâtiment, là où l'herbe s'arrête et où la terre paraît ;
## vert, pareil pour l'allée qui va de sa porte à sa rue ; bleu, la distance au pied exact de ses murs, pour l'ombre
## de contact. Chantiers et ruines gardent leur terre ; l'ombre de contact est pour ce qui est debout.
## Faite en entier à l'ouverture, sur tous les cœurs, puis seulement là où un bâtiment change : poser une maison ne
## repeint que son coin.

const PX := 0.12            ## le pas visé, en mètres par point
const N_MAX := 1024
const FULL := 1.6           ## rouge et vert : 255 au mur, 0 à cette distance (city.gdshader lit la même)
const YARD_REACH := 1.25    ## plus loin, le sable ne montre plus rien : on n'écrit pas au-delà
const PATH_REACH := 0.8
const PATH_HALF := 0.5      ## la demi-largeur de l'allée, au plus
const AO := 0.55            ## bleu : l'ombre de contact s'éteint à cette distance du mur
const AT_WALL := 0.8        ## sa valeur au ras du mur (1 dessous) : elle reste juste quand la carte est agrandie
const GRID := 64            ## le pied d'un modèle : une grille de tant de cases de côté
const CUT := 0.3            ## ce qui touche le sol : ce qu'un modèle a sous cette hauteur, en mètres
const BANDS := 8            ## la carte entière se peint en autant de bandes, une par cœur

var texture: ImageTexture
var half := 0.0             ## la carte couvre le carré de -half à half, en mètres
var n := 0                  ## son côté, en points
var _image: Image
var _items := {}            ## id du bâtiment -> {"key", "stamps", "box"}

static var _feet := {}      ## modèle -> son pied (_bake) ; la clé est le modèle lui-même, gardé tant que le jeu tourne


## Une marque à peindre : une boîte tournée (cx, cz, hx, hz, co, si) ou le pied d'un modèle (foot, et de quoi passer
## du monde à son repère). `inside` sous le bâtiment, `edge` au ras du mur, 0 à `zero` mètres, rien au-delà de `reach`.
class Stamp:
	var ch := 0
	var foot: Dictionary = {}
	var cx := 0.0
	var cz := 0.0
	var hx := 0.0
	var hz := 0.0
	var co := 1.0
	var si := 0.0
	var ax := 1.0
	var az := 0.0
	var bx := 0.0
	var bz := 1.0
	var ox := 0.0
	var oz := 0.0
	var sc := 1.0
	var inside := 255
	var edge := 255.0
	var zero := 1.6
	var reach := 1.25
	var box := Rect2i()


## À chaque changement de la cité (KingdomView._ground_texture). Ne repeint que ce qui a changé.
func update(view: KingdomView, list: Array) -> void:
	var want := ceilf((maxf(view.map.wall_r(), view.built_r) + 3.0) / 4.0) * 4.0
	var fresh := _image == null or not is_equal_approx(want, half)
	if fresh:
		half = want
		n = clampi(ceili(half * 2.0 / PX / 64.0) * 64, 128, N_MAX)
		_image = Image.create_empty(n, n, false, Image.FORMAT_RGB8)
		_items.clear()
	var seen := {}
	var changed: Array[Dictionary] = []
	var dirty: Array[Rect2i] = []
	for b: Dictionary in list:
		var id := int(b["id"])
		seen[id] = true
		if _items.has(id):
			if _items[id]["key"] == _key(b):
				continue
			dirty.append(_items[id]["box"])
		changed.append(b)
	for id: int in _items.keys():
		if not seen.has(id):
			dirty.append(_items[id]["box"])
			_items.erase(id)
	if fresh or not changed.is_empty() or not dirty.is_empty():
		_learn(view, changed)
		for b in changed:
			var stamps := _stamps(view, b)
			var box := Rect2i()
			for s in stamps:
				if s.box.has_area():
					box = box.merge(s.box) if box.has_area() else s.box
			_items[int(b["id"])] = {"key": _key(b), "stamps": stamps, "box": box}
			dirty.append(box)
		_repaint(dirty, fresh)
		if fresh or texture == null:
			texture = ImageTexture.create_from_image(_image)
		else:
			texture.update(_image)
	# À chaque fois : le sable est refait avec l'île, et ses réglages avec lui.
	view.sand_mat.set_shader_parameter("yard_map", texture)
	view.sand_mat.set_shader_parameter("yard_rect", Vector4(-half, -half, 0.5 / half, 0.5 / half))
	view.sand_mat.set_shader_parameter("yard_k", 1.0)


## Ce dont dépend le pied d'un bâtiment : sa place, son modèle, son état. Pas l'avancée de son chantier ni ses dégâts.
static func _key(b: Dictionary) -> String:
	return JSON.stringify([b["type"], b["state"], b.get("rect"), b.get("pol"), b.get("yard"), b.get("i"), b.get("j"),
			b.get("w"), b.get("d"), b.get("fit"), b.get("lvl"), b.get("home"), b.get("near"), b.get("v"), b.get("m"),
			KingdomView.hurt_level(b) > 0])


func _repaint(dirty: Array[Rect2i], fresh: bool) -> void:
	var all: Array[Stamp] = []
	for it: Dictionary in _items.values():
		all.append_array(it["stamps"])
	var px := half * 2.0 / n
	var area := 0
	for r in dirty:
		area += r.get_area()
	var jobs: Array[Dictionary] = []
	if fresh or area > n * n / 4:
		var rows := n / BANDS
		for k in BANDS:
			jobs.append({"rect": Rect2i(0, k * rows, n, rows if k < BANDS - 1 else n - k * rows)})
	else:
		for r in dirty:
			if r.has_area():
				jobs.append({"rect": r})
	var one := func(k: int) -> void:
		jobs[k]["out"] = _paint(all, half, px, jobs[k]["rect"])
	if jobs.size() == 1:
		one.call(0)
	elif not jobs.is_empty():
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, jobs.size(), -1, true, "pied"))
	for job in jobs:
		var r: Rect2i = job["rect"]
		_image.blit_rect(Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGB8, job["out"]), Rect2i(Vector2i.ZERO, r.size), r.position)


# --- Les marques d'un bâtiment --------------------------------------------------------------------------------

## Le modèle qu'on voit pour `b` (KingdomView._buildings) : celui de son niveau, sa variante, son miroir.
static func _model(view: KingdomView, b: Dictionary) -> Mesh:
	var m: Mesh = view._level_mesh(b, view.meshes[KingdomView.mesh_key(b["type"], int(b["id"]))])
	if KingdomView.VARIETY and b["state"] == "built" and KingdomView.hurt_level(b) == 0:
		m = view._alt_mesh(b, m)
		if KingdomView.variant(b)["mirror"]:
			m = view._mirrored(m)
	return m


## Le modèle dont on lit le pied, et où il est posé. Rien pour une maison du kit (ses murs sont des boîtes, « vols »)
## ni pour la carrière (une fosse : le sable y est troué). Une maison faite d'un seul modèle le donne dans « shape »
## (le même objet pour toutes les maisons de ce modèle), posé dans sa parcelle par « shape_xf ».
static func _shape(view: KingdomView, b: Dictionary) -> Array:
	if Homes.is_home(b):
		var h := Homes.of(b)
		if h.get("shape") is Mesh:
			return [h["shape"], KingdomMap.frame_of(b) * (h.get("shape_xf", Transform3D()) as Transform3D)]
		return []
	if b["type"] == "quarry":
		return []
	return [_model(view, b), view._xform(b)]


## Lit le pied des modèles qu'on n'a pas encore vus. Leurs tableaux se prennent ici ; le calcul part sur les autres cœurs.
func _learn(view: KingdomView, list: Array[Dictionary]) -> void:
	var jobs: Array[Dictionary] = []
	var asked := {}
	for b in list:
		var shape := _shape(view, b)
		if shape.is_empty() or _feet.has(shape[0]) or asked.has(shape[0]):
			continue
		var mesh: Mesh = shape[0]
		asked[mesh] = true
		var surfaces := []
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			surfaces.append([arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()])
		jobs.append({"mesh": mesh, "surfaces": surfaces})
	var one := func(k: int) -> void:
		jobs[k]["foot"] = _bake(jobs[k]["surfaces"])
	if jobs.size() == 1:
		one.call(0)
	elif not jobs.is_empty():
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(one, jobs.size(), -1, true, "pied"))
	for job in jobs:
		_feet[job["mesh"]] = job["foot"]


func _stamps(view: KingdomView, b: Dictionary) -> Array[Stamp]:
	var out: Array[Stamp] = []
	var built: bool = b["state"] == "built"
	var f := KingdomMap.frame_of(b)
	var turn := f.basis.get_euler().y
	var back := f.affine_inverse()
	# Dans le repère de la parcelle (la rue vers +z) : le devant du bâtiment, sa porte, la largeur de son allée.
	var front := -INF
	var door_x := 0.0
	var path_half := PATH_HALF
	var shape := _shape(view, b)
	if not shape.is_empty():
		var foot: Dictionary = _feet[shape[0]]
		var xf: Transform3D = shape[1]
		var walls: Rect2 = foot["walls"]
		var mid := walls.get_center()
		# La longueur des axes et l'angle de l'axe z, pas get_scale ni get_euler : une maison retournée en miroir
		# a une échelle négative, que ces deux-là lisent mal.
		out.append(_box(0, xf * Vector3(mid.x, 0, mid.y), Vector2(walls.size.x * xf.basis.x.length(), walls.size.y * xf.basis.z.length()) * 0.5,
				atan2(xf.basis.z.x, xf.basis.z.z), 255, 255.0, FULL, YARD_REACH))
		if built:
			out.append(_foot(foot, xf))
		var lo := INF
		var hi := -INF
		for k in 4:
			var q := back * (xf * Vector3(walls.position.x + walls.size.x * (k % 2), 0, walls.position.y + walls.size.y * (k >> 1)))
			front = maxf(front, q.z)
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
		door_x = (lo + hi) * 0.5
		path_half = minf((hi - lo) * 0.25, 0.55)
	if Homes.is_home(b):
		var h := Homes.of(b)
		if shape.is_empty():
			for v: Dictionary in h.get("vols", []):
				var c := f * Vector3((v["x0"] + v["x1"]) * 0.5, 0, (v["z0"] + v["z1"]) * 0.5)
				var hs := Vector2(v["x1"] - v["x0"], v["z1"] - v["z0"]) * 0.5
				out.append(_box(0, c, hs, turn, 255, 255.0, FULL, YARD_REACH))
				if built:
					out.append(_box(2, c, hs, turn, 255, 255.0 * AT_WALL, AO, AO))
		if h.has("step"):
			door_x = (h["step"] as Vector3).x
			front = (h["step"] as Vector3).z
			path_half = PATH_HALF
	# La cour d'un atelier, où s'entasse ce qu'il produit.
	if b.has("yard"):
		var y: Array = b["yard"]
		out.append(_box(0, Vector3(float(y[0]), 0, float(y[1])), Vector2(float(y[3]), float(y[4])) * 0.45, float(y[2]), 255, 255.0, FULL, YARD_REACH))
	else:
		var court := KingdomView._yard(b)
		if court.size != Vector2.ZERO:
			out.append(_box(0, Vector3(court.get_center().x, 0, court.get_center().y), court.size * 0.45, 0.0, 255, 255.0, FULL, YARD_REACH))
	# L'allée, du devant du bâtiment au bord de sa parcelle, côté rue. Pas pour un jardin : on n'y entre pas.
	if b["type"] != "garden" and front > -INF:
		var z0 := front - 0.2
		var z1 := KingdomMap.half_of(b).y + 0.35
		if z1 > z0:
			out.append(_box(1, f * Vector3(door_x, 0, (z0 + z1) * 0.5), Vector2(path_half, (z1 - z0) * 0.5), turn, 255, 255.0, FULL, PATH_REACH))
	return out


func _box(ch: int, c: Vector3, hs: Vector2, rot: float, inside: int, edge: float, zero: float, reach: float) -> Stamp:
	var s := Stamp.new()
	s.ch = ch
	s.cx = c.x
	s.cz = c.z
	s.hx = hs.x
	s.hz = hs.y
	s.co = cos(rot)
	s.si = sin(rot)
	s.inside = inside
	s.edge = edge
	s.zero = zero
	s.reach = reach
	var ex := absf(s.co) * hs.x + absf(s.si) * hs.y + reach
	var ez := absf(s.si) * hs.x + absf(s.co) * hs.y + reach
	s.box = _points(c.x - ex, c.z - ez, c.x + ex, c.z + ez)
	return s


func _foot(foot: Dictionary, xf: Transform3D) -> Stamp:
	var s := Stamp.new()
	s.ch = 2
	s.foot = foot
	var bi := xf.affine_inverse()
	s.ax = bi.basis.x.x
	s.az = bi.basis.x.z
	s.bx = bi.basis.z.x
	s.bz = bi.basis.z.z
	s.ox = bi.basis.y.x * xf.origin.y + bi.origin.x
	s.oz = bi.basis.y.z * xf.origin.y + bi.origin.z
	s.sc = xf.basis.x.length()
	s.edge = 255.0 * AT_WALL
	s.zero = AO
	s.reach = AO
	var side: float = foot["cell"] * GRID
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for k in 4:
		var p := xf * Vector3(foot["ox"] + side * (k % 2), 0, foot["oz"] + side * (k >> 1))
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	s.box = _points(lo.x, lo.y, hi.x, hi.y)
	return s


## Les points de la carte que couvre un rectangle du monde. Jamais ceux du bord : au-delà, le dernier se répète.
func _points(x0: float, z0: float, x1: float, z1: float) -> Rect2i:
	var px := half * 2.0 / n
	var i0 := clampi(floori((x0 + half) / px), 1, n - 2)
	var i1 := clampi(floori((x1 + half) / px), 1, n - 2)
	var j0 := clampi(floori((z0 + half) / px), 1, n - 2)
	var j1 := clampi(floori((z1 + half) / px), 1, n - 2)
	return Rect2i(i0, j0, i1 - i0 + 1, j1 - j0 + 1)


# --- Peindre --------------------------------------------------------------------------------------------------

## Un rectangle de la carte, refait avec toutes les marques qui le touchent : la plus forte gagne. Ne lit que ses
## arguments : plusieurs à la fois, chacun sur son cœur.
static func _paint(stamps: Array[Stamp], half_m: float, px: float, rect: Rect2i) -> PackedByteArray:
	var w := rect.size.x
	var out := PackedByteArray()
	out.resize(w * rect.size.y * 3)
	out.fill(0)
	for s in stamps:
		var i0 := maxi(s.box.position.x, rect.position.x)
		var i1 := mini(s.box.end.x, rect.end.x) - 1
		var j0 := maxi(s.box.position.y, rect.position.y)
		var j1 := mini(s.box.end.y, rect.end.y) - 1
		if i0 > i1 or j0 > j1:
			continue
		var x_first := -half_m + (i0 + 0.5) * px
		var edge := s.edge
		var zero := s.zero
		var reach := s.reach
		var inside := s.inside
		if s.foot.is_empty():
			var co := s.co
			var si := s.si
			var hx := s.hx
			var hz := s.hz
			for j in range(j0, j1 + 1):
				var wz := -half_m + (j + 0.5) * px - s.cz
				var wx := x_first - s.cx
				var at := ((j - rect.position.y) * w + i0 - rect.position.x) * 3 + s.ch
				for i in range(i0, i1 + 1):
					var lx := absf(wx * co - wz * si) - hx
					var lz := absf(wx * si + wz * co) - hz
					wx += px
					var v := inside
					if lx > 0.0 or lz > 0.0:
						if lx > reach or lz > reach:
							at += 3
							continue
						var d := lx if lz <= 0.0 else (lz if lx <= 0.0 else sqrt(lx * lx + lz * lz))
						if d > reach:
							at += 3
							continue
						v = int(edge * (1.0 - d / zero))
					if v > out[at]:
						out[at] = v
					at += 3
		else:
			var dist: PackedFloat32Array = s.foot["dist"]
			var cell: float = s.foot["cell"]
			var fx0: float = s.foot["ox"]
			var fz0: float = s.foot["oz"]
			var top := GRID - 1.001
			for j in range(j0, j1 + 1):
				var wz := -half_m + (j + 0.5) * px
				var wx := x_first
				var at := ((j - rect.position.y) * w + i0 - rect.position.x) * 3 + 2
				for i in range(i0, i1 + 1):
					var gx := (s.ax * wx + s.bx * wz + s.ox - fx0) / cell - 0.5
					var gz := (s.az * wx + s.bz * wz + s.oz - fz0) / cell - 0.5
					wx += px
					if gx < 0.0 or gz < 0.0 or gx > top or gz > top:
						at += 3
						continue
					var x := int(gx)
					var z := int(gz)
					var tx := gx - x
					var k := z * GRID + x
					var near := lerpf(dist[k], dist[k + 1], tx)
					var far := lerpf(dist[k + GRID], dist[k + GRID + 1], tx)
					var d := lerpf(near, far, gz - z) * s.sc
					if d < reach:
						var v := inside if d <= 0.0 else int(edge * (1.0 - d / zero))
						if v > out[at]:
							out[at] = v
					at += 3
	return out


# --- Le pied d'un modèle --------------------------------------------------------------------------------------

## Le pied d'un modèle, dans son repère (x, z). "walls" : la boîte de ce qui monte du sol (pas les dalles posées à
## plat, ni ce qui est en l'air : auvents, toits qui débordent). "dist" : la distance à ce pied sur une grille de GRID
## cases qui part de (ox, oz), de côté "cell" : 0 dans les murs et dans ce qu'ils enferment, des mètres au dehors.
## Une maison sur pilotis n'a donc que ses poteaux, une maison en équerre garde son angle. `surfaces` : pour chaque
## surface du modèle, [ses sommets, ses indices].
static func _bake(surfaces: Array) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var lo_all := Vector2(INF, INF)
	var hi_all := Vector2(-INF, -INF)
	var low := PackedVector3Array()   # les triangles qui touchent le sol, trois sommets chacun
	for surface: Array in surfaces:
		var vs: PackedVector3Array = surface[0]
		var idx: PackedInt32Array = surface[1]
		var plain := idx.is_empty()
		var count := vs.size() if plain else idx.size()
		for t in range(0, count - 2, 3):
			var p0 := vs[t] if plain else vs[idx[t]]
			var p1 := vs[t + 1] if plain else vs[idx[t + 1]]
			var p2 := vs[t + 2] if plain else vs[idx[t + 2]]
			var bottom := minf(p0.y, minf(p1.y, p2.y))
			if bottom >= 0.45:
				continue
			var rises := maxf(p0.y, maxf(p1.y, p2.y)) > 0.2
			for p: Vector3 in [p0, p1, p2]:
				if p.y < 0.45:
					var q := Vector2(p.x, p.z)
					lo_all = lo_all.min(q)
					hi_all = hi_all.max(q)
					if rises:
						lo = lo.min(q)
						hi = hi.max(q)
			if rises and bottom <= CUT:
				low.append(p0)
				low.append(p1)
				low.append(p2)
	if lo_all.x > hi_all.x:
		lo_all = Vector2(-0.5, -0.5)
		hi_all = Vector2(0.5, 0.5)
	if lo.x > hi.x:
		lo = lo_all
		hi = hi_all
	var from := lo_all - Vector2(AO + 0.1, AO + 0.1)
	var span := hi_all - lo_all + Vector2(AO + 0.1, AO + 0.1) * 2.0
	var cell := maxf(span.x, span.y) / GRID
	# Ses murs : ce que ces triangles ont sous CUT, point par point, tous les demi-côtés de case.
	var solid := PackedByteArray()
	solid.resize(GRID * GRID)
	solid.fill(0)
	var step := cell * 0.5
	for t in range(0, low.size(), 3):
		var poly: Array[Vector3] = []
		var prev := low[t + 2]
		for k in 3:
			var cur := low[t + k]
			if (prev.y <= CUT) != (cur.y <= CUT):
				poly.append(prev.lerp(cur, (CUT - prev.y) / (cur.y - prev.y)))
			if cur.y <= CUT:
				poly.append(cur)
			prev = cur
		for k in range(1, poly.size() - 1):
			var a := poly[0]
			var ab := poly[k] - a
			var ac := poly[k + 1] - a
			var su := clampi(ceili(Vector2(ab.x, ab.z).length() / step), 1, 200)
			var sv := clampi(ceili(Vector2(ac.x, ac.z).length() / step), 1, 200)
			for i in su + 1:
				var u := float(i) / su
				for j in sv + 1:
					var v := float(j) / sv
					if u + v > 1.0001:
						break
					var gx := int((a.x + ab.x * u + ac.x * v - from.x) / cell)
					var gz := int((a.z + ab.z * u + ac.z * v - from.y) / cell)
					if gx >= 0 and gx < GRID and gz >= 0 and gz < GRID:
						solid[gz * GRID + gx] = 1
	# Le dehors : ce qu'on atteint depuis le bord sans traverser un mur. Le reste est sous le bâtiment.
	var outside := PackedByteArray()
	outside.resize(GRID * GRID)
	outside.fill(0)
	var stack := PackedInt32Array()
	stack.resize(GRID * GRID)
	var top := 0
	for k in GRID:
		for c: int in [k, (GRID - 1) * GRID + k, k * GRID, k * GRID + GRID - 1]:
			if solid[c] == 0 and outside[c] == 0:
				outside[c] = 1
				stack[top] = c
				top += 1
	while top > 0:
		top -= 1
		var c := stack[top]
		var cx := c % GRID
		if cx > 0 and outside[c - 1] == 0 and solid[c - 1] == 0:
			outside[c - 1] = 1
			stack[top] = c - 1
			top += 1
		if cx < GRID - 1 and outside[c + 1] == 0 and solid[c + 1] == 0:
			outside[c + 1] = 1
			stack[top] = c + 1
			top += 1
		if c >= GRID and outside[c - GRID] == 0 and solid[c - GRID] == 0:
			outside[c - GRID] = 1
			stack[top] = c - GRID
			top += 1
		if c < GRID * (GRID - 1) and outside[c + GRID] == 0 and solid[c + GRID] == 0:
			outside[c + GRID] = 1
			stack[top] = c + GRID
			top += 1
	# La distance au pied, en deux passes (chanfrein).
	var dist := PackedFloat32Array()
	dist.resize(GRID * GRID)
	for k in GRID * GRID:
		dist[k] = 1e6 if outside[k] == 1 else 0.0
	var diag := cell * 1.4142
	for z in GRID:
		for x in GRID:
			var k := z * GRID + x
			var best := dist[k]
			if best == 0.0:
				continue
			if x > 0:
				best = minf(best, dist[k - 1] + cell)
			if z > 0:
				best = minf(best, dist[k - GRID] + cell)
				if x > 0:
					best = minf(best, dist[k - GRID - 1] + diag)
				if x < GRID - 1:
					best = minf(best, dist[k - GRID + 1] + diag)
			dist[k] = best
	for z in range(GRID - 1, -1, -1):
		for x in range(GRID - 1, -1, -1):
			var k := z * GRID + x
			var best := dist[k]
			if best == 0.0:
				continue
			if x < GRID - 1:
				best = minf(best, dist[k + 1] + cell)
			if z < GRID - 1:
				best = minf(best, dist[k + GRID] + cell)
				if x < GRID - 1:
					best = minf(best, dist[k + GRID + 1] + diag)
				if x > 0:
					best = minf(best, dist[k + GRID - 1] + diag)
			dist[k] = best
	return {"walls": Rect2(lo, hi - lo), "ox": from.x, "oz": from.y, "cell": cell, "dist": dist}
