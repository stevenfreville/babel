class_name Glows
extends MeshInstance3D
## Les lueurs de la nuit, comme sur la maquette : un halo sur chaque torche de la rampe de la tour, la
## bouche rougeoyante des fours et une flaque de lumière chaude au sol devant eux. Un seul maillage de
## quads animé par shaders/glow.gdshader (pas de MultiMesh ni de lumières : rien de cher sur le Pixel).
## Invisible le jour (le shader suit `night`).

const TORCH := Color(1.0, 0.62, 0.26, 1.0)
const KILN := Color(1.0, 0.45, 0.16, 1.0)
const LANTERN := Color(1.0, 0.7, 0.36, 1.0)
const DOOR := Color(1.0, 0.68, 0.34, 0.75)   ## la lumière qui sort d'une porte, posée au sol
const LIGHTS := 20        ## points de lumière chaude sur les murs (4 par globale torch_N)
const TORCH_REACH := 3.8  ## portée de la lumière d'une torche, en mètres
const KILN_REACH := 6.5   ## d'un four (au-delà de 5 m, le shader le traite en four)

const FIRES := 8          ## points pris aux torches le temps d'une pluie de feu (set_fires)

var _spots: Array = []   ## [position, taille, teinte, au sol]
static var _lights: Array[Vector4] = []
static var _fires: Array[Vector4] = []


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/glow.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Refait toutes les lueurs : les torches de la tour et les fours (leurs centres au sol), et ce que pose
## TownGround : la flamme des lanternes et des braseros du rempart, la lumière au pied des portes.
func rebuild(torches: PackedVector3Array, kilns: Array[Vector3], lanterns := PackedVector3Array(), doors := PackedVector3Array()) -> void:
	set_lights(torches, kilns)
	_spots.clear()
	for p in lanterns:
		_spots.append([p, 0.8, LANTERN, false])
		_spots.append([Vector3(p.x, 0.0, p.z), 3.2, Color(LANTERN, 0.75), true])
	for p in doors:
		_spots.append([p, 3.2, Color(DOOR, 1.15), true])
		_spots.append([p + Vector3(0, 0.95, 0), 2.2, Color(DOOR, 0.45), false])
	for p in torches:
		_spots.append([p + Vector3(0, 0.08, 0), 1.1, TORCH, false])
	for k in kilns:
		_spots.append([k + Vector3(0, 0.55, 0), 2.6, KILN, false])
		_spots.append([k, 6.0, Color(KILN, 1.6), true])
	_build()


## La lumière chaude sur les murs et le sol (shaders/torch_light.gdshaderinc, globales torch_0 à
## torch_4) : les fours d'abord, puis des torches réparties sur toute la hauteur de la tour.
static func set_lights(torches: PackedVector3Array, kilns: Array[Vector3]) -> void:
	var pts: Array[Vector4] = []
	for k in kilns.slice(0, 4):
		pts.append(Vector4(k.x, k.y + 0.6, k.z, KILN_REACH))
	var n := torches.size()
	var take := mini(n, LIGHTS - pts.size())
	for i in take:
		var p := torches[int(float(i) * n / take)]
		pts.append(Vector4(p.x, p.y + 0.1, p.z, TORCH_REACH))
	_lights = pts
	_upload()


## La lumière des flammes et des impacts d'une pluie de feu (Strike) : [position, portée] ; elle prend
## la place des dernières torches tant qu'elle brûle. Vide : les torches reviennent.
static func set_fires(fires: Array[Vector4]) -> void:
	_fires = fires
	_upload()


## Les murs touchés par la pluie de feu (Strike) : [position, rayon], jusqu'à 8 ; la suie et les fissures
## rougeoyantes autour (torch_light.gdshaderinc, burn_at). Vide : plus rien ne brûle.
static func set_burns(burns: Array[Vector4]) -> void:
	var pts := burns.slice(0, 8)
	while pts.size() < 8:
		pts.append(Vector4.ZERO)
	for m in 2:
		RenderingServer.global_shader_parameter_set("burn_%d" % m,
				Projection(pts[m * 4], pts[m * 4 + 1], pts[m * 4 + 2], pts[m * 4 + 3]))


## Les bâtiments qui tremblent (shaders/tremor.gdshaderinc) : jusqu'à quatre chocs (xyz, w : amplitude en
## mètres) et l'oscillation de toute la cité au séisme.
static func set_tremors(points: Array[Vector4], sway: float) -> void:
	var pts := points.slice(0, 4)
	while pts.size() < 4:
		pts.append(Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("tremor_0", Projection(pts[0], pts[1], pts[2], pts[3]))
	RenderingServer.global_shader_parameter_set("tremor_sway", sway)


static func _upload() -> void:
	var pts := _lights.duplicate()
	while pts.size() < LIGHTS:
		pts.append(Vector4.ZERO)
	for i in mini(_fires.size(), FIRES):
		pts[LIGHTS - 1 - i] = _fires[i]
	for m in LIGHTS / 4:
		RenderingServer.global_shader_parameter_set("torch_%d" % m,
				Projection(pts[m * 4], pts[m * 4 + 1], pts[m * 4 + 2], pts[m * 4 + 3]))


func _build() -> void:
	var n := _spots.size()
	if n == 0:
		mesh = null
		return
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	verts.resize(n * 4)
	uvs.resize(n * 4)
	uv2s.resize(n * 4)
	cols.resize(n * 4)
	idx.resize(n * 6)
	var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in n:
		var s: Array = _spots[i]
		var p: Vector3 = s[0]
		var seed := 0.1 + float(i % 97) / 97.0
		var info := Vector2(s[1], -seed if s[3] else seed)
		for k in 4:
			verts[i * 4 + k] = p
			uvs[i * 4 + k] = corners[k]
			uv2s[i * 4 + k] = info
			cols[i * 4 + k] = s[2]
		var b := i * 4
		var o := i * 6
		idx[o] = b
		idx[o + 1] = b + 1
		idx[o + 2] = b + 2
		idx[o + 3] = b
		idx[o + 4] = b + 2
		idx[o + 5] = b + 3
		lo = lo.min(p)
		hi = hi.max(p)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	# Les sommets sont aux centres : la vraie boîte est plus grande de la taille des halos.
	custom_aabb = AABB(lo - Vector3(3, 3, 3), hi - lo + Vector3(6, 6, 6))
