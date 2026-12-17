class_name DesertDecor
extends RefCounted
## Les petits riens du désert, d'après la maquette du sol (art/progression/sol-propositions/d-melange.jpg) :
## des touffes d'herbe sèche, des galets, des buissons ronds et de petits cactus, rares et discrets,
## semés devant et sur les côtés de la ville (pas seulement autour de la tour), et des roseaux au bord
## de l'eau. La plaine derrière la ville, vue de l'accueil, reste nue : seuls les palmiers bordent le fleuve.
## Quelques modèles faits une fois, posés en MultiMesh qui ne bougent jamais, et des ombres douces.
## Semis propre : chaque touffe a sa case dans une grille et reste loin de ses bords, deux touffes ne se
## touchent donc jamais. Rien sous un bâtiment ni sur la place, dans l'eau ni au pied d'un palmier :
## KingdomView le refait quand les bâtiments changent.

const SIZE := 2.2          ## les modèles sont faits à taille réelle ; la maquette les montre bien plus gros
const REED_SIZE := 1.8
const STEP := 4.2          ## côté d'une case de semis, en mètres
const KEEP := 1.3          ## une touffe reste à cette distance des bords de sa case
const REACH := 60.0        ## on sème jusque-là
const BACK := -3.0         ## pas plus loin derrière la tour que ça, vu de l'accueil (en mètres)
const NEAR_P := 0.16       ## chance qu'une case reçoive quelque chose, près de la ville...
const FAR_P := 0.08        ## ... et au loin
const REED_REACH := 140.0  ## les roseaux, le long du fleuve, de part et d'autre de la ville
const PALM_GAP := 2.2      ## rien au pied d'un palmier

## Ce qu'on sème, et sa part : surtout de l'herbe sèche, qui se fond dans le sable ; peu de verts.
const KINDS := [["grass", 0.5], ["pebbles", 0.2], ["shrub", 0.18], ["cactus", 0.06], ["barrel", 0.06]]
## Quand l'herbe pousse (KingdomView.EMB_GRASS), des touffes vertes et des buissons remplacent peu à peu le désert ;
## une fois le canal ouvert, plus un cactus.
const KINDS_GRASS := [["tuft", 0.42], ["grass", 0.24], ["shrub", 0.18], ["pebbles", 0.16]]
const KINDS_GREEN := [["tuft", 0.6], ["bloom", 0.25], ["shrub", 0.15]]
## Dès les vergers, des fleurs : sur une pelouse verte, les buissons ronds passeraient pour des cailloux.
const KINDS_LUSH := [["tuft", 0.45], ["flowers", 0.55]]
## Combien de touffes en plus, par marche.
const DENSITY := [0.8, 1.0, 1.4, 1.6, 1.8, 1.9, 2.0, 2.2, 2.4, 2.4, 2.6, 2.6]
## Les sortes refaites par Meshy (art/ia-3d/meshy, cuites par tools/blender/meshy_import.py) : fichier de
## game/models, objet, et échelle dans le jeu. Sans le fichier, la forme faite en code reprend sa place.
const MODELS := {"cactus": ["decor-cactus", "decor_cactus", 1.25], "barrel": ["decor-tonneau", "decor_tonneau", 1.2],
		"shrub": ["decor-buisson", "decor_buisson", 1.2], "pebbles": ["decor-galets", "decor_galets", 1.4]}

const GRASS_BASE := "#c4a46a"
const GRASS_TIP := "#e8d29c"
const PEBBLES := ["#d6d0c6", "#ad8f72", "#e2d5c1", "#c2ad92"]
const SHRUB := ["#b2b690", "#a6ac87", "#bcbe9b"]
const CACTUS := "#b0b890"
const FLOWER := "#e4b9a4"
const REED_BASE := "#919b71"
const REED_TIP := "#bcbd8e"
const CATTAIL := "#8a6c4e"
const TUFT_BASE := "#93a266"
const TUFT_TIP := "#c3cb92"
const BLOOMS := ["#e3b1a4", "#f1e2c4", "#d9a084"]


## D'où souffle le vent : les rides du sable lui sont perpendiculaires. Choisi pour que, vues de
## l'accueil, elles barrent l'image en biais, comme sur la maquette.
static func wind() -> Vector2:
	var a := KingdomView.HOME_YAW + 0.45
	return Vector2(sin(a), cos(a))


## Le décor du désert : un nœud avec ses MultiMesh (un par modèle, remplis une fois et jamais
## retouchés, voir phone-perf) et leurs ombres. palms : les pieds des palmiers ; taken : l'emprise des
## bâtiments (déjà élargie). Le tirage ne dépend que de la carte : poser un bâtiment retire les touffes
## qu'il couvre sans déplacer les autres. grounds : la marche de la verdure, son canal et ses champs ;
## town : les rues.
static func make(desert: Desert, map, mat: Material, palms: PackedVector3Array, taken: Array[Rect2],
		grounds: Greening.Grounds, town: TownGround) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 11
	var near_palm := _palm_cells(palms)
	var front := Vector2(sin(KingdomView.HOME_YAW), cos(KingdomView.HOME_YAW))   # vers la caméra d'accueil
	var placed := {}
	var shadows := []
	var n := int(ceil(REACH / STEP))
	var keep := KEEP / STEP
	var kinds: Array = KINDS
	if grounds.level >= KingdomView.EMB_ORCHARDS:
		kinds = KINDS_LUSH
	elif grounds.level >= KingdomView.EMB_CANAL:
		kinds = KINDS_GREEN
	elif grounds.level >= KingdomView.EMB_GRASS:
		kinds = KINDS_GRASS
	var dense: float = DENSITY[mini(grounds.level, DENSITY.size() - 1)]
	for gi in range(-n, n):
		for gj in range(-n, n):
			# Toujours le même nombre de tirages par case, gardée ou non.
			var p := Vector3((gi + rng.randf_range(keep, 1.0 - keep)) * STEP, 0,
					(gj + rng.randf_range(keep, 1.0 - keep)) * STEP)
			var roll := rng.randf()
			var kind := _kind(kinds, rng.randf())
			var rot := rng.randf() * TAU
			var s := rng.randf_range(0.85, 1.2)
			var v := rng.randi()
			var d := Vector2(p.x, p.z).length()
			if d > REACH or Vector2(p.x, p.z).dot(front) < BACK:
				continue
			if roll > lerpf(NEAR_P, FAR_P, smoothstep(desert.radius, REACH, d)) * dense:
				continue
			if grounds.taken(p, 0.6) or grounds.near_exit(atan2(p.z, p.x), d, 1.5) or town.walked(p, 0.8):
				continue
			if not _free(desert, map, near_palm, taken, p):
				continue
			p.y = desert.height(p) - 0.04
			var kit := _kit(kind)
			v %= kit.size()
			s *= kit[v][2]
			_put(placed, kind, v, Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(s, s, s)), p))
			shadows.append(_shadow(desert, p, kit[v][3] * s, kit[v][1] * s, SHADOW[kind][1]))
	if grounds.level >= KingdomView.EMB_RIVER:
		_reeds(placed, rng, desert, map, near_palm, grounds)
	var node := Node3D.new()
	node.name = "DesertDecor"
	for key: String in placed:
		var parts := key.split(":")
		var xfs: Array = placed[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var mesh: Mesh = _kit(parts[0])[int(parts[1])][0]
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for k in xfs.size():
			mm.set_instance_transform(k, xfs[k])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = null if Models.is_model(mesh) else mat   # les modèles ont leur argile cuite
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mmi)
	if not shadows.is_empty():
		node.add_child(Shadows.make_multimesh(shadows, Shadows.make_material(false)))
	return node


## Taille et opacité de l'ombre de chaque sorte (la hauteur vient du modèle).
const SHADOW := {"grass": [0.8, 0.3], "pebbles": [0.75, 0.35], "shrub": [1.0, 0.45], "cactus": [0.55, 0.4],
		"barrel": [0.55, 0.4], "tuft": [0.8, 0.28], "bloom": [1.0, 0.4], "flowers": [0.9, 0.28]}
## Combien de modèles différents pour chaque sorte : on les tire au hasard, tournés et à diverses tailles.
const VARIANTS := {"grass": 4, "pebbles": 4, "shrub": 3, "cactus": 2, "barrel": 3, "reeds": 3, "tuft": 3, "bloom": 3, "flowers": 3}
static var _kits := {}     ## sorte -> [[maillage, hauteur, échelle, ombre], ...], faits une fois pour toutes


static func _kit(kind: String) -> Array:
	if _kits.has(kind):
		return _kits[kind]
	if MODELS.has(kind):
		var m: Array = MODELS[kind]
		var model := Models.mesh(m[0], m[1])
		if model:
			# L'ombre déborde un peu de l'emprise du modèle, comme pour les formes en code.
			var box := model.get_aabb()
			_kits[kind] = [[model, box.end.y, m[2], maxf(box.size.x, box.size.z) * 1.3]]
			return _kits[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	var list := []
	for k in VARIANTS[kind]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var h := 0.0
		match kind:
			"grass":
				_grass(st, rng, Vector3.ZERO, 1.0, GRASS_BASE, GRASS_TIP)
				h = 0.4
			"tuft":
				# Trois petites touffes basses, serrées : de l'herbe, pas une plante.
				for n in 3:
					var a := rng.randf() * 0.6 + n * 2.1
					_grass(st, rng, Vector3(cos(a), 0, sin(a)) * 0.17, rng.randf_range(0.4, 0.52), TUFT_BASE, TUFT_TIP)
				h = 0.2
			"flowers":
				# Des fleurs des champs : une touffe basse d'où sortent une douzaine de têtes, chaque modèle de sa couleur.
				for n in 3:
					var a := rng.randf() * 0.6 + n * 2.1
					_grass(st, rng, Vector3(cos(a), 0, sin(a)) * 0.2, rng.randf_range(0.4, 0.5), TUFT_BASE, TUFT_TIP)
				for n in 12:
					var a := n * 2.4
					var out := 0.06 + 0.032 * n
					_blob(st, Vector3(cos(a) * out, 0.13 + 0.05 * (n % 3), sin(a) * out), Vector3(0.055, 0.04, 0.055), Geo.col(BLOOMS[k if n % 4 else (k + 1) % 3]), 0.0, 1, 5)
				h = 0.2
			"bloom":
				_shrub(st, rng, Vector3.ZERO, 1.0, rng.randf() * TAU)
				for n in 7:
					var a := n * 2.4
					_blob(st, Vector3(cos(a) * 0.24, 0.3 + 0.07 * (n % 3), sin(a) * 0.24), Vector3.ONE * 0.05, Geo.col(BLOOMS[(k + n) % 3]), 0.0, 2, 5)
				h = 0.45
			"pebbles":
				_pebbles(st, rng, Vector3.ZERO, 1.0, rng.randf() * TAU)
				h = 0.18
			"shrub":
				_shrub(st, rng, Vector3.ZERO, 1.0, rng.randf() * TAU)
				h = 0.45
			"cactus":
				h = _cactus(st, rng, Vector3.ZERO, 1.0, rng.randf() * TAU, false)
			"barrel":
				h = _cactus(st, rng, Vector3.ZERO, 1.0, rng.randf() * TAU, true)
			"reeds":
				_reed_clump(st, rng)
				h = 0.9
		st.index()
		list.append([st.commit(), h, REED_SIZE if kind == "reeds" else SIZE, SHADOW.get(kind, [0.0])[0]])
	_kits[kind] = list
	return list


static func _put(placed: Dictionary, kind: String, v: int, xf: Transform3D) -> void:
	var key := "%s:%d" % [kind, v]
	if not placed.has(key):
		placed[key] = []
	placed[key].append(xf)


static func _kind(kinds: Array, pick: float) -> String:
	for k: Array in kinds:
		pick -= k[1]
		if pick <= 0.0:
			return k[0]
	return kinds[0][0]


## Les palmiers rangés par case de semis : on ne cherche que dans les cases voisines.
static func _palm_cells(palms: PackedVector3Array) -> Dictionary:
	var cells := {}
	for q in palms:
		var c := Vector2i(floori(q.x / STEP), floori(q.z / STEP))
		if not cells.has(c):
			cells[c] = []
		cells[c].append(q)
	return cells


static func _near_palm(cells: Dictionary, p: Vector3) -> bool:
	var c := Vector2i(floori(p.x / STEP), floori(p.z / STEP))
	for di in range(-1, 2):
		for dj in range(-1, 2):
			for q: Vector3 in cells.get(c + Vector2i(di, dj), []):
				if Vector2(q.x - p.x, q.z - p.z).length() < PALM_GAP:
					return true
	return false


## Hors des bâtiments (la touffe entière, pas seulement son centre) et de la place, hors de l'eau,
## loin des palmiers.
static func _free(desert: Desert, map, near_palm: Dictionary, taken: Array[Rect2], p: Vector3) -> bool:
	if Vector2(p.x, p.z).length() < KingdomView.PLAZA_R + 0.9:
		return false
	var spot := Rect2(p.x - 1.2, p.z - 1.2, 2.4, 2.4)
	for r in taken:
		if r.intersects(spot):
			return false
	if absf(map.river_offset(p)) < desert.river_half(p) + 1.2:
		return false
	return not _near_palm(near_palm, p)


## Une ombre douce, posée sur le sable même s'il penche (un peu soulevée sur les pentes).
static func _shadow(desert: Desert, p: Vector3, size: float, height: float, alpha: float) -> Array:
	var e := Shadows.entry(p, Vector2(size, size), 0.0, height, 1.0, alpha)
	var dx := desert.height(p + Vector3(0.5, 0, 0)) - desert.height(p - Vector3(0.5, 0, 0))
	var dz := desert.height(p + Vector3(0, 0, 0.5)) - desert.height(p - Vector3(0, 0, 0.5))
	var xf: Transform3D = e[0]
	xf.origin.y = p.y + 0.07 + Vector2(dx, dz).length() * size * 0.5
	e[0] = xf
	return e


# --- Formes ----------------------------------------------------------------------------------

## Un triangle lisse (une normale par sommet), tourné vers outward.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		ca: Color, cb: Color, cc: Color, outward: Vector3) -> void:
	if (b - a).cross(c - a).dot(outward) > 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
		var tc := cb
		cb = cc
		cc = tc
	for v: Array in [[a, na, ca], [b, nb, cb], [c, nc, cc]]:
		st.set_color(v[2])
		st.set_normal(v[1])
		st.add_vertex(v[0])


## Une boule molle (ellipsoïde) aux normales lisses, un peu enfoncée dans le sable ; le dessus un
## peu plus clair, comme sous une lumière douce. Les normales penchent vers le ciel : vu de l'accueil,
## le soleil est derrière, et les flancs tournés vers nous tombaient dans un vert presque noir.
## soft : part de la vraie normale (les galets en gardent plus, pour se détacher du sable).
static func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, rot := 0.0, rings := 4, seg := 8, soft := 0.35) -> void:
	var basis := Basis(Vector3.UP, rot)
	var top := col.lightened(0.12)
	var pts := []
	var nrm := []
	var cols := []
	for i in rings + 1:
		var lat := lerpf(-0.35, PI * 0.5, float(i) / rings)
		var row := []
		var nrow := []
		var crow := []
		for k in seg:
			var lon := TAU * k / seg
			var u := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			row.append(c + basis * (u * r))
			var nn := (basis * Vector3(u.x / r.x, u.y / r.y, u.z / r.z)).normalized()
			nrow.append((nn * soft + Vector3.UP).normalized())
			crow.append(col.lerp(top, clampf(u.y, 0.0, 1.0)))
		pts.append(row)
		nrm.append(nrow)
		cols.append(crow)
	for i in rings:
		for k in seg:
			var m := (k + 1) % seg
			var out: Vector3 = (pts[i][k] + pts[i + 1][m]) * 0.5 - c
			_tri(st, pts[i][k], pts[i][m], pts[i + 1][m], nrm[i][k], nrm[i][m], nrm[i + 1][m],
					cols[i][k], cols[i][m], cols[i + 1][m], out)
			if i < rings - 1:
				_tri(st, pts[i][k], pts[i + 1][m], pts[i + 1][k], nrm[i][k], nrm[i + 1][m], nrm[i + 1][k],
						cols[i][k], cols[i + 1][m], cols[i + 1][k], out)


## Un brin vu des deux côtés : base large, pointe fine, légèrement courbé. La normale penche vers le
## haut pour que les brins prennent la lumière comme le sable, sans face noire.
static func _blade(st: SurfaceTool, root: Vector3, dir: Vector3, h: float, lean: float, w: float, base: Color, tip: Color) -> void:
	var side := Vector3(-dir.z, 0, dir.x) * w
	var mid := root + dir * lean * 0.35 + Vector3(0, h * 0.55, 0)
	var end := root + dir * lean + Vector3(0, h, 0)
	var n := (Vector3.UP * 0.8 + dir * 0.4).normalized()
	var mc := base.lerp(tip, 0.55)
	for out in [dir, -dir]:
		_tri(st, root - side, root + side, mid + side * 0.6, n, n, n, base, base, mc, out)
		_tri(st, root - side, mid + side * 0.6, mid - side * 0.6, n, n, n, base, mc, mc, out)
		_tri(st, mid - side * 0.6, mid + side * 0.6, end, n, n, n, mc, mc, tip, out)


static func _grass(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, s: float, low: String, high: String) -> void:
	# Une touffe pleine : un cœur de brins droits et hauts, une couronne de brins plus courts et couchés.
	var base := Geo.col(low)
	for ring in 2:
		var blades := rng.randi_range(7, 9) if ring == 0 else rng.randi_range(9, 12)
		for k in blades:
			var a := TAU * (k + ring * 0.5) / blades + rng.randf_range(-0.25, 0.25)
			var dir := Vector3(cos(a), 0, sin(a))
			var tip := Geo.col(high).darkened(rng.randf_range(0.0, 0.12))
			var h := (rng.randf_range(0.42, 0.58) if ring == 0 else rng.randf_range(0.24, 0.38)) * s
			var lean := (rng.randf_range(0.06, 0.16) if ring == 0 else rng.randf_range(0.2, 0.34)) * s
			_blade(st, p + dir * (0.03 + ring * 0.06) * s, dir, h, lean, 0.04 * s, base, tip)


static func _pebbles(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, s: float, rot: float) -> void:
	# Une grosse pierre, et une ou deux plus petites posées contre elle.
	var r0 := rng.randf_range(0.14, 0.22) * s
	var count := rng.randi_range(2, 3)
	for k in count:
		var r := r0 if k == 0 else rng.randf_range(0.08, 0.14) * s
		var a := rot + k * 2.3
		var c := p if k == 0 else p + Vector3(cos(a), 0, sin(a)) * (r0 + r * 0.9)
		var col := Geo.col(PEBBLES[rng.randi() % PEBBLES.size()]).darkened(rng.randf_range(0.0, 0.06))
		_blob(st, c, Vector3(r, r * 0.6, r * rng.randf_range(0.75, 1.0)), col, rng.randf() * TAU, 3, 8, 1.2)


static func _shrub(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, s: float, rot: float) -> void:
	var count := rng.randi_range(3, 4)
	for k in count:
		var a := rot + TAU * k / count
		var r := rng.randf_range(0.16, 0.26) * s
		var c := p + Vector3(cos(a), 0, sin(a)) * 0.16 * s + Vector3(0, r * 0.55, 0)
		_blob(st, c, Vector3(r, r * 0.85, r), Geo.col(SHRUB[rng.randi() % SHRUB.size()]), rng.randf() * TAU, 5, 10)
	# Une boule plus haute au milieu : la touffe est ronde, pas plate.
	var r0 := 0.24 * s
	_blob(st, p + Vector3(0, r0 * 1.1, 0), Vector3(r0, r0 * 0.85, r0), Geo.col(SHRUB[0]).lightened(0.04), 0.0, 5, 10)


## Un petit cactus : un tonneau rond (barrel), ou un fût avec un ou deux bras. Rend sa hauteur (ombre).
static func _cactus(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, s: float, rot: float, barrel: bool) -> float:
	var col := Geo.col(CACTUS).darkened(rng.randf_range(0.0, 0.08))
	if barrel:
		var r := 0.2 * s
		_blob(st, p + Vector3(0, r * 0.9, 0), Vector3(r, r * 1.35, r), col, rot, 4, 10)
		if rng.randf() < 0.6:
			var side := Vector3(cos(rot), 0, sin(rot)) * r * 1.05
			_blob(st, p + side + Vector3(0, r * 0.45, 0), Vector3(r, r, r) * 0.55, col, rot)
		if rng.randf() < 0.5:
			_blob(st, p + Vector3(0, r * 2.2, 0), Vector3(0.06, 0.04, 0.06) * s, Geo.col(FLOWER))
		return r * 2.3
	var h := rng.randf_range(0.55, 0.75) * s
	var t := 0.11 * s
	_blob(st, p + Vector3(0, h * 0.5, 0), Vector3(t, h * 0.55, t), col, rot, 5, 8)
	var arms := rng.randi_range(1, 2)
	for k in arms:
		var a := rot + PI * k + rng.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var y := h * rng.randf_range(0.35, 0.5)
		_blob(st, p + out * t * 1.6 + Vector3(0, y, 0), Vector3(t * 1.1, t * 0.6, t * 0.6), col, -a)
		_blob(st, p + out * t * 2.4 + Vector3(0, y + h * 0.18, 0), Vector3(t * 0.7, h * 0.22, t * 0.7), col, -a)
	return h


## Des roseaux en bouquets au bord de l'eau, des deux côtés du fleuve, plus serrés près de la ville.
static func _reeds(placed: Dictionary, rng: RandomNumberGenerator, desert: Desert, map, near_palm: Dictionary,
		grounds: Greening.Grounds) -> void:
	for side in [-1.0, 1.0]:
		var s := -REED_REACH
		while s < REED_REACH:
			s += rng.randf_range(1.4, 3.6)
			var roll := rng.randf()
			var off := rng.randf_range(-0.45, 0.35)
			var rot := rng.randf() * TAU
			var size := rng.randf_range(0.85, 1.15) * REED_SIZE
			var v := rng.randi() % VARIANTS["reeds"]
			if roll > lerpf(0.35, 0.15, smoothstep(40.0, REED_REACH, absf(s))):
				continue
			var c: Vector3 = map.river_point(s)
			var p: Vector3 = c + map.river_normal(s) * side * (desert.river_half(c) + off)
			if _near_palm(near_palm, p) or grounds.taken(p, 0.2):
				continue
			p.y = maxf(desert.height(p), Desert.WATER_Y - 0.25)
			_put(placed, "reeds", v, Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(size, size, size)), p))


## Un bouquet de roseaux : des tiges fines et longues, et quelques massettes brunes.
static func _reed_clump(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var base := Geo.col(REED_BASE)
	var blades := rng.randi_range(7, 11)
	for k in blades:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var root := dir * rng.randf_range(0.0, 0.35)
		var h := rng.randf_range(0.6, 1.15)
		var lean := rng.randf_range(0.05, 0.25)
		var tip := Geo.col(REED_TIP).darkened(rng.randf_range(0.0, 0.1))
		_blade(st, root, dir, h, lean, 0.025, base, tip)
		if k < 2 and rng.randf() < 0.6:
			var head := root + dir * lean * 0.7 + Vector3(0, h * 0.82, 0)
			_blob(st, head, Vector3(0.035, 0.11, 0.035), Geo.col(CATTAIL), 0.0, 3, 6)
