class_name WorldMap
extends RefCounted
## La carte : une grille de 30 x 30 cases générée au hasard (fleuve, argile, bitume, rocaille),
## les parcelles ouvertes et les cases occupées. Aucune dépendance à l'affichage.

const TOWER_ID := -2

var seed_value := 0
var terrain := PackedByteArray()   ## un Defs.T par case
var occ := PackedInt32Array()      ## id du bâtiment sur la case, -1 si libre, TOWER_ID pour la tour
var parcels := {}                  ## Vector2i -> true pour chaque parcelle ouverte

# Fleuve : z = Z0 + A sin(F x + PH) + S x, en mètres. Il passe devant la cité, côté z positif.
var r_z0 := 21.0
var r_a := 2.0
var r_f := 0.06
var r_ph := 0.0
var r_s := 0.0


func generate(p_seed: int) -> void:
	seed_value = p_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	r_z0 = rng.randf_range(20.0, 23.0)
	r_a = rng.randf_range(1.5, 3.0)
	r_f = rng.randf_range(0.05, 0.08)
	r_ph = rng.randf() * TAU
	r_s = rng.randf_range(-0.12, 0.12)

	terrain.resize(Defs.N * Defs.N)
	terrain.fill(Defs.T.PLAIN)
	occ.resize(Defs.N * Defs.N)
	occ.fill(-1)
	for j in Defs.N:
		for i in Defs.N:
			if absf(river_offset(cell_center(i, j))) < Defs.CELL * 1.15:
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

func river_z(x: float) -> float:
	return r_z0 + r_a * sin(x * r_f + r_ph) + r_s * x


## Écart en z entre un point et le milieu du fleuve.
func river_offset(p: Vector3) -> float:
	return p.z - river_z(p.x)


func is_bank_cell(i: int, j: int) -> bool:
	return terrain[idx(i, j)] != Defs.T.RIVER and absf(river_offset(cell_center(i, j))) < Defs.CELL * 3.6


## Ligne médiane du fleuve, bien au-delà de la carte, pour l'eau, les barques et les lanternes.
func river_line(half_len := 140.0, step := 2.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var x := -half_len
	while x <= half_len:
		pts.append(Vector3(x, 0, river_z(x)))
		x += step
	return pts


# --- Construction ------------------------------------------------------------------------

func is_open(i: int, j: int) -> bool:
	return parcels.has(parcel_of(i, j))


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
