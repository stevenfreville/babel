class_name KingdomMap
extends RefCounted
## La carte de l'appli Calamity, lue dans l'état envoyé par TypeScript (app/src/city/snapshot.ts) :
## la graine, le rayon de la zone constructible et le ruisseau. Les règles (où l'on peut bâtir)
## restent dans TypeScript ; ici, seulement de quoi dessiner.
## Les cases sont centrées sur la tour : la case (i, j) a son centre en (i x CELL, 0, j x CELL).

const CELL := 2.5          ## taille d'une case, en mètres (CELL_M dans app/src/rules/creek.ts)
const CREEK_HALF := 4.5    ## demi-largeur de l'eau, en mètres (CREEK_HALF dans creek.ts)

var seed_value := 0
var radius := 5            ## rayon de la zone constructible, en cases
## Le plan de rues, calculé par l'appli (townPlan, app/src/rules/streets.ts) : "edges", les bouts de rue à tracer
## (ax, az, bx, bz, demi-largeur, classe) ; "exits", les angles des avenues ; "wall", le rayon du rempart ;
## "fields", les champs. L'ancien quadrillage (sans "wall") donnait aussi "cells", ses cases réservées.
## Vide dans un état d'avant tout plan : la ville trace alors ses chemins de porte en porte (TownGround._paths).
var plan := {}
var wall := 0.0            ## le rayon du milieu du rempart, en mètres (0 sur l'ancien quadrillage)
## Le ruisseau (mêmes formules que creekOffset dans creek.ts).
var r_p0 := Vector2(7.3, -5.3)
var r_dir := Vector2(0.24, 0.97)
var r_n := Vector2(-0.97, 0.24)
var r_a := 0.7
var r_f := 0.14
var r_ph := 0.0
var r_b := 0.0      ## courbe : les deux bouts s'éloignent vers l'horizon (b dans creek.ts)


func load_from(d: Dictionary) -> void:
	seed_value = int(d.get("seed", 0))
	radius = int(d.get("radius", 5))
	plan = d.get("plan", {})
	wall = float(plan.get("wall", 0.0))
	var c: Dictionary = d.get("creek", {})
	if not c.is_empty():
		r_p0 = Vector2(c["px"], c["pz"])
		r_dir = Vector2(c["dx"], c["dz"])
		r_n = Vector2(c["nx"], c["nz"])
		r_a = c["a"]
		r_f = c["f"]
		r_ph = c["ph"]
		r_b = float(c.get("b", 0.0))


static func cell_center(i: int, j: int) -> Vector3:
	return Vector3(i * CELL, 0, j * CELL)


## L'emprise d'un bâtiment reçu de l'appli, en cases : x le long de i (w), y le long de j (d).
## Les vieux royaumes d'exemple n'ont que « size », un carré.
static func dims(b: Dictionary) -> Vector2i:
	if b.has("w"):
		return Vector2i(int(b["w"]), int(b.get("d", b["w"])))
	var s := int(b.get("size", 1))
	return Vector2i(s, s)


## Centre d'un bâtiment de w × d cases (d 0 : un carré) dont la case d'origine (coin bas) est (i, j).
static func footprint_center(i: int, j: int, w: int, d := 0) -> Vector3:
	if d <= 0:
		d = w
	return Vector3((i + (w - 1) * 0.5) * CELL, 0, (j + (d - 1) * 0.5) * CELL)


## Le milieu de l'emprise d'un bâtiment reçu de l'appli. Dans les rues rondes (app/src/rules/streets.ts), il porte
## « rect », son emprise au sol : [x, z, lacet, largeur le long de sa façade, fond], en mètres.
static func center_of(b: Dictionary) -> Vector3:
	if b.has("rect"):
		return Vector3(float(b["rect"][0]), 0, float(b["rect"][1]))
	var dm := dims(b)
	return footprint_center(int(b["i"]), int(b["j"]), dm.x, dm.y)


## Le repère d'un bâtiment, pour ce qui se pose autour de lui : au milieu de son emprise, x le long de sa façade,
## z devant elle. Tourné vers sa rue ; droit sur l'ancien quadrillage.
static func frame_of(b: Dictionary) -> Transform3D:
	var turn := float(b["rect"][2]) if b.has("rect") else 0.0
	return Transform3D(Basis(Vector3.UP, turn), center_of(b))


## La demi-emprise d'un bâtiment dans son repère (frame_of) : x le long de sa façade, y en profondeur.
static func half_of(b: Dictionary) -> Vector2:
	if b.has("rect"):
		return Vector2(float(b["rect"][3]), float(b["rect"][4])) * 0.5
	var dm := dims(b)
	return Vector2(dm.x, dm.y) * CELL * 0.5


## L'échelle du modèle d'un bâtiment : une maison grandit avec son niveau (cityModel, app/src/city/snapshot.ts).
static func fit_of(b: Dictionary) -> float:
	return float(b.get("fit", 1.0))


## La cité a-t-elle son plan de rues ? Il donne alors le rayon du rempart, en mètres.
func planned() -> bool:
	return wall > 0.0


## Case d'origine d'un bâtiment de w × d cases (d 0 : un carré) posé au plus près du point `p`.
static func origin_for(p: Vector3, w: int, d := 0) -> Vector2i:
	if d <= 0:
		d = w
	return Vector2i(floori(p.x / CELL - (w - 1) * 0.5 + 0.5), floori(p.z / CELL - (d - 1) * 0.5 + 0.5))


func in_zone(i: int, j: int) -> bool:
	return i * i + j * j <= radius * radius


## Le rayon du milieu du rempart, en mètres : donné par le plan, sinon un peu au-delà de la zone.
func wall_r() -> float:
	return wall if wall > 0.0 else (radius + Rampart.MARGIN) * CELL


## Rayon du disque des centres de cases constructibles, en mètres (l'île le couvre).
func build_radius() -> float:
	return radius * CELL


# --- Ruisseau ------------------------------------------------------------------------------

## Écart entre un point et la ligne médiane, en mètres.
func river_offset(p: Vector3) -> float:
	var q := Vector2(p.x, p.z) - r_p0
	var u := q.dot(r_dir)
	return q.dot(r_n) - r_a * sin(u * r_f + r_ph) + r_b * u * u


func river_point(s: float) -> Vector3:
	var c := r_p0 + r_dir * s + r_n * (r_a * sin(s * r_f + r_ph) - r_b * s * s)
	return Vector3(c.x, 0, c.y)


func river_normal(s: float) -> Vector3:
	var t := r_dir + r_n * (r_a * r_f * cos(s * r_f + r_ph) - 2.0 * r_b * s)
	var n := Vector2(-t.y, t.x).normalized()
	return Vector3(n.x, 0, n.y)


## Creux du lit du ruisseau sous le sol, en un point.
func river_bed(p: Vector3) -> float:
	return -0.45 * (1.0 - smoothstep(CREEK_HALF * 0.5, CREEK_HALF + 0.4, absf(river_offset(p))))


## Ligne médiane, assez longue pour traverser toute l'île.
func river_line(half_len: float, step := 1.0) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var s := -half_len
	while s <= half_len:
		pts.append(river_point(s))
		s += step
	return pts


## L'emprise au sol des bâtiments, chantiers et ruines, pour savoir si un point tombe dans l'un d'eux : des
## rectangles tournés, chacun dans le repère de son bâtiment.
class Footprints:
	var backs: Array[Transform3D] = []   ## du monde au repère du bâtiment
	var halves: Array[Vector2] = []      ## sa demi-emprise, déjà élargie


	## L'emprise de chaque bâtiment de `list`, élargie de `grow` mètres.
	static func of(list: Array, grow: float) -> Footprints:
		var f := Footprints.new()
		for b: Dictionary in list:
			f.backs.append(KingdomMap.frame_of(b).affine_inverse())
			f.halves.append(KingdomMap.half_of(b) + Vector2(grow, grow))
		return f


	## Le point (x, z) est-il dans un bâtiment ?
	func has(p: Vector2) -> bool:
		for k in backs.size():
			var q := backs[k] * Vector3(p.x, 0, p.y)
			if absf(q.x) <= halves[k].x and absf(q.z) <= halves[k].y:
				return true
		return false


	func has3(p: Vector3) -> bool:
		return has(Vector2(p.x, p.z))
