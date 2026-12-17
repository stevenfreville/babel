class_name SunMap
extends Node
## Les ombres portées de la cité (référence : art/bible/04-minimal/heros-v2-jour.jpg) : une image de la cité
## vue du soleil (de la lune, la nuit), où chaque pixel dit à quelle distance la lumière s'arrête. Le sable,
## les maisons et la tour la lisent (sun_map.gdshaderinc) pour savoir s'ils sont à l'ombre.
##
## Pas les ombres de Godot : en rendu Compatibilité, elles redessinent toute la scène une fois de plus et
## changent toutes les couleurs (la lumière s'ajoute après la courbe sRGB). Ici l'image n'est refaite que
## quand la cité change ou quand le soleil a assez tourné ; le reste du temps, elle ne coûte que sa lecture.

const SIZE := 1536             ## côté de l'image, en pixels
const LAYER := 1 << 19         ## la couche des doubles qui font de l'ombre : seule la caméra du soleil la voit
const TURN := 0.012            ## on refait l'image quand le soleil a tourné d'autant (radians, 0,7 degré)
const BACK := 130.0            ## recul de la caméra du soleil, en mètres
const DEPTH := 260.0           ## profondeur couverte par l'image
const MARGIN := 4.0            ## au-delà de la zone constructible : le rempart et les premiers palmiers
const REACH_MIN := 22.0

var off := false               ## l'interrupteur de test (mot no_sunmap de DEBUG_FILE)

var _view: KingdomView
var _sun: DirectionalLight3D
var _port: SubViewport
var _eye: Camera3D
var _doubles: Node3D
var _mat: ShaderMaterial
var _clips := {}               ## hauteur de coupe -> matière (les murs des chantiers)
var _dir := Vector3.ZERO       ## la lumière de l'image actuelle
var _wait := -1                ## images à attendre avant de refaire les doubles, -1 rien à faire


## Le rayon couvert autour de la tour : la zone constructible, son rempart et un peu de sable.
static func reach(map: KingdomMap) -> float:
	return maxf(map.build_radius() + KingdomMap.CELL * 0.5 + MARGIN, REACH_MIN)


func setup(view: KingdomView, sun: DirectionalLight3D, main_cam: Camera3D) -> void:
	_view = view
	_sun = sun
	main_cam.cull_mask &= ~LAYER
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sun_cast.gdshader")
	_doubles = Node3D.new()
	add_child(_doubles)
	_port = SubViewport.new()
	_port.size = Vector2i(SIZE, SIZE)
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_port.msaa_3d = Viewport.MSAA_DISABLED
	add_child(_port)
	_eye = Camera3D.new()
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.cull_mask = LAYER
	_eye.near = 0.0
	_eye.far = DEPTH
	var env := Environment.new()   # ni brume, ni halo, ni courbe de tons : la couleur est une distance
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.WHITE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	_eye.environment = env
	_port.add_child(_eye)
	_eye.current = true
	view.rebuilt.connect(changed)
	view.tower_changed.connect(changed)
	view.island_changed.connect(changed)
	if view.town:
		view.town.rampart.risen.connect(changed)   # pendant qu'il monte, son ombre est celle d'un mur au ras du sol
	changed()


## La cité a changé : on refera les doubles dans deux images, une fois les anciens nœuds vraiment partis.
func changed() -> void:
	_wait = 2


## À chaque image, après DayCycle : `k`, la force des ombres (0 à 1).
func update(k: float) -> void:
	if off:
		k = 0.0
	RenderingServer.global_shader_parameter_set("sun_map_k", k)
	if k <= 0.0:
		return
	if _wait >= 0:
		_wait -= 1
		if _wait < 0:
			_make_doubles()
			_shoot()
			return
	var dir := -_sun.global_basis.z
	if _dir != Vector3.ZERO and dir.angle_to(_dir) > TURN:
		_shoot()


## Un double de tout ce qui fait de l'ombre, avec la matière qui écrit la distance. Les doubles partagent les
## maillages (aucune copie) et la caméra de l'écran ne les voit pas.
func _make_doubles() -> void:
	for c in _doubles.get_children():
		c.free()
	for n in _view.casters():
		var d: GeometryInstance3D
		if n is MultiMeshInstance3D:
			d = MultiMeshInstance3D.new()
			d.multimesh = n.multimesh
		else:
			d = MeshInstance3D.new()
			d.mesh = n.mesh
		d.material_override = _cast_mat(n)
		d.layers = LAYER
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_doubles.add_child(d)
		d.global_transform = n.global_transform


## Les murs d'un chantier s'arrêtent à leur coupe (clay_site.gdshader) : leur ombre aussi.
func _cast_mat(n: GeometryInstance3D) -> ShaderMaterial:
	var mesh: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else n.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return _mat
	var m := mesh.surface_get_material(0) as ShaderMaterial
	var clip = m.get_shader_parameter("clip_y") if m and n.material_override == null else null
	if clip == null:
		return _mat
	if not _clips.has(clip):
		_clips[clip] = _mat.duplicate()
		_clips[clip].set_shader_parameter("clip_y", clip)
	return _clips[clip]


## L'image vue du soleil. Le bas du cadre tombe au bord de la zone, du côté d'où vient la lumière ; ce qui
## reste au-dessus couvre la tour.
func _shoot() -> void:
	_dir = -_sun.global_basis.z
	var r := reach(_view.map)
	var basis := Basis.looking_at(_dir, Vector3.UP)
	var up := basis.y
	var side := r * 2.0
	# Le sol, vu du soleil, est un disque aplati : on remonte le cadre pour qu'il en touche le bas.
	var lift := r * (1.0 - clampf(-_dir.y, 0.0, 1.0)) - 1.0
	var mid := up * lift
	_eye.size = side
	_eye.global_transform = Transform3D(basis, mid - _dir * BACK)
	# Du monde à l'image : x et y dans l'image (0 à 1), z la distance à la caméra du soleil (0 à 1).
	var o := _eye.global_position
	var x := basis.x / side
	var y := -up / side
	var z := _dir / DEPTH
	RenderingServer.global_shader_parameter_set("sun_map_xf", Projection(
		Vector4(x.x, y.x, z.x, 0), Vector4(x.y, y.y, z.y, 0), Vector4(x.z, y.z, z.z, 0),
		Vector4(0.5 - x.dot(o), 0.5 - y.dot(o), -z.dot(o), 1)))
	RenderingServer.global_shader_parameter_set("sun_map", _port.get_texture())
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE
