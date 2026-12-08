class_name Desert
extends RefCounted
## Le sol de la cité de l'appli, comme sur la maquette (art/ui/ui-jour-nuit/fonds) : un désert de sable
## chaud qui va jusqu'à l'horizon. Plat là où l'on bâtit, en dunes douces de plus en plus hautes au
## loin, creusé par le fleuve qui passe derrière la ville et s'élargit en s'éloignant. La brume de
## distance (Look) fond les dunes lointaines dans le ciel.
## Remplace l'île flottante (Island) ; mêmes services pour KingdomView : rayon, dedans, sol, eau.

const FAR := 420.0        ## rayon du sol, en mètres : au-delà, la brume a tout pris
const SEG := 168          ## découpage du tour
const RINGS := 118        ## anneaux, serrés près de la ville, lâches au loin
const MARGIN := 2.6       ## marge plate au-delà des cases constructibles
const WATER_Y := -0.12    ## hauteur de l'eau
const SAND := "#e7d0b4"
const SAND_DARK := "#dcbc91"
const SAND_LIGHT := "#ebdbc5"
const BANK := "#d1b48d"   ## sable mouillé au bord de l'eau
const GAIN := 1.0         ## le sable reçoit plus de soleil que l'argile (light_gain de city.gdshader)
const RELIEF := 0.7       ## force du modelé cuit dans les couleurs des dunes
const NIGHT_DIM := 0.7    ## la nuit, le sable plus sombre que l'argile : les toits ressortent (maquette)

var radius := 20.0        ## le sol de la ville : zone constructible et marge (caméra, palmiers)
var center := Vector3.ZERO
## La carte de l'appli (KingdomMap) : seed_value, build_radius(), river_offset(p), river_point(s)...
var map


func _init(p_map) -> void:
	map = p_map
	radius = compute_radius()


func compute_radius() -> float:
	return map.build_radius() + KingdomMap.CELL * 0.5 + MARGIN


## Partout du sable : la ville ne bute sur aucun bord.
func inside(_p: Vector3, _inset := 0.0) -> bool:
	return true


func clamp_in(p: Vector3, _inset := 0.0) -> Vector3:
	return p


## Demi-largeur visible du fleuve en un point : celle des règles près de la ville, plus large au loin.
func river_half(p: Vector3) -> float:
	var d := Vector2(p.x, p.z).length()
	return KingdomMap.CREEK_HALF * lerpf(1.0, 2.2, smoothstep(radius + 8.0, 140.0, d))


## Hauteur du sable : plat dans la ville, des dunes au-delà, un lit creusé sous le fleuve.
## Comme la maquette, les dunes montent vite passé la ville et la rive d'en face : du relief dès le
## second plan, de plus en plus haut vers l'horizon.
func height(p: Vector3) -> float:
	var d := Vector2(p.x, p.z).length()
	var k := smoothstep(radius + 1.0, radius + 22.0, d)
	var x := p.x
	var z := p.z
	# Des crêtes longues et molles, dans deux directions, un peu tordues, et des plus courtes dessus.
	var a := sin(x * 0.041 + z * 0.017 + 1.3 + sin(z * 0.023) * 1.6)
	var b := sin(-x * 0.019 + z * 0.047 + 0.4 + sin(x * 0.031) * 1.2)
	var c := sin(x * 0.11 - z * 0.07 + 2.1) * 0.25
	var e := sin(x * 0.068 + z * 0.093 + 0.7 + sin(x * 0.05 - z * 0.02) * 1.4) * 0.4
	var dune := (a * 0.6 + b * 0.5 + c + e) * 0.45 + 0.55
	var amp := lerpf(2.0, 8.0, smoothstep(30.0, 160.0, d))
	var h := maxf(dune, 0.0) * k * amp
	# La vallée du fleuve : les dunes s'aplatissent, puis la berge descend sous l'eau. Plus les dunes
	# sont hautes, plus la vallée est large : pas de falaise au bord de l'eau.
	var off := absf(map.river_offset(p))
	var half := river_half(p)
	h *= smoothstep(half + 2.0, half + 8.0 + amp * 3.0, off)
	h += -0.55 * (1.0 - smoothstep(half * 0.7, half + 1.6, off))
	return h


## Couleur du sable : plus clair sur les crêtes, plus chaud dans les creux, mouillé au bord de l'eau,
## clair autour de la tour. `color_at` (la couleur des cases de KingdomView) peut la remplacer près de la ville.
func color(p: Vector3, h: float) -> Color:
	var d := Vector2(p.x, p.z).length()
	var col := Color(SAND)
	var hill := smoothstep(30.0, 160.0, d)
	var rel := h / maxf(lerpf(2.0, 8.0, hill), 0.01)
	col = col.lerp(Color(SAND_LIGHT), clampf(rel - 0.55, 0.0, 1.0) * 0.8)
	col = col.lerp(Color(SAND_DARK), clampf(0.4 - rel, 0.0, 0.4) * 0.9 * smoothstep(radius, radius + 20.0, d))
	var off := absf(map.river_offset(p))
	var half := river_half(p)
	col = col.lerp(Color(BANK), (1.0 - smoothstep(half + 0.2, half + 2.4, off)) * 0.85)
	return col


## Le sol : des anneaux autour de la tour, de plus en plus espacés.
func top_mesh(_color_at := Callable()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c0 := center
	c0.y = height(c0)
	st.set_color(color(c0, c0.y))
	st.add_vertex(c0)
	for k in range(1, RINGS + 1):
		var f := float(k) / RINGS
		var r := FAR * f * f
		for m in SEG:
			var a := TAU * m / SEG
			var p := center + Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = height(p)
			st.set_color(color(p, p.y))
			st.add_vertex(p)
	for m in SEG:
		var n := (m + 1) % SEG
		st.add_index(0)
		st.add_index(1 + m)
		st.add_index(1 + n)
	for k in range(1, RINGS):
		var a0 := 1 + (k - 1) * SEG
		var a1 := 1 + k * SEG
		for m in SEG:
			var n := (m + 1) % SEG
			st.add_index(a0 + m)
			st.add_index(a1 + n)
			st.add_index(a0 + n)
			st.add_index(a0 + m)
			st.add_index(a1 + m)
			st.add_index(a1 + n)
	st.generate_normals()
	# Le modelé des dunes, cuit dans les couleurs (ombres douces de la maquette) : plus clair sur les
	# pentes tournées vers une lumière fixe venue de la gauche et de derrière la vue d'accueil, plus
	# sombre de l'autre côté. Il se lit de jour comme de nuit ; le sol plat ne change pas.
	var arrays := st.commit_to_arrays()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var yaw := KingdomView.HOME_YAW
	var flat := Vector3(-sin(yaw), 0, -cos(yaw)).rotated(Vector3.UP, 1.9)
	var light := (flat * cos(0.6) + Vector3.UP * sin(0.6)).normalized()
	var base := light.y
	for i in colors.size():
		var f := 1.0 + clampf(normals[i].dot(light) - base, -0.5, 0.5) * RELIEF
		var col := colors[i]
		colors[i] = Color(col.r * f, col.g * f, col.b * f, col.a)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## L'eau : un ruban le long du fleuve, d'un bout à l'autre de l'horizon, avec des points sur les
## berges pour les lucioles (`banks`, rempli au passage).
func water_mesh(banks: PackedVector3Array) -> ArrayMesh:
	var st := Geo.begin()
	var down := Vector3(0, WATER_Y, 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 5
	banks.clear()
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var s := -FAR
	while s <= FAR:
		var c: Vector3 = map.river_point(s)
		var n: Vector3 = map.river_normal(s)
		var w := river_half(c) + 0.4
		var l := c - n * w + down
		var r := c + n * w + down
		if s > -FAR:
			Geo.quad(st, prev_l, l, r, prev_r, Color.WHITE, Vector3.UP)
			if Vector2(c.x, c.z).length() < 70.0 and rng.randf() < 0.35:
				var side := 1.0 if rng.randf() < 0.5 else -1.0
				banks.append(c + n * side * rng.randf_range(w + 0.4, w + 3.0) + Vector3(0, rng.randf_range(0.3, 1.6), 0))
		prev_l = l
		prev_r = r
		# Des pas courts près de la ville, longs au loin.
		s += clampf(absf(s) * 0.05, 0.6, 6.0)
	return st.commit()
