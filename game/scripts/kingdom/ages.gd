class_name Ages
extends RefCounted
## Les âges de la cité : terre, cuivre, lapis, or (Steven, 16 décembre, art/progression/recompenses). Chaque âge pose
## son métal sur ce qui est à tout le monde : le rempart et ses portes (Rampart), le filet de la rampe et les anneaux
## de la tour, la fontaine et un rang de la place, les bornes des ponts. Jamais sur les maisons : elles ont les leurs.
## Les marches où l'on change d'âge sont dans EMBELLISH (app/src/rules/defs.ts) : KingdomView.EMB_COPPER, _LAPIS, _GOLD.

enum { EARTH, COPPER, LAPIS, GOLD, GARDENS }   # GARDENS : pour la tour seulement (dress), l'or et ses jardins suspendus

## Le métal de chaque âge, en sRGB : la lumière dorée du désert les réchauffe et les fonce.
const METAL := ["#d9a17c", "#d9a17c", "#8799c0", "#e8d6a6"]
const IVORY := "#efe0c2"
## Le rang de dalles de la place. À plat, en plein soleil, l'or du filet passerait pour du sable : il est plus profond.
const TILE := ["#d9a17c", "#d9a17c", "#8799c0", "#e3cd98"]
## La pierre de la fontaine : de plus en plus claire.
const BASIN := ["#d9bd92", "#dcc39a", "#ecdfc4", "#f4ead6"]
const WATER := "#cfdcda"
const SPRAY := "#e4f0ee"

## Le filet de la rampe, posé sur la couronne du parapet : sa largeur et son épaisseur, par âge.
const LINE_W := [0.0, 0.26, 0.26, 0.3]
const LINE_H := [0.0, 0.1, 0.12, 0.15]
const LINE_OUT := 0.075       ## ce qu'il dépasse du parapet, couronne comprise
const LINE_STEPS := Tower.STEPS   ## pans par étage, les mêmes que le parapet : leurs facettes se suivent
## Un anneau sous la couronne des tambours, un étage sur trois : bas, hauteur, débord hors du mur, largeur du dessus.
const RING := [1.38, 0.16, 0.16, 0.2]
## À l'âge d'or, ce sont les couronnes elles-mêmes, à tous les étages : l'anneau les couvre (CROWN_* de
## tools/blender/models.py). De loin, sur une grande cité, la tour est ce qu'on voit le mieux de l'âge d'or.
const RING_GOLD := [1.48, 0.3, 0.2, 0.42]
const CHUNK := 8              ## étages par morceau : seuls ceux à l'écran sont dessinés

## La fontaine : rayon du bassin, puis ses vasques (hauteur, rayon), par âge.
const POOL := [0.0, 1.45, 1.7, 1.85]
const BOWLS := [[], [[0.75, 0.8]], [[0.85, 0.95], [1.55, 0.55]], [[0.9, 1.15], [1.65, 0.75], [2.25, 0.42]]]


static func of(embellish: int) -> int:
	if embellish >= KingdomView.EMB_GOLD:
		return GOLD
	if embellish >= KingdomView.EMB_LAPIS:
		return LAPIS
	return COPPER if embellish >= KingdomView.EMB_COPPER else EARTH


## Ce que porte la tour : l'âge, puis les jardins suspendus (Plants).
static func dress(embellish: int) -> int:
	return GARDENS if embellish >= KingdomView.EMB_HANGING else of(embellish)


static func metal(age: int) -> Color:
	return Geo.col(METAL[age])


# --- La tour ------------------------------------------------------------------------------------

## Le métal de la tour entre les étages `from` et `to` (exclu) : le filet de la rampe et les anneaux. Des tableaux
## tout prêts, vides sans métal : ils se calculent aussi sur un autre fil (KingdomView._ready_trim).
static func trim(tower: Tower, level: int, from: int, to: int) -> Array:
	var age := mini(level, GOLD)
	if age == EARTH or to <= from:
		return []
	var b := Bands.new()
	var m := metal(age)
	var w: float = LINE_W[age]
	var h: float = LINE_H[age]
	var lift := Tower.H / Tower.STEPS + Tower.PARAPET_H + Tower.PARAPET_CAP - 0.02
	for k in range(from * LINE_STEPS, to * LINE_STEPS + 1):
		var f := float(k) / LINE_STEPS
		var y := f * Tower.H
		var a := Tower.A0 + f * Tower.TURNS_PER_FLOOR * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var up := Vector3(0, y + lift + h, 0)
		var low := Vector3(0, y + lift - h * 0.6, 0)
		var ro := tower.ramp_outer(y) + LINE_OUT
		b.rung(0, d * (ro - w) + up, d * ro + up, Vector3.UP, m.lightened(0.06))
		b.rung(1, d * ro + up, d * ro + low, (d * 0.5 + Vector3.UP * 0.6).normalized(), m)
		b.rung(2, d * (ro - w) + low, d * (ro - w) + up, -d, m.darkened(0.15))
		# Les deux bouts du filet, au pied et au sommet.
		if k == 0 or k == tower.floors * LINE_STEPS:
			var end := Vector3(-d.z, 0, d.x) * (-1.0 if k == 0 else 1.0)
			b.rung(3, d * (ro - w) + low, d * (ro - w) + up, end, m)
			b.rung(3, d * ro + low, d * ro + up, end, m)
			b.cut_one(3)
	b.cut()
	var ring: Array = RING_GOLD if age == GOLD else RING
	for i in range(from, to):
		if age < GOLD and i % 3 != 2:
			continue
		var r: float = tower.floor_radius(i) * 1.014 + ring[2]
		var seg := clampi(int(r * 7.0), 14, 36)
		var y0 := Vector3(0, i * Tower.H + ring[0], 0)
		var y1 := y0 + Vector3(0, ring[1], 0)
		for k in seg + 1:
			var a := TAU * k / seg
			var d := Vector3(cos(a), 0, sin(a))
			b.rung(0, d * (r - ring[3]) + y1, d * r + y1, Vector3.UP, m.lightened(0.08))
			b.rung(1, d * r + y1, d * r + y0, d, m)
		b.cut()
	return b.arrays()


## Des rubans : chacun avance d'un barreau (deux points) à la fois, et deux barreaux de suite font un pan. Un point
## sert à ses deux pans : trois fois moins de sommets qu'avec un SurfaceTool.
class Bands:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var _last := {}   # ruban -> son dernier barreau

	func rung(band: int, p: Vector3, q: Vector3, normal: Vector3, color: Color) -> void:
		var at := v.size()
		v.append(p)
		v.append(q)
		n.append(normal)
		n.append(normal)
		c.append(color)
		c.append(color)
		var was: int = _last.get(band, -1)
		if was >= 0:
			# La face avant tourne dans le sens horaire vue de dehors (Geo.tri).
			if (v[was + 1] - v[was]).cross(q - v[was]).dot(normal) > 0.0:
				i.append_array([was, at + 1, was + 1, was, at, at + 1])
			else:
				i.append_array([was, was + 1, at + 1, was, at + 1, at])
		_last[band] = at

	func cut() -> void:
		_last.clear()

	func cut_one(band: int) -> void:
		_last.erase(band)

	func arrays() -> Array:
		if i.is_empty():
			return []
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = v
		out[Mesh.ARRAY_NORMAL] = n
		out[Mesh.ARRAY_COLOR] = c
		out[Mesh.ARRAY_INDEX] = i
		return out


# --- La fontaine --------------------------------------------------------------------------------

## La fontaine de la place, tournée de `turn`. Cuivre : un bassin rond et une vasque. Lapis : un bassin en étoile à
## huit branches et deux vasques. Or : trois vasques d'ivoire et d'or, une fleur au sommet. Rien ne bouge.
static func fountain(st: SurfaceTool, at: Vector3, turn: float, age: int) -> void:
	var stone := Geo.col(BASIN[age])
	var water := Geo.col(WATER)
	var m := metal(age)
	var c := at + Vector3(0, 0.06, 0)
	var r: float = POOL[age]
	if age == LAPIS:
		# Deux carrés croisés : l'étoile à huit branches.
		for k in 2:
			Geo.box(st, c + Vector3(0, 0.11, 0), Vector3(r * 1.5, 0.44, r * 1.5), m, 0.0, PI * 0.25 * k + turn, stone)
		for k in 2:
			Geo.box(st, c + Vector3(0, 0.2 + 0.002 * k, 0), Vector3(r * 1.5 - 0.4, 0.3, r * 1.5 - 0.4), m, 0.0, PI * 0.25 * k + turn, water)
	else:
		Geo.cylinder(st, c + Vector3(0, 0.3, 0), r - 0.2, r - 0.2, 0.04, 28, water)
		Geo.arc_wall(st, c - Vector3(0, 0.1, 0), r - 0.2, r, 0.56, 0.0, TAU, 28, stone)
		Geo.arc_wall(st, c + Vector3(0, 0.46, 0), r - 0.25, r + 0.05, 0.08, 0.0, TAU, 28, m)
	var y := 0.3
	for bowl: Array in BOWLS[age]:
		var h: float = bowl[0]
		var w: float = bowl[1]
		Geo.cylinder(st, c + Vector3(0, y, 0), 0.2, 0.14, h - y, 10, stone)
		Geo.cylinder(st, c + Vector3(0, h, 0), 0.16, w, 0.16, 22, stone, true, false, water)
		Geo.arc_wall(st, c + Vector3(0, h + 0.12, 0), w - 0.1, w + 0.03, 0.09, 0.0, TAU, 22, m)
		# L'eau qui déborde de la vasque : huit filets.
		for k in 8:
			var a := TAU * k / 8.0 + 0.2
			var d := Vector3(cos(a), 0, sin(a))
			Greening._limb(st, c + d * (w + 0.04) + Vector3(0, h + 0.14, 0), c + d * (w + 0.2) + Vector3(0, y, 0), 0.035, Geo.col(SPRAY))
		y = h + 0.1
	if age == GOLD:
		DesertDecor._blob(st, c + Vector3(0, y + 0.28, 0), Vector3(0.2, 0.26, 0.2), m, 0.0, 6, 10)
	Geo.cylinder(st, c + Vector3(0, y, 0), 0.05, 0.015, 0.55 + 0.1 * age, 6, Geo.col(SPRAY))
