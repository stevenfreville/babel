class_name Tower
extends RefCounted
## La tour ronde : des tambours de plus en plus étroits, une rampe en spirale,
## des bandes de briques émaillées et un dernier étage en chantier.
## Le nombre d'étages varie : dans le jeu, la tour grandit étage par étage.

## Une base large qui s'affine jusqu'à un sommet fin, quel que soit le nombre d'étages : une tour qui monte haut
## doit avoir un gros pied. La base garde son rayon R0, le sommet R_END, et la pente entre les deux suit la
## tour : chaque nouvel étage la redresse un peu. Le pied s'évase en plus (FLARE de rayon en plus au sol), un
## surplus qui s'efface doucement sur deux à trois fois FOOT étages : à 100 étages comme à 10, les premiers étages
## rétrécissent à l'œil, sans cassure. Une tour de moins de SPAN_MIN étages est le pied d'une tour de SPAN_MIN
## étages. Planches : art/progression/tour-fine/pied.png puis progressif.png (option 2).
## Les modèles Blender (tools/blender/models.py) reprennent ces nombres.
const H := 1.7            ## hauteur d'un étage
const R0 := 4.8           ## rayon de la base
const R_END := 0.7        ## rayon du sommet
const SHAPE := 1.1        ## courbure du fût : presque un cône droit, qui s'affine jusqu'en haut
const FLARE := 1.6        ## ce que le pied évasé ajoute au rayon, au sol
const FOOT := 8.0         ## en étages : le surplus du pied est divisé par e tous les FOOT étages, à peu près
const SPAN_MIN := 6       ## en étages : sous cette hauteur, la tour est le pied d'une tour plus haute
const LEVELS := 11        ## étages cuits dans Blender, aux rayons level_radius(0 à LEVELS)
const LEVEL_P := 1.5      ## les rayons cuits se resserrent vers le haut, où un écart se voit plus
const WALL_IN := 0.2      ## le mur en chantier cuit k est à WALL_IN en dedans de la colonne k (models.py)
const STEP := 0.21        ## petit retrait entre le mur et le bord intérieur de la rampe
const TURNS_PER_FLOOR := 1.0 / 3.0   ## un tiers de tour de rampe par étage
const A0 := PI * 0.5      ## angle de départ de la rampe (face à la caméra par défaut)
const RAMP_W0 := 1.15     ## largeur de la rampe en bas (tour faite en code)
const RAMP_W1 := 1.02     ## largeur en haut
const BASE_Y := 0.2       ## hauteur du socle, où commence la rampe
## Le parapet de la rampe des modèles Blender (PT, PH, CAP_H de tools/blender/models.py).
const PARAPET_T := 0.2    ## épaisseur
const PARAPET_H := 0.18   ## hauteur au-dessus de la ligne des marches
const PARAPET_CAP := 0.08 ## couronne de pierre posée dessus
const STEPS := 18         ## marches par étage

var floors := 14


func _init(n_floors := 14) -> void:
	floors = n_floors


func top_y() -> float:
	return floors * H


## Le rayon à la hauteur y : R0 au pied, R_END en haut du dernier étage (le chantier), au-delà aussi.
## Un fût qui s'affine de R0 - FLARE à R_END, plus le pied évasé : FLARE * u^(étages / FOOT), presque une
## exponentielle sur une haute tour, qui retombe pile à zéro au sommet.
func radius_at(y: float) -> float:
	var span := maxf(floors, SPAN_MIN)
	var u := clampf(1.0 - y / (H * span), 0.0, 1.0)
	return R_END + (R0 - FLARE - R_END) * pow(u, SHAPE) + FLARE * pow(u, maxf(span / FOOT, 1.0))


## Largeur de la rampe (ramp_w des modèles Blender) : plus étroite en haut, où les tambours rétrécissent.
func ramp_width(y: float) -> float:
	return ramp_w(radius_at(y))


static func ramp_w(r: float) -> float:
	return 0.38 + 0.125 * r


## Le bord extérieur de la rampe (son mur) à la hauteur y.
func ramp_outer(y: float) -> float:
	return radius_at(y) + ramp_width(y)


## L'étage cuit dans Blender le plus proche du rayon r, et le rayon de l'étage cuit k.
static func level_of(r: float) -> int:
	var x := clampf((r - R_END) / (R0 - R_END), 0.0, 1.0)
	return clampi(roundi(pow(x, 1.0 / LEVEL_P) * LEVELS), 0, LEVELS)


static func level_radius(k: int) -> float:
	return R_END + (R0 - R_END) * pow(float(k) / LEVELS, LEVEL_P)


## Le haut du dernier étage fini, où se tient le chantier : son rayon, couronne déduite (CROWN_IN de models.py).
func top_room() -> float:
	return floor_radius(maxi(floors - 1, 0)) - 0.2


func floor_radius(i: int) -> float:
	return radius_at(i * H)


func turns() -> float:
	return maxf(floors, 1) * TURNS_PER_FLOOR


func ramp_y(s: float) -> float:
	return lerpf(BASE_Y, top_y(), s)


func ramp_angle(s: float) -> float:
	return A0 + s * turns() * TAU


## Point où marche un habitant sur la rampe : s de 0 (en bas) à 1 (en haut),
## lat de 0 (contre le mur) à 1 (contre le parapet).
func ramp_point(s: float, lat := 0.5) -> Vector3:
	var y := ramp_y(s)
	var a := ramp_angle(s)
	var w := ramp_width(y)
	# Le mur côté intérieur est le tambour de l'étage, plus large que le cône à cette hauteur.
	var inner := floor_radius(clampi(int(y / H), 0, maxi(floors - 1, 0))) + 0.12
	var outer := radius_at(y) + w - PARAPET_T - 0.1
	var r := lerpf(inner, outer, lat)
	return Vector3(cos(a) * r, y, sin(a) * r)


## Les flammes de la rampe, la nuit (Glows) : les deux torches de chaque étage des modèles Blender
## (tools/blender/models.py), au début et au milieu de l'étage, plantées sur la couronne du parapet.
func torch_points() -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in floors:
		for t: float in [0.5, 0.04]:
			var y := (i + t) * H
			var a := A0 + (i + t) * TURNS_PER_FLOOR * TAU
			var ro := radius_at(y) + ramp_width(y) - PARAPET_T * 0.5
			var fy := y + H / STEPS + PARAPET_H + PARAPET_CAP + 0.485
			pts.append(Vector3(cos(a) * ro, fy, sin(a) * ro))
	return pts


## Toute la tour, chantier du sommet compris (démo).
func build() -> ArrayMesh:
	var st := Geo.begin()
	_build_body(st)
	_build_top(st, Geo.col("#e6c08e"))
	return st.commit()


## La tour sans le chantier du sommet : socle, étages finis, rampe et dalle du dessus.
func build_body() -> ArrayMesh:
	var st := Geo.begin()
	_build_body(st)
	var y := top_y()
	Geo.cylinder(st, Vector3(0, y - 0.02, 0), radius_at(y) - 0.1, radius_at(y) - 0.1, 0.05, 24, Geo.col("#b88a5e"), true)
	return st.commit()


## Le mur de l'étage en chantier, sur toute sa hauteur, posé en 0 : on l'étire selon l'avancée.
func build_site_wall() -> ArrayMesh:
	var st := Geo.begin()
	var r := radius_at(top_y()) - 0.1
	var a_end := fposmod(ramp_angle(1.0), TAU)
	Geo.arc_wall(st, Vector3.ZERO, r - 0.4, r, H, a_end + 0.55, a_end + TAU - 0.35, 22, Geo.col("#caa070"), Geo.col("#e6c08e"))
	return st.commit()


## Échafaudage et paratonnerre autour du chantier, posés en 0.
func build_scaffold() -> ArrayMesh:
	var st := Geo.begin()
	_scaffold(st, 0.0, radius_at(top_y()) - 0.1)
	return st.commit()


func _build_body(st: SurfaceTool) -> void:
	var wall := Geo.col("#d6a874")
	var ledge := Geo.col("#e6c08e")
	var lapis := Geo.col(Buildings.LAPIS)
	var gold := Geo.col(Buildings.GOLD)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	# Socle.
	Geo.cylinder(st, Vector3(0, -0.1, 0), R0 + 1.0, R0 + 0.95, BASE_Y + 0.1, 32, Geo.col(Buildings.STONE))

	for i in floors:
		var r := floor_radius(i)
		var y0 := i * H
		var seg := 30
		var band := i % 3 == 1
		var lions := i == 4 or i == 10
		if band or lions:
			# Bas du tambour en brique, haut en briques émaillées bordées d'or.
			var split := y0 + H * (0.55 if lions else 0.72)
			Geo.cylinder(st, Vector3(0, y0, 0), r, r, split - y0, seg, wall, false)
			Geo.cylinder(st, Vector3(0, split, 0), r + 0.02, r + 0.02, y0 + H - split, seg, lapis, true, false, ledge)
			Geo.cylinder(st, Vector3(0, split - 0.03, 0), r + 0.05, r + 0.05, 0.06, seg, gold, true)
			Geo.cylinder(st, Vector3(0, y0 + H - 0.05, 0), r + 0.05, r + 0.05, 0.06, seg, gold, true)
			var n := int(TAU * r / (1.5 if lions else 0.9))
			for k in n:
				var a := TAU * (k + 0.5) / n
				var rot := PI * 0.5 - a
				var c := Vector3(cos(a) * (r + 0.03), 0, sin(a) * (r + 0.03))
				if lions:
					var ym := split + (y0 + H - split) * 0.5
					var fwd := Vector3(-sin(a), 0, cos(a))
					Geo.box(st, c + Vector3(0, ym, 0), Vector3(0.5, 0.2, 0.05), gold, 0.0, rot)
					Geo.box(st, c + fwd * 0.3 + Vector3(0, ym + 0.12, 0), Vector3(0.16, 0.18, 0.06), gold, 0.0, rot)
					Geo.box(st, c - fwd * 0.18 + Vector3(0, ym - 0.17, 0), Vector3(0.07, 0.16, 0.05), gold, 0.0, rot)
					Geo.box(st, c + fwd * 0.18 + Vector3(0, ym - 0.17, 0), Vector3(0.07, 0.16, 0.05), gold, 0.0, rot)
				else:
					Geo.box(st, c + Vector3(0, split + (y0 + H - split) * 0.5, 0), Vector3(0.14, 0.14, 0.05), gold, 0.0, rot)
		else:
			Geo.cylinder(st, Vector3(0, y0, 0), r, r, H, seg, wall, true, false, ledge)
		# Arcades sur la partie en brique.
		var n_arch := int(TAU * r / 1.05)
		var ay := 0.3
		var ah := 0.5
		if lions:
			ay = 0.1
			ah = 0.35
		elif band:
			ay = 0.15
			ah = 0.45
		for k in n_arch:
			var a := TAU * (k + 0.25 * (i % 2)) / n_arch
			var c := Vector3(cos(a) * (r + 0.01), y0 + (ay + ah * 0.5) * H, sin(a) * (r + 0.01))
			Geo.box(st, c, Vector3(0.3, ah * H, 0.06), Geo.lamp("#5a3a28", rng.randf()), 0.0, PI * 0.5 - a)

	_build_ramp(st, wall, ledge)


func _build_ramp(st: SurfaceTool, wall: Color, ledge: Color) -> void:
	var torch := Geo.lamp("#ff9a3c", 0.02)
	var n := maxi(int(turns() * 56), 8)
	var thick := 0.32
	var ph := 0.28
	var pt := 0.12
	var prev := {}
	for k in n + 1:
		var s := float(k) / n
		var y := ramp_y(s)
		var a := ramp_angle(s)
		var d := Vector3(cos(a), 0, sin(a))
		var w := lerpf(RAMP_W0, RAMP_W1, s)
		var ri := radius_at(y) - 0.08
		var ro := radius_at(y) + w
		var cur := {
			"ri": d * ri + Vector3(0, y, 0),
			"ro": d * ro + Vector3(0, y, 0),
			"rob": d * ro + Vector3(0, y - thick, 0),
			"rib": d * ri + Vector3(0, y - thick, 0),
			"pt_o": d * ro + Vector3(0, y + ph, 0),
			"pt_i": d * (ro - pt) + Vector3(0, y + ph, 0),
			"pb_i": d * (ro - pt) + Vector3(0, y, 0),
			"d": d,
		}
		if k > 0:
			var md: Vector3 = (prev["d"] + cur["d"]).normalized()
			Geo.quad(st, prev["ri"], cur["ri"], cur["pb_i"], prev["pb_i"], ledge, Vector3.UP)
			Geo.quad(st, prev["rob"], cur["rob"], cur["pt_o"], prev["pt_o"], wall, md)
			Geo.quad(st, prev["pt_i"], cur["pt_i"], cur["pt_o"], prev["pt_o"], ledge, Vector3.UP)
			Geo.quad(st, prev["pb_i"], cur["pb_i"], cur["pt_i"], prev["pt_i"], wall, -md)
			Geo.quad(st, prev["rib"], cur["rib"], cur["rob"], prev["rob"], wall, Vector3.DOWN)
			if k % 9 == 0 and k < n:
				Geo.box(st, cur["pt_o"] - cur["d"] * 0.06 + Vector3(0, 0.12, 0), Vector3(0.1, 0.2, 0.1), torch)
		prev = cur


func _build_top(st: SurfaceTool, ledge: Color) -> void:
	var y := top_y()
	var r := radius_at(y) - 0.1
	# Étage en chantier : un mur en arc, ouvert là où arrive la rampe.
	var a_end := fposmod(ramp_angle(1.0), TAU)
	Geo.arc_wall(st, Vector3(0, y, 0), r - 0.4, r, H * 0.7, a_end + 0.55, a_end + TAU - 0.35, 22, Geo.col("#caa070"), ledge)
	Geo.cylinder(st, Vector3(0, y - 0.02, 0), r - 0.4, r - 0.4, 0.05, 20, Geo.col("#b88a5e"), true)
	_scaffold(st, y, r)


func _scaffold(st: SurfaceTool, y: float, r: float) -> void:
	var wood := Geo.col(Buildings.WOOD)
	var poles := 10
	var pr := r + 0.4
	var pts: Array[Vector3] = []
	for k in poles:
		var a := TAU * k / poles
		var p := Vector3(cos(a) * pr, y, sin(a) * pr)
		pts.append(p)
		Geo.box(st, p + Vector3(0, 1.1, 0), Vector3(0.07, 2.2, 0.07), wood)
	for h in [0.75, 1.55, 2.15]:
		for k in poles:
			var p1: Vector3 = pts[k]
			var p2: Vector3 = pts[(k + 1) % poles]
			var m := (p1 + p2) * 0.5 + Vector3(0, h, 0)
			var dd := p2 - p1
			Geo.box(st, m, Vector3(dd.length() + 0.08, 0.06, 0.06), wood, 0.0, atan2(-dd.z, dd.x))
	# Paratonnerre en cuivre.
	var rod := Vector3(cos(0.9) * (r - 0.2), y, sin(0.9) * (r - 0.2))
	Geo.cylinder(st, rod, 0.05, 0.03, 3.2, 6, Geo.col(Buildings.COPPER))
	Geo.cylinder(st, rod + Vector3(0, 3.2, 0), 0.03, 0.0, 0.3, 6, Geo.col(Buildings.COPPER))
