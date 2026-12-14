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
## Le plan de rues, calculé par l'appli (fanPlan, app/src/rules/fan.ts) : "edges", les bouts de rue à tracer
## (ax, az, bx, bz, demi-largeur, classe) ; "exits", les angles des avenues ; "wall", le rayon du rempart ; "walls",
## les murs mitoyens ; "fields", les champs. L'ancien quadrillage (sans "wall") donnait aussi "cells", ses cases
## réservées : les états enregistrés avant le 14 décembre se dessinent encore.
## Vide dans un état d'avant tout plan : la ville trace alors ses chemins de porte en porte (TownGround._paths).
var plan := {}
var wall := 0.0            ## parcelles en éventail : le rayon du milieu du rempart, en mètres (0 sur le quadrillage)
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


## Le milieu de l'emprise d'un bâtiment reçu de l'appli. Sur les parcelles en éventail (app/src/rules/fan.ts), il
## porte « arc », sa part d'anneau : [r0, r1, a0, a1], du rayon r0 à r1 et de l'angle a0 à a1.
static func center_of(b: Dictionary) -> Vector3:
	if b.has("arc"):
		var q: Array = b["arc"]
		var r := (float(q[0]) + float(q[1])) * 0.5
		var a := (float(q[2]) + float(q[3])) * 0.5
		return Vector3(cos(a) * r, 0, sin(a) * r)
	var dm := dims(b)
	return footprint_center(int(b["i"]), int(b["j"]), dm.x, dm.y)


## Le repère d'un bâtiment, pour ce qui se pose autour de lui : au milieu de son emprise, x le long de sa rue,
## z vers sa façade. Tourné avec sa parcelle en éventail (« pol » : x, z et l'angle du modèle, puis son rayon,
## sa courbure et son sens, +1 quand il regarde le rempart) ; droit sur le quadrillage.
static func frame_of(b: Dictionary) -> Transform3D:
	var c := center_of(b)
	if not (b.has("arc") and b.has("pol")):
		return Transform3D(Basis(), c)
	var out := float(b["pol"][5]) > 0.0
	return Transform3D(Basis(Vector3.UP, PI * 0.5 - atan2(c.z, c.x) + (0.0 if out else PI)), c)


## La demi-emprise d'un bâtiment dans son repère (frame_of) : x le long de sa rue, y en profondeur.
static func half_of(b: Dictionary) -> Vector2:
	if b.has("arc"):
		var q: Array = b["arc"]
		return Vector2((float(q[3]) - float(q[2])) * (float(q[0]) + float(q[1])) * 0.25, (float(q[1]) - float(q[0])) * 0.5)
	var dm := dims(b)
	return Vector2(dm.x, dm.y) * CELL * 0.5


## La cité est-elle sur les parcelles en éventail ? Son plan donne alors le rayon du rempart, en mètres.
func is_fan() -> bool:
	return wall > 0.0


## Case d'origine d'un bâtiment de w × d cases (d 0 : un carré) posé au plus près du point `p`.
static func origin_for(p: Vector3, w: int, d := 0) -> Vector2i:
	if d <= 0:
		d = w
	return Vector2i(floori(p.x / CELL - (w - 1) * 0.5 + 0.5), floori(p.z / CELL - (d - 1) * 0.5 + 0.5))


func in_zone(i: int, j: int) -> bool:
	return i * i + j * j <= radius * radius


## Le rayon du milieu du rempart, en mètres : donné par le plan en éventail, sinon un peu au-delà de la zone.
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


## L'emprise au sol des bâtiments, chantiers et ruines, pour savoir si un point tombe dans l'un d'eux.
## Sur le quadrillage, des rectangles droits. Sur les parcelles en éventail (app/src/rules/fan.ts), la part
## d'anneau de chaque bâtiment, son « arc » : la boîte droite qui la contient déborderait sur les rues.
class Footprints:
	var rects: Array[Rect2] = []
	var arcs: Array[Vector4] = []   ## r0, r1, a0 et l'angle couvert, déjà élargis


	## L'emprise de chaque bâtiment de `list`, élargie de `grow` mètres.
	static func of(list: Array, grow: float) -> Footprints:
		var f := Footprints.new()
		for b: Dictionary in list:
			if b.has("arc"):
				var q: Array = b["arc"]
				var turn := grow / maxf((float(q[0]) + float(q[1])) * 0.5, 0.1)
				f.arcs.append(Vector4(float(q[0]) - grow, float(q[1]) + grow, float(q[2]) - turn, float(q[3]) - float(q[2]) + turn * 2.0))
			else:
				var dm := KingdomMap.dims(b)
				var c := KingdomMap.center_of(b)
				var hx := dm.x * KingdomMap.CELL * 0.5 + grow
				var hz := dm.y * KingdomMap.CELL * 0.5 + grow
				f.rects.append(Rect2(c.x - hx, c.z - hz, hx * 2.0, hz * 2.0))
		return f


	## Le point (x, z) est-il dans un bâtiment ?
	func has(p: Vector2) -> bool:
		for rect in rects:
			if rect.has_point(p):
				return true
		if arcs.is_empty():
			return false
		var r := p.length()
		var a := atan2(p.y, p.x)
		for q in arcs:
			if r >= q.x and r <= q.y and fposmod(a - q.z, TAU) <= q.w:
				return true
		return false


	func has3(p: Vector3) -> bool:
		return has(Vector2(p.x, p.z))
