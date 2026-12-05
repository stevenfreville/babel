class_name Buildings
extends RefCounted
## Les bâtiments de la cité, construits avec des formes simples (style minimaliste de la bible).

const WALL := "#d2a06c"
const ROOF := "#e2b582"
const DOOR := "#6e4529"
const WINDOW := "#3a2a22"
const OPENING := "#3b281d"   ## porte ouverte : un trou sombre dans le mur
const WHITE := "#ece5d6"
const LAPIS := "#2a62b5"
const GOLD := "#e3b54d"
const TERRACOTTA := "#b9633d"
const WOOD := "#8a5a33"
const COPPER := "#c8743c"
const STONE := "#e7d4b0"
const TRUNK := "#8a6a45"
const LEAF := "#5f8f3a"


## Bloc de terre crue posé au sol, arrondi comme de l'argile (planche 04-minimal/maison.jpg).
## base : centre du bas. Posé au sol, l'arrondi du bas s'enfonce : le mur tombe droit dans la terre.
static func _block(st: SurfaceTool, base: Vector3, size: Vector3, wall: Color, top: Color, radius := 0.14) -> void:
	var sink := radius if base.y < 0.01 else 0.0
	Geo.round_box(st, base + Vector3(0, (size.y - sink) * 0.5, 0), Vector3(size.x, size.y + sink, size.z), wall, radius, top)


## Toit en terrasse : une dalle qui déborde un peu du mur, et son rebord bas.
static func _roof(st: SurfaceTool, base: Vector3, w: float, d: float, wall: Color, top: Color) -> void:
	var lip := 0.05
	var slab := 0.14
	var sw := w + lip * 2.0
	var sd := d + lip * 2.0
	Geo.round_box(st, base + Vector3(0, slab * 0.5 - 0.02, 0), Vector3(sw, slab + 0.04, sd), wall, 0.06, top)
	# Le rebord part de l'arrondi de la dalle, un peu en retrait du bord.
	Geo.frame(st, base + Vector3(0, slab - 0.03, 0), sw - 0.06, sd - 0.06, 0.09, 0.09, top)


## Ouverture sombre (porte, fenêtre) collée sur une face. normal : direction de la face.
static func _opening(st: SurfaceTool, at: Vector3, normal: Vector3, w: float, h: float, color: Color) -> void:
	var size := Vector3(w, h, 0.03) if absf(normal.z) > 0.5 else Vector3(0.03, h, w)
	Geo.box(st, at + normal * 0.01, size, color)


## Maison simple : un bloc arrondi, un toit en terrasse, une porte et deux fenêtres.
## Blanchie à la chaux : porte en lapis et paratonnerre en cuivre.
static func house(white := false) -> ArrayMesh:
	var st := Geo.begin()
	var wall := Geo.col(WHITE if white else WALL)
	var top := Geo.col("#f4efe6" if white else ROOF)
	var w := 1.7
	var d := 1.5
	var h := 1.05
	_block(st, Vector3.ZERO, Vector3(w, h, d), wall, wall)
	_roof(st, Vector3(0, h, 0), w, d, wall, top)
	var front := Vector3(0, 0, d * 0.5)
	_opening(st, front + Vector3(-0.42, 0.34, 0), Vector3.BACK, 0.3, 0.68, Geo.col(LAPIS if white else OPENING))
	_opening(st, front + Vector3(0.12, 0.56, 0), Vector3.BACK, 0.18, 0.2, Geo.lamp(WINDOW))
	_opening(st, Vector3(w * 0.5, 0.6, 0.12), Vector3.RIGHT, 0.18, 0.2, Geo.lamp(WINDOW))
	if white:
		Geo.cylinder(st, Vector3(0.66, h + 0.12, -0.56), 0.025, 0.015, 1.0, 5, Geo.col(COPPER))
	return st.commit()


## Maison à étage : un grand bloc avec son escalier creusé dans la façade, un plus petit dessus.
static func house_tall() -> ArrayMesh:
	var st := Geo.begin()
	var wall := Geo.col(WALL)
	var top := Geo.col(ROOF)
	var w := 1.9
	var d := 1.7
	var h := 0.95
	var stair := 0.38      ## profondeur de la bande de l'escalier, devant
	var back_d := d - stair
	# Bloc du bas, en retrait, et pilier plein à droite de l'escalier. Ils se chevauchent pour
	# que leurs arrondis ne creusent pas de rigole sur le toit.
	# (Le pilier et les marches restent un poil sous le bloc pour éviter les faces confondues.)
	_block(st, Vector3(0, 0, -stair * 0.5), Vector3(w, h, back_d), wall, wall)
	var pillar := 0.34
	_block(st, Vector3(w * 0.5 - pillar * 0.5 - 0.005, 0, d * 0.5 - (stair + 0.3) * 0.5), Vector3(pillar, h - 0.006, stair + 0.3), wall, wall, 0.07)
	_stairs(st, w * 0.5 - pillar, -w * 0.5, d * 0.5 - stair - 0.05, d * 0.5, h - 0.006, 6, wall, top)
	# Étage, aligné à droite et en retrait de la façade. Enfoncé dans le bloc du bas pour que
	# son arrondi ne fasse qu'un petit creux.
	var uw := 1.3
	var ud := 1.1
	var uh := 0.8
	var uc := Vector3(w * 0.5 - uw * 0.5 - 0.06, h - 0.07, -0.12)
	_block(st, uc, Vector3(uw, uh + 0.07, ud), wall, wall, 0.12)
	uc.y = h
	_roof(st, uc + Vector3(0, uh, 0), uw, ud, wall, top)
	var ufront := uc + Vector3(0, 0, ud * 0.5)
	_opening(st, ufront + Vector3(-0.32, 0.34, 0), Vector3.BACK, 0.28, 0.62, Geo.col(OPENING))
	_opening(st, ufront + Vector3(0.2, 0.46, 0), Vector3.BACK, 0.17, 0.18, Geo.lamp(WINDOW))
	_opening(st, Vector3(w * 0.5, 0.52, -0.35), Vector3.RIGHT, 0.17, 0.18, Geo.lamp(WINDOW, 0.4))
	return st.commit()


## Escalier plein vu de face : marches de x0 (en bas) à x1 (en haut), de z0 (dans le mur) à z1.
## Une seule face avant en dents de scie, sans joints entre les marches.
static func _stairs(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, h: float, steps: int, wall: Color, top: Color) -> void:
	var run := (x1 - x0) / steps
	var dir := Vector3(-signf(run), 0, 0)   ## les contremarches regardent vers le bas de l'escalier
	for k in steps:
		var xa := x0 + run * k
		var xb := xa + run
		var y0 := h * k / steps
		var y1 := h * (k + 1) / steps
		Geo.quad(st, Vector3(xa, y1, z0), Vector3(xb, y1, z0), Vector3(xb, y1, z1), Vector3(xa, y1, z1), top, Vector3.UP)
		Geo.quad(st, Vector3(xa, y0, z0), Vector3(xa, y1, z0), Vector3(xa, y1, z1), Vector3(xa, y0, z1), wall, dir)
		Geo.quad(st, Vector3(xa, 0, z1), Vector3(xb, 0, z1), Vector3(xb, y1, z1), Vector3(xa, y1, z1), wall, Vector3.BACK)
	Geo.quad(st, Vector3(x1, 0, z0), Vector3(x1, h, z0), Vector3(x1, h, z1), Vector3(x1, 0, z1), wall, -dir)


static func _parapet_offset(st: SurfaceTool, c: Vector3, w: float, d: float, color: Color) -> void:
	var t := 0.1
	var h := 0.14
	Geo.box(st, c + Vector3(0, h * 0.5, d * 0.5 - t * 0.5), Vector3(w, h, t), color, 0.05)
	Geo.box(st, c + Vector3(0, h * 0.5, -d * 0.5 + t * 0.5), Vector3(w, h, t), color, 0.05)
	Geo.box(st, c + Vector3(w * 0.5 - t * 0.5, h * 0.5, 0), Vector3(t, h, d - 2 * t), color, 0.05)
	Geo.box(st, c + Vector3(-w * 0.5 + t * 0.5, h * 0.5, 0), Vector3(t, h, d - 2 * t), color, 0.05)


## Temple à gradins avec une bande de briques émaillées et un brasero.
static func temple() -> ArrayMesh:
	var st := Geo.begin()
	var wall := Geo.col(WALL)
	var roof := Geo.col(ROOF)
	Geo.box(st, Vector3(0, 0.5, 0), Vector3(5.0, 1.0, 5.0), wall, 0.25, 0.0, roof)
	Geo.box(st, Vector3(0, 1.4, -0.3), Vector3(3.6, 0.8, 3.6), wall, 0.2, 0.0, roof)
	Geo.box(st, Vector3(0, 2.15, -0.5), Vector3(2.4, 0.7, 2.4), wall, 0.16, 0.0, roof)
	Geo.box(st, Vector3(0, 2.38, -0.5), Vector3(2.48, 0.2, 2.48), Geo.col(LAPIS))
	Geo.box(st, Vector3(0, 2.49, -0.5), Vector3(2.5, 0.04, 2.5), Geo.col(GOLD))
	Geo.box(st, Vector3(0, 2.8, -0.7), Vector3(1.1, 0.6, 1.0), wall, 0.06, 0.0, roof)
	Geo.box(st, Vector3(0, 2.72, -0.18), Vector3(0.36, 0.44, 0.05), Geo.lamp(WINDOW))
	for k in 7:
		var y := 0.14 * (k + 1)
		Geo.box(st, Vector3(0, y * 0.5, 3.65 - k * 0.2), Vector3(0.9, y, 0.2), roof)
	Geo.cylinder(st, Vector3(0.7, 2.5, 0.3), 0.18, 0.24, 0.22, 8, Geo.col("#4a3326"), true, false, Geo.lamp("#ff9a3c", 0.0))
	return st.commit()


## Four à briques en ruche, avec sa bouche qui rougeoie la nuit.
static func kiln() -> ArrayMesh:
	var st := Geo.begin()
	Geo.cylinder(st, Vector3.ZERO, 0.95, 0.32, 1.7, 10, Geo.col(TERRACOTTA), true, false, Geo.col("#3a241a"))
	Geo.box(st, Vector3(0, 0.3, 0.86), Vector3(0.42, 0.5, 0.12), Geo.lamp("#ff8a3a", 0.0))
	for k in 3:
		Geo.box(st, Vector3(1.3, 0.1 + k * 0.16, -0.3 + k * 0.05), Vector3(0.5, 0.14, 0.3), Geo.col("#c47a4e"), 0.0, 0.3)
	return st.commit()


## Grenier à dôme.
static func granary() -> ArrayMesh:
	var st := Geo.begin()
	var wall := Geo.col(WALL)
	Geo.cylinder(st, Vector3.ZERO, 2.0, 2.0, 1.0, 16, wall, false)
	Geo.sphere(st, Vector3(0, 1.0, 0), 2.0, 8, 16, Geo.col(ROOF), true)
	Geo.box(st, Vector3(0, 0.4, 1.98), Vector3(0.5, 0.8, 0.08), Geo.col(DOOR))
	return st.commit()


## Palmier : tronc légèrement courbé et sept feuilles.
static func palm() -> ArrayMesh:
	var st := Geo.begin()
	var trunk := Geo.col(TRUNK)
	var p := Vector3.ZERO
	for k in 3:
		var next := p + Vector3(0.08 * k, 0.9, 0.03 * k)
		Geo.cylinder(st, p, 0.12 - k * 0.025, 0.1 - k * 0.025, 0.92, 6, trunk, false)
		p = next
	var leaf := Geo.col(LEAF)
	for k in 7:
		Geo.leaf(st, p + Vector3(0, 0.05, 0), TAU * k / 7.0 + 0.3, 1.4, 0.22, 0.55, leaf)
	return st.commit()


## Habitant en figurine : robe (couleur propre à chaque habitant) et tête.
static func person() -> ArrayMesh:
	var st := Geo.begin()
	var robe := Geo.marker("#ffffff", 1.0)
	var skin := Geo.marker("#b07850", 0.5)
	Geo.cylinder(st, Vector3.ZERO, 0.12, 0.06, 0.32, 6, robe, true, false)
	Geo.sphere(st, Vector3(0, 0.4, 0), 0.08, 3, 6, skin)
	return st.commit()


## Brique portée sur la tête.
static func brick() -> ArrayMesh:
	var st := Geo.begin()
	Geo.box(st, Vector3(0, 0.05, 0), Vector3(0.24, 0.1, 0.14), Geo.col("#b85f3a"), 0.0, 0.0, Geo.col("#cf7a52"))
	return st.commit()


# --- Bâtiments du jeu ------------------------------------------------------------------

## Ferme (2 x 2 cases) : des rangs de cultures et une petite cabane.
static func farm() -> ArrayMesh:
	var st := Geo.begin()
	Geo.box(st, Vector3(0, 0.03, 0), Vector3(4.7, 0.06, 4.7), Geo.col("#b39566"), 0.2)
	var crops := ["#8fae55", "#a3b95e", "#c6b765", "#94b058", "#b2bf63", "#cdb86a", "#8fae55"]
	for k in crops.size():
		var x := -2.0 + k * 0.62
		Geo.box(st, Vector3(x, 0.12, 0.25), Vector3(0.42, 0.16, 3.9), Geo.col(crops[k]), 0.08)
	Geo.box(st, Vector3(1.5, 0.45, -1.6), Vector3(1.3, 0.9, 1.1), Geo.col(WALL), 0.18, 0.0, Geo.col("#d9c08f"))
	Geo.box(st, Vector3(1.25, 0.32, -1.03), Vector3(0.3, 0.6, 0.05), Geo.col(DOOR))
	Geo.box(st, Vector3(1.8, 0.58, -1.03), Vector3(0.22, 0.22, 0.05), Geo.lamp(WINDOW))
	return st.commit()


## Briqueterie (1 case) : le four et ses piles de briques.
static func brickworks() -> ArrayMesh:
	return kiln()


## Puits de bitume (1 case) : une mare noire et luisante, un balancier en bois et des jarres.
static func bitumen_well() -> ArrayMesh:
	var st := Geo.begin()
	Geo.cylinder(st, Vector3(0, 0, 0), 0.95, 0.9, 0.14, 12, Geo.col("#8a7a66"), true)
	Geo.cylinder(st, Vector3(0, 0.1, 0), 0.72, 0.72, 0.06, 12, Geo.col("#16110e"), true)
	var wood := Geo.col(WOOD)
	Geo.box(st, Vector3(0.75, 0.7, -0.2), Vector3(0.1, 1.4, 0.1), wood)
	Geo.box(st, Vector3(0.35, 1.35, -0.2), Vector3(1.6, 0.08, 0.08), wood, 0.0, -0.35)
	Geo.cylinder(st, Vector3(-0.3, 0.75, -0.2), 0.012, 0.012, 0.6, 4, wood, false)
	Geo.cylinder(st, Vector3(-0.3, 0.62, -0.2), 0.1, 0.08, 0.14, 6, Geo.col("#3a2a20"))
	for k in 3:
		Geo.cylinder(st, Vector3(-0.85 + k * 0.28, 0, 0.85), 0.11, 0.07, 0.34, 7, Geo.col("#a5683f"))
	return st.commit()


## Mine de cuivre (1 case) : une butte de roche, une entrée étayée et du minerai.
static func copper_mine() -> ArrayMesh:
	var st := Geo.begin()
	Geo.sphere(st, Vector3(0, 0, -0.2), 1.05, 5, 9, Geo.col("#9c9184"), true)
	Geo.box(st, Vector3(0, 0.38, 0.72), Vector3(0.62, 0.72, 0.2), Geo.col("#2a211c"))
	var wood := Geo.col(WOOD)
	Geo.box(st, Vector3(-0.36, 0.42, 0.8), Vector3(0.09, 0.84, 0.09), wood)
	Geo.box(st, Vector3(0.36, 0.42, 0.8), Vector3(0.09, 0.84, 0.09), wood)
	Geo.box(st, Vector3(0, 0.86, 0.8), Vector3(0.86, 0.09, 0.1), wood)
	for k in 4:
		Geo.box(st, Vector3(0.75 + (k % 2) * 0.2, 0.08 + floorf(k / 2.0) * 0.14, 0.55 - k * 0.12), Vector3(0.2, 0.14, 0.18), Geo.col(COPPER), 0.04, k * 0.5)
	return st.commit()


## Entrepôt (2 x 2 cases) : un long bâtiment, des caisses et des jarres devant.
static func warehouse() -> ArrayMesh:
	var st := Geo.begin()
	var wall := Geo.col(WALL)
	var roof := Geo.col(ROOF)
	Geo.box(st, Vector3(0, 0.75, -0.5), Vector3(4.2, 1.5, 2.6), wall, 0.22, 0.0, roof)
	_parapet_offset(st, Vector3(0, 1.5, -0.5), 4.2, 2.6, roof)
	Geo.box(st, Vector3(-0.8, 0.5, 0.81), Vector3(0.7, 1.0, 0.06), Geo.col(DOOR))
	Geo.box(st, Vector3(0.9, 0.5, 0.81), Vector3(0.7, 1.0, 0.06), Geo.col(DOOR))
	for k in 5:
		Geo.box(st, Vector3(-1.8 + k * 0.42, 0.16, 1.45), Vector3(0.34, 0.32, 0.34), Geo.col("#a77a4c"), 0.03, k * 0.2)
	for k in 4:
		Geo.cylinder(st, Vector3(0.6 + k * 0.34, 0, 1.6), 0.13, 0.08, 0.42, 7, Geo.col(TERRACOTTA))
	return st.commit()


## Loge des maçons (1 case) : un atelier, des blocs de pierre et une chèvre de levage.
static func masons_lodge() -> ArrayMesh:
	var st := Geo.begin()
	Geo.box(st, Vector3(-0.2, 0.5, -0.25), Vector3(1.4, 1.0, 1.2), Geo.col(WALL), 0.2, 0.0, Geo.col(ROOF))
	Geo.box(st, Vector3(-0.4, 0.34, 0.36), Vector3(0.32, 0.66, 0.05), Geo.col(DOOR))
	Geo.box(st, Vector3(0.1, 0.62, 0.36), Vector3(0.22, 0.22, 0.05), Geo.lamp(WINDOW))
	var stone := Geo.col(STONE)
	Geo.box(st, Vector3(0.75, 0.14, 0.55), Vector3(0.4, 0.28, 0.3), stone, 0.04)
	Geo.box(st, Vector3(0.7, 0.4, 0.55), Vector3(0.3, 0.24, 0.26), stone, 0.04, 0.3)
	Geo.box(st, Vector3(0.85, 0.12, 0.05), Vector3(0.3, 0.24, 0.36), stone, 0.04, -0.2)
	var wood := Geo.col(WOOD)
	for a in [0.0, 2.1, 4.2]:
		Geo.box(st, Vector3(0.75 + cos(a) * 0.18, 0.7, -0.6 + sin(a) * 0.18), Vector3(0.06, 1.4, 0.06), wood)
	return st.commit()
