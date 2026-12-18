extends Node3D
## La cité de l'appli Calamity (scène kingdom.tscn). Elle dessine le royaume que l'appli lui envoie
## (app/src/city/godot.ts appelle les fonctions rn_*) et renvoie les touchers. Pas de règles, pas
## d'interface : tout ça vit dans l'appli React Native.
##
## Sur ordinateur, sans appli : un royaume d'exemple (kingdom_sample.json, écrit par les tests de l'appli).
## Captures : Godot --path game res://kingdom.tscn -- --kshots=<dossier>

const SAMPLE := "res://kingdom_sample.json"
var sample := SAMPLE   ## « -- --sample=<fichier> » : un autre royaume d'exemple

var env: Environment
var sun: DirectionalLight3D
var view: KingdomView
var cam: CityCamera
var cycle: DayCycle
var tilt: ColorRect
var depth_blur: MeshInstance3D   ## désert : le flou de profondeur (depth_blur.gdshader)
var sea: CloudSea
var life: Life
var crew: Crew   ## les bâtisseurs du chantier pendant le focus, les passants de la place (lot 5)
var finish: Finish   ## la dernière brique d'un chantier fini (rn_finish)
var fx: Fx
var sound: Sound   ## les sons de la cité : gestes, événements et vent de fond (sound.gd, rn_sound)
var glows: Glows   ## désert : halos des torches et des fours la nuit
var mist: Mist     ## désert : brume sur le fleuve et au loin
var sun_map: SunMap   ## désert : les ombres portées de la cité
var city_mist: CityMist   ## désert : brume qui passe autour de la tour et devant
var front: Front   ## désert : la calamité qui marche de l'horizon vers la cité (rn_menace)
var strike: Strike ## désert : les frappes (rn_calamity)
var ruin_marks: RuinMarks  ## désert : la trace des calamités sur les ruines
var water_mat: ShaderMaterial
var city_mat: ShaderMaterial
var _tap_cb := Callable()
var _got_state := false
var _flash := 0.0
var _place_band := Vector3.ZERO   ## rayon, haut, bas de la dernière vue de pose
var _place_aim := Vector3.ZERO    ## ce que la vue de pose cadre : les cadres libres, la tour, ou le bâtiment qu'on déplace
var _marks_json := "[]"             ## les bâtiments à réparer reçus, remarqués avec les bâtiments
var _moved_cb := Callable()         ## rn_on_moved : la vue d'accueil a bougé sous le doigt, ou y est revenue
var _home_moved := false            ## à l'accueil, le doigt a déplacé la vue : l'appli propose de recentrer
var _site_args: Array = []          ## le dernier rn_site, pour suivre le haut de la tour quand elle monte
var _tower_top := -1.0
var _glass_n := 0                   ## combien de rectangles de verre l'appli a envoyés (rn_glass)
var shots_dir := ""
var phase_shots := ""   ## « -- --kphases=<dossier> » : la masse à chaque phase, de jour et de nuit
var strike_shots := ""  ## « -- --kstrikes=<dossier> » : chaque frappe, image par image, de jour et de nuit
var ruin_shots := ""    ## « -- --kruins=<dossier> » : chaque ruine marquée par une calamité, de près, jour et nuit
var fire_shots := ""    ## « -- --kfire=<dossier> » : le pilote de la pluie de feu peinte, de nuit
var strike_only := ""   ## « -- --kkind=sand,jour » : --kstrikes ne joue que ces frappes et ces moments
var crew_shots := ""    ## « -- --kcrew=<dossier> » : les bâtisseurs sur l'étage et sur une maison, les passants, jour et nuit
var works_shots := ""   ## « -- --kworks=<dossier> » : les ateliers qui bougent (la lame de la scierie), de près, jour et nuit
var aa_arg := ""        ## « -- --aa=fxaa » ou « --aa=none » : sur l'ordinateur, sans MSAA, comme le téléphone
var grain_shots := ""   ## « -- --kgrain=<dossier> » : le grain de l'argile (clay_grain.gdshaderinc) à trois forces, accueil, tour et maisons


func _ready() -> void:
	Engine.max_fps = 60
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kshots="):
			shots_dir = arg.trim_prefix("--kshots=")
		if arg.begins_with("--kphases="):
			phase_shots = arg.trim_prefix("--kphases=")
			shots_dir = phase_shots
		if arg.begins_with("--kfire="):
			fire_shots = arg.trim_prefix("--kfire=")
			shots_dir = fire_shots
		if arg.begins_with("--kruins="):
			ruin_shots = arg.trim_prefix("--kruins=")
			shots_dir = ruin_shots
		if arg.begins_with("--kkind="):
			strike_only = arg.trim_prefix("--kkind=")
		if arg.begins_with("--kstrikes="):
			strike_shots = arg.trim_prefix("--kstrikes=")
			shots_dir = strike_shots
		if arg.begins_with("--kcrew="):
			crew_shots = arg.trim_prefix("--kcrew=")
			shots_dir = crew_shots
		if arg.begins_with("--kworks="):
			works_shots = arg.trim_prefix("--kworks=")
			shots_dir = works_shots
		if arg.begins_with("--sample="):
			sample = arg.trim_prefix("--sample=")
		if arg.begins_with("--aa="):
			aa_arg = arg.trim_prefix("--aa=")
		if arg.begins_with("--grain="):
			RenderingServer.global_shader_parameter_set("clay_grain", arg.trim_prefix("--grain=").to_float())
		if arg.begins_with("--kgrain="):
			grain_shots = arg.trim_prefix("--kgrain=")
			shots_dir = grain_shots
	var parts := Look.environment(self, true)
	env = parts[0]
	sun = parts[1]
	if KingdomView.DESERT:
		_desert_look(parts[2])

	city_mat = ShaderMaterial.new()
	city_mat.shader = load("res://shaders/city.gdshader")
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	if KingdomView.DESERT:
		# Un fleuve pâle, presque gris, comme sur la maquette (#b6b7b9 mesuré, à peine bleu) : sa couleur de jour
		# suit la verdure (_air). La nuit, il garde le reflet de la lune.
		water_mat.set_shader_parameter("deep_night", Color("#26365e"))
		water_mat.set_shader_parameter("night_sheen", Color("#34507e"))
		water_mat.set_shader_parameter("moon_dir", _moon_dir())
		water_mat.set_shader_parameter("moon_glint", 1.0)

	view = KingdomView.new()
	add_child(view)
	view.setup(city_mat, water_mat)
	# Un premier état, le temps que l'appli envoie le vrai : l'île de départ, vide.
	view.draw_state({"seed": 1, "radius": 5, "floors": 0, "buildings": []})

	var clouds := Clouds.new()
	add_child(clouds)
	clouds.build()
	clouds.visible = false   # la mer de nuages les remplace sur l'île
	_build_sea()

	fx = Fx.new()
	add_child(fx)
	sound = Sound.new()
	add_child(sound)
	if KingdomView.DESERT:
		glows = Glows.new()
		add_child(glows)
		mist = Mist.new()
		add_child(mist)
		front = Front.new()
		add_child(front)
		front.ground_at = func(p: Vector3) -> float: return view.island.height(p)
		front.mist_mat = mist.material_override
		# La brume avant la masse : la poussière du pied de la masse passe sur les nappes de l'horizon,
		# sans quoi une bande claire la sépare du sol et elle flotte.
		mist.material_override.render_priority = -2
		city_mist = CityMist.new()
		add_child(city_mist)
		city_mist.off = OS.get_cmdline_user_args().has("--no-city-mist")
		city_mist.build(view.tower)
		front.build(Vector3(-sin(HOME_YAW), 0, -cos(HOME_YAW)))
		if front.cards:
			front.cards.env = env
		_build_sea()
	fx.init_materials()
	fx.add_ambient(Vector3(0, 6, 0), Vector3(36, 6, 36))
	fx.add_fireflies(view.bank_points)

	life = Life.new()
	add_child(life)
	# Les volées partent au loin derrière la ville, vers où regarde la vue d'accueil (dans la brume).
	life.far_dir = Vector3(-sin(HOME_YAW), 0, -cos(HOME_YAW))
	# Au désert, pas de lanternes sur les berges (portée 0) : les lucioles suffisent, comme sur la maquette.
	life.build_all(view.river_points(), KingdomMap.CREEK_HALF + 0.5, 0.6, 0.0 if KingdomView.DESERT else 45.0, view.tower, Vector3.ZERO, city_mat, 0)
	crew = Crew.new()
	add_child(crew)
	crew.setup(view, city_mat)

	cam = CityCamera.new()
	add_child(cam)
	cam.cam.far = 900.0
	cam.yaw_home = HOME_YAW
	_home_camera()
	cam.tapped.connect(_on_tap)
	cam.grabbed.connect(_on_grabbed)

	cycle = DayCycle.new()
	cycle.sun = sun
	cycle.env = env
	cycle.sky_mat = parts[2]
	cycle.sea = sea
	cycle.desert = KingdomView.DESERT
	cycle.home_yaw = HOME_YAW
	cycle.speed = 0.0
	add_child(cycle)
	_sync_clock()
	cycle.apply()
	if KingdomView.DESERT:
		sun_map = SunMap.new()
		add_child(sun_map)
		sun_map.setup(view, sun, cam.cam)
		# Après DayCycle : la tempête de sable reprend le brouillard qu'il vient de poser.
		strike = Strike.new()
		add_child(strike)
		strike.setup(fx, cam, env, front, view, cycle, func(a: float) -> void: _flash = maxf(_flash, a))
		strike.mass = front.cards
		ruin_marks = RuinMarks.new()
		add_child(ruin_marks)
		ruin_marks.setup(fx, view.mat)
		ruin_marks.windward = -front.wind_dir()

	finish = Finish.new()
	add_child(finish)
	finish.setup(self)

	tilt = Look.tilt_shift(self)
	_tilt_focus(_home_band.x + (1.0 - _home_band.x - _home_band.y) * 0.5)
	(tilt.material as ShaderMaterial).set_shader_parameter("band", 0.22)
	(tilt.material as ShaderMaterial).set_shader_parameter("top", 0.3)
	_smooth_edges()
	if KingdomView.DESERT:
		_make_depth_blur()

	view.rebuilt.connect(_on_rebuilt)
	view.tower_changed.connect(_on_tower_changed)
	view.island_changed.connect(_on_island_changed)
	_on_tower_changed()

	if not OS.has_feature("mobile"):
		# Sur ordinateur, personne n'envoie d'état : le royaume d'exemple.
		get_tree().create_timer(0.3).timeout.connect(_load_sample)


func _process(_delta: float) -> void:
	_sync_clock()
	fx.update(cycle.night, cycle.day)
	life.update_day(cycle.night, sun.light_color)
	crew.night = cycle.night
	finish.night = cycle.night
	if sun_map:
		sun_map.update(cycle.cast)
	Look.tilt_for_distance(tilt, cam.dist)
	# Pas de flou de maquette sur la grille de pose : le calque y garde le verre de l'appli, le vignettage
	# et le lissage des bords. Au désert, le lointain a sa brume et son flou léger (_far_look).
	var placing := view.placing_size != 0
	tilt.visible = not _debug.has("no_tilt")
	if placing or KingdomView.DESERT:
		(tilt.material as ShaderMaterial).set_shader_parameter("strength", 0.0)
	(tilt.material as ShaderMaterial).set_shader_parameter("sky_line", _sky_line())
	_far_look(not placing and not _debug.has("no_blur"))
	if city_mist:
		city_mist.placing = placing
	if OS.get_name() == "Android":
		_debug_t += _delta
		if _debug_t > 2.0:
			_debug_t = 0.0
			_poll_debug()
			if _debug.has("fps"):
				print("[calamity] fps ", Engine.get_frames_per_second(), " heure ", snappedf(cycle.t, 0.01))
			if _debug.has("son"):
				print("[calamity] son ", Sound.report())
			if _debug.has("fete_loop"):
				_debug_fete += 1
				if _debug_fete % 3 == 1:
					rn_fete()
	if _glass_moves:
		_draw_glass(_delta)
	if front:
		fx.set_wind(front.wind, front.wind_dir())
	if mist and not is_equal_approx(_mist_storm, cycle.storm):
		_mist_storm = cycle.storm
		(mist.material_override as ShaderMaterial).set_shader_parameter("storm", _mist_storm)
		if city_mist:
			(city_mist.material_override as ShaderMaterial).set_shader_parameter("storm", _mist_storm)
	if _flash > 0.0:
		_flash = maxf(_flash - _delta * 2.5, 0.0)
		env.adjustment_brightness = 1.0 + _flash * 1.6


## Interrupteurs de test sur le téléphone : des mots dans DEBUG_FILE, relus toutes les 2 s
## (no_sea no_city_mist no_sunmap no_fx no_life no_view no_tilt no_blur no_torch no_aa, hour=0.93 pour imposer l'heure, fps pour l'écrire
## dans le journal toutes les 2 s, menace=0.8 pour poser la calamité qui vient à cette avancée, strike=fire
## pour jouer une frappe, fete pour jouer la fête d'un palier, fete_loop pour la rejouer toutes les 6 s, le
## temps de mesurer, son pour écrire dans le journal ce qui joue, no_son pour couper les sons).
## adb shell "echo no_fx > <DEBUG_FILE>"
## La version de dev (app.calamity.dev) d'abord, puis celle de sortie avec les outils de test.
const DEBUG_FILES := ["/sdcard/Android/data/app.calamity.dev/files/debug.txt",
	"/sdcard/Android/data/app.calamity/files/debug.txt"]
var _debug := PackedStringArray()
var _debug_hour := false   ## l'heure vient de DEBUG_FILE (hour=)
var _debug_t := 0.0
var _debug_fete := 0       ## relevés depuis le mot fete_loop (une fête tous les trois)
var _sound_muted := true   ## ce que l'appli a dit (rn_sound_set) ; le mot no_son coupe par-dessus
var _music_on := false     ## pareil pour la musique (rn_music_set) ; no_son la coupe aussi


func _poll_debug() -> void:
	var txt := ""
	for p: String in DEBUG_FILES:
		if FileAccess.file_exists(p):
			txt = FileAccess.get_file_as_string(p).strip_edges()
			break
	var f := txt.split(" ", false)
	if f == _debug:
		return
	_debug = f
	var hour := -1.0
	for w in f:
		if w.begins_with("hour="):
			hour = fposmod(w.trim_prefix("hour=").to_float(), 1.0)
	# L'heure d'abord : une frappe lancée dans le même mot prend ses couleurs à cette heure-là.
	if hour >= 0.0:
		_forced_t = hour
	elif _debug_hour:
		_forced_t = -1.0   # le mot hour= est parti : on rend l'heure du téléphone
	_debug_hour = hour >= 0.0
	_sync_clock()
	cycle.apply()
	# no_son : les sons coupés le temps de mesurer ce qu'ils coûtent, quoi que dise Réglages.
	rn_sound_set(_sound_muted)
	rn_music_set(_music_on)
	for w in f:
		# strike=fire (quake, sand, flood ; « +foudre » ajoute la foudre) : la scène d'une frappe, sans toucher
		# au royaume, sur des points au hasard de la cité. Rejouée à chaque changement du fichier.
		if w.begins_with("strike=") and strike:
			var k := w.trim_prefix("strike=")
			rn_calamity(k.trim_suffix("+foudre"), "[]", k.ends_with("+foudre"))
		if w == "fete":
			rn_fete()
		# grain=0.6 : la force du grain de l'argile (clay_grain.gdshaderinc), le temps de comparer sur le téléphone.
		if w.begins_with("grain="):
			RenderingServer.global_shader_parameter_set("clay_grain", w.trim_prefix("grain=").to_float())
		if w.begins_with("menace=") and front:
			var a := clampf(w.trim_prefix("menace=").to_float(), 0.0, 1.0)
			front.snap(a)
			cycle.storm_target = clampf((a - 0.05) * 0.9, 0.0, 0.7)
	if glows:
		if f.has("no_torch"):
			Glows.set_lights(PackedVector3Array(), [])
		else:
			Glows.set_lights(view.tower.torch_points(), view.kilns)
	if sea:
		sea.visible = not f.has("no_sea")
	if city_mist:
		city_mist.off = f.has("no_city_mist")
	if sun_map:
		sun_map.off = f.has("no_sunmap")
	fx.visible = not f.has("no_fx")
	life.visible = not f.has("no_life")
	view.visible = not f.has("no_view")
	_smooth_edges()
	print("[calamity] debug: ", txt)


## Le lissage des bords : MSAA sur l'ordinateur, FXAA dans le calque plein écran (tiltshift.gdshader)
## quand il n'y a pas de MSAA, comme sur le téléphone (il y faisait fuir la mémoire). Mot no_aa pour comparer.
func _smooth_edges() -> void:
	if aa_arg != "":
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	var on := get_viewport().msaa_3d == Viewport.MSAA_DISABLED and aa_arg != "none" and not _debug.has("no_aa")
	(tilt.material as ShaderMaterial).set_shader_parameter("fxaa", on)


## L'heure de la cité suit l'heure du téléphone, sauf si le menu dev en impose une (rn_hour).
var _forced_t := -1.0

func _sync_clock() -> void:
	if shots_dir != "":
		return
	if _forced_t >= 0.0:
		cycle.t = _forced_t
		return
	var bias: float = float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0
	cycle.t = fposmod((Time.get_unix_time_from_system() + bias) / 86400.0, 1.0)


## Vue d'accueil : la cité remplit la bande entre l'interface du haut et celle du bas, la tour au
## milieu. Sur un téléphone en hauteur, l'île entière en largeur laisserait la moitié de l'écran au
## ciel : on coupe un peu les bords de l'île (on glisse du doigt pour les voir) et on vise assez
## près pour que la zone bâtie et la tour remplissent la hauteur.
const HOME_PITCH := 46.0
const HOME_FOV := 46.0
const HOME_CROP := 0.55   ## part de la largeur de la zone (plus une case de marge) qu'on garde à l'écran
const HOME_YAW := KingdomView.HOME_YAW
var _home_band := Vector2(0.19, 0.12)   ## haut, bas : la part d'écran couverte par l'interface
var _at_home := true                    ## la vue d'accueil est à l'écran (ni pose, ni fiche)
var _home_built := -1.0                 ## l'étendue bâtie pour laquelle la vue d'accueil a été cadrée

## Désert, comme la maquette (art/ui/ui-jour-nuit/fonds) : l'horizon vers le tiers du haut, du ciel
## au-dessus, la tour vue d'assez bas pour qu'on la voie monter. On cadre ce qui est bâti (pas toute
## la zone constructible) : un village de départ remplit la largeur, une grande ville se recule.
## Avec une feuille ouverte en bas (Bâtir, Reprendre), la bande visible rétrécit : la caméra plonge un
## peu plus pour poser la ville dedans, et le ciel sort par le haut.
const DESERT_FOV := 54.0
const DESERT_BASE := 0.78      ## le pied de la tour, aux deux tiers de la bande visible (65 % de l'écran à l'accueil)
const DESERT_BAND_MIN := 0.42  ## la bande visible pour laquelle on cadre au moins, en part de l'écran
const DESERT_DEPRESS := 29.0   ## angle sous lequel on voit le pied de la tour
const DESERT_MIN_R := 4.8      ## largeur cadrée au moins, en cases autour de la tour
const DESERT_CROP_R := 5.5     ## au-delà de ce rayon (en cases), une grande ville déborde sur les côtés
const DESERT_CROP := 0.25       ## ... de moitié : on glisse du doigt pour voir ses bords


## Le temps d'une glisse d'une vue à l'autre, celui de l'anneau de l'appli (app/src/ui/kit/motion.ts, MS.camera) :
## la caméra ne coupe jamais. Partir vers le chantier d'un focus, ou en revenir, prend un peu plus (GLIDE_FAR).
const GLIDE := 0.56
const GLIDE_FAR := 0.78
var _live := false    ## l'appli a déjà fait glisser la caméra : on ne recadre plus d'un coup (au chargement, si)
var _tilt_at := 0.45  ## le milieu de la bande nette du flou de maquette


## `glide` : en secondes, la caméra y glisse ; 0, elle y est tout de suite.
func _home_camera(glide := 0.0) -> void:
	_at_home = true
	_home_built = view.built_r
	_site_args = []
	_set_home_moved(false)
	cam.orbit = false
	_home_bounds()
	if KingdomView.DESERT:
		_home_camera_desert(glide)
		return
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var top := _home_band.x
	var band := clampf(1.0 - _home_band.x - _home_band.y, 0.2, 1.0)
	var p := deg_to_rad(HOME_PITCH)
	var tv := tan(deg_to_rad(HOME_FOV) * 0.5)
	var th := tv * aspect
	var half := (view.map.radius + 1.5) * KingdomMap.CELL   ## demi-largeur de la zone bâtie, plus une case
	var h := view.tower.top_y()
	# Ce qu'on veut voir, en hauteur dans l'image (vu de la cible au sol) : de l'avant de la zone au
	# plus haut de la tour ou de l'arrière de la zone.
	var lo := -half * sin(p)
	var hi := maxf(h * cos(p), half * sin(p))
	var d_height := (hi - lo) * 1.08 / (band * 2.0 * tv)
	var d_width := 2.0 * half * HOME_CROP / (2.0 * th)
	var d := maxf(maxf(d_height, d_width), CityCamera.DIST_MIN)
	cam.zoom_min = CityCamera.DIST_MIN
	cam.zoom_max = d * 1.8
	# Le milieu de ce qu'on veut voir au milieu de la bande (même décalage que la vue de pose).
	var middle := top + band * 0.5
	var v_off := (hi + lo) * 0.5 - (1.0 - 2.0 * middle) * d * tv
	cam.show_view({"target": Vector3.ZERO, "dist": d, "pitch": HOME_PITCH, "fov": HOME_FOV,
			"shift": v_off / d, "yaw": HOME_YAW}, glide, _drift(middle))


## Où le doigt peut emmener la vue : l'île, un peu au-delà au désert.
func _home_bounds() -> void:
	var r: float = view.island.radius + (10.0 if KingdomView.DESERT else 0.0)
	cam.bounds = Rect2(-r, -r, r * 2.0, r * 2.0)


func _home_camera_desert(glide := 0.0) -> void:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var tv := tan(deg_to_rad(DESERT_FOV) * 0.5)
	var th := tv * aspect
	# Un grand panneau (Réglages, Autorisations) ne laisse pas de quoi poser toute la ville au-dessus de lui : on ne
	# recule pas jusqu'à n'y voir qu'un point, il en couvre l'avant et la tour reste dans le haut de l'écran.
	var band := clampf(1.0 - _home_band.x - _home_band.y, DESERT_BAND_MIN, 1.0)
	var base_frac := _home_band.x + band * DESERT_BASE
	var a := deg_to_rad(DESERT_DEPRESS)
	# Inclinaison : le pied de la tour (vu sous `a`) tombe à base_frac. À l'accueil, l'horizon est alors
	# vers 30 % de l'écran, comme la maquette.
	var p := a - atan((2.0 * base_frac - 1.0) * tv)
	var cell := KingdomMap.CELL
	var rv := maxf(view.built_r + cell * 0.5, DESERT_MIN_R * cell)
	if rv > DESERT_CROP_R * cell:
		rv = DESERT_CROP_R * cell + (rv - DESERT_CROP_R * cell) * DESERT_CROP
	# Le canal et les champs se gagnent : l'accueil recule pour les montrer devant la porte.
	if view.embellish >= KingdomView.EMB_CANAL:
		rv = maxf(rv, minf(view.map.wall_r() + HOME_CANAL, HOME_LAND_MAX) * HOME_LAND)
	# Distance au pied de la tour : la ville tient en largeur, à sa profondeur dans l'image.
	var slant := rv / (0.94 * th * cos(a - p))
	var top_ok := _home_band.x + 0.03
	var bottom_ok := _home_band.x + band - 0.02
	# L'accueil cadre la ville : passé HOME_TOWER_FLOORS étages, le haut de la tour sort de l'image, comme
	# sur la maquette « an 1 » (art/progression/simulations : sinon la ville d'un an tient dans 2 % de
	# l'écran). En reculant du doigt, on retrouve la tour entière.
	var h := minf(view.tower.top_y(), HOME_TOWER_FLOORS * Tower.H)
	var d := maxf(_home_slant(slant, a, p, tv, rv, h, top_ok, bottom_ok) * cos(a - p), CityCamera.DIST_MIN)
	var d_all := _home_slant(slant, a, p, tv, rv, view.tower.top_y(), top_ok, bottom_ok) * cos(a - p)
	cam.zoom_min = CityCamera.DIST_MIN
	cam.zoom_max = maxf(d * 1.8, d_all * 1.15)
	# Le pied de la tour vu sous DESERT_DEPRESS : la caméra monte le long de son axe vertical
	# (le décalage suit la distance : en zoomant, la tour ne glisse pas à l'écran).
	cam.show_view({"target": Vector3.ZERO, "dist": d, "pitch": rad_to_deg(p), "fov": DESERT_FOV,
			"shift": tan(a - p), "yaw": HOME_YAW}, glide,
			# Net autour du milieu de la tour, et la lune juste sous l'interface du haut pour ce cadrage : les deux
			# suivent la glisse de la caméra.
			_drift(base_frac - 0.12 * band / 0.69, _moon_for(p, tv)))


## Ce qui change avec la vue et glisse avec elle (CityCamera.show_view, `along`) : la bande nette du flou de
## maquette jusqu'à `middle`, et la lune jusqu'à `moon` (hauteur, écart à gauche) si on la donne.
func _drift(middle: float, moon := Vector2.INF) -> Callable:
	var tilt0 := _tilt_at
	var moon0 := Vector2(_moon_el, _moon_az)
	return func(e: float) -> void:
		_tilt_focus(lerpf(tilt0, middle, e))
		if moon != Vector2.INF:
			_set_moon(moon0.lerp(moon, e))


## Le recul de l'accueil dès que le canal est là : jusqu'au canal (HOME_CANAL mètres derrière le rempart), au plus
## HOME_LAND_MAX, et la part de cette largeur qu'on garde à l'écran.
const HOME_CANAL := 5.0
const HOME_LAND_MAX := 40.0
const HOME_LAND := 0.62


## Au-delà de ce nombre d'étages, la vue d'accueil ne recule plus pour montrer le haut de la tour.
const HOME_TOWER_FLOORS := 15


## La distance (le long de la visée sous `a`) d'où le haut de la tour (hauteur h) passe sous l'interface du
## haut et l'avant de la ville (rayon rv) au-dessus de celle du bas : on part de `slant` et on recule.
func _home_slant(slant: float, a: float, p: float, tv: float, rv: float, h: float, top_ok: float, bottom_ok: float) -> float:
	for k in 60:
		var hc := slant * sin(a)
		var dc := slant * cos(a)
		var top_frac := 0.5 + 0.5 * tan(atan2(hc - h * 1.05, dc) - p) / tv
		var front := dc - rv * 0.5
		var front_frac := 0.5 + 0.5 * tan(atan2(hc, front) - p) / tv if front > 0.5 else 2.0
		if top_frac >= top_ok and front_frac <= bottom_ok:
			break
		slant *= 1.06
	return slant


## Où tombe l'horizon à l'écran (0 en haut, 1 en bas), -1 s'il n'y en a pas : au-dessus, le flou de
## maquette laisse le ciel net (étoiles, lune).
func _sky_line() -> float:
	var c := cam.cam
	var fwd := -c.global_basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return -1.0
	var far := c.global_position + fwd.normalized() * 5000.0
	if c.is_position_behind(far):
		return -1.0
	return c.unproject_position(far).y / maxf(get_viewport().get_visible_rect().size.y, 1.0)


## Désert : le lointain de la maquette. Net de l'avant de la ville jusqu'un peu derrière le dernier
## bâtiment ; au-delà, la brume monte et fond les dunes dans le ciel, et un flou très léger adoucit le
## fond (depth_blur.gdshader). Refait à chaque image : la caméra tourne et zoome.
const FAR_GAP := 2.0       ## la brume et le flou commencent à cette distance derrière le dernier bâtiment, en mètres
const HAZE_SPAN := 2.0     ## la brume est au plus épais à cette distance au-delà, en fois la distance à la tour
const HAZE_CURVE := 0.8
const HAZE_MAX := 0.92     ## au plus épais (env.fog_density) : les dunes de l'horizon gardent un peu de forme
const BLUR := 0.0025       ## rayon du flou du fond, en part de la hauteur de l'écran : très léger
const BLUR_RAMP := 0.45    ## il est complet sur cette part de la distance à la tour

func _make_depth_blur() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/depth_blur.gdshader")
	# Avant tous les transparents : la brume, les ombres douces et les nuages passent par-dessus.
	mat.render_priority = Material.RENDER_PRIORITY_MIN
	mat.set_shader_parameter("far_blur", BLUR)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	depth_blur = MeshInstance3D.new()
	depth_blur.mesh = quad
	depth_blur.material_override = mat
	depth_blur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	depth_blur.extra_cull_margin = 16384.0   # le shader le pose sur tout l'écran : jamais hors champ
	cam.cam.add_child(depth_blur)


func _far_look(blur: bool) -> void:
	if depth_blur == null:
		return
	var c := cam.cam
	var fwd := -c.global_basis.z
	var mid := -c.global_position.dot(fwd)        # la tour, au centre
	var flat := Vector2(fwd.x, fwd.z).length()    # ce que la visée avance par mètre au sol
	var far := mid + (maxf(view.built_r, KingdomView.PLAZA_R) + FAR_GAP) * flat
	env.fog_depth_begin = far
	_air(far, mid)
	depth_blur.visible = blur
	if not blur:
		return
	var m := depth_blur.material_override as ShaderMaterial
	m.set_shader_parameter("far_sharp", far)
	m.set_shader_parameter("far_full", far + mid * BLUR_RAMP)
	m.set_shader_parameter("sky_z", c.far * 0.99)
	m.set_shader_parameter("exposure", env.tonemap_exposure)


## L'air suit la verdure (Greening) : plus le désert reverdit, plus l'horizon se dégage et plus l'eau est claire, le
## ciel avec (DayCycle.fresh). Pas pendant une calamité : le voile du fond revient entier.
var _shown_fresh := -1.0

func _air(far: float, mid: float) -> void:
	var fresh: float = view.look[Greening.FRESH]
	var calm := 1.0 - cycle.storm
	env.fog_density = HAZE_MAX * lerpf(1.0, view.look[Greening.HAZE], calm)
	env.fog_depth_end = far + mid * HAZE_SPAN * lerpf(1.0, 2.6, fresh * calm)
	# Tant de vert d'un coup : un peu moins de couleur dans toute l'image, le jour.
	env.adjustment_saturation = lerpf(1.0, 0.92, smoothstep(0.4, 0.8, fresh) * cycle.day * calm)
	if is_equal_approx(fresh, _shown_fresh):
		return
	_shown_fresh = fresh
	cycle.fresh = fresh
	water_mat.set_shader_parameter("deep", Color("#8a98a4").lerp(Color("#7c9aa8"), fresh))
	water_mat.set_shader_parameter("light", Color("#aab8c4").lerp(Color("#b2c8cf"), fresh))
	if mist:
		# Les nappes du fleuve cacheraient les collines vertes.
		mist.visible = fresh < 0.86


## La bande nette du flou tilt-shift suit la tour.
func _tilt_focus(middle: float) -> void:
	_tilt_at = middle
	if tilt:
		(tilt.material as ShaderMaterial).set_shader_parameter("focus", clampf(middle + 0.06, 0.3, 0.75))


func _build_sea() -> void:
	if KingdomView.DESERT:
		# Pas de mer de nuages : le sable va jusqu'à l'horizon. La brume suit le fleuve.
		if mist:
			mist.build(view.map, view.island, Vector3(-sin(HOME_YAW), 0, -cos(HOME_YAW)))
		return
	if sea:
		sea.queue_free()
	sea = CloudSea.new()
	add_child(sea)
	sea.build(view.island.radius, Vector3.ZERO)
	if cycle:
		cycle.sea = sea
		cycle.apply()


func _on_rebuilt() -> void:
	fx.set_kilns(view.kiln_tops())
	fx.set_hurt(view.hurt)
	if glows:
		glows.rebuild(view.tower.torch_points(), view.kilns, view.town_lights(), view.town_doors())
	# La ville s'est étendue (ou réduite) d'au moins une case : la vue d'accueil recadre, sauf si le doigt
	# l'a déplacée (le bouton « recentrer » la recadrera).
	if KingdomView.DESERT and _at_home and not _home_moved and view.placing_size == 0 \
			and absf(view.built_r - _home_built) >= KingdomMap.CELL:
		_home_camera(GLIDE if _live else 0.0)


func _on_tower_changed() -> void:
	if city_mist:
		city_mist.build(view.tower)
	if glows:
		glows.rebuild(view.tower.torch_points(), view.kilns, view.town_lights(), view.town_doors())
	if view.floor_site >= 0.0:
		fx.set_site(view.tower)
	if fx.site_dust:
		fx.site_dust.emitting = view.floor_site >= 0.0
	life.set_tower(view.tower)
	# Pas d'étage en chantier : un étendard au sommet, hissé quand la dernière brique vient d'être posée.
	life.set_summit(view.tower, view.floor_site < 0.0, finish != null and finish.on())
	var grew := not is_equal_approx(_tower_top, view.tower.top_y())
	_tower_top = view.tower.top_y()
	if not grew or view.placing_size > 0:
		return
	# La tour a changé de hauteur : on recadre, sauf une vue que le doigt a déplacée. Pendant le focus sur
	# un étage, la caméra suit le nouveau haut de la tour.
	if _at_home and not _home_moved:
		_home_camera(GLIDE if _live else 0.0)
	elif not _site_args.is_empty() and _site_args[0]:
		rn_site.callv(_site_args)
		if finish and finish.on():
			crew.hide_site()


func _on_island_changed() -> void:
	if cam == null:
		return
	_build_sea()
	_home_bounds()
	if view.placing_size == 0 and _at_home and not _home_moved:
		_home_camera(GLIDE if _live else 0.0)


## Le doigt a pris la caméra. À l'accueil, l'appli montre alors le bouton « recentrer ».
func _on_grabbed() -> void:
	_site_args = []
	if _at_home and view.placing_size == 0:
		_set_home_moved(true)


func _set_home_moved(moved: bool) -> void:
	if moved == _home_moved:
		return
	_home_moved = moved
	if _moved_cb.is_valid():
		_moved_cb.call(moved)


func _on_tap(pos: Vector2) -> void:
	if not _tap_cb.is_valid():
		return
	# Une pastille « à réparer » sous le doigt : c'est son bâtiment qu'on touche, même si elle flotte
	# au-dessus d'une autre case.
	var m := view.mark_at(cam.cam, pos)
	if m.x != -9999:
		_tell_tap(m, pos)
		return
	# Hors pose, un bâtiment répond sur toute sa hauteur : toucher le toit d'une maison, c'est la toucher,
	# pas la case derrière elle. Pendant la pose, c'est la case au sol qu'on choisit.
	if view.placing_size == 0:
		var b := view.building_at(cam.cam, pos)
		if b.x != -9999:
			_tell_tap(b, pos)
			return
		# La tour aussi : toucher ses étages, c'est la toucher. L'appli reçoit sa case du milieu et ouvre sa fiche.
		# Dans les rues rondes, (0, 0) est un vrai emplacement : la tour est (-1, -1).
		if view.tower_at(cam.cam, pos):
			_tell_tap(TOWER_LOT if view.map.planned() else Vector2i.ZERO, pos)
			return
	var p := cam.ground_point(pos)
	if p == Vector3.INF:
		return
	_tell_tap(KingdomMap.origin_for(p, maxi(view.placing_dims.x, 1), maxi(view.placing_dims.y, 1)), pos, p)


const TOWER_LOT := Vector2i(-1, -1)

## La case touchée, et le doigt à l'écran (0 à 1) : l'anneau de l'appli part de là vers la fiche.
## `ground` : le point du sol sous le doigt, en mètres, quand on vise le sol. Dans les rues rondes, c'est lui que
## l'appli lit pour trouver l'emplacement (pickAt, app/src/rules/kingdom.ts) : la case n'y veut rien dire.
func _tell_tap(cell: Vector2i, pos: Vector2, ground := Vector3.INF) -> void:
	var at := pos / get_viewport().get_visible_rect().size
	if ground == Vector3.INF:
		_tap_cb.call(cell.x, cell.y, at.x, at.y)
	else:
		_tap_cb.call(cell.x, cell.y, at.x, at.y, ground.x, ground.z)


func _load_sample() -> void:
	if not _got_state and not OS.has_feature("mobile") and shots_dir == "":
		# Sur ordinateur, personne n'allume les sons : on le fait ici, sauf pendant une prise d'images (elle reste
		# muette, pour ne pas faire de bruit sur le PC). Dans l'appli, c'est rn_sound_set.
		rn_sound_set(false)
		rn_music_set(true)
	if not _got_state and FileAccess.file_exists(sample):
		rn_show(FileAccess.get_file_as_string(sample))
	if grain_shots != "":
		_grain_shots()
	elif works_shots != "":
		_works_shots()
	elif crew_shots != "":
		_crew_shots()
	elif phase_shots != "":
		_phase_shots()
	elif strike_shots != "":
		_strike_shots()
	elif ruin_shots != "":
		_ruin_shots()
	elif fire_shots != "":
		_fire_shots()
	elif shots_dir != "":
		_shots()


# --- Pont avec l'appli (app/src/city/godot.ts) ---------------------------------------------------
## L'appli appelle ces fonctions sur le fil de Godot. Les objets passent en JSON.

## Ce que l'appli lit chaque seconde pour savoir si la cité tourne, et si son ciel est de nuit
## (l'interface prend le thème de nuit avec lui, même quand l'heure est imposée).
func rn_state() -> String:
	return JSON.stringify({"fps": Engine.get_frames_per_second(), "ready": _got_state, "night": cycle.night, "glass": _glass_n})


## Le verre de l'appli : les rectangles de ses pilules et de ses panneaux, sous lesquels la cité est
## floutée fort (tiltshift.gdshader). json : [[x, y, largeur, hauteur, rayon], ...] en fraction de
## l'écran, le rayon des coins en fraction de sa hauteur. Au plus 16, les premiers gardés. Un sixième nombre :
## le rectangle se découvre de haut en bas en tant de secondes (le récap).
## Un rectangle qui arrive ou s'en va se fond, comme la teinte que l'appli pose dessus.
func rn_glass(json: String) -> void:
	var list = JSON.parse_string(json)
	if not (list is Array) or tilt == null:
		return
	for g in _glass:
		g["to"] = 0.0
	_glass_n = 0
	for r in list:
		if _glass_n >= GLASS_MAX:
			break
		if not (r is Array and r.size() >= 5):
			continue
		_glass_n += 1
		var rect := Vector4(r[0], r[1], r[2], r[3])
		var known := false
		for g in _glass:
			if (g["rect"] as Vector4).distance_to(rect) < 0.003:
				g["to"] = 1.0
				g["round"] = float(r[4])
				known = true
				break
		if not known:
			_glass.push_front({"rect": rect, "round": float(r[4]), "a": 0.0, "to": 1.0,
					"roll": float(r[5]) if r.size() > 5 else 0.0, "t": 0.0})
	_glass_moves = true
	_draw_glass(0.0)


const GLASS_MAX := 16        ## les rectangles que prend tiltshift.gdshader
const GLASS_FADE := 0.22     ## le fondu du flou, en secondes
var _glass: Array[Dictionary] = []   ## les rectangles, avec ceux qui s'en vont encore
var _glass_moves := false    ## l'un d'eux arrive ou s'en va

func _draw_glass(delta: float) -> void:
	_glass_moves = false
	for g in _glass:
		g["a"] = move_toward(g["a"], g["to"], delta / GLASS_FADE)
		g["t"] += delta
		if g["a"] != g["to"] or g["t"] < g["roll"]:
			_glass_moves = true
	_glass = _glass.filter(func(g: Dictionary) -> bool: return g["a"] > 0.0 or g["to"] > 0.0)
	var rects := PackedVector4Array()
	var rounds := PackedFloat32Array()
	var alphas := PackedFloat32Array()
	for k in GLASS_MAX:
		var g: Dictionary = _glass[k] if k < _glass.size() else {}
		var r: Vector4 = g.get("rect", Vector4.ZERO)
		var roll := float(g.get("roll", 0.0))
		if roll > 0.0:
			r.w *= CityCamera.fil(clampf(float(g["t"]) / roll, 0.0, 1.0))
		rects.append(r)
		rounds.append(minf(g.get("round", 0.0), r.w * 0.5))
		alphas.append(smoothstep(0.0, 1.0, float(g.get("a", 0.0))))
	var m := tilt.material as ShaderMaterial
	m.set_shader_parameter("glass_rect", rects)
	m.set_shader_parameter("glass_round", rounds)
	m.set_shader_parameter("glass_alpha", alphas)
	m.set_shader_parameter("glass_count", mini(_glass.size(), GLASS_MAX))


## Menu dev : impose l'heure de la cité (0 minuit, 0,5 midi, 0,93 la nuit des captures), ou rend
## l'heure du téléphone avec une valeur négative.
func rn_hour(t: float) -> void:
	_forced_t = fposmod(t, 1.0) if t >= 0.0 else -1.0
	_sync_clock()


## Le royaume à dessiner (CitySnapshot).
func rn_show(json: String) -> void:
	if finish and finish.on() and json == _shown_json:
		return   # la dernière brique vient de poser ce royaume-là : le redessiner casserait la scène
	_shown_json = json
	var d = JSON.parse_string(json)
	if d is Dictionary:
		_got_state = true
		view.draw_state(d)
		crew.set_buildings(d.get("buildings", []))
		if ruin_marks:
			ruin_marks.update(d.get("buildings", []))
		_on_tower_changed()
		if _marks_json != "[]":
			_show_marks()   # les bâtiments ont pu bouger ou grandir : les pastilles suivent leurs toits


## Les pastilles dorées au-dessus des bâtiments à réparer (cityMarks, app/src/city/godot.ts) : [{id, i, j}].
## "[]" les cache.
func rn_marks(json: String) -> void:
	if json == _marks_json:
		return
	_marks_json = json
	_show_marks()


## La photo de la cité pour l'écran verrouillé et le widget d'accueil (lot 6) : l'image de l'écran telle
## quelle, sans l'interface (elle est dans l'appli, par-dessus), ni les étiquettes de temps et les pastilles
## « à réparer », qui ne bougeraient plus sur une image. L'appli ne la demande qu'à l'accueil, caméra au repos
## (app/src/city/photo.ts). Écrite à côté puis renommée : le natif ne lit jamais une photo à moitié écrite.
func rn_photo(path: String) -> void:
	var hidden: Array[Node3D] = []
	for n in view._tags:
		if n is Node3D and n.visible:
			hidden.append(n)
	for m in view._marks:
		var sp = m["sprite"]
		if sp is Node3D and sp.visible:
			hidden.append(sp)
	for n in hidden:
		n.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	for n in hidden:
		if is_instance_valid(n):
			n.visible = true
	if img == null or img.is_empty():
		push_warning("photo de la cité vide")
		return
	img.convert(Image.FORMAT_RGB8)
	# Où est la cité dans l'image (0 à 1) : le widget recadre autour, tour comprise (CityPhoto.kt).
	var box := _photo_box(Vector2(img.get_size()))
	var f := FileAccess.open(path + ".json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"l": box.position.x, "t": box.position.y, "r": box.end.x, "b": box.end.y}))
		f.close()
	var tmp := path + ".part"
	var err := img.save_jpg(tmp, 0.88)
	if err != OK:
		push_warning("photo de la cité non écrite : %d" % err)
		return
	DirAccess.rename_absolute(tmp, path)
	print("[calamity] photo %dx%d, cité %s" % [img.get_width(), img.get_height(), box])


## La cité à l'écran, de 0 à 1 : le haut de la tour et le tour de la ville bâtie, au sol et à hauteur de toit.
func _photo_box(px: Vector2) -> Rect2:
	var c := get_viewport().get_camera_3d()
	var r := maxf(view.built_r, KingdomView.PLAZA_R) + 1.0
	var pts: Array[Vector3] = [Vector3(0, view.tower.top_y() + 1.5, 0)]
	for k in 16:
		var a := TAU * k / 16.0
		for y in [0.0, 2.5]:
			pts.append(Vector3(cos(a) * r, y, sin(a) * r))
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in pts:
		if c.is_position_behind(p):
			continue
		var s := c.unproject_position(p)
		lo = lo.min(s)
		hi = hi.max(s)
	if lo.x > hi.x:
		return Rect2(0, 0, 1, 1)
	var vs := get_viewport().get_visible_rect().size
	lo = (lo / vs).clamp(Vector2.ZERO, Vector2.ONE)
	hi = (hi / vs).clamp(Vector2.ZERO, Vector2.ONE)
	return Rect2(lo, hi - lo)


func _show_marks() -> void:
	var list = JSON.parse_string(_marks_json)
	view.show_marks(list if list is Array else [])


## Vue d'un bâtiment dont la fiche est ouverte : la caméra glisse vers lui et le pose au milieu de la
## bande que l'interface laisse visible (top, bottom : 0 à 1), son emprise cerclée d'or et, si `type`
## est donné, ce qu'il va devenir en transparence. size 0 enlève le cadre (rn_home ramène la vue).
const FOCUS_SPAN := 4.5    ## cases visibles en largeur autour du bâtiment
const FOCUS_PITCH := 44.0
const FOCUS_FOV := 46.0
const NO_CELL := Vector2i(-9999, -9999)
var _focus_on := NO_CELL   ## le bâtiment que la caméra regarde : son cercle attend qu'elle arrive

func rn_focus(i: int, j: int, size: int, top := 0.1, bottom := 0.45, type := "", depth := 0) -> void:
	crew.hide_site()
	if size <= 0:
		_focus_on = NO_CELL
		view.show_cursor(0, 0, 0, false)
		return
	if depth <= 0:
		depth = size
	if Vector2i(i, j) != _focus_on:
		_focus_on = Vector2i(i, j)
		view.reveal(0.0, GLIDE * MARK_AT)
	view.show_cursor(i, j, size, true, type, depth)
	_at_home = false
	_live = true
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var tv := tan(deg_to_rad(FOCUS_FOV) * 0.5)
	var th := tv * aspect
	var span := maxf(FOCUS_SPAN, maxi(size, depth) * 2.5) * KingdomMap.CELL
	var d := maxf(maxf(span / (2.0 * th), span * sin(deg_to_rad(FOCUS_PITCH)) / (band * 2.0 * tv)), CityCamera.DIST_MIN)
	var middle := top + band * 0.5
	var goal := view.spot_center(i, j, size, depth) + Vector3(0, 1.0, 0)
	_site_args = []
	_orbit(d)
	cam.show_view({"target": goal, "dist": d, "pitch": FOCUS_PITCH, "fov": FOCUS_FOV,
			"shift": -(0.5 - middle) * 2.0 * tv}, GLIDE, _drift(middle))


## Une fiche ouverte sur un bâtiment ou un chantier : le doigt tourne autour de lui et s'en approche
## (de moitié au plus), sans faire glisser la cité.
func _orbit(d: float) -> void:
	cam.orbit = true
	cam.zoom_min = minf(d, maxf(d * 0.5, 6.0))
	cam.zoom_max = d * 2.0


## Pendant que la caméra va vers la pose ou la fiche, la grille dorée arrive à cette part du trajet, puis le cercle
## du bâtiment : d'abord la ville, ensuite ce qu'on peut y faire.
const GRID_AT := 0.62
const MARK_AT := 0.8

## La grille de pose (voir showPlacement) ; size 0 la cache sans bouger la caméra : l'appli dit où aller ensuite
## (rn_home, rn_focus ou rn_site), d'une seule glisse.
## top et bottom : la part de l'écran cachée par l'interface en haut et en bas (0 à 1). La caméra
## se rapproche et cadre la zone dans la bande visible, assez près pour toucher une case du doigt.
## Rappelée avec une autre bande (l'interface vient d'être mesurée), elle recadre.
## `aim` : on déplace le bâtiment posé en (ai, aj), la vue se cadre sur lui plutôt que sur la tour.
func rn_place(size: int, radius: int, cells: String, top := 0.08, bottom := 0.4, depth := 0,
		aim := false, ai := 0, aj := 0) -> void:
	crew.hide_site()
	_focus_on = NO_CELL
	var was_placing := view.placing_size > 0
	view.show_grid(size, radius, cells, depth)
	var band := Vector3(radius, top, bottom)
	var at := KingdomMap.footprint_center(ai, aj, size, depth) if aim and size > 0 else Vector3.ZERO
	if size > 0 and (not was_placing or not band.is_equal_approx(_place_band) or not at.is_equal_approx(_place_aim)):
		_place_band = band
		_place_aim = at
		if not was_placing:
			view.reveal(GLIDE * GRID_AT, GLIDE * MARK_AT)
		_placing_camera(radius, top, bottom, at)
	elif size == 0 and was_placing:
		_place_band = Vector3.ZERO


## La pose dans les rues rondes (app/src/rules/streets.ts). `lines` : le JSON du contour des endroits libres, des traits
## [ax, az, bx, bz] en mètres (KingdomView.show_free) ; "" le cache. Le reste comme rn_place. `aim` : la vue vise le
## point (ax, az), en mètres ; sinon, les cadres libres les plus proches de la tour (_free_aim).
func rn_place_free(lines: String, top := 0.08, bottom := 0.4, aim := false, ax := 0.0, az := 0.0) -> void:
	crew.hide_site()
	_focus_on = NO_CELL
	var was_placing := view.placing_size > 0
	var on := lines != ""
	var list = JSON.parse_string(lines) if on else []
	view.show_free(on, list if list is Array else [])
	var radius := view.map.radius
	var band := Vector3(radius, top, bottom)
	var at := Vector3(ax, 0, az) if aim and on else _place_aim
	if on and not aim and not was_placing:
		at = _free_aim(list if list is Array else [])
	if on and (not was_placing or not band.is_equal_approx(_place_band) or not at.is_equal_approx(_place_aim)):
		_place_band = band
		_place_aim = at
		if not was_placing:
			view.reveal(GLIDE * GRID_AT, GLIDE * MARK_AT)
		_placing_camera(radius, top, bottom, at)
	elif not on and was_placing:
		_place_band = Vector3.ZERO


## L'emprise posée, le JSON de [x, z, lacet, largeur, fond] en mètres ; son fantôme en (x, z), tourné de `yaw`, à
## l'échelle `fit`. Une maison : son id, son niveau et ce qui l'entoure (`near`), qui font sa forme (Homes). "" : cache tout.
## Une belle chose : `raised`, le JSON des ids des maisons qu'elle embellirait là, que le liseré borde d'or.
func rn_cursor_free(rect: String, ok: bool, type := "", x := 0.0, z := 0.0, yaw := 0.0, fit := 1.0, id := -1, home := 0, near := 0, raised := "") -> void:
	var r = JSON.parse_string(rect) if rect != "" else null
	if r is Array and r.size() >= 5:
		view.show_cursor_free(r, ok, type, [x, z, yaw], fit, {"id": id, "home": home, "near": near} if home > 0 else {})
		var up = JSON.parse_string(raised) if raised != "" else []
		view.show_raised(up if up is Array and ok else [])
	else:
		view.show_cursor(0, 0, 0, false)


## L'emprise posée en (i, j) : `size` cases le long de i, `depth` le long de j (0 : un carré).
func rn_cursor(i: int, j: int, size: int, ok: bool, type := "", depth := 0) -> void:
	view.show_cursor(i, j, size, ok, type, depth)


## Chaque toucher sur la cité est renvoyé à l'appli : la case de la grille, et le doigt à l'écran (0 à 1).
func rn_on_tap(callback: Callable) -> void:
	_tap_cb = callback


## Une calamité sur la cité, celle du soir (calamityOfDay dans l'appli) : pluie de feu (fire), tempête de
## sable (sand), séisme (quake) ou crue (flood), sur les bâtiments `ids_json` (ceux qu'elle a abîmés ou
## abattus). `floor_lost` : la foudre s'y ajoute et frappe la tour, en dernier. La masse se dévoile
## d'abord. Les scènes sont dans strike.gd. Rend la durée de la scène, en secondes.
func rn_calamity(kind: String, ids_json: String, floor_lost: bool) -> float:
	var ids = JSON.parse_string(ids_json)
	var spots: Array[Vector3] = []
	if ids is Array:
		for id in ids:
			if view.centers.has(int(id)):
				spots.append(view.centers[int(id)])
	var top: Variant = Vector3(0, view.tower.top_y(), 0) if floor_lost else null
	if strike:
		return strike.play(kind, spots, top)
	# L'île d'avant le désert : une secousse et de la poussière.
	cam.shake(1.4 if kind == "quake" else 0.6)
	if spots.is_empty() and kind == "quake":
		spots.append(Vector3(4, 0, 4))
	for p in spots:
		fx.burst_dust(p, KingdomMap.CELL * 0.8)
	if floor_lost:
		cam.shake(0.9)
		_flash = 1.0
		fx.burst_dust(Vector3(0, view.tower.top_y(), 0), 2.5)
	return 2.0


## Un palier atteint (playFete) : la cité fait la fête, le miroir des calamités. Des fontaines d'étincelles
## s'allument sur les toits et des fusées partent du haut de la tour. Rend la durée des gerbes, en secondes.
func rn_fete() -> float:
	var roofs := PackedVector3Array()
	for id in view.centers:
		roofs.append(view.centers[id] + Vector3(0, 2.0, 0))
	return fx.fete(roofs, Vector3(0, view.tower.top_y(), 0), cycle.night > 0.5)


## La dernière brique d'un chantier fini (stageFinish) : la caméra vient dessus et la brique attend (finish.gd).
## `id` -1 : l'étage de la tour. `auto` : pas de brique, rn_lay suit tout de suite.
func rn_finish(id: int, i: int, j: int, size: int, depth: int, small: bool, auto: bool, top := 0.2, bottom := 0.34) -> void:
	var b := {}
	for x: Dictionary in crew._list:
		if int(x["id"]) == id:
			b = x
	rn_site(b.is_empty(), i, j, size, top, bottom, depth)
	finish.stage(b, small, auto, _site_yaw)
	crew.hide_site()


## Le doigt tient l'anneau de l'appli (true) ou le lâche : la brique descend ou remonte.
func rn_hold(on: bool) -> void:
	finish.hold(on)


## La brique est posée : le royaume devient `json` (CitySnapshot) et l'échafaudage tombe.
func rn_lay(json: String) -> void:
	finish.lay(json)


## « Passer » : la scène s'arrête là.
func rn_finish_end() -> void:
	finish.clear()
	Sound.hush()


## Un geste de l'appli (app/src/feel.ts) : « pose », « blocage », « anneau ». `db` : plus fort ou plus doux.
func rn_sound(sound_name: String, db := 0.0) -> void:
	Sound.play(sound_name, db)


## La musique de fond, allumée ou non : Réglages (« Musique »), et l'appli la coupe si la personne écoute déjà la sienne.
func rn_music_set(on: bool) -> void:
	_music_on = on
	Sound.music(on and not _debug.has("no_son"))


## Réglages de l'appli : les sons coupés (true) ou non. Tant que l'appli ne l'a pas appelée, la cité se tait.
## Le vent passe de temps en temps dès que les sons sont allumés.
func rn_sound_set(muted: bool) -> void:
	_sound_muted = muted
	muted = muted or _debug.has("no_son")
	Sound.mute(muted)
	Sound.wind(not muted)


## L'appli passe derrière (false) ou revient devant (true) : derrière, plus un son.
func rn_sound_live(on: bool) -> void:
	Sound.live(on)


## Revient sur la tour, vue d'accueil. top et bottom (0 à 1) : la part de l'écran cachée par
## l'interface, mesurée par l'appli (l'accueil et le focus n'ont pas la même). Sans eux : la dernière.
## `glide` : le temps qu'elle met à y glisser, en secondes (0 : tout de suite, au chargement).
func rn_home(top := -1.0, bottom := -1.0, glide := 0.0) -> void:
	crew.hide_site()
	_focus_on = NO_CELL
	if top >= 0.0 and bottom >= 0.0:
		if _at_home and cam.gliding() and _home_band.is_equal_approx(Vector2(top, bottom)):
			return   # elle y va déjà (la fin d'un chantier, plus lente) : elle finit son trajet
		_home_band = Vector2(top, bottom)
	_live = _live or glide > 0.0
	if _on_summit and glide > 0.0:
		glide = maxf(glide, _climb_time())
	_on_summit = false
	_home_camera(glide)


## La fiche de la tour est ouverte (Steven, 17 décembre) : la caméra monte le long de la tour jusqu'à son sommet et le
## cadre, d'un peu plus près, dans la bande laissée au-dessus de la fiche. L'accueil n'en montre que le bas dès
## qu'elle est haute. Le doigt tourne autour. rn_home redescend, du même temps.
const SUMMIT_SPAN := 14.0   ## mètres de tour montrés, du chantier du haut vers le bas
const SUMMIT_MIN := 12.0    ## une petite tour : on la montre entière, sans venir plus près que ça
const SUMMIT_AIR := 4.6     ## l'étage en chantier et son échafaudage, ou l'étendard, au-dessus du dernier étage
const SUMMIT_PITCH := 13.0
const SUMMIT_PITCH_LOW := 32.0   ## une tour qui sort de terre : d'assez haut pour passer au-dessus du rempart et de ses portes
const SUMMIT_HIGH := 14          ## ... et à plat à partir de ce nombre d'étages, le sommet sur le ciel
const SUMMIT_FOV := 46.0
var _on_summit := false     ## la caméra est là-haut (ou y va)

func rn_tower(top := 0.05, bottom := 0.6) -> void:
	crew.hide_site()
	_focus_on = NO_CELL
	_site_args = []
	_at_home = false
	_live = true
	_on_summit = true
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var middle := top + band * 0.5
	var tv := tan(deg_to_rad(SUMMIT_FOV) * 0.5)
	var hi := view.tower.top_y() + SUMMIT_AIR
	var lo := maxf(hi - SUMMIT_SPAN, minf(-1.0, hi - SUMMIT_MIN))
	var pitch := lerpf(SUMMIT_PITCH_LOW, SUMMIT_PITCH, clampf(view.tower.top_y() / (SUMMIT_HIGH * Tower.H), 0.0, 1.0))
	var d := (hi - lo) * cos(deg_to_rad(pitch)) / (band * 2.0 * tv)
	_orbit(d)
	cam.show_view({"target": Vector3(0, (hi + lo) * 0.5, 0), "dist": d, "pitch": pitch, "fov": SUMMIT_FOV,
			"shift": -(0.5 - middle) * 2.0 * tv, "yaw": HOME_YAW}, _climb_time(), _drift(middle))


## Le temps de monter au sommet, ou d'en redescendre : plus long pour une haute tour, qu'on voie défiler ses étages.
func _climb_time() -> float:
	return clampf(0.6 + view.tower.top_y() * 0.009, GLIDE_FAR, 1.5)


## Appelé avec true quand le doigt déplace la vue d'accueil, false quand elle y revient.
func rn_on_moved(callback: Callable) -> void:
	_moved_cb = callback


## Pendant le focus : gros plan sur le chantier que les bâtisseurs montent (maquette « A · Focus »),
## centré dans la bande que l'interface laisse visible. Un étage : le haut de la tour, vu d'un peu
## au-dessus, le fleuve derrière. Un bâtiment : lui, de plus haut. rn_home ramène la vue d'accueil.
const SITE_FLOOR_DIST := 22.0
const SITE_FLOOR_PITCH := 30.0
const SITE_DIST := 16.0         ## pour un bâtiment d'une case ; un de deux cases recule d'autant
const SITE_PITCH := 40.0
const SITE_FOV := 44.0

var _site_yaw := HOME_YAW
var _shown_json := ""   ## le dernier royaume reçu (rn_show)

func rn_site(is_floor: bool, i: int, j: int, size: int, top := 0.15, bottom := 0.3, depth := 0) -> void:
	_at_home = false
	_on_summit = false
	_live = true
	view.show_cursor(0, 0, 0, false)
	var goal: Vector3
	var d: float
	var pitch: float
	if is_floor:
		goal = Vector3(0, maxf(view.tower.top_y() - 1.0, 1.0), 0)
		d = SITE_FLOOR_DIST
		pitch = SITE_FLOOR_PITCH
	else:
		var dp := maxi(depth if depth > 0 else size, 1)
		goal = view.spot_center(i, j, maxi(size, 1), dp) + Vector3(0, 0.6, 0)
		d = SITE_DIST + (maxi(maxi(size, dp), 1) - 1) * 4.0
		pitch = SITE_PITCH
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var middle := top + band * 0.5
	var tv := tan(deg_to_rad(SITE_FOV) * 0.5)
	_site_args = [is_floor, i, j, size, top, bottom, depth]
	_site_yaw = HOME_YAW if is_floor else _clear_yaw(goal, d * cos(deg_to_rad(pitch)))
	crew.show_site(is_floor, i, j, size, depth, _site_yaw)
	_orbit(d)
	cam.show_view({"target": goal, "dist": d, "pitch": pitch, "fov": SITE_FOV,
			"shift": -(0.5 - middle) * 2.0 * tv, "yaw": _site_yaw}, GLIDE_FAR, _drift(middle))


## L'angle d'où l'on voit le mieux `goal`, au plus près de la vue d'accueil : la tour ne doit pas passer devant (un
## chantier derrière elle mettait la caméra dans ses murs), ni un voisin si on peut l'éviter. `away` : la distance à
## plat entre la caméra et lui.
func _clear_yaw(goal: Vector3, away: float) -> float:
	var at := Vector2(goal.x, goal.z)
	var best := HOME_YAW
	var best_cost := INF
	for k in range(-12, 13):
		var yaw := HOME_YAW + CityCamera.YAW_SPAN * k / 12.0
		var to_eye := Vector2(sin(yaw), cos(yaw))
		var gap := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, at, at + to_eye * away).length()
		var cost := absf(yaw - HOME_YAW) * 0.6 + maxf(Tower.R0 + 1.6 - gap, 0.0) * 10.0
		for b: Dictionary in crew._list:
			var c := KingdomView._core(b)
			var to := Vector2(c.x, c.z) - at
			var along := to.dot(to_eye)
			if along > 0.5:
				cost += 1.5 * maxf(1.0 - absf(to.cross(to_eye)) / 2.2, 0.0) * maxf(1.0 - along / 6.0, 0.0)
		if cost < best_cost:
			best = yaw
			best_cost = cost
	return best


## Vue de pose : plus haut et plus près, les cadres libres au milieu de la bande visible entre l'interface du haut
## et celle du bas. On cadre au plus PLACE_SPAN cases de large : au-delà, on glisse du doigt.
const PLACE_SPAN := 9.0    ## environ 40 dp par case sur un téléphone de 412 dp de large
const PLACE_PITCH := 52.0
const PLACE_FOV := 50.0

## Ce que la vue de pose montre autour de son centre, en mètres : de côté, puis en profondeur.
const FREE_SEEN := Vector2(8.8, 8.0)

## Où regarder pour choisir une parcelle : là où l'on voit plusieurs cadres libres d'un coup, au plus près de la tour.
## Dans une grande cité, tout est pris autour d'elle, et la vue de la tour n'en montrait presque aucun. Un cadre caché
## par la tour ne compte pas. `lines` : quatre traits par cadre (townOutline, dans l'appli).
func _free_aim(lines: Array) -> Vector3:
	var to_eye := Vector2(sin(cam.yaw), cos(cam.yaw))
	var across := Vector2(to_eye.y, -to_eye.x)
	var seen := PackedVector2Array()
	for k in range(0, lines.size() - 3, 4):
		var c := Vector2.ZERO
		for l: Array in lines.slice(k, k + 4):
			c += Vector2(float(l[0]) + float(l[2]), float(l[1]) + float(l[3])) / 8.0
		if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, c, c + to_eye * 40.0).length() > Tower.R0 + 1.0:
			seen.append(c)
	var best := Vector2.ZERO
	var best_cost := INF
	for at: Vector2 in seen:
		var sum := Vector2.ZERO
		var n := 0
		for c: Vector2 in seen:
			if absf((c - at).dot(across)) < FREE_SEEN.x and absf((c - at).dot(to_eye)) < FREE_SEEN.y:
				sum += c
				n += 1
		var mean := sum / n
		# À peu près à égalité, devant la tour plutôt que derrière.
		var cost := mean.length() - 2.0 * minf(n, 5.0) - 3.0 * mean.normalized().dot(to_eye)
		if cost < best_cost:
			best_cost = cost
			best = mean
	# Un peu vers la tour : on voit aussi les voisins, qui font le niveau d'une maison.
	best = best.move_toward(Vector2.ZERO, 3.5)
	return Vector3(best.x, 0, best.y)


func _placing_camera(radius: int, top: float, bottom: float, target := Vector3.ZERO) -> void:
	_at_home = false
	_live = true
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var span := minf(2.0 * radius + 1.0, PLACE_SPAN) * KingdomMap.CELL
	var tv := tan(deg_to_rad(PLACE_FOV) * 0.5)
	var th := tv * aspect
	var d_width := span / (2.0 * th)
	var d_height := span * sin(deg_to_rad(PLACE_PITCH)) / (band * 2.0 * tv)
	_site_args = []
	cam.orbit = false
	var d := clampf(maxf(d_width, d_height), CityCamera.DIST_MIN, cam.zoom_max)
	cam.zoom_min = CityCamera.DIST_MIN
	# Ce qu'on vise (les cadres libres, ou le bâtiment qu'on déplace) au milieu de la bande : on décale l'image vers le haut (ou le bas)
	# sans tourner la caméra.
	var middle := top + band * 0.5
	cam.show_view({"target": target, "dist": d, "pitch": PLACE_PITCH, "fov": PLACE_FOV,
			"shift": -(0.5 - middle) * 2.0 * tv}, GLIDE)


# --- Captures (ordinateur) ----------------------------------------------------------------------

## La masse à chaque phase (docs/calamites.md), avec le ciel que l'appli enverrait pour une limite d'1 h.
func _phase_shots() -> void:
	DirAccess.make_dir_recursive_absolute(phase_shots)
	for k in 30:
		await get_tree().process_frame
	var phases := [["0-calme", 0.0, 0.0, "calme"], ["1-ombre", 0.0, 0.05, "ombre"],
			["2-approche", 0.3, 0.4, "approche"], ["3-presage", 0.6, 0.8, "presage"], ["4-frappe", 0.7, 1.0, "frappe"]]
	for shot in [["jour", 0.34], ["nuit", 0.93]]:
		cycle.t = shot[1]
		for ph in phases:
			rn_menace(ph[1], ph[2], ph[3])
			front.snap(ph[2])
			cycle.storm = ph[1]
			cycle.apply()
			for k in 20:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(phase_shots.path_join("%s-%s.png" % [shot[0], ph[0]]))
	get_tree().quit()


## Chaque frappe sur le royaume d'exemple, à quelques instants de sa scène, de jour puis de nuit. La
## crue y perd aussi un étage (la foudre).
func _strike_shots() -> void:
	DirAccess.make_dir_recursive_absolute(strike_shots)
	for k in 30:
		await get_tree().process_frame
	var ids := "[3, 6, 9]"
	var scenes := {
		"fire": [0.5, 1.1, 1.6, 2.2, 3.0, 4.0], "quake": [0.3, 1.2, 1.6, 2.2, 3.0, 4.0],
		"sand": [0.5, 1.1, 1.6, 2.2, 3.0, 4.0], "flood": [0.5, 1.6, 2.6, 3.4, 4.43, 4.56, 4.8, 5.3],
	}
	var only := strike_only.split(",", false)
	for shot in [["jour", 0.34], ["nuit", 0.93]]:
		if not only.is_empty() and (shot[0] == "jour" or shot[0] == "nuit") and only.has("jour" if shot[0] == "nuit" else "nuit") and not only.has(shot[0]):
			continue
		cycle.t = shot[1]
		for kind: String in scenes:
			if not only.is_empty() and not only.has(kind):
				continue
			var times: Array = scenes[kind]
			front.reveal("", true)
			rn_menace(0.7, 1.0, "frappe")
			cycle.storm = 0.7
			cycle.apply()
			for k in 20:
				await get_tree().process_frame
			var start := Time.get_ticks_msec()
			rn_calamity(kind, ids, kind == "flood")
			for t: float in times:
				while (Time.get_ticks_msec() - start) / 1000.0 < t:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(
						strike_shots.path_join("%s-%s-%.1f.png" % [shot[0], kind, t]))
			while strike.playing():
				await get_tree().process_frame
	get_tree().quit()


## Le pilote de la pluie de feu peinte (Strike._fire_painted), de nuit, à la vue d'accueil comme la
## maquette : une image avant, puis au fil de la scène. Avec « --write-movie x.avi », la vidéo entière.
## Les bâtisseurs (lot 5) : sur l'étage en chantier, puis sur la maison en chantier, de jour et de nuit, deux
## images à une seconde d'écart pour voir qu'ils bougent ; puis les passants sur la place, depuis l'accueil.
func _crew_shots() -> void:
	DirAccess.make_dir_recursive_absolute(crew_shots)
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample)) if FileAccess.file_exists(sample) else {}
	var site: Dictionary = {}
	for b in (d["buildings"] if d is Dictionary else []):
		if b["state"] == "site":
			site = b
			break
	var views: Array = [["etage", true, 0, 0, 1, 0]]
	if not site.is_empty():
		var dm := KingdomMap.dims(site)
		views.append(["maison", false, int(site["i"]), int(site["j"]), dm.x, dm.y])
	for v in views:
		rn_site(v[1], v[2], v[3], v[4], 0.15, 0.3, v[5])
		for shot in [["jour", 0.34], ["nuit", 0.93]]:
			cycle.t = shot[1]
			cycle.apply()
			for k in 60:
				await get_tree().process_frame
			for n in 2:
				get_viewport().get_texture().get_image().save_png(crew_shots.path_join("%s-%s-%d.png" % [v[0], shot[0], n]))
				await get_tree().create_timer(0.5).timeout
	rn_home(0.16, 0.12)
	for shot in [["jour", 0.34], ["soir", 0.6]]:
		cycle.t = shot[1]
		cycle.apply()
		for k in 60:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(crew_shots.path_join("place-%s.png" % shot[0]))
	get_tree().quit()


## Les ateliers qui bougent, de près : chaque scierie bâtie de l'échantillon, quarante images à 1/15 s d'écart
## le jour (la lame tourne, de quoi faire un GIF), une la nuit (elle s'est arrêtée) ; chaque carrière, une
## image par demi-seconde sur un tour de sa grue, une la nuit.
func _works_shots() -> void:
	DirAccess.make_dir_recursive_absolute(works_shots)
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample)) if FileAccess.file_exists(sample) else {}
	var n := 0
	for b in (d["buildings"] if d is Dictionary else []):
		if not (b["type"] in ["sawmill", "quarry"]) or b["state"] == "site" or b["state"] == "ruin":
			continue
		var saw: bool = b["type"] == "sawmill"
		var at := KingdomView._core(b)
		_at_home = false
		cam.show_view({"target": at + Vector3(0, 0.4 if saw else 0.0, 0), "dist": 18.0 if saw else 30.0,
				"pitch": 30.0 if saw else 40.0, "fov": 18.0, "shift": 0.0, "yaw": HOME_YAW}, 0.0)
		_tilt_focus(0.5)
		for shot in [["jour", 0.34, 40 if saw else 52], ["nuit", 0.93, 1]]:
			cycle.t = shot[1]
			cycle.apply()
			for k in 240:
				await get_tree().process_frame
			for m in shot[2]:
				var name := ("scierie%d" if saw else "carriere%d") % n
				get_viewport().get_texture().get_image().save_png(works_shots.path_join("%s-%s-%02d.png" % [name, shot[0], m]))
				await get_tree().create_timer(1.0 / 15.0 if saw else 0.5).timeout
		n += 1
	get_tree().quit()


## Le grain de l'argile à trois forces (0 : lisse, comme avant), de jour : l'accueil, la tour de près,
## un coin de maisons de près.
func _grain_shots() -> void:
	DirAccess.make_dir_recursive_absolute(grain_shots)
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample)) if FileAccess.file_exists(sample) else {}
	var houses := Vector3.ZERO
	var n := 0
	for b in (d["buildings"] if d is Dictionary else []):
		if b["state"] == "built" and int(b["j"]) == -3 and b["type"] in ["house", "brickHouse"]:
			houses += KingdomView._core(b)
			n += 1
	houses /= maxf(n, 1)
	cycle.t = 0.34
	cycle.apply()
	for k in 30:
		await get_tree().process_frame
	var top := view.tower.top_y()
	var views: Array = [
		["accueil", {}],
		["tour", {"target": Vector3(0, top * 0.45, 0), "dist": top * 2.6, "pitch": 22.0, "fov": 22.0, "shift": 0.0, "yaw": HOME_YAW}],
		["maisons", {"target": houses + Vector3(0, 0.6, 0), "dist": 16.0, "pitch": 32.0, "fov": 22.0, "shift": 0.0,
				"yaw": atan2(houses.x, houses.z)}],
	]
	for v in views:
		if v[1].is_empty():
			rn_home(0.19, 0.12)
		else:
			_at_home = false
			cam.show_view(v[1], 0.0)
			_tilt_focus(0.5)
		for g: Array in [["0-avant", 0.0], ["1-leger", 0.6], ["2-marque", 1.2]]:
			RenderingServer.global_shader_parameter_set("clay_grain", g[1])
			for k in 40:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(grain_shots.path_join("%s-%s.png" % [v[0], g[0]]))
	get_tree().quit()


func _fire_shots() -> void:
	DirAccess.make_dir_recursive_absolute(fire_shots)
	for k in 30:
		await get_tree().process_frame
	cycle.t = 0.93 if not fire_shots.ends_with("jour") else 0.34
	rn_menace(0.7, 1.0, "frappe")
	front.snap(1.0)
	cycle.storm = 0.7
	cycle.apply()
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(fire_shots.path_join("0.0.png"))
	rn_calamity("fire", "[3, 6, 9]", false)
	for t: float in [1.0, 1.8, 2.4, 3.0, 3.6, 4.4, 5.4, 7.0]:
		while strike.playing() and strike._t < t:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(fire_shots.path_join("%.1f.png" % t))
	while strike.playing():
		await get_tree().process_frame
	# Les fissures sur tous les bâtiments, pour les voir sans les flammes devant.
	var burns: Array[Vector4] = []
	for id in view.centers:
		var c: Vector3 = view.centers[id]
		burns.append(Vector4(c.x, c.y + 1.2, c.z, 3.2))
	Glows.set_burns(burns)
	for k in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(fire_shots.path_join("fissures.png"))
	get_tree().quit()


## La caméra sur chaque ruine marquée du royaume d'exemple (une par calamité), de jour puis de nuit.
func _ruin_shots() -> void:
	DirAccess.make_dir_recursive_absolute(ruin_shots)
	for k in 30:
		await get_tree().process_frame
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample))
	var seen := {}
	for shot in [["jour", 0.34], ["nuit", 0.93]]:
		cycle.t = shot[1]
		cycle.apply()
		seen.clear()
		for b in (d["buildings"] if d is Dictionary else []):
			var kind: String = b.get("struck", "")
			if b["state"] != "ruin" or kind == "" or seen.has(kind):
				continue
			seen[kind] = true
			var dm := KingdomMap.dims(b)
			rn_focus(int(b["i"]), int(b["j"]), dm.x, 0.1, 0.1, "", dm.y)
			for k in 40:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ruin_shots.path_join("%s-%s.png" % [shot[0], kind]))
	get_tree().quit()


func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	for k in 30:
		await get_tree().process_frame
	for shot in [["jour", 0.34], ["nuit", 0.93]]:
		cycle.t = shot[1]
		cycle.apply()
		for k in 20:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-%s.png" % shot[0]))
	# L'accueil avec une feuille ouverte en bas (Bâtir) : la ville doit rester dans la bande visible.
	rn_home(0.16, 0.42)
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-feuille.png"))
	rn_home(0.19, 0.12)
	# La grille de pose d'une maison, avec la vue de pose (interface : 8 % en haut, 38 % en bas).
	cycle.t = 0.34
	cycle.apply()
	var r := view.map.radius
	var n := 2 * r + 1
	var cells := ""
	for j in n:
		for i in n:
			var ci := i - r
			var cj := j - r
			cells += ("o" if (ci + cj) % 3 != 0 else "x") if view.map.in_zone(ci, cj) else "."
	rn_place(2, r, cells, 0.08, 0.38, 1)
	view.show_cursor(3, 3, 2, true, "sawmill", 1)
	for k in 70:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-grille.png"))
	# Les pastilles « à réparer » sur les maisons, puis la caméra sur l'une d'elles (fiche ouverte en bas).
	rn_place(0, r, "")
	rn_home(0.19, 0.12)
	var marks: Array = []
	var d = JSON.parse_string(FileAccess.get_file_as_string(sample))
	for b in (d["buildings"] if d is Dictionary else []):
		if b["type"] == "house" and b["state"] == "built":
			marks.append(b)
	rn_marks(JSON.stringify(marks))
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-pastilles.png"))
	if not marks.is_empty():
		var b: Dictionary = marks[0]
		rn_marks("[]")
		var dm := KingdomMap.dims(b)
		rn_focus(int(b["i"]), int(b["j"]), dm.x, 0.1, 0.47, "brickHouse", dm.y)
		for k in 50:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-zoom.png"))
	# Les bâtiments abîmés de près, de jour et de nuit : leur état se lit sans barre au-dessus.
	for b in (d["buildings"] if d is Dictionary else []):
		if b["state"] == "built" and b.has("hp"):
			var dm := KingdomMap.dims(b)
			rn_focus(int(b["i"]), int(b["j"]), dm.x, 0.1, 0.3, "", dm.y)
			view.show_cursor(0, 0, 0, false)
			for shot in [["jour", 0.34], ["nuit", 0.93]]:
				cycle.t = shot[1]
				cycle.apply()
				for k in 50:
					await get_tree().process_frame
				get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-abime-%s.png" % shot[0]))
			cycle.t = 0.34
			cycle.apply()
			break
	# Les chantiers de près (étapes fondations, murs, toit) et l'étiquette de celui en tête de file.
	for b in (d["buildings"] if d is Dictionary else []):
		if b["state"] == "site" and b.has("tag"):
			rn_focus(int(b["i"]), int(b["j"]), 1, 0.25, 0.1)
			view.show_cursor(0, 0, 0, false)
			for k in 50:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-chantier.png"))
			break
	# La fête d'un palier, de nuit puis de jour, prise au milieu des gerbes.
	rn_home(0.19, 0.12)
	for shot in [["nuit", 0.93], ["jour", 0.34]]:
		cycle.t = shot[1]
		cycle.apply()
		rn_fete()
		await get_tree().create_timer(2.4).timeout
		get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-fete-%s.png" % shot[0]))
		await get_tree().create_timer(6.5).timeout
	get_tree().quit()


# --- Désert ----------------------------------------------------------------------------------

## La lune : devant la vue d'accueil, `_moon_az` sur la gauche, `_moon_el` au-dessus de l'horizon.
func _moon_dir() -> Vector3:
	var fwd := Vector3(-sin(HOME_YAW), 0, -cos(HOME_YAW))
	var left := Vector3(-cos(HOME_YAW), 0, sin(HOME_YAW))
	var flat := (fwd * cos(_moon_az) + left * sin(_moon_az)).normalized()
	return flat * cos(_moon_el) + Vector3.UP * sin(_moon_el)


const MOON_R := 0.04         ## rayon de la lune, en radians
const MOON_X := 0.13         ## centre de la lune dans la largeur de l'écran, à gauche (vue d'accueil)
const MOON_MIN_EL := -1.5    ## jamais plus bas (degrés, centre sous l'horizon) : elle se lève derrière les dunes lointaines
## L'interface du haut (_home_band.x) compte le pavé et la ligne « Village · ... » dessous : la lune
## monte à côté de cette ligne, juste sous le pavé.
const HUD_LINE := 0.04
var _moon_el := deg_to_rad(6.0)    ## hauteur de la lune au-dessus de l'horizon, en radians
var _moon_az := deg_to_rad(5.5)    ## écart à gauche de la vue d'accueil, en radians
var _sky_mat: ShaderMaterial       ## le ciel du désert (la lune y est dessinée)

## La place de la lune pour la vue d'accueil (inclinaison `pitch`, tan du demi-champ vertical `tv`) : en haut à
## gauche, son bord haut juste sous le pavé de l'interface, sinon il la cache (sur le téléphone,
## l'interface du bas fait plonger la caméra et il reste peu de ciel). Elle reste fixe quand on déplace
## la vue.
func _moon_for(pitch: float, tv: float) -> Vector2:
	var size := get_viewport().get_visible_rect().size
	var th := tv * size.x / maxf(size.y, 1.0)
	var top := _home_band.x - HUD_LINE + 0.012
	return Vector2(maxf(atan((1.0 - 2.0 * top) * tv) - pitch - MOON_R * 1.15, deg_to_rad(MOON_MIN_EL)),
			atan((0.5 - MOON_X) * 2.0 * th))


func _set_moon(at: Vector2) -> void:
	_moon_el = at.x
	_moon_az = at.y
	var d := _moon_dir()
	if _sky_mat:
		_sky_mat.set_shader_parameter("moon_dir", d)
	if water_mat:
		water_mat.set_shader_parameter("moon_dir", d)


## Le ciel et la brume du désert : des nuages de coton peints dans le ciel, la lune en face de la vue
## d'accueil (en haut à gauche, comme la maquette de nuit) et une brume qui ne prend que le lointain.
func _desert_look(sky_mat: ShaderMaterial) -> void:
	_sky_mat = sky_mat
	if sky_mat:
		# Un ciel doré toute la journée, plus clair du côté du soleil, à gauche, et rosé de l'autre (la
		# référence art/bible/04-minimal/heros-v2-jour.jpg).
		sky_mat.set_shader_parameter("middle", Color("#fcd6a6"))
		sky_mat.set_shader_parameter("zenith", Color("#f3c6a2"))
		sky_mat.set_shader_parameter("cloud_top", Color("#fff1de"))
		sky_mat.set_shader_parameter("cloud_low", Color("#f3cdb0"))
		sky_mat.set_shader_parameter("zenith_night", Color("#0a1330"))
		sky_mat.set_shader_parameter("middle_at", 0.12)
		sky_mat.set_shader_parameter("zenith_at", 0.4)
		sky_mat.set_shader_parameter("star_lo", 0.02)
		sky_mat.set_shader_parameter("star_hi", 0.12)
		sky_mat.set_shader_parameter("clouds", 1.0)
		sky_mat.set_shader_parameter("view_yaw", HOME_YAW)
		# Comme la maquette de nuit : un croissant fin et net, bien lumineux, un ciel semé de petites étoiles.
		sky_mat.set_shader_parameter("moon_r", MOON_R)
		sky_mat.set_shader_parameter("moon_cut", Vector2(0.36, 0.24))
		sky_mat.set_shader_parameter("moon_bright", 1.3)
		sky_mat.set_shader_parameter("moon_halo", 0.35)
		sky_mat.set_shader_parameter("star_density", 0.014)
		sky_mat.set_shader_parameter("moon_dir", _moon_dir())
	# Pas de brume sur la ville ; elle monte derrière et fond les dunes dans l'horizon (début et fin
	# suivent la caméra : _far_look).
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 55.0
	env.fog_depth_end = 300.0
	env.fog_depth_curve = HAZE_CURVE
	env.fog_density = HAZE_MAX
	env.fog_sky_affect = 0.0
	# La lumière ambiante vient de DayCycle seule, pas du ciel.
	env.ambient_light_sky_contribution = 0.0


## La calamité qui vient avec le scroll (docs/calamites.md, menacePhase dans l'appli). `level` : le ciel, de 0
## (normal) à 1 (au plus sombre), où il glisse en quelques secondes (DayCycle.storm). `approach` : où est la
## masse sombre qui marche vers la cité, 0 absente, un peu plus de 0 à l'horizon, 0,8 à la lisière, 1 au-dessus.
## `phase` : calme, ombre, approche, presage ou frappe. La masse (Front) y glisse ; au premier appel, à
## l'ouverture, elle y est tout de suite, comme le ciel. `kind` : la calamité du soir ; après une frappe,
## la masse en garde l'allure (Front.reveal).
var menace_approach := 0.0
var menace_phase := "calme"
var _menace_seen := false
var _menace_rank := 0   ## le rang de la phase déjà annoncée par un son (calme 0, ombre 1, approche 2, presage 3)
var _mist_storm := -1.0

func rn_menace(level: float, approach := 0.0, phase := "calme", kind := "") -> void:
	cycle.storm_target = clampf(level, 0.0, 1.0)
	menace_approach = clampf(approach, 0.0, 1.0)
	menace_phase = phase
	if front:
		if _menace_seen:
			front.target = menace_approach
		else:
			front.snap(menace_approach)
		# Après une frappe, elle garde l'allure de la calamité du soir ; écartée, elle la perd.
		front.reveal(kind if phase == "frappe" else "", not _menace_seen)
	if not _menace_seen:
		cycle.storm = cycle.storm_target
	# Le son : le vent durcit à mesure qu'elle approche, et chaque phase qu'elle franchit s'annonce d'un tonnerre
	# lointain, de plus en plus fort. Pas au premier appel : ouvrir l'appli ne déclenche rien.
	Sound.menace(menace_approach)
	var rank := ["calme", "ombre", "approche", "presage", "frappe"].find(phase)
	if _menace_seen and rank > _menace_rank and rank >= 1 and rank <= 3:
		Sound.play("presage", -6.0 + 3.0 * (rank - 1))
	_menace_rank = rank
	_menace_seen = true
