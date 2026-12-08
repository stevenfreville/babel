class_name Look
## Lumière et ambiance communes au jeu et à la démo : environnement, soleil, flou de maquette.


## Crée l'environnement et le soleil sous `parent`. Renvoie [Environment, DirectionalLight3D, matériau du ciel ou null].
## `with_sky` : le ciel en dégradé (île, désert de l'appli), sinon un fond uni.
static func environment(parent: Node, with_sky := Island.ON) -> Array:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	var sky_mat: ShaderMaterial = null
	if with_sky:
		sky_mat = ShaderMaterial.new()
		sky_mat.shader = load("res://shaders/sky.gdshader")
		var sky := Sky.new()
		sky.sky_material = sky_mat
		sky.radiance_size = Sky.RADIANCE_SIZE_32
		env.sky = sky
		env.background_mode = Environment.BG_SKY
		# Le ciel garde ses couleurs : la brume ne touche que la cité et la mer de nuages.
		env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Sur l'île, pas de courbe de tons : elle ternissait le ciel pastel.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR if with_sky else Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0 if with_sky else 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	# Pas d'ombres calculées : les ombres douces sont dessinées par Shadows.
	sun.shadow_enabled = false
	parent.add_child(sun)
	return [env, sun, sky_mat]


## Flou de maquette en plein écran, sous l'interface.
static func tilt_shift(parent: Node) -> ColorRect:
	var post := CanvasLayer.new()
	post.layer = 1
	parent.add_child(post)
	var tilt := ColorRect.new()
	tilt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tiltshift.gdshader")
	tilt.material = mat
	post.add_child(tilt)
	return tilt


## Moins de flou de près, sinon on ne voit plus que la bande nette.
static func tilt_for_distance(tilt: ColorRect, dist: float) -> void:
	(tilt.material as ShaderMaterial).set_shader_parameter("strength", remap(clampf(dist, 12.0, 46.0), 12.0, 46.0, 0.35, 1.0))
