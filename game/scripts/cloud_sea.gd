class_name CloudSea
extends Node3D
## La mer de nuages sous l'île : un grand tapis doux, et des centaines de boules de coton (des disques
## tournés vers la caméra) serrées contre le pied de l'île puis de plus en plus grosses au loin.
## Les boules sont transparentes : on les retrie de la plus lointaine à la plus proche quand la
## caméra bouge vraiment.

const LEVEL := -9.0

var sea_mat := ShaderMaterial.new()
var puff_mat := ShaderMaterial.new()
var multi := MultiMesh.new()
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
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = quad
	multi.instance_count = spots.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = multi
	mi.material_override = puff_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(center - Vector3(island_r * 10.0, 30.0, island_r * 10.0), Vector3(island_r * 20.0, 60.0, island_r * 20.0))
	add_child(mi)
	_sort(Vector3(0, 30, 80))


func set_far_color(c: Color) -> void:
	sea_mat.set_shader_parameter("far_color", c)
	puff_mat.set_shader_parameter("far_color", c)


## Range les boules de la plus lointaine à la plus proche, vues depuis `eye`.
func _sort(eye: Vector3) -> void:
	_sorted_from = eye
	spots.sort_custom(func(p: Array, q: Array) -> bool:
		return eye.distance_squared_to(p[0]) > eye.distance_squared_to(q[0]))
	for i in spots.size():
		var s: Array = spots[i]
		var b := Basis.from_scale(Vector3(s[1], s[2], 1.0))
		multi.set_instance_transform(i, Transform3D(b, s[0]))
		multi.set_instance_custom_data(i, Color(s[3], 0, 0, 0))


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(_sorted_from) > 12.0:
		_sort(cam.global_position)
