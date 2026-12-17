class_name TownGround
extends Node3D
## La colle du sol de la cité (art/progression/simulations, levier 2) : sans elle, les bâtiments sont posés
## sur le sable comme des pions. Chaque porte a son chemin jusqu'à la place, et les chemins se rejoignent
## en rues ; devant chaque maison, un jardinet qui s'embellit à chaque amélioration ; dans les trous
## entre les bâtiments, un petit jardin clos ; un palmier aux carrefours ; des lanternes le long des rues ;
## à partir de la Ville, des champs et des palmeraies entre la ville et le rempart (Rampart).
## Rien ne se chevauche : chaque objet réserve sa place (_claim) et renonce si elle est prise.
## Elle s'embellit avec la tour (embellish, KingdomView.EMB_*) : une fontaine sur la place (Ages), des braseros à la
## place des lanternes, des avenues plus larges bordées de cyprès. Le pavage des rues est peint par le sable
## (KingdomView._street_map), le rempart a les siens (Rampart).
## Tout est refait quand les bâtiments ou la zone changent (rebuild) : un maillage, un MultiMesh fixe de
## palmiers et le rempart, rien qui bouge (docs : pas de MultiMesh animé sur le Pixel).

const CELL := KingdomMap.CELL
const FIELDS_FROM := 9       ## rayon de zone de la Ville (TIERS dans defs.ts) : les champs viennent avec elle
const FIELD_BAND := 3        ## les champs bordent le rempart sur ce nombre de cases : le reste de la zone garde son sable
const PATH_W := 0.4          ## demi-largeur d'un chemin de porte ; une rue partagée s'élargit un peu
const LANTERN_STEP := 4.0    ## une lanterne tous les tant de mètres le long d'un chemin
const LANTERN_MAX := 36
const PALM_MAX := 14         ## palmiers des carrefours et des jardins
const PX := 0.25             ## pas de la grille des chemins pour les réservations, en mètres
const AVENUE_WIDEN := 1.35   ## les avenues (EMB_LAPIS) : les rues s'élargissent d'autant
const EXIT_W := 0.55         ## demi-largeur des pistes qui sortent de la ville (celle de _trail_map)
const FOUNTAIN_R := 7.75     ## la fontaine (EMB_COPPER), à cette distance de la tour, sur la place, face à la porte
const CYPRESS_STEP := 2.3    ## un cyprès de chaque côté des avenues tous les tant de mètres
const CYPRESS_MAX := 90

# Couleurs de la maquette, éteintes (voir couleurs-douces-maquette) : terre, sauge, terre cuite.
const MUD := "#d6b892"
const MUD_TOP := "#e4cdaa"
const SOIL := "#b0906e"
const LEAF := ["#9ea67c", "#aaae87", "#949f78"]
const FLOWER := ["#e2b6a2", "#e6d09c", "#d7a7a2", "#efe2c8"]
const POT := "#dab595"
const STONE := "#e9ddca"
const WATER := "#9db2b6"
const CYPRESS := "#7f8b66"
const CROP := ["#d2cc9e", "#dccb96", "#c6c89f", "#d8c48c"]
const FIELD_SOIL := "#cfb38c"
## Les peintures de la cité, une par maison selon son id (paint_of) : les toiles des auvents et, sur les
## modèles, le bleu des portes de villa et du bandeau des palais (clay.gdshaderinc, INSTANCE_CUSTOM.y).
## 0 garde les couleurs du modèle (une toile terre cuite). Éteintes, comme la maquette.
const PAINTS := ["#b9775a", "#5f8f8b", "#b5674c", "#86996c", "#c49a4f", "#61789c"]
const WOOD := "#76604d"
const LAMP := "#ffd394"

## Ce que les autres en tirent, refait à chaque rebuild :
var segs: Array = []                     ## l'usure des chemins : [début, fin, demi-largeur, force] (le sable)
var exits: Array[float] = []             ## angles des pistes qui sortent de la ville (les portes du rempart)
var taken: Array[Rect2] = []             ## où le décor du désert ne pousse pas
var lanterns := PackedVector3Array()     ## la flamme de chaque lanterne (Glows)
var doors := PackedVector3Array()        ## au pied de chaque porte habitée (Glows : la lumière qui en sort)
var rampart: Rampart
var embellish := 0                       ## marches d'embellissement franchies (KingdomView.EMB_*), posé avant rebuild
var avenues: Array = []                  ## les pistes de sortie dans les murs, de la place aux portes : pavées aussi
var fountain := Vector3.INF              ## le centre de la fontaine de la place, INF sans elle

var _mat: Material
var _palm: Mesh
var _mesh: MeshInstance3D
var _palms: MultiMeshInstance3D
var _radius := -1
var _seed := -1                          ## la carte du dernier rempart
var _rects: Array[Rect2] = []            ## l'emprise des bâtiments
var _claimed: Array[Rect2] = []
var _path_px := {}                       ## Vector2i -> true : les petits carrés que couvre un chemin
var _palm_xf: Array[Transform3D] = []
static var plan_wall_r := 0.0             ## avec un plan de rues : le rayon du rempart, jusqu'où les pistes vont droit


func setup(mat: Material, palm: Mesh) -> void:
	_mat = mat
	_palm = palm
	_mesh = MeshInstance3D.new()
	_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	rampart = Rampart.new()
	rampart.material_override = mat
	add_child(rampart)


# --- Portes ------------------------------------------------------------------------------------

## Le côté de la porte d'un bâtiment, en cases : toujours une des deux faces que montre la vue d'accueil
## (+x et +z, HOME_YAW), celle qui regarde le plus la place. Ne dépend que de sa case : une maison ne se
## retourne pas quand on bâtit à côté. Les modèles ont leur porte sur +z (tools/blender, Meshy).
static func door_dir(b: Dictionary) -> Vector2i:
	# Sur l'ancien quadrillage, l'état disait vers quelle rue il regarde. Dans les quartiers, c'est door_way.
	if b.has("door"):
		return Vector2i(int(b["door"][0]), int(b["door"][1]))
	var dm := KingdomMap.dims(b)
	var c := KingdomMap.center_of(b)
	var to := -Vector2(c.x, c.z)
	if absf(to.x - to.y) < 0.5:
		return Vector2i(1, 0) if int(b["id"]) % 2 == 0 else Vector2i(0, 1)
	return Vector2i(1, 0) if to.x > to.y else Vector2i(0, 1)


## L'angle qui tourne la porte du modèle (+z) vers door_dir.
static func door_rot(b: Dictionary) -> float:
	var d := door_dir(b)
	return atan2(float(d.x), float(d.y))


static func _lives(type: String) -> bool:
	return type in ["house", "brickHouse", "villa", "palace"]


## Le seuil : au milieu du côté de la porte, au ras du mur.
static func _door_point(b: Dictionary, d: Vector2i) -> Vector3:
	var dm := KingdomMap.dims(b)
	var c := KingdomMap.center_of(b)
	return c + Vector3(d.x * (dm.x * CELL * 0.5 - 0.1), 0, d.y * (dm.y * CELL * 0.5 - 0.1))


## Le sens de la porte, en mètres : celui de la façade du modèle dans un quartier.
static func door_way(b: Dictionary) -> Vector3:
	if b.has("pol"):
		var yaw := float(b["pol"][2])
		return Vector3(sin(yaw), 0, cos(yaw))
	var d := door_dir(b)
	return Vector3(d.x, 0, d.y)


## Le seuil, en mètres : dans un quartier, au milieu de la façade du modèle.
static func door_at(b: Dictionary) -> Vector3:
	if Homes.is_home(b):
		return KingdomMap.frame_of(b) * (Homes.of(b)["door"] as Vector3)   # le bout de son allée, sur la rue
	if b.has("pol"):
		var dm := KingdomMap.dims(b)
		return Vector3(float(b["pol"][0]), 0, float(b["pol"][1])) + door_way(b) * (mini(dm.x, dm.y) * CELL * 0.5 * KingdomMap.fit_of(b) - 0.1)
	return _door_point(b, door_dir(b))


## Le côté d'un bâtiment sans porte (ateliers, carrière) qui regarde la place, en quart de tour.
static func _toward(b: Dictionary) -> Vector2i:
	var dm := KingdomMap.dims(b)
	var c := KingdomMap.center_of(b)
	if absf(c.x) > absf(c.z):
		return Vector2i(-int(signf(c.x)), 0)
	return Vector2i(0, -int(signf(c.z)) if c.z != 0.0 else 1)


# --- Tout refaire -----------------------------------------------------------------------------

## La peinture d'une maison (0 à PAINTS.size() - 1) ; les ids se suivent, les couleurs aussi.
static func paint_of(b: Dictionary) -> int:
	return posmod(int(b["id"]) * 5 + 1, PAINTS.size())


## Pour INSTANCE_CUSTOM.y : 0 garde les couleurs du modèle.
static func paint_value(b: Dictionary) -> float:
	var k := paint_of(b)
	return 0.0 if k == 0 else (k + 0.5) / PAINTS.size()


func rebuild(list: Array, map: KingdomMap, island, built_r: float, xforms := {}) -> void:
	segs.clear()
	taken.clear()
	lanterns.clear()
	doors.clear()
	_claimed.clear()
	_path_px.clear()
	_palm_xf.clear()
	avenues.clear()
	fountain = Vector3.INF
	_rects = KingdomView._footprints(list, 0.05)
	var occ := {}
	for b: Dictionary in list:
		if b.has("pol"):
			continue
		var dm := KingdomMap.dims(b)
		for di in dm.x:
			for dj in dm.y:
				occ[Vector2i(int(b["i"]) + di, int(b["j"]) + dj)] = b
	var st := Geo.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 23
	var net: Dictionary
	if map.plan.is_empty():
		plan_wall_r = 0.0
		exits = _exit_angles(built_r)
		net = _paths(list, map, occ)
		_exit_avenues(map, built_r)
	else:
		net = _plan_paths(map)
	var used: Dictionary = net["used"]
	if embellish >= KingdomView.EMB_COPPER:
		_plaza_fountain(st, map, built_r)
	# Les plus beaux d'abord : le jardin d'un palais passe avant le pot d'une maison.
	var order := list.duplicate()
	var rank := {"palace": 0, "villa": 1, "brickHouse": 2, "house": 3}
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return rank.get(a["type"], 9) < rank.get(b["type"], 9))
	for b: Dictionary in order:
		if b["state"] == "built" and _lives(b["type"]):
			if xforms.has(int(b["id"])) and KingdomView.hurt_level(b) == 0 and not Homes.is_home(b):
				_details(st, b, xforms[int(b["id"])], rng)
			if b.has("pol"):
				if KingdomView.hurt_level(b) < 2:
					doors.append(KingdomMap.frame_of(b) * (Homes.of(b)["step"] as Vector3) if Homes.is_home(b) else door_at(b) + door_way(b) * 0.35)
				continue
			_front(st, b, occ, rng)
			if KingdomView.hurt_level(b) < 2:
				var d := door_dir(b)
				doors.append(_door_point(b, d) + Vector3(d.x, 0, d.y) * 0.35)
		elif b["type"] == "garden" and b["state"] == "built":
			var at := KingdomMap.footprint_center(int(b["i"]), int(b["j"]), 1, 1)
			var turn_g := Basis(Vector3.UP, door_rot(b))
			if b.has("pol"):
				at = Vector3(float(b["pol"][0]), 0, float(b["pol"][1]))
				turn_g = Basis(Vector3.UP, float(b["pol"][2]))
			match int(KingdomView.variant(b)["model"]):
				0:
					_add_palm(at + turn_g * Vector3(-0.74, 0.1, -0.74), 0.5, rng)
				1:
					for q: Vector3 in [Vector3(-0.6, -0.55, 0.56), Vector3(0.66, -0.6, 0.5), Vector3(-0.62, 0.42, 0.46)]:
						_add_palm(at + turn_g * Vector3(q.x, 0.06, q.y), q.z, rng)
	if not map.plan.is_empty():
		_block_walls(st, list, occ)
	_holes(st, map, occ, used, rng)
	_junction_palms(net["degree"], float(net.get("unit", CELL)), rng)
	_street_lanterns(st)
	if map.plan.has("fields"):
		# Rien ne pousse dans les murs avant la marche des champs : au départ, la terre est morte.
		if embellish >= KingdomView.EMB_FIELDS:
			_plan_fields(st, map, island, built_r, rng)
	elif map.radius >= FIELDS_FROM:
		_fields(st, map, island, occ, used, built_r, rng)
	if embellish >= KingdomView.EMB_LAPIS:
		_avenue_trees(st)
	_mesh.mesh = st.commit()
	_set_palms()
	taken.append_array(_claimed)
	var age := Ages.of(embellish)
	if map.radius != _radius or age != rampart.age or map.seed_value != _seed:
		# Il monte du sable quand la cité grandit ou change d'âge ; jamais à l'ouverture de l'appli (une autre carte) ni en
		# revenant d'un aperçu.
		var rises := map.seed_value == _seed and (map.radius > _radius or map.radius == _radius and age > rampart.age)
		_radius = map.radius
		_seed = map.seed_value
		rampart.build(map, island, exits, built_r, age)
		if rises:
			rampart.rise()


# --- Chemins ------------------------------------------------------------------------------------

## Chaque porte (ou le côté d'un atelier qui regarde la place) rejoint la place par le plus court, en
## évitant les bâtiments ; un bout déjà foulé coûte moins : les chemins se rejoignent en rues. On part des
## plus proches de la place, les autres se greffent sur eux.
func _paths(list: Array, map: KingdomMap, occ: Dictionary) -> Dictionary:
	var n := map.radius + 3
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-n, -n, 2 * n + 1, 2 * n + 1)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var c := Vector2i(i, j)
			var r := Vector2(i, j).length() * CELL
			if occ.has(c) or r < Tower.R0 + 0.6:
				grid.set_point_solid(c)
			elif r < KingdomView.PLAZA_R - 0.6:
				grid.set_point_weight_scale(c, 0.5)
			elif not map.in_zone(i, j):
				grid.set_point_weight_scale(c, 3.0)
	var starts: Array = []
	for b: Dictionary in list:
		if b["state"] == "ruin":
			continue
		var d := door_dir(b) if _lives(b["type"]) or b["type"] == "garden" else _toward(b)
		var door := _door_point(b, d)
		# La case devant la porte : parmi celles du côté de la porte, la plus proche du seuil puis de la tour.
		var dm := KingdomMap.dims(b)
		var i0 := int(b["i"])
		var j0 := int(b["j"])
		var cand: Array[Vector2i] = []
		for k in (dm.y if d.x != 0 else dm.x):
			if d.x > 0:
				cand.append(Vector2i(i0 + dm.x, j0 + k))
			elif d.x < 0:
				cand.append(Vector2i(i0 - 1, j0 + k))
			elif d.y > 0:
				cand.append(Vector2i(i0 + k, j0 + dm.y))
			else:
				cand.append(Vector2i(i0 + k, j0 - 1))
		var best := cand[0]
		var best_d := INF
		for e in cand:
			var w := Vector3(e.x * CELL, 0, e.y * CELL)
			var score := w.distance_to(door) + w.length() * 0.01
			if score < best_d:
				best_d = score
				best = e
		if not grid.is_in_boundsv(best) or grid.is_point_solid(best):
			continue
		starts.append([Vector2(door.x, door.z).length(), door, best])
	starts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var used := {}
	var degree := {}
	for s: Array in starts:
		var first: Vector2i = s[2]
		var door: Vector3 = s[1]
		# Quand la place est fermée par un anneau de bâtiments, le chemin s'arrête au plus près d'elle.
		var goal := _plaza_cell(grid, Vector2(door.x, door.z))
		var path := grid.get_id_path(first, goal, true)
		if path.is_empty():
			continue
		var pts: Array[Vector3] = [Vector3(door.x, 0.0, door.z)]
		for k in path.size():
			var c: Vector2i = path[k]
			used[c] = int(used.get(c, 0)) + 1
			if k > 0:
				var p: Vector2i = path[k - 1]
				if not degree.has(c):
					degree[c] = {}
				if not degree.has(p):
					degree[p] = {}
				degree[c][p] = true
				degree[p][c] = true
			var r := Vector2(c).length() * CELL
			if grid.get_point_weight_scale(c) > 0.45 and r >= KingdomView.PLAZA_R - 0.6:
				grid.set_point_weight_scale(c, 0.4)
			# La largeur suit le passage : une rue partagée est plus large qu'un sentier de porte.
			pts.append(Vector3(c.x * CELL, 0.0, c.y * CELL))
			if r < KingdomView.PLAZA_R - 0.3:
				break
		_add_path(pts, used)
	return {"used": used, "degree": degree}


## Les rues du plan (KingdomMap.plan). Les cases réservées ne reçoivent ni champ ni jardin ; les bouts de rue à
## tracer arrivent tout faits, droits, avec leur demi-largeur.
func _plan_paths(map: KingdomMap) -> Dictionary:
	var used := {}
	var degree := {}
	exits.clear()
	for e in map.plan.get("exits", []):
		exits.append(float(e))
	plan_wall_r = map.wall_r() + 0.6
	for c: Array in map.plan.get("cells", []):
		used[Vector2i(int(c[0]), int(c[1]))] = 1
	for e: Array in map.plan.get("edges", []):
		var a := Vector2(e[0], e[1])
		var b := Vector2(e[2], e[3])
		var w := float(e[4])
		segs.append([a, b, w, 0.9])
		_mark_path(a, b, street_w(w) + 0.12)
		# Les coins de rue, au décimètre : deux bouts de rue s'y touchent exactement.
		var ca := Vector2i(roundi(a.x * 10.0), roundi(a.y * 10.0))
		var cb := Vector2i(roundi(b.x * 10.0), roundi(b.y * 10.0))
		if ca != cb:
			if not degree.has(ca):
				degree[ca] = {}
			if not degree.has(cb):
				degree[cb] = {}
			degree[ca][cb] = true
			degree[cb][ca] = true
	return {"used": used, "degree": degree, "unit": 0.1}


## Une case libre de la place, du côté de `from` (vu de la tour) ; sinon celle droit devant, même prise.
func _plaza_cell(grid: AStarGrid2D, from: Vector2) -> Vector2i:
	var dir := from.normalized() if from.length() > 0.01 else Vector2(0, 1)
	for r: float in [KingdomView.PLAZA_R - 1.7, Tower.R0 + 1.2]:
		for k in 24:
			var a := (k / 2 + (k % 2)) * 0.26 * (1.0 if k % 2 == 0 else -1.0)
			var p := dir.rotated(a) * r
			var c := Vector2i(roundi(p.x / CELL), roundi(p.y / CELL))
			if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
				return c
	var p := dir * (KingdomView.PLAZA_R - 1.7)
	return Vector2i(roundi(p.x / CELL), roundi(p.y / CELL))


## Lisse un chemin (Chaikin, deux passes : le seuil reste en place), le coupe au bord de la place et
## l'ajoute à l'usure du sable. y porte la demi-largeur.
func _add_path(cells: Array[Vector3], used: Dictionary) -> void:
	var pts: Array[Vector3] = []
	for p in cells:
		var c := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
		var w := PATH_W + 0.07 * mini(int(used.get(c, 1)) - 1, 3)
		pts.append(Vector3(p.x, w, p.z))
	pts[0].y = PATH_W * 0.85
	for it in 2:
		var out: Array[Vector3] = [pts[0]]
		for k in pts.size() - 1:
			out.append(pts[k].lerp(pts[k + 1], 0.25))
			out.append(pts[k].lerp(pts[k + 1], 0.75))
		out.append(pts[pts.size() - 1])
		pts = out
	var rim := KingdomView.PLAZA_R - 0.35
	for k in pts.size() - 1:
		var a := Vector2(pts[k].x, pts[k].z)
		var e := Vector2(pts[k + 1].x, pts[k + 1].z)
		if a.length() < rim:
			break
		if e.length() < rim:
			# Jusqu'au bord de la place, pas plus : les dalles ne s'usent pas.
			var t := 0.0
			var hi := 1.0
			for it in 12:
				var m := (t + hi) * 0.5
				if a.lerp(e, m).length() > rim:
					t = m
				else:
					hi = m
			e = a.lerp(e, t)
		var w := pts[k].y
		segs.append([a, e, w, 0.85])
		_mark_path(a, e, street_w(w) + 0.12)


func _mark_path(a: Vector2, e: Vector2, w: float) -> void:
	var steps := maxi(int(a.distance_to(e) / (PX * 0.8)), 1)
	var reach := int(ceil(w / PX))
	for s in steps + 1:
		var p := a.lerp(e, float(s) / steps)
		var c := Vector2i(floori(p.x / PX), floori(p.y / PX))
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var q := Vector2((c.x + di + 0.5) * PX, (c.y + dj + 0.5) * PX)
				if q.distance_to(p) <= w:
					_path_px[Vector2i(c.x + di, c.y + dj)] = true


## Les angles des pistes qui sortent de la ville (mêmes règles que les pistes du sable, _trail_map) :
## vers la vue d'accueil, à gauche et vers le fleuve, chacune à l'angle libre le plus proche.
func _exit_angles(built_r: float) -> Array[float]:
	var out: Array[float] = []
	var rects := _rects.map(func(r: Rect2) -> Rect2: return r.grow(0.55))
	var home := atan2(sin(KingdomView.HOME_YAW), cos(KingdomView.HOME_YAW))
	for want: float in [home + 0.35, home - 1.3, home + PI - 0.4]:
		var best := want
		for k in 72:
			var ang := want + (k / 2 + 1) * 0.05 * (1.0 if k % 2 == 0 else -1.0) if k > 0 else want
			var free := true
			for r in range(int(KingdomView.PLAZA_R), int(built_r + 3.0)):
				var q := Vector2(cos(ang), sin(ang)) * r
				for rect: Rect2 in rects:
					if rect.has_point(q):
						free = false
			if free:
				best = ang
				break
		out.append(best)
	return out


## Où passe la piste d'angle `best` à la distance r de la tour (la même ondulation que _trail_map).
static func trail_point(best: float, r: float, built_r: float) -> Vector2:
	var dir := Vector2(cos(best), sin(best))
	var side := Vector2(-dir.y, dir.x)
	var b0 := maxf(built_r, plan_wall_r)
	var planned := plan_wall_r > 0.0
	return dir * r + side * sin(r * 0.17 + best * 3.0) * (3.6 if planned else 1.4) * smoothstep(b0, b0 + (14.0 if planned else 6.0), r)


# --- Réservations -------------------------------------------------------------------------------

## Réserve le rectangle s'il ne touche ni un bâtiment, ni un chemin, ni ce qui est déjà posé.
func _claim(r: Rect2, paths := true) -> bool:
	for o: Rect2 in _rects:
		if o.intersects(r):
			return false
	for o: Rect2 in _claimed:
		if o.intersects(r):
			return false
	if paths:
		for j in range(floori(r.position.y / PX), floori(r.end.y / PX) + 1):
			for i in range(floori(r.position.x / PX), floori(r.end.x / PX) + 1):
				if _path_px.has(Vector2i(i, j)):
					return false
	_claimed.append(r)
	return true


## Le point est-il sur une rue, ou à moins de `gap` mètres d'elle ? (le petit décor du désert)
func walked(p: Vector3, gap: float) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(gap, 0), Vector2(-gap, 0), Vector2(0, gap), Vector2(0, -gap)]:
		if _path_px.has(Vector2i(floori((p.x + o.x) / PX), floori((p.z + o.y) / PX))):
			return true
	return false


static func _box_at(c: Vector3, half: Vector2) -> Rect2:
	return Rect2(c.x - half.x, c.z - half.y, half.x * 2.0, half.y * 2.0)


# --- Devant les maisons -----------------------------------------------------------------------

## Le jardinet devant la porte, sur la case d'en face si elle est libre ; plus riche à chaque échelon :
## une jarre et un pot (maison), deux plates-bandes closes et un petit palmier (brique), un bassin et des
## pots (villa), des pelouses, une fontaine et deux cyprès (palais). Chaque objet renonce s'il gêne.
func _front(st: SurfaceTool, b: Dictionary, occ: Dictionary, rng: RandomNumberGenerator) -> void:
	var d := door_dir(b)
	var f := Vector3(d.x, 0, d.y)
	var s := Vector3(-d.y, 0, d.x)
	var dm := KingdomMap.dims(b)
	var o := _door_point(b, d) + f * 0.1
	var span := (dm.y if d.x != 0 else dm.x) * CELL * 0.5   # demi-largeur de la façade
	# Seules les cases libres d'en face reçoivent quelque chose.
	var free_side := func(side: float) -> bool:
		var p := o + f * 0.6 + s * side * span * 0.5
		var c := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
		return not occ.has(c) and Vector2(p.x, p.z).length() > KingdomView.PLAZA_R + 0.3
	var at := func(side: float, out: float) -> Vector3:
		return o + s * side + f * out
	var turn := atan2(f.x, f.z)
	var id := int(b["id"])
	match String(b["type"]):
		"house":
			for side: float in [1.0, -1.0]:
				if not free_side.call(side):
					continue
				var p: Vector3 = at.call(side * 0.62, 0.28)
				if (id + int(side > 0)) % 2 == 0:
					if _claim(_box_at(p, Vector2(0.2, 0.2))):
						_jar(st, p)
				elif _claim(_box_at(p, Vector2(0.2, 0.2))):
					_pot(st, p, 1.0, rng)
		"brickHouse":
			for side: float in [1.0, -1.0]:
				if not free_side.call(side):
					continue
				var c: Vector3 = at.call(side * 0.78, 0.45)
				if _claim(_box_at(c, Vector2(0.34, 0.38) if d.x == 0 else Vector2(0.38, 0.34))):
					_bed(st, c, Vector2(0.6, 0.66), turn, rng, 3)
					_muret(st, at.call(side * 0.42, 0.86), at.call(side * 1.12, 0.86), 0.28)
					if (id + int(side > 0)) % 2 == 0:
						_add_palm(c + Vector3(0, 0.12, 0), 0.38, rng)
		"villa":
			for side: float in [1.0, -1.0]:
				if not free_side.call(side):
					continue
				var pool_side := 1.0 if id % 2 == 0 else -1.0
				var c: Vector3 = at.call(side * 1.45, 0.5)
				var half := Vector2(0.9, 0.42) if d.x == 0 else Vector2(0.42, 0.9)
				if not _claim(_box_at(c, half)):
					continue
				if side == pool_side:
					_pool(st, c, Vector2(1.7, 0.74), turn)
				else:
					_bed(st, c, Vector2(1.6, 0.6), turn, rng, 5)
				var pot: Vector3 = at.call(side * 0.48, 0.16)
				if _claim(_box_at(pot, Vector2(0.17, 0.17))):
					_pot(st, pot, 1.15, rng)
		"palace":
			for side: float in [1.0, -1.0]:
				if not free_side.call(side):
					continue
				var c: Vector3 = at.call(side * 1.3, 0.5)
				var half := Vector2(0.85, 0.44) if d.x == 0 else Vector2(0.44, 0.85)
				if not _claim(_box_at(c, half)):
					continue
				_lawn(st, c, Vector2(1.6, 0.76), turn)
				if side > 0:
					_fountain(st, c + s * 0.1)
				else:
					_bed(st, c + Vector3(0, 0.0, 0), Vector2(0.7, 0.4), turn, rng, 3)
				var cy: Vector3 = at.call(side * 2.25, 0.42)
				if _claim(_box_at(cy, Vector2(0.24, 0.24))):
					_cypress(st, cy, 1.9)


# --- Le cachet de chaque maison ---------------------------------------------------------------

## Ce qui distingue une maison de sa voisine, posé dans le repère de son modèle (porte sur +z, mesuré
## dans Blender) : dans la cour de la maison de terre une jarre et un pot, sur son toit selon l'id un
## auvent, des jarres ou un tapis qui sèche ; sur la terrasse de la maison de brique, des pots et un
## auvent ; dans le patio de la villa, un bassin. Les toiles prennent la peinture de la maison.
func _details(st: SurfaceTool, b: Dictionary, xf: Transform3D, rng: RandomNumberGenerator) -> void:
	var id := int(b["id"])
	# La toile écrue du kit, à peine teintée de la peinture de la maison.
	var cloth := Geo.col("#dcc9a3").lerp(Geo.col(PAINTS[paint_of(b)]), 0.4)
	var turn := atan2(xf.basis.z.x, xf.basis.z.z)
	var at := func(x: float, y: float, z: float) -> Vector3:
		return xf * Vector3(x, y, z)
	var roof := posmod(id * 7 + 3, 4)
	if int(KingdomView.variant(b)["model"]) > 0:
		roof = -1   # une variante a déjà son toit
	match String(b["type"]):
		"house":
			_jar(st, at.call(-0.54, 0.0, 0.72))
			_pot(st, at.call(0.54, 0.0, 0.44), 0.9, rng)
			var r0: Vector3 = at.call(0.1, 1.39, -0.45)
			match roof:
				1:
					_canopy(st, r0, Vector2(1.0, 0.66), turn, cloth)
				2:
					_jar(st, at.call(-0.46, 1.39, -0.68))
					_jar(st, at.call(-0.08, 1.39, -0.72))
				3:
					Geo.box(st, r0 + Vector3(0, 0.015, 0), Vector3(0.8, 0.03, 0.5), cloth, 0.0, turn)
		"brickHouse":
			# La chambre du toit et son auvent sont dans le modèle.
			_jar(st, at.call(0.54, 0.0, 0.72))
			_pot(st, at.call(-0.54, 0.0, 0.44), 0.9, rng)
			if roof % 2 == 1:
				_pot(st, at.call(0.34, 1.39, -0.08), 0.8, rng)
		"villa":
			# Le bassin est dans le modèle ; le palmier de la cour est celui de la ville.
			_add_palm(at.call(-1.08, 0.0, 1.2), 0.56, rng)
			_pot(st, at.call(-0.52, 0.0, 0.5), 1.1, rng)
			match roof:
				0:
					Geo.box(st, at.call(0.6, 2.475, -0.7), Vector3(1.3, 0.03, 0.8), cloth, 0.0, turn)
				2:
					for x in [-1.2, -0.85]:
						_jar(st, at.call(x, 2.46, -1.5 - x * 0.1))
				_:
					_canopy(st, at.call(-0.75, 2.46, -1.0), Vector2(1.5, 1.1), turn, cloth)
		"palace":
			# Une grande cité compte des dizaines de palais : la cour et le toit changent de l'un à l'autre.
			match posmod(id * 5 + id / 4, 4):
				0:
					_fountain(st, at.call(0.98, 0.0, 1.1))
					_pot(st, at.call(-1.3, 0.0, 0.6), 1.1, rng)
				1:
					_add_palm(at.call(-1.05, 0.0, 1.15), 0.56, rng)
					_bed(st, at.call(1.2, 0.0, 1.05), Vector2(0.6, 1.2), turn, rng, 3)
				2:
					for x in [-1.3, 1.3]:
						_cypress(st, at.call(x, 0.0, 1.45), 1.5)
				3:
					for x in [-1.2, 1.2]:
						_bed(st, at.call(x, 0.0, 1.05), Vector2(0.6, 1.2), turn, rng, 3)
			match roof:
				0:
					Geo.box(st, at.call(0.8, 2.475, -0.75), Vector3(1.2, 0.03, 0.8), cloth, 0.0, turn)
				2:
					for x in [0.35, 0.8, 1.25]:
						_pot(st, at.call(x, 2.46, -0.12), 1.0, rng)
				_:
					_canopy(st, at.call(0.75, 2.46, -1.1), Vector2(1.4, 1.1), turn, cloth)


## Une toile tendue sur quatre perches, un peu inclinée vers l'avant.
static func _canopy(st: SurfaceTool, base: Vector3, size: Vector2, turn: float, cloth: Color) -> void:
	var b := Basis(Vector3.UP, turn)
	var h := 0.55
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p := base + b * Vector3(c.x * size.x * 0.46, 0, c.y * size.y * 0.46)
		Geo.box(st, p + Vector3(0, (h - 0.06 * c.y) * 0.5, 0), Vector3(0.04, h - 0.06 * c.y, 0.04), Geo.col(WOOD))
	Geo.box(st, base + Vector3(0, h - 0.02, 0), Vector3(size.x, 0.04, size.y), cloth, 0.0, turn)


# --- Îlots ---------------------------------------------------------------------------------------

const CLAY := "#dcbf9d"

## Deux maisons voisines qui regardent la même rue se tiennent. Un mur d'argile ferme le passage entre
## elles, au ras de leurs façades, et leurs cours se rejoignent par un muret : la rangée se lit comme un îlot.
func _block_walls(st: SurfaceTool, list: Array, occ: Dictionary) -> void:
	for b: Dictionary in list:
		if b["state"] != "built" or not (b["type"] in ["house", "brickHouse"]) or KingdomView.hurt_level(b) > 0:
			continue
		var d := door_dir(b)
		var s := Vector2i(-d.y, d.x)
		var o := Vector2i(int(b["i"]), int(b["j"])) + s
		if not occ.has(o):
			continue
		var n: Dictionary = occ[o]
		if n["state"] != "built" or not (n["type"] in ["house", "brickHouse"]) or door_dir(n) != d or KingdomView.hurt_level(n) > 0:
			continue
		var c := (KingdomMap.cell_center(int(b["i"]), int(b["j"])) + KingdomMap.cell_center(o.x, o.y)) * 0.5
		var f := Vector3(d.x, 0, d.y)
		var turn := atan2(f.x, f.z)
		var clay := Geo.col(CLAY)
		# Entre les deux cubes, au ras des façades : un mur plus bas que les toits, son chaperon plus clair.
		Geo.box(st, c + f * 0.14 + Vector3(0, 0.5, 0), Vector3(0.78, 1.0, 0.15), clay, 0.03, turn, clay.lightened(0.08))
		# Les deux cours se rejoignent.
		Geo.box(st, c + f * 1.0 + Vector3(0, 0.19, 0), Vector3(0.78, 0.46, 0.15), clay, 0.03, turn, clay.lightened(0.08))


# --- Trous et carrefours ----------------------------------------------------------------------

## Une case libre presque entourée de bâtiments (trois côtés sur quatre) devient un jardin clos.
func _holes(st: SurfaceTool, map: KingdomMap, occ: Dictionary, used: Dictionary, rng: RandomNumberGenerator) -> void:
	var r := map.radius
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var c := Vector2i(i, j)
			if occ.has(c) or used.has(c) or not map.in_zone(i, j):
				continue
			if Vector2(c).length() * CELL < KingdomView.PLAZA_R + 1.0:
				continue
			var around := 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				around += int(occ.has(c + d))
			if around < 3:
				continue
			var at := Vector3(i * CELL, 0, j * CELL)
			if not _claim(_box_at(at, Vector2(1.0, 1.0))):
				continue
			_enclosed_garden(st, at, rng)
			_add_palm(at, 0.5, rng)


## Un palmier au coin des rues qui se croisent. `degree` : chaque coin et ses voisins, en pas de `unit` mètres.
func _junction_palms(degree: Dictionary, unit: float, rng: RandomNumberGenerator) -> void:
	for c: Vector2i in degree:
		if _palm_xf.size() >= PALM_MAX:
			return
		if (degree[c] as Dictionary).size() < 3 or Vector2(c).length() * unit < KingdomView.PLAZA_R + 1.5:
			continue
		for corner: Vector2 in [Vector2(0.85, 0.85), Vector2(-0.85, 0.85), Vector2(0.85, -0.85), Vector2(-0.85, -0.85)]:
			var p := Vector3(c.x * unit + corner.x, 0, c.y * unit + corner.y)
			if _claim(_box_at(p, Vector2(0.3, 0.3))):
				_add_palm(p, rng.randf_range(0.5, 0.62), rng)
				break


## Une lanterne tous les LANTERN_STEP mètres le long des chemins, d'un côté puis de l'autre.
func _street_lanterns(st: SurfaceTool) -> void:
	var walked := LANTERN_STEP * 0.6
	var flip := 1.0
	for sg: Array in segs:
		var a: Vector2 = sg[0]
		var e: Vector2 = sg[1]
		var len := a.distance_to(e)
		if len < 0.01:
			continue
		var dir := (e - a) / len
		var t := 0.0
		while t + LANTERN_STEP - walked <= len:
			t += LANTERN_STEP - walked
			walked = 0.0
			if lanterns.size() >= LANTERN_MAX:
				return
			var q := a + dir * t + Vector2(-dir.y, dir.x) * flip * (street_w(float(sg[2])) + 0.32)
			flip = -flip
			var p := Vector3(q.x, 0, q.y)
			if q.length() < KingdomView.PLAZA_R + 0.6:
				continue
			var near := false
			for l in lanterns:
				near = near or Vector2(l.x, l.z).distance_to(q) < 2.6
			if near or not _claim(_box_at(p, Vector2(0.12, 0.12))):
				continue
			if embellish >= KingdomView.EMB_LAPIS:
				_brazier(st, p)
				lanterns.append(p + Vector3(0, 0.82, 0))
			else:
				_lantern(st, p)
				lanterns.append(p + Vector3(0, 0.84, 0))
		walked += len - t


# --- Embellissements ----------------------------------------------------------------------------

## La demi-largeur pavée d'une rue de demi-largeur w : plus large une fois les avenues venues.
func street_w(w: float) -> float:
	return w * (AVENUE_WIDEN if embellish >= KingdomView.EMB_LAPIS else 1.0)


## Les pistes de sortie, du bord de la place jusqu'aux portes du rempart (un peu au-delà, sous la porte) :
## dans les murs, ce sont des rues comme les autres, pavées avec elles.
func _exit_avenues(map: KingdomMap, built_r: float) -> void:
	var r_wall := map.wall_r() + 0.4
	for e in exits:
		var prev := trail_point(e, KingdomView.PLAZA_R - 0.35, built_r)
		var r := KingdomView.PLAZA_R - 0.35
		while r < r_wall:
			r = minf(r + 1.0, r_wall)
			var q := trail_point(e, r, built_r)
			avenues.append([prev, q, EXIT_W, 1.0])
			_mark_path(prev, q, street_w(EXIT_W) + 0.12)
			prev = q


## La fontaine (EMB_COPPER), là où la vue d'accueil la voit : sur la place devant la porte de la tour ; si
## des bâtiments la couvrent (une ville dense entoure la place), la place libre la plus proche de l'entrée de
## la grande rue, du côté de la vue d'accueil : un petit square, hors des rues.
func _plaza_fountain(st: SurfaceTool, map: KingdomMap, built_r: float) -> void:
	var main: float = exits[0] if exits.size() > 0 else PI * 0.5 - KingdomView.HOME_YAW
	for k in 7:
		var a := main + (k / 2 + (k % 2)) * 0.26 * (1.0 if k % 2 == 0 else -1.0)
		if _try_fountain(st, Vector3(cos(a), 0, sin(a)) * FOUNTAIN_R, main):
			return
	# Les places libres de la zone, de la plus proche de l'entrée de la grande rue à la plus loin.
	var r_max := map.wall_r() - 1.9
	var aim := trail_point(main, KingdomView.PLAZA_R + 2.5, built_r)
	var spots: Array[Vector2] = []
	var n := int(r_max / 0.5)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var q := Vector2(i, j) * 0.5
			var d := q.length()
			if d > KingdomView.PLAZA_R + 1.2 and d < r_max and q.dot(aim) > 0.0:
				spots.append(q)
	spots.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.distance_squared_to(aim) < v.distance_squared_to(aim))
	for q in spots:
		if _try_fountain(st, Vector3(q.x, 0, q.y), main):
			return


func _try_fountain(st: SurfaceTool, c: Vector3, main: float) -> bool:
	var age := Ages.of(embellish)
	var half: float = Ages.POOL[age] + 0.1
	if not _claim(_box_at(c, Vector2(half, half)), Vector2(c.x, c.z).length() > KingdomView.PLAZA_R):
		return false
	Ages.fountain(st, c, -main, age)
	fountain = c
	return true


## Le point est-il dans la fontaine, ou à moins de `gap` mètres d'elle ? (les passants de la place en font le tour)
func in_fountain(x: float, z: float, gap: float) -> bool:
	return fountain != Vector3.INF and Vector2(x - fountain.x, z - fountain.z).length() < float(Ages.POOL[Ages.of(embellish)]) + gap


## Un brasero de rue (EMB_LAPIS) : un socle de pierre carré, une coupe, une braise qui s'allume la nuit.
static func _brazier(st: SurfaceTool, p: Vector3) -> void:
	var stone := Geo.col(STONE).darkened(0.06)
	Geo.box(st, p + Vector3(0, 0.27, 0), Vector3(0.26, 0.54, 0.26), stone, 0.03, 0.0, Geo.col(STONE))
	Geo.box(st, p + Vector3(0, 0.05, 0), Vector3(0.34, 0.1, 0.34), stone.darkened(0.05), 0.02)
	Geo.cylinder(st, p + Vector3(0, 0.54, 0), 0.08, 0.2, 0.16, 10, Geo.col("#8f6f55"), true, false, Geo.lamp("#ffc070", 0.0))
	# Une petite flamme qu'on voit aussi de jour (la maquette en a) ; la nuit, elle s'allume avec la braise.
	Geo.cylinder(st, p + Vector3(0, 0.69, 0), 0.1, 0.0, 0.22, 6, Geo.lamp("#f2a65a", 0.0), false)


## Les avenues (EMB_LAPIS) : un cyprès de chaque côté des rues, à pas réguliers, hors de la place.
func _avenue_trees(st: SurfaceTool) -> void:
	var count := 0
	for sg: Array in segs + avenues:
		var a: Vector2 = sg[0]
		var e: Vector2 = sg[1]
		var len := a.distance_to(e)
		if len < 0.01:
			continue
		var dir := (e - a) / len
		var side := Vector2(-dir.y, dir.x) * (street_w(float(sg[2])) + 0.62)
		var t := fposmod(-a.dot(dir), CYPRESS_STEP)   # le pas suit la rue, pas le segment : les rangs restent réguliers
		while t <= len:
			var q := a + dir * t
			t += CYPRESS_STEP
			if q.length() < KingdomView.PLAZA_R + 1.0:
				continue
			for s: float in [1.0, -1.0]:
				var at := q + side * s
				var p := Vector3(at.x, 0, at.y)
				var near := false
				for l in lanterns:
					near = near or Vector2(l.x, l.z).distance_to(at) < 0.8
				# _claim garde aussi les rues (_path_px) : pas de cyprès sur une autre rue.
				if near or not _claim(_box_at(p, Vector2(0.26, 0.26))):
					continue
				_cypress(st, p, 1.6)
				count += 1
				if count >= CYPRESS_MAX:
					return


# --- Champs ---------------------------------------------------------------------------------------

## Entre la ville et le rempart, à partir de la Ville : des champs en lanières et quelques palmeraies.
## Sur les cases libres le long du rempart (FIELD_BAND), à un pas des maisons : on bâtit dessus, le champ
## s'en va. Pas sur une piste, loin du fleuve.
func _fields(st: SurfaceTool, map: KingdomMap, island, occ: Dictionary, used: Dictionary, built_r: float, rng: RandomNumberGenerator) -> void:
	var r := map.radius
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var c := Vector2i(i, j)
			if occ.has(c) or used.has(c) or not map.in_zone(i, j):
				continue
			var at := Vector3(i * CELL, 0, j * CELL)
			var q := Vector2(at.x, at.z)
			if q.length() < KingdomView.PLAZA_R + CELL or q.length() < (map.radius - FIELD_BAND + 0.5) * CELL:
				continue
			# Un pas de sable entre la ville et les champs : aucune maison dans les huit cases autour.
			var near := false
			for dj in range(-1, 2):
				for di in range(-1, 2):
					near = near or occ.has(c + Vector2i(di, dj))
			if near:
				continue
			if absf(map.river_offset(at)) < island.river_half(at) + 2.5:
				continue
			var on_trail := false
			for e in exits:
				on_trail = on_trail or trail_point(e, q.length(), built_r).distance_to(q) < 2.4
			if on_trail or not _claim(_box_at(at, Vector2(1.2, 1.2))):
				continue
			# Les champs vont par parcelles de deux cases sur deux : même culture, mêmes sillons.
			var plot := absi((floori(i / 2.0) * 73856093) ^ (floori(j / 2.0) * 19349663))
			if plot % 7 == 0:
				_grove(at, rng)
			else:
				_field(st, at, plot % 2 == 0, CROP[(plot / 7) % CROP.size()], rng)


## Les champs que donne le plan, sur le sol libre au bord du rempart (x, z, lacet, lot de culture, côté).
func _plan_fields(st: SurfaceTool, map: KingdomMap, island, built_r: float, rng: RandomNumberGenerator) -> void:
	for f: Array in map.plan.get("fields", []):
		var at := Vector3(float(f[0]), 0, float(f[1]))
		var q := Vector2(at.x, at.z)
		if absf(map.river_offset(at)) < island.river_half(at) + 2.5:
			continue
		var on_trail := false
		for e in exits:
			on_trail = on_trail or trail_point(e, q.length(), built_r).distance_to(q) < 2.4
		# Un peu moins que le carré : deux carrés voisins d'un champ en biais ne se gênent pas.
		if on_trail or not _claim(_box_at(at, Vector2(0.8, 0.8))):
			continue
		var plot := int(f[3])
		var turn := float(f[2])
		var w := float(f[4])
		if plot % 7 == 0:
			_grove(at, rng)
			continue
		var basis := Basis(Vector3.UP, turn)
		Geo.box(st, at + Vector3(0, 0.01, 0), Vector3(w, 0.02, w), Geo.col(FIELD_SOIL), 0.0, turn)
		var rows := 5
		for k in rows:
			var tone := Geo.col(CROP[(plot / 7) % CROP.size()]).darkened(rng.randf_range(0.0, 0.05))
			var off := (k - (rows - 1) * 0.5) * w / rows
			if plot % 2 == 0:
				Geo.box(st, at + basis * Vector3(0, 0.06, off), Vector3(w - 0.06, 0.1, 0.3), tone, 0.04, turn)
			else:
				Geo.box(st, at + basis * Vector3(off, 0.06, 0), Vector3(0.3, 0.1, w - 0.06), tone, 0.04, turn)


func _field(st: SurfaceTool, at: Vector3, along_x: bool, crop: String, rng: RandomNumberGenerator) -> void:
	Geo.box(st, at + Vector3(0, 0.01, 0), Vector3(2.5, 0.02, 2.5), Geo.col(FIELD_SOIL))
	var rows := 5
	for k in rows:
		var off := (k - (rows - 1) * 0.5) * 0.5
		var tone := Geo.col(crop).darkened(rng.randf_range(0.0, 0.05))
		var p := at + (Vector3(0, 0.06, off) if along_x else Vector3(off, 0.06, 0))
		Geo.box(st, p, Vector3(2.44, 0.1, 0.3) if along_x else Vector3(0.3, 0.1, 2.44), tone, 0.04)


## Trois palmiers à même le sable, comme ceux du fleuve : une parcelle de terre dessous se voyait comme un
## carré d'une autre couleur.
func _grove(at: Vector3, rng: RandomNumberGenerator) -> void:
	for k in 3:
		var a := TAU * k / 3.0 + rng.randf() * 0.8
		_add_palm(at + Vector3(cos(a), 0, sin(a)) * 0.62, rng.randf_range(0.62, 0.78), rng)


# --- Petites pièces -----------------------------------------------------------------------------

func _add_palm(p: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	if _palm == null or _palm_xf.size() >= PALM_MAX * 3:
		return
	_palm_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), p))


func _set_palms() -> void:
	if _palms:
		_palms.queue_free()
		_palms = null
	if _palm_xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _palm
	mm.instance_count = _palm_xf.size()
	for n in _palm_xf.size():
		mm.set_instance_transform(n, _palm_xf[n])
		mm.set_instance_color(n, Color.WHITE)
		mm.set_instance_custom_data(n, Color(fposmod(n * 0.618, 1.0), 0, 0, 0))
	_palms = MultiMeshInstance3D.new()
	_palms.multimesh = mm
	_palms.material_override = null if Models.is_model(_palm) else _mat
	_palms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_palms)


static func _pot(st: SurfaceTool, p: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	Geo.cylinder(st, p, 0.1 * s, 0.14 * s, 0.22 * s, 8, Geo.col(POT), true, false, Geo.col(SOIL))
	Geo.sphere(st, p + Vector3(0, 0.3 * s, 0), 0.15 * s, 4, 7, Geo.col(LEAF[rng.randi() % LEAF.size()]))
	if rng.randf() < 0.6:
		Geo.sphere(st, p + Vector3(0.05, 0.42, 0.04) * s, 0.05 * s, 3, 5, Geo.col(FLOWER[rng.randi() % FLOWER.size()]))


static func _jar(st: SurfaceTool, p: Vector3) -> void:
	var c := Geo.col(POT)
	Geo.cylinder(st, p, 0.1, 0.18, 0.2, 9, c, false)
	Geo.cylinder(st, p + Vector3(0, 0.2, 0), 0.18, 0.08, 0.2, 9, c, false)
	Geo.cylinder(st, p + Vector3(0, 0.4, 0), 0.07, 0.085, 0.08, 9, c.darkened(0.08), true, false, Geo.col("#5e4a3c"))


static func _bed(st: SurfaceTool, c: Vector3, size: Vector2, turn: float, rng: RandomNumberGenerator, plants: int) -> void:
	Geo.box(st, c + Vector3(0, 0.07, 0), Vector3(size.x, 0.14, size.y), Geo.col(MUD), 0.03, turn, Geo.col(SOIL))
	var basis := Basis(Vector3.UP, turn)
	for k in plants:
		var off := Vector3(lerpf(-0.36, 0.36, (k + 0.5) / plants) * size.x + rng.randf_range(-0.04, 0.04), 0, rng.randf_range(-0.18, 0.18) * size.y)
		var p := c + basis * off + Vector3(0, 0.14, 0)
		var r := rng.randf_range(0.11, 0.16) * minf(size.y / 0.6, 1.2)
		Geo.sphere(st, p, r, 4, 7, Geo.col(LEAF[rng.randi() % LEAF.size()]), true)
		if rng.randf() < 0.55:
			Geo.sphere(st, p + Vector3(rng.randf_range(-0.05, 0.05), r * 0.85, rng.randf_range(-0.05, 0.05)), 0.045, 3, 5, Geo.col(FLOWER[rng.randi() % FLOWER.size()]))


static func _muret(st: SurfaceTool, a: Vector3, b: Vector3, h: float) -> void:
	var d := b - a
	Geo.box(st, (a + b) * 0.5 + Vector3(0, h * 0.5, 0), Vector3(d.length(), h, 0.14), Geo.col(MUD), 0.03, -atan2(d.z, d.x), Geo.col(MUD_TOP))


static func _pool(st: SurfaceTool, c: Vector3, size: Vector2, turn: float) -> void:
	Geo.box(st, c + Vector3(0, 0.08, 0), Vector3(size.x, 0.16, size.y), Geo.col(STONE), 0.03, turn)
	Geo.box(st, c + Vector3(0, 0.15, 0), Vector3(size.x - 0.22, 0.02, size.y - 0.22), Geo.col(WATER), 0.0, turn)


static func _lawn(st: SurfaceTool, c: Vector3, size: Vector2, turn: float) -> void:
	Geo.box(st, c + Vector3(0, 0.05, 0), Vector3(size.x, 0.1, size.y), Geo.col(STONE), 0.02, turn, Geo.col("#a8ad83"))


static func _fountain(st: SurfaceTool, c: Vector3) -> void:
	var stone := Geo.col(STONE)
	Geo.cylinder(st, c + Vector3(0, 0.08, 0), 0.36, 0.36, 0.16, 12, stone, true, false, Geo.col(WATER))
	Geo.cylinder(st, c + Vector3(0, 0.24, 0), 0.06, 0.05, 0.36, 6, stone)
	Geo.cylinder(st, c + Vector3(0, 0.58, 0), 0.08, 0.17, 0.07, 10, stone, true, false, Geo.col(WATER))


static func _cypress(st: SurfaceTool, p: Vector3, h: float) -> void:
	var c := Geo.col(CYPRESS)
	Geo.cylinder(st, p, 0.05, 0.05, 0.16, 5, Geo.col(WOOD), false)
	Geo.cylinder(st, p + Vector3(0, 0.14, 0), 0.17, 0.24, h * 0.3, 8, c, false)
	Geo.cylinder(st, p + Vector3(0, 0.14 + h * 0.3, 0), 0.24, 0.0, h * 0.7, 8, c.lightened(0.04))


## Une borne de terre crue, une lanterne posée dessus : de jour, elle est de la couleur des murs.
static func _lantern(st: SurfaceTool, p: Vector3) -> void:
	Geo.box(st, p + Vector3(0, 0.36, 0), Vector3(0.24, 0.72, 0.24), Geo.col(MUD), 0.04, 0.0, Geo.col(MUD_TOP))
	Geo.box(st, p + Vector3(0, 0.83, 0), Vector3(0.15, 0.2, 0.15), Geo.lamp(LAMP, 0.0))
	Geo.box(st, p + Vector3(0, 0.95, 0), Vector3(0.2, 0.05, 0.2), Geo.col(WOOD))


## Un jardin clos dans une case : muret bas, deux plates-bandes de part et d'autre d'une allée.
static func _enclosed_garden(st: SurfaceTool, at: Vector3, rng: RandomNumberGenerator) -> void:
	var h := 0.3
	for side in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var t := Vector3(-side.z, 0, side.x)
		_muret(st, at + side * 0.95 - t * 0.95, at + side * 0.95 + t * 0.95, h)
	Geo.box(st, at + Vector3(0, 0.015, 0), Vector3(1.8, 0.03, 1.8), Geo.col("#d8c3a0"), 0.05)
	_bed(st, at + Vector3(-0.5, 0, 0.4), Vector2(0.6, 0.7), 0.0, rng, 3)
	_bed(st, at + Vector3(0.5, 0, 0.4), Vector2(0.6, 0.7), 0.0, rng, 3)


## Le jardin qu'on pose depuis Bâtir (une case) : clos de murets avec sa porte sur +z, quatre
## plates-bandes autour d'un petit bassin, à la persane. Le palmier est ajouté par rebuild.
static func garden_mesh() -> ArrayMesh:
	var st := Geo.begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var h := 0.36
	var e := 1.02
	_muret(st, Vector3(-e, 0, -e), Vector3(e, 0, -e), h)
	_muret(st, Vector3(-e, 0, -e), Vector3(-e, 0, e), h)
	_muret(st, Vector3(e, 0, -e), Vector3(e, 0, e), h)
	_muret(st, Vector3(-e, 0, e), Vector3(-0.32, 0, e), h)
	_muret(st, Vector3(0.32, 0, e), Vector3(e, 0, e), h)
	for x in [-0.32, 0.32]:
		Geo.box(st, Vector3(x, 0.26, e), Vector3(0.2, 0.52, 0.2), Geo.col(MUD), 0.03, 0.0, Geo.col(MUD_TOP))
	Geo.box(st, Vector3(0, 0.015, 0), Vector3(2.0, 0.03, 2.0), Geo.col(STONE), 0.05)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var c := Vector3(q.x * 0.56, 0, q.y * 0.56)
		_bed(st, c, Vector2(0.56, 0.56), 0.0, rng, 1 if q == Vector2(-1, -1) else 3)
	_fountain(st, Vector3.ZERO)
	return st.commit()
