class_name CloudSea
extends Node3D
## La mer de nuages sous l'île : un grand tapis doux, et des centaines de boules de coton (des disques
## tournés vers la caméra) serrées contre le pied de l'île puis de plus en plus grosses au loin.
## Les boules sont transparentes : on les retrie de la plus lointaine à la plus proche quand la
## caméra bouge vraiment.

const LEVEL := -9.0

var sea_mat := ShaderMaterial.new()
var puff_mat := ShaderMaterial.new()
var _puffs: MeshInstance3D
var spots: Array = []          # [position, largeur, hauteur, graine]
var _sorted_from := Vector3.INF


func build(island_r: float, center := Vector3.ZERO) -> void:
	sea_mat.shader = load("res://shaders/cloud_sea.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1400)
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.material_override = sea_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position = Vector3(center.x, LEVEL - 1.5, center.z)
	add_child(sea)

	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	# Contre le pied de l'île : petites boules serrées qui cachent la pointe.
	for i in 70:
		var a := rng.randf() * TAU
		var d := island_r * rng.randf_range(0.6, 1.25)
		var w := rng.randf_range(7.0, 13.0)
		spots.append([center + Vector3(cos(a) * d, LEVEL + rng.randf_range(-1.0, 2.5), sin(a) * d), w, w * rng.randf_range(0.55, 0.75), rng.randf()])
	# Tout autour, de plus en plus loin et de plus en plus gros.
	for i in 230:
		var a := rng.randf() * TAU
		var f := rng.randf()
		var d := island_r * lerpf(1.2, 9.0, f * f)
		var w := lerpf(12.0, 55.0, f) * rng.randf_range(0.7, 1.3)
		spots.append([center + Vector3(cos(a) * d, LEVEL + rng.randf_range(-2.0, 1.5) + f * 4.0, sin(a) * d), w, w * rng.randf_range(0.45, 0.65), rng.randf()])

	puff_mat.shader = load("res://shaders/cloud_puff.gdshader")
	_puffs = MeshInstance3D.new()
	_puffs.material_override = puff_mat
	_puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Les sommets ne portent que le centre des boules : la vraie taille est bien plus grande.
	_puffs.custom_aabb = AABB(center - Vector3(island_r * 10.0, 30.0, island_r * 10.0), Vector3(island_r * 20.0, 60.0, island_r * 20.0))
	add_child(_puffs)
	_sort(Vector3(0, 30, 80))


func set_far_color(c: Color) -> void:
	sea_mat.set_shader_parameter("far_color", c)
	puff_mat.set_shader_parameter("far_color", c)


## Range les boules de la plus lointaine à la plus proche, vues depuis `eye`, et refait le maillage :
## un seul maillage de quads (pas de MultiMesh). Sur le Pixel (PowerVR, ANGLE), les MultiMesh de la
## mer et des particules se mélangeaient : des boules de nuage apparaissaient sur l'île.
## Chaque quad : ses 4 sommets au centre de la boule, UV pour le coin, UV2 pour la taille, COLOR.r
## pour la graine ; le shader le tourne vers la caméra et lui donne sa taille.
func _sort(eye: Vector3) -> void:
	_sorted_from = eye
	spots.sort_custom(func(p: Array, q: Array) -> bool:
		return eye.distance_squared_to(p[0]) > eye.distance_squared_to(q[0]))
	var n := spots.size()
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
		var s: Array = spots[i]
		var size := Vector2(s[1], s[2])
		var c := Color(s[3], 0, 0, 1)
		for k in 4:
			verts[i * 4 + k] = s[0]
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
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_puffs.mesh = mesh


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(_sorted_from) > 12.0:
		_sort(cam.global_position)
