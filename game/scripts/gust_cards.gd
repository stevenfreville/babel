class_name GustCards
extends Node3D
## Les rafales de la tempête de sable (Strike) : des traînées de sable générées (textures/vfx/sable-rafale,
## grises et détourées) posées au ras du sol et éclairées par la scène comme la masse (mass_card.gdshader).
## Elles balaient la cité dans le sens du vent : chacune naît, file, s'effiloche et renaît ailleurs.

const TEX := "res://textures/vfx/sable-rafale.png"
const COUNT := 10
const SPEED := 8.0      ## m/s
const LIFE := 2.6       ## s : le temps de traverser une rue puis de se dissoudre
const SQUASH := 0.45    ## au ras du sol : plus basses que l'image

var ground_at := Callable()
var amount := 0.0       ## 0 : aucune ; 1 : la tempête bat son plein
var tint := Color(0.92, 0.78, 0.6)
var haze := Color(0.8, 0.65, 0.45)
var _cards: Array[Dictionary] = []
var _wind := Vector3.LEFT
var _radius := 12.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var tex: Texture2D = load(TEX)
	var aspect := float(tex.get_height()) / tex.get_width()
	for k in COUNT:
		var mesh := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, aspect, 0), Vector3(-0.5, aspect, 0)])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/mass_card.gdshader")
		mat.set_shader_parameter("mass_tex", tex)
		mat.set_shader_parameter("seed", float(k) * 2.3)
		mat.set_shader_parameter("grounded", true)
		# Du sable fin dans la lumière : presque pas de relief, flou (les mèches de l'image fondues en
		# traînées), traversé de lumière, un peu voilé de la couleur de l'air.
		mat.set_shader_parameter("detail", 0.2)
		mat.set_shader_parameter("relief", 1.6)
		mat.set_shader_parameter("ao", 0.2)
		mat.set_shader_parameter("under", 0.05)
		mat.set_shader_parameter("backlight", 0.3)
		# Elles portent leur couleur : éclairées par la scène, le GPU du Pixel les rendait sombres.
		mat.set_shader_parameter("self_lit", 1.0)
		mat.set_shader_parameter("up_normal", 1.0)
		mat.set_shader_parameter("boil", 2.0)
		mat.set_shader_parameter("soft", 0.9)
		mat.set_shader_parameter("haze_amount", 0.15)
		mat.set_shader_parameter("foot_veil", 0.3)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 30, 80))
		mi.visible = false
		add_child(mi)
		_cards.append({"mi": mi, "mat": mat, "cycle": -1, "from": Vector3.ZERO, "w": 20.0, "off": float(k) / COUNT})


## Les rafales partent avec `wind` (à plat), sur une cité de `radius` mètres.
func start(wind: Vector3, radius: float) -> void:
	_wind = Vector3(wind.x, 0, wind.z).normalized()
	_radius = radius
	_rng.randomize()
	for c in _cards:
		c.cycle = -1


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null or amount <= 0.0:
		for c in _cards:
			(c.mi as MeshInstance3D).visible = false
		return
	# L'image file de sa partie dense vers ses mèches : on la retourne quand le vent va vers la gauche.
	var flip := cam.global_transform.basis.x.dot(_wind) < 0.0
	var side := _wind.cross(Vector3.UP)
	# Le côté de la caméra : la plupart des traînées passent devant la cité, entre elle et nous.
	var eye := cam.global_position
	if side.dot(Vector3(eye.x, 0, eye.z)) < 0.0:
		side = -side
	for c in _cards:
		var ph: float = _t / LIFE + float(c.off)
		var cycle := int(floorf(ph))
		var u := ph - cycle
		if cycle != c.cycle:
			# Une nouvelle traînée : en amont de la cité, sur une ligne au hasard à travers elle.
			c.cycle = cycle
			c.w = _rng.randf_range(30.0, 50.0)
			c.from = -_wind * (_radius * 0.8 + _rng.randf_range(0.0, 8.0)) + side * _rng.randf_range(-_radius * 0.5, _radius * 2.3)
		var w: float = c.w
		var p: Vector3 = c.from + _wind * (SPEED * LIFE * u)
		var g := float(ground_at.call(p)) if ground_at.is_valid() else 0.0
		var h := w * SQUASH * 0.56
		var mi: MeshInstance3D = c.mi
		mi.visible = true
		mi.position = Vector3(p.x, g - h * 0.12, p.z)
		mi.scale = Vector3(w, w * SQUASH, 1.0)
		var mat: ShaderMaterial = c.mat
		mat.set_shader_parameter("flip", flip)
		mat.set_shader_parameter("fade", sin(u * PI) * amount * 0.85)
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("haze", haze)
		mat.set_shader_parameter("base_y", g)
		mat.set_shader_parameter("foot_h", h * 0.25)
