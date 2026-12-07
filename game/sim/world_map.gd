class_name WorldMap
extends RefCounted
## La carte : une grille de 30 x 30 cases générée au hasard (fleuve, argile, bitume, rocaille),
## les parcelles ouvertes et les cases occupées. Aucune dépendance à l'affichage.

const TOWER_ID := -2

var seed_value := 0
var terrain := PackedByteArray()   ## un Defs.T par case
var occ := PackedInt32Array()      ## id du bâtiment sur la case, -1 si libre, TOWER_ID pour la tour
var parcels := {}                  ## Vector2i -> true pour chaque parcelle ouverte

# Ruisseau : une ligne qui serpente un peu, de l'arrière de l'île jusqu'au bord avant, où il tombe
# en cascade. Dans la vue d'accueil, il longe la tour sur sa droite (comme sur la maquette « île »).
const CREEK_HALF := 1.3    ## demi-largeur de l'eau, en mètres
const BUILD_R0 := 11.5     ## rayon de la zone constructible au départ (4 parcelles), en mètres
const HOME_YAW := 0.62     ## angle de la caméra d'accueil (GameCamera.yaw), qui oriente le ruisseau
var r_p0 := Vector2.ZERO   ## un point de la ligne médiane
var r_dir := Vector2.DOWN  ## sa direction, vers l'avant de la vue d'accueil
var r_n := Vector2.RIGHT   ## sa normale (côté tour : écart positif)
var r_a := 0.7             ## les méandres : amplitude, fréquence, phase
var r_f := 0.14
var r_ph := 0.0


func generate(p_seed: int) -> void:
	seed_value = p_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	# Vers le spectateur, en biais vers la gauche ; à 8 m environ de l'axe de la tour, sur sa droite.
	var toward := Vector2(sin(HOME_YAW), cos(HOME_YAW))
	var right := Vector2(cos(HOME_YAW), -sin(HOME_YAW))
	r_dir = (toward - right * rng.randf_range(0.3, 0.5)).normalized()
	r_n = Vector2(-r_dir.y, r_dir.x)
	r_p0 = right * rng.randf_range(8.8, 9.4)
	r_a = rng.randf_range(0.5, 0.9)
	r_f = rng.randf_range(0.12, 0.17)
	r_ph = rng.randf() * TAU
	rng.randf()

	terrain.resize(Defs.N * Defs.N)
	terrain.fill(Defs.T.PLAIN)
	occ.resize(Defs.N * Defs.N)
	occ.fill(-1)
	for j in Defs.N:
		for i in Defs.N:
			if absf(river_offset(cell_center(i, j))) < CREEK_HALF + 0.4:
				terrain[idx(i, j)] = Defs.T.RIVER
	for j in range(Defs.CENTER - Defs.TOWER_HALF, Defs.CENTER + Defs.TOWER_HALF + 1):
		for i in range(Defs.CENTER - Defs.TOWER_HALF, Defs.CENTER + Defs.TOWER_HALF + 1):
			occ[idx(i, j)] = TOWER_ID

	# Gisements : un de chaque dans la zone de départ, les autres plus loin.
	_patch(rng, Defs.T.BITUMEN, true, 4)
	_patch(rng, Defs.T.BITUMEN, false, 4)
	_patch(rng, Defs.T.BITUMEN, false, 3)
	_patch(rng, Defs.T.ROCK, true, 4)
	_patch(rng, Defs.T.ROCK, false, 5)
	_patch(rng, Defs.T.ROCK, false, 4)
	_patch(rng, Defs.T.CLAY, true, 7)
	_patch(rng, Defs.T.CLAY, false, 9)
	_patch(rng, Defs.T.CLAY, false, 8)

	parcels.clear()
	for pj in [1, 2]:
		for pi in [1, 2]:
			parcels[Vector2i(pi, pj)] = true


## Pose une tache de terrain de `size` cases, dans la zone de départ ou au-dehors.
func _patch(rng: RandomNumberGenerator, kind: int, in_start: bool, size: int) -> void:
	for attempt in 200:
		var i := rng.randi_range(1, Defs.N - 2)
		var j := rng.randi_range(1, Defs.N - 2)
		if in_start != _in_start(i, j):
			continue
		if not _free_for_patch(i, j):
			continue
		if in_start and absi(i - Defs.CENTER) + absi(j - Defs.CENTER) < 5:
			continue
		var cells: Array[Vector2i] = [Vector2i(i, j)]
		var tries := 0
		while cells.size() < size and tries < 40:
			tries += 1
			var base: Vector2i = cells[rng.randi() % cells.size()]
			var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			var c: Vector2i = base + dirs[rng.randi() % 4]
			if inside(c.x, c.y) and not cells.has(c) and _free_for_patch(c.x, c.y) and (_in_start(c.x, c.y) == in_start):
				cells.append(c)
		for c in cells:
			terrain[idx(c.x, c.y)] = kind
		return


func _free_for_patch(i: int, j: int) -> bool:
	return terrain[idx(i, j)] == Defs.T.PLAIN and occ[idx(i, j)] == -1 and not is_bank_cell(i, j)


func _in_start(i: int, j: int) -> bool:
	return i >= Defs.START_MIN and i <= Defs.START_MAX and j >= Defs.START_MIN and j <= Defs.START_MAX


# --- Coordonnées -----------------------------------------------------------------------

static func idx(i: int, j: int) -> int:
	return j * Defs.N + i


static func inside(i: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < Defs.N and j < Defs.N


static func cell_center(i: int, j: int) -> Vector3:
	return Vector3((i - Defs.CENTER) * Defs.CELL, 0, (j - Defs.CENTER) * Defs.CELL)


static func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / Defs.CELL + Defs.CENTER + 0.5), floori(p.z / Defs.CELL + Defs.CENTER + 0.5))


## Case d'origine (coin bas) d'un bâtiment de côté `size` posé au plus près du point `p`.
static func origin_for(p: Vector3, size: int) -> Vector2i:
	var h := (size - 1) * 0.5
	return Vector2i(floori(p.x / Defs.CELL + Defs.CENTER - h + 0.5), floori(p.z / Defs.CELL + Defs.CENTER - h + 0.5))


## Centre d'un bâtiment de côté `size` dont l'origine est (i, j).
static func footprint_center(i: int, j: int, size: int) -> Vector3:
	var h := (size - 1) * 0.5
	return Vector3((i + h - Defs.CENTER) * Defs.CELL, 0, (j + h - Defs.CENTER) * Defs.CELL)


static func parcel_of(i: int, j: int) -> Vector2i:
	return Vector2i(floori(float(i - Defs.PARCEL_ORIGIN) / Defs.PARCEL), floori(float(j - Defs.PARCEL_ORIGIN) / Defs.PARCEL))


## Cases d'une parcelle (bornées à la carte).
static func parcel_rect(p: Vector2i) -> Rect2i:
	var i0 := maxi(Defs.PARCEL_ORIGIN + p.x * Defs.PARCEL, 0)
	var j0 := maxi(Defs.PARCEL_ORIGIN + p.y * Defs.PARCEL, 0)
	var i1 := mini(Defs.PARCEL_ORIGIN + (p.x + 1) * Defs.PARCEL, Defs.N)
	var j1 := mini(Defs.PARCEL_ORIGIN + (p.y + 1) * Defs.PARCEL, Defs.N)
	return Rect2i(i0, j0, i1 - i0, j1 - j0)


# --- Fleuve ----------------------------------------------------------------------------

## Écart entre un point et la ligne médiane du ruisseau, en mètres (positif du côté de la tour).
func river_offset(p: Vector3) -> float:
	var q := Vector2(p.x, p.z) - r_p0
	return q.dot(r_n) - r_a * sin(q.dot(r_dir) * r_f + r_ph)


## Point de la ligne médiane à l'abscisse `s` (en mètres le long du ruisseau, 0 près de la tour).
func river_point(s: float) -> Vector3:
	var c := r_p0 + r_dir * s + r_n * (r_a * sin(s * r_f + r_ph))
	return Vector3(c.x, 0, c.y)


## Normale du ruisseau à l'abscisse `s` (à plat, vers le côté de la tour).
func river_normal(s: float) -> Vector3:
	var t := r_dir + r_n * (r_a * r_f * cos(s * r_f + r_ph))
	var n := Vector2(-t.y, t.x).normalized()
	return Vector3(n.x, 0, n.y)


## Creux du lit du ruisseau sous le sol, en un point.
func river_bed(p: Vector3) -> float:
	return -0.45 * (1.0 - smoothstep(CREEK_HALF * 0.5, CREEK_HALF + 0.4, absf(river_offset(p))))


func is_bank_cell(i: int, j: int) -> bool:
	return terrain[idx(i, j)] != Defs.T.RIVER and absf(river_offset(cell_center(i, j))) < CREEK_HALF + Defs.CELL * 1.6


## Ligne médiane du ruisseau, au-delà de l'île, pour l'eau, les barques et les lanternes.
func river_line(half_len := 60.0, step := 1.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var s := -half_len
	while s <= half_len:
		pts.append(river_point(s))
		s += step
	return pts


# --- Construction ------------------------------------------------------------------------

## On construit dans un disque autour de la tour, sur les parcelles ouvertes. Le disque grandit
## avec le nombre de parcelles : l'île qui porte la cité grandit avec lui (Island).
func is_open(i: int, j: int) -> bool:
	return parcels.has(parcel_of(i, j)) and cell_center(i, j).length() <= build_radius()


func build_radius() -> float:
	return BUILD_R0 * sqrt(maxf(parcels.size(), 4.0) / 4.0)


func cell_type(i: int, j: int) -> int:
	return terrain[idx(i, j)]


## Peut-on poser ce bâtiment avec son origine en (i, j) ? Renvoie "" si oui, sinon la raison.
func check_place(type: String, i: int, j: int) -> String:
	var d: Dictionary = Defs.B[type]
	var size: int = d["size"]
	var need: int = d.get("terrain", -1)
	for dj in size:
		for di in size:
			var ci := i + di
			var cj := j + dj
			if not inside(ci, cj):
				return "Hors de la carte"
			if not is_open(ci, cj):
				return "Parcelle fermée"
			if occ[idx(ci, cj)] != -1:
				return "Place prise"
			var t := terrain[idx(ci, cj)]
			if t == Defs.T.RIVER:
				return "Dans le fleuve"
			if need >= 0 and t != need:
				return "Il faut un gisement de bitume" if need == Defs.T.BITUMEN else "Il faut de la rocaille"
			if need < 0 and t == Defs.T.BITUMEN:
				return "Gisement réservé aux puits"
			if need < 0 and t == Defs.T.ROCK:
				return "Rocaille réservée aux mines"
	return ""


func occupy(i: int, j: int, size: int, id: int) -> void:
	for dj in size:
		for di in size:
			occ[idx(i + di, j + dj)] = id


## Le bâtiment touche-t-il le terrain demandé (ou la rive, pour bonus "rive") ?
func footprint_has(i: int, j: int, size: int, what: Variant) -> bool:
	for dj in size:
		for di in size:
			if what is String and what == "rive":
				if is_bank_cell(i + di, j + dj):
					return true
			elif terrain[idx(i + di, j + dj)] == what:
				return true
	return false


func to_dict() -> Dictionary:
	var open: Array = []
	for p: Vector2i in parcels:
		open.append([p.x, p.y])
	return {"seed": seed_value, "parcels": open}


## Régénère la même carte depuis sa graine, puis rouvre les parcelles.
func from_dict(d: Dictionary) -> void:
	generate(int(d["seed"]))
	parcels.clear()
	for p: Array in d["parcels"]:
		parcels[Vector2i(int(p[0]), int(p[1]))] = true
