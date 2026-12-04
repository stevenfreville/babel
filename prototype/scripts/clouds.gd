class_name Clouds
extends Node3D
## Quelques nuages ronds et simples qui tournent lentement autour de la tour,
## avec leurs ombres douces qui glissent sur la ville.

const COUNT := 8

var clouds: Array[MeshInstance3D] = []
var angle := PackedFloat32Array()
var radius := PackedFloat32Array()
var height := PackedFloat32Array()
var speed := PackedFloat32Array()
var size := PackedFloat32Array()
var shadow_mm: MultiMesh
var shadow_node: MultiMeshInstance3D


func build() -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/cloud.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var white := Geo.col("#fbf7f0")
	var entries := []
	for i in COUNT:
		var st := Geo.begin()
		var puffs := rng.randi_range(3, 5)
		var s := rng.randf_range(3.0, 5.0)
		for k in puffs:
			var x := (k - (puffs - 1) * 0.5) * s * 0.9 + rng.randf_range(-0.4, 0.4)
			var r := s * rng.randf_range(0.7, 1.05) * (1.0 - absf(k - (puffs - 1) * 0.5) * 0.18)
			Geo.sphere(st, Vector3(x, rng.randf_range(-0.3, 0.5), rng.randf_range(-0.8, 0.8)), r, 5, 9, white)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3(1, 0.5, 0.8)
		add_child(mi)
		clouds.append(mi)
		angle.append(TAU * i / COUNT + rng.randf_range(-0.3, 0.3))
		radius.append(rng.randf_range(18.0, 60.0))
		height.append(rng.randf_range(20.0, 28.0))
		speed.append(rng.randf_range(0.006, 0.012))
		size.append(s * puffs * 0.9)
		entries.append(Shadows.entry(Vector3.ZERO, Vector2.ONE, 0.0, 0.0, 1.0, 0.4, true))
	shadow_node = Shadows.make_multimesh(entries, Shadows.make_material(false))
	shadow_mm = shadow_node.multimesh
	add_child(shadow_node)
	_process(0.0)


func _process(delta: float) -> void:
	for i in COUNT:
		angle[i] += speed[i] * delta
		var a := angle[i]
		var p := Vector3(cos(a) * radius[i], height[i], sin(a) * radius[i])
		clouds[i].position = p
		clouds[i].rotation.y = -a
		var b := Basis(Vector3.UP, -a).scaled(Vector3(size[i] * 1.2, 1, size[i] * 0.7))
		shadow_mm.set_instance_transform(i, Transform3D(b, Vector3(p.x, Shadows.Y, p.z)))
		shadow_mm.set_instance_custom_data(i, Color(height[i], 1.0, 0.4, 1.0))
