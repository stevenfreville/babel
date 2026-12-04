class_name Shadows
extends Node3D
## Ombres douces des bâtiments, de la tour et des palmiers : deux MultiMesh de formes floues,
## étirées par le shader selon le soleil. Coût minime, aucune passe d'ombre.

const Y := 0.09   ## juste au-dessus des îlots et de la place

var mat_square: ShaderMaterial
var mat_round: ShaderMaterial


static func soft_mask(square: bool) -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_SQUARE if square else GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


static func make_material(square: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/shadow.gdshader")
	m.set_shader_parameter("mask", soft_mask(square))
	return m


static func plane() -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(1, 1)
	p.subdivide_width = 4
	p.subdivide_depth = 4
	return p


## Une ombre : position au sol, taille, rotation, hauteur de l'objet, bout, opacité, détachée ou non.
static func entry(pos: Vector3, size: Vector2, rot: float, height: float, tip: float, alpha: float, detached := false) -> Array:
	return [Transform3D(Basis(Vector3.UP, rot).scaled(Vector3(size.x, 1, size.y)), Vector3(pos.x, Y, pos.z)),
		Color(height, tip, alpha, 1.0 if detached else 0.0)]


static func make_multimesh(entries: Array, material: ShaderMaterial) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = plane()
	mm.instance_count = entries.size()
	for i in entries.size():
		mm.set_instance_transform(i, entries[i][0])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, entries[i][1])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-120, -1, -120), Vector3(240, 4, 240))
	return mmi


func build(city: City, tower: Tower) -> void:
	mat_square = make_material(true)
	mat_round = make_material(false)
	var squares := []
	var rounds := []
	for h: Array in city.house_info:
		var pos: Vector3 = h[0]
		var rot: float = h[1]
		var s: float = h[2]
		var sy: float = h[3]
		var tall: bool = h[4] == 2
		var size := Vector2(2.1, 1.95) if tall else Vector2(1.95, 1.75)
		squares.append(entry(pos, size * s, rot, (2.0 if tall else 1.35) * sy, 0.9, 0.8))
	squares.append(entry(city.temple_pos, Vector2(5.6, 5.6), 0.0, 3.0, 0.5, 0.8))
	rounds.append(entry(Vector3.ZERO, Vector2.ONE * (Tower.R0 + 0.5) * 2.0, 0.0, tower.top_y() + 1.0, 0.6, 0.85))
	rounds.append(entry(city.granary_pos, Vector2(4.6, 4.6), 0.0, 3.0, 0.45, 0.8))
	for k in city.kilns:
		rounds.append(entry(k, Vector2(2.3, 2.3), 0.0, 1.7, 0.35, 0.75))
	for xf in city.palm_xf:
		var s := xf.basis.get_scale().y
		rounds.append(entry(xf.origin, Vector2(2.6, 2.6) * s, 0.0, 2.7 * s, 1.0, 0.5, true))
		rounds.append(entry(xf.origin, Vector2(0.6, 0.6) * s, 0.0, 0.0, 1.0, 0.5))
	add_child(make_multimesh(squares, mat_square))
	add_child(make_multimesh(rounds, mat_round))
