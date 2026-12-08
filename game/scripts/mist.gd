class_name Mist
extends MeshInstance3D
## La brume du désert, comme sur la maquette : des voiles bas sur le fleuve, plus grands au loin, et
## quelques bancs sur les dunes de l'horizon derrière la ville. Un seul maillage (shaders/mist.gdshader),
## trié du plus loin au plus près quand la caméra bouge vraiment (les voiles sont transparents).

var _spots: Array = []   ## [position, largeur, hauteur, graine, force]
var _sorted_from := Vector3.INF


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mist.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `map` : la carte (le fleuve) ; `forward` : la direction où regarde la vue d'accueil, à plat.
func build(map: KingdomMap, desert: Desert, forward: Vector3) -> void:
	_spots.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed_value + 31
	# Sur le fleuve : des voiles serrés, plus grands en s'éloignant.
	var s := -170.0
	while s < 170.0:
		var c: Vector3 = map.river_point(s)
		var far := smoothstep(20.0, 170.0, absf(s))
		var w := lerpf(13.0, 42.0, far) * rng.randf_range(0.75, 1.3)
		var h := w * rng.randf_range(0.28, 0.4)
		var side := map.river_normal(s) * rng.randf_range(-1.0, 1.0) * desert.river_half(c)
		var p := c + side + Vector3(0, h * 0.3 - 0.1, 0)
		# Juste derrière la ville, plus léger : on doit encore voir les maisons du fond.
		var near := smoothstep(22.0, 50.0, Vector2(c.x, c.z).length())
		_spots.append([p, w, h, rng.randf(), lerpf(0.6, 1.0, near)])
		s += lerpf(6.0, 16.0, far) * rng.randf_range(0.8, 1.2)
	# Des nappes basses juste derrière le fleuve, comme sur la maquette de nuit : la rive d'en face et
	# le pied des dunes se perdent dans la brume.
	for k in 10:
		var a := rng.randf_range(-0.75, 0.75)
		var dir := forward.rotated(Vector3.UP, a)
		var p := dir * rng.randf_range(55.0, 115.0)
		var w := rng.randf_range(30.0, 60.0)
		var h := w * rng.randf_range(0.14, 0.2)
		p.y = desert.height(p) + h * 0.2
		_spots.append([p, w, h, rng.randf(), rng.randf_range(0.45, 0.75)])
	# Des bancs sur les dunes lointaines, dans le champ de la vue d'accueil.
	for k in 14:
		var a := rng.randf_range(-0.9, 0.9)
		var dir := forward.rotated(Vector3.UP, a)
		var d := rng.randf_range(110.0, 260.0)
		var p := dir * d
		var w := rng.randf_range(50.0, 110.0)
		var h := w * rng.randf_range(0.12, 0.2)
		p.y = desert.height(p) + h * 0.25
		_spots.append([p, w, h, rng.randf(), rng.randf_range(0.5, 0.9)])
	_sorted_from = Vector3.INF
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	_sort(cam.global_position if cam else -forward * 60.0 + Vector3(0, 30, 0))


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and not _spots.is_empty() and cam.global_position.distance_to(_sorted_from) > 15.0:
		_sort(cam.global_position)


func _sort(eye: Vector3) -> void:
	_sorted_from = eye
	_spots.sort_custom(func(p: Array, q: Array) -> bool:
		return eye.distance_squared_to(p[0]) > eye.distance_squared_to(q[0]))
	var n := _spots.size()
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
	for i in n:
		var sp: Array = _spots[i]
		var size := Vector2(sp[1], sp[2])
		var c := Color(sp[3], sp[4], 0, 1)
		for k in 4:
			verts[i * 4 + k] = sp[0]
			uvs[i * 4 + k] = corners[k]
			uv2s[i * 4 + k] = size
			cols[i * 4 + k] = c
		var b := i * 4
		var o := i * 6
		idx[o] = b
		idx[o + 1] = b + 1
		idx[o + 2] = b + 2
		idx[o + 3] = b
		idx[o + 4] = b + 2
		idx[o + 5] = b + 3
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
	custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
