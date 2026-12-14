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
## Le plan de rues, calculé par l'appli (rules/plan.ts) : "cells", les cases réservées par la place et les rues ;
## "edges", les bouts de rue à tracer (ax, az, bx, bz, demi-largeur, classe) ; "exits", les angles des avenues.
## Vide dans un état d'avant le plan : la ville trace alors ses chemins de porte en porte (TownGround._paths).
var plan := {}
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


## Case d'origine d'un bâtiment de w × d cases (d 0 : un carré) posé au plus près du point `p`.
static func origin_for(p: Vector3, w: int, d := 0) -> Vector2i:
	if d <= 0:
		d = w
	return Vector2i(floori(p.x / CELL - (w - 1) * 0.5 + 0.5), floori(p.z / CELL - (d - 1) * 0.5 + 0.5))


func in_zone(i: int, j: int) -> bool:
	return i * i + j * j <= radius * radius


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
