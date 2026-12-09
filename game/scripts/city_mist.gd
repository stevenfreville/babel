class_name CityMist
extends MeshInstance3D
## La brume de la cité (Steven, 9 décembre : « un peu d'atmosphère qui passe autour de la tour, devant,
## comme de la brume », pour le contraste et la texture ; puis « monte la »). Un anneau de brume à
## mi-hauteur de la tour, qui s'enroule lentement autour de ses étages et passe devant ses murs, plus épais
## au lever et au coucher. Le volume est un cylindre autour de la tour, que shaders/city_mist.gdshader
## traverse rayon par rayon. La brume du fleuve et du lointain reste à Mist. Elle s'efface en mode Bâtir.

const NOISE := "res://textures/vfx/flot-bruit.png"
const LOW := 0.3          ## le bas de l'anneau, en part de la hauteur de la tour
const HIGH := 0.66        ## son haut
const REACH := 7.0        ## jusqu'où il s'écarte du mur (m)

var placing := false      ## mode Bâtir : elle s'efface
var off := false          ## débogage : pas de brume
var _amount := 1.0
var _key := ""


func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/city_mist.gdshader")
	m.set_shader_parameter("noise_tex", load(NOISE))
	# Après la brume du fleuve (-2), avant les fumées et les lueurs.
	m.render_priority = -1
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


## L'anneau suit la hauteur de la tour.
func build(tower: Tower) -> void:
	var top := tower.top_y()
	var key := "%.2f" % top
	if key == _key:
		return
	_key = key
	var low := top * LOW
	var high := top * HIGH
	var r := tower.radius_at(low) + REACH
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = high - low
	cyl.radial_segments = 32
	cyl.rings = 1
	mesh = cyl
	global_transform = Transform3D(Basis.IDENTITY, Vector3(0, (low + high) * 0.5, 0))
	var m := material_override as ShaderMaterial
	m.set_shader_parameter("low", low)
	m.set_shader_parameter("high", high)
	m.set_shader_parameter("wall", tower.radius_at((low + high) * 0.5))
	m.set_shader_parameter("radius", r)


func _process(delta: float) -> void:
	var target := 0.0 if placing else 1.0
	if not is_equal_approx(_amount, target):
		_amount = move_toward(_amount, target, delta * 2.0)
		(material_override as ShaderMaterial).set_shader_parameter("amount", _amount)
	visible = not off and _amount > 0.0
