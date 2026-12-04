extends Node3D
## Prototype visuel de Calamités : assemble la scène, sans gameplay.
## Lancement avec « -- --shots=<dossier> » : prend quelques captures puis quitte.

var env: Environment
var sun: DirectionalLight3D
var tower: Tower
var city: City
var people: People
var fx: Fx
var rig: CameraRig
var cycle: DayCycle
var hud: Hud
var tilt: ColorRect
var shadows: Shadows
var clouds: Clouds
var life: Life
## Plugin de fond d'écran animé. Chargé par son chemin : sur Android, le nom LiveWallpaper
## désigne aussi le plugin Java, et LiveWallpaper.new() renverrait rien.
const WallpaperScript := preload("res://addons/Android/LiveWallpaper/LiveWallpaper.gd")
var wallpaper: WallpaperScript


func _ready() -> void:
	Engine.max_fps = 60
	_environment()

	var city_mat := ShaderMaterial.new()
	city_mat.shader = load("res://shaders/city.gdshader")
	var person_mat := ShaderMaterial.new()
	person_mat.shader = load("res://shaders/person.gdshader")
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")

	tower = Tower.new()
	city = City.new()
	add_child(city)
	city.build(tower, city_mat, water_mat)

	shadows = Shadows.new()
	add_child(shadows)
	shadows.build(city, tower)

	clouds = Clouds.new()
	add_child(clouds)
	clouds.build()

	life = Life.new()
	add_child(life)
	life.build(city, tower, city_mat)

	people = People.new()
	add_child(people)
	people.setup(tower, city, person_mat, city_mat)

	fx = Fx.new()
	add_child(fx)
	fx.setup(city, tower)

	rig = CameraRig.new()
	add_child(rig)

	cycle = DayCycle.new()
	cycle.sun = sun
	cycle.env = env
	add_child(cycle)
	cycle.apply()

	var post := CanvasLayer.new()
	post.layer = 1
	add_child(post)
	tilt = ColorRect.new()
	tilt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tilt_mat := ShaderMaterial.new()
	tilt_mat.shader = load("res://shaders/tiltshift.gdshader")
	tilt.material = tilt_mat
	post.add_child(tilt)

	hud = Hud.new()
	hud.main = self
	add_child(hud)
	hud.option_changed.connect(_on_option)

	wallpaper = WallpaperScript.new()
	add_child(wallpaper)
	if OS.get_name() == "Android" and wallpaper.is_live_wallpaper():
		_wallpaper_mode()

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots(arg.trim_prefix("--shots="))
		elif arg.begins_with("--bench="):
			_bench(float(arg.trim_prefix("--bench=")))
		elif arg.begins_with("--off="):
			for key in arg.trim_prefix("--off=").split(","):
				_on_option(key, false)


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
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
	env.fog_sky_affect = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	# Pas d'ombres calculées : les ombres douces sont dessinées par Shadows.
	sun.shadow_enabled = false
	add_child(sun)


func _process(_delta: float) -> void:
	fx.update(cycle.night, cycle.day)
	life.update_day(cycle.night, sun.light_color)
	# Moins de flou de près, sinon on ne voit plus que la bande nette.
	(tilt.material as ShaderMaterial).set_shader_parameter("strength", remap(clampf(rig.dist, 12.0, 46.0), 12.0, 46.0, 0.35, 1.0))


func _on_option(key: String, value: Variant) -> void:
	match key:
		"ombres":
			shadows.visible = value
			clouds.shadow_node.visible = value
			people.shadow_node.visible = value
		"flou":
			tilt.visible = value
		"lueur":
			env.glow_enabled = value
		"brume":
			env.fog_enabled = value
		"reglages":
			env.adjustment_enabled = value
		"gens":
			people.visible = value
			people.set_process(value)
		"res":
			get_viewport().scaling_3d_scale = value
		"cadence":
			Engine.max_fps = value
		"temps":
			cycle.speed = value
		"mesure":
			_measure(15.0)
		"fond":
			wallpaper.start_live_wallpaper_service()


## En fond d'écran : pas d'interface, 30 images par seconde, la caméra tourne toute seule.
## Le doigt sert à changer de page sur l'écran d'accueil : il ne fait pas tourner la tour.
func _wallpaper_mode() -> void:
	hud.visible = false
	hud.set_process(false)
	Engine.max_fps = 30
	rig.idle_delay = 0.0
	rig.set_process_unhandled_input(false)
	wallpaper.visibility_changed.connect(_on_wallpaper_shown)


## Fond d'écran caché (appli ouverte, écran éteint) : plus de rendu, presque plus de calcul.
## Le plugin met déjà la scène en pause.
func _on_wallpaper_shown(shown: bool) -> void:
	RenderingServer.render_loop_enabled = shown
	Engine.max_fps = 30 if shown else 2


## Mesure sans plafond d'images par seconde : affiche la moyenne de chaque seconde, puis quitte.
func _bench(seconds: float) -> void:
	Engine.max_fps = 0
	cycle.speed = 6.0
	await get_tree().create_timer(1.0).timeout
	var elapsed := 0.0
	while elapsed < seconds:
		var f0 := Engine.get_process_frames()
		var t0 := Time.get_ticks_usec()
		await get_tree().create_timer(1.0).timeout
		var dt := (Time.get_ticks_usec() - t0) / 1e6
		elapsed += dt
		print("BENCH %.0f i/s · %s · habitants %.2f ms · %d appels" % [(Engine.get_process_frames() - f0) / dt, cycle.clock(),
			people.cost_ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


## Bouton Mesurer : 15 s sans plafond d'images par seconde, résultat affiché et écrit dans le journal.
func _measure(seconds: float) -> void:
	var cap := Engine.max_fps
	var vsync := DisplayServer.window_get_vsync_mode()
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(1.0).timeout
	var f0 := Engine.get_process_frames()
	var t0 := Time.get_ticks_usec()
	var worst_s := 9999.0
	var elapsed := 0.0
	while elapsed < seconds:
		var f1 := Engine.get_process_frames()
		var t1 := Time.get_ticks_usec()
		await get_tree().create_timer(1.0).timeout
		var dt := (Time.get_ticks_usec() - t1) / 1e6
		worst_s = minf(worst_s, (Engine.get_process_frames() - f1) / dt)
		elapsed += dt
	var avg := (Engine.get_process_frames() - f0) / ((Time.get_ticks_usec() - t0) / 1e6)
	Engine.max_fps = cap
	DisplayServer.window_set_vsync_mode(vsync)
	var text := "Mesure : %.0f i/s moyen, %.0f au pire, rés. %d %%" % [avg, worst_s, int(get_viewport().scaling_3d_scale * 100)]
	print("MESURE ", text)
	hud.measure_done(text)


## Captures pour vérifier le rendu sans téléphone : jour, couchant, nuit, vue rapprochée.
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	rig.auto_turn = false
	var presets := [
		["1-jour", 0.42, 0.3, 56.0, 42.0],
		["2-couchant", 0.735, 1.4, 56.0, 38.0],
		["3-nuit", 0.93, 2.6, 42.0, 40.0],
		["4-proche", 0.55, 0.6, 17.0, 28.0],
		["5-large", 0.46, 4.0, 78.0, 50.0],
		["6-matin", 0.3, 0.9, 56.0, 40.0],
		["7-fleuve-jour", 0.45, 0.5, 24.0, 38.0, Vector3(4, 4, 16)],
		["8-fleuve-nuit", 0.92, 0.5, 26.0, 34.0, Vector3(4, 4, 16)],
		["9-sommet", 0.58, 2.2, 14.0, 30.0, Vector3(0, 20, 0)],
	]
	for p in presets:
		cycle.t = p[1]
		cycle.speed = 0.0
		rig.yaw = p[2]
		rig.dist = p[3]
		rig.pitch = deg_to_rad(p[4])
		rig.target = p[5] if p.size() > 5 else Vector3(0, 8, 0)
		for i in 30:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join(str(p[0]) + ".png"))
	get_tree().quit()
