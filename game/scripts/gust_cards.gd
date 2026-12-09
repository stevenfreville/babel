class_name GustCards
extends Node3D
## Les flots de la tempête de sable (Strike) : de larges bandes de sable qui roulent au ras du sol dans
## le sens du vent, à travers la cité et devant elle (maquette art/ui/calamites-phases/fonds/jour-4-frappe.jpg).
## Une seule nappe, posée à TOP mètres au-dessus du sable : c'est le toit du volume que
## shaders/sand_flow.gdshader traverse rayon par rayon (hauteur des flots, lumière, fondu contre les murs).

const NOISE := "res://textures/vfx/flot-bruit.png"
const TOP := 2.4          ## hauteur des plus gros flots (m)
const GRID := 40          ## mailles par côté : la nappe épouse le sable
const REACH := 3.5        ## demi-côté de la nappe, en rayons de cité

var ground_at := Callable()
var sun: DirectionalLight3D  ## les pentes s'éclairent de son côté
var amount := 0.0            ## 0 : aucun ; 1 : la tempête bat son plein
var tint := Color(0.92, 0.78, 0.6)
var _mi: MeshInstance3D
var _mat: ShaderMaterial


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sand_flow.gdshader")
	_mat.set_shader_parameter("noise_tex", load(NOISE))
	_mat.set_shader_parameter("top", TOP)
	_mi = MeshInstance3D.new()
	_mi.top_level = true
	_mi.material_override = _mat
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.visible = false
	add_child(_mi)


## Les flots partent avec `wind` (à plat), sur une cité de `radius` mètres.
func start(wind: Vector3, radius: float) -> void:
	var w := Vector3(wind.x, 0, wind.z).normalized()
	# Centrés un peu vers la caméra : c'est devant la cité, entre elle et nous, qu'on les voit le mieux.
	var center := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam:
		var to_cam := Vector3(cam.global_position.x, 0, cam.global_position.z)
		if to_cam.length() > 0.1:
			center = to_cam.normalized() * radius * 0.8
	var half := radius * REACH
	_mi.mesh = _grid(center, half)
	_mi.global_transform = Transform3D.IDENTITY
	_mat.set_shader_parameter("wind", Vector2(w.x, w.z))
	_mat.set_shader_parameter("center", Vector2(center.x, center.z))
	_mat.set_shader_parameter("radius", half)


## Une nappe carrée posée sur le sable (le shader la monte à TOP).
func _grid(center: Vector3, half: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in GRID + 1:
		for i in GRID + 1:
			var p := center + Vector3(lerpf(-half, half, float(i) / GRID), 0, lerpf(-half, half, float(j) / GRID))
			p.y = float(ground_at.call(p)) if ground_at.is_valid() else 0.0
			verts.append(p)
	for j in GRID:
		for i in GRID:
			var a := j * (GRID + 1) + i
			idx.append_array([a, a + 1, a + GRID + 1, a + 1, a + GRID + 2, a + GRID + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Le shader monte la nappe : la boîte doit le savoir, sinon elle disparaît en bord d'écran.
	mesh.custom_aabb = mesh.get_aabb().grow(TOP)
	return mesh


func _process(_delta: float) -> void:
	_mi.visible = amount > 0.0 and _mi.mesh != null
	if not _mi.visible:
		return
	var to_sun := Vector2(0.5, 0.5)
	if sun:
		var z := sun.global_transform.basis.z
		if Vector2(z.x, z.z).length() > 0.01:
			to_sun = Vector2(z.x, z.z)
	_mat.set_shader_parameter("amount", amount)
	_mat.set_shader_parameter("sun", to_sun)
	# Le dessus clair, le cœur des flots plus sombre et plus chaud.
	_mat.set_shader_parameter("crest", Color(tint.r * 1.0, tint.g * 0.98, tint.b * 0.94))
	_mat.set_shader_parameter("trough", Color(tint.r * 0.66, tint.g * 0.58, tint.b * 0.52))
