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
var cam: GameCamera
var cycle: DayCycle
var tilt: ColorRect
var sea: CloudSea
var life: Life
var fx: Fx
var glows: Glows   ## désert : halos des torches et des fours la nuit
var mist: Mist     ## désert : brume sur le fleuve et au loin
var water_mat: ShaderMaterial
var city_mat: ShaderMaterial
var _tap_cb := Callable()
var _got_state := false
var _flash := 0.0
var _place_band := Vector3.ZERO   ## rayon, haut, bas de la dernière vue de pose
var _marks_json := "[]"             ## les flèches d'amélioration reçues, redessinées avec les bâtiments
var _cam_tween: Tween               ## la caméra qui glisse vers un bâtiment (rn_focus)
var shots_dir := ""


func _ready() -> void:
	Engine.max_fps = 60
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kshots="):
			shots_dir = arg.trim_prefix("--kshots=")
		if arg.begins_with("--sample="):
			sample = arg.trim_prefix("--sample=")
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
		# Un fleuve pâle, presque gris, comme sur la maquette (#b6b7b9 mesuré, à peine bleu) : la lumière
		# chaude et la brume y ajoutent du rouge et du vert, d'où un bleu un peu plus franc ici. La nuit,
		# il garde le reflet de la lune.
		water_mat.set_shader_parameter("deep", Color("#7f8e9c"))
		water_mat.set_shader_parameter("light", Color("#a2aeb8"))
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
	if KingdomView.DESERT:
		glows = Glows.new()
		add_child(glows)
		mist = Mist.new()
		add_child(mist)
		_build_sea()
	fx.init_materials()
	fx.add_ambient(Vector3(0, 6, 0), Vector3(36, 6, 36))
	fx.add_fireflies(view.bank_points)

	life = Life.new()
	add_child(life)
	# Au désert, pas de lanternes sur les berges (portée 0) : les lucioles suffisent, comme sur la maquette.
	life.build_all(view.river_points(), KingdomMap.CREEK_HALF + 0.5, 0.6, 0.0 if KingdomView.DESERT else 45.0, view.tower, Vector3.ZERO, city_mat, 0)

	cam = GameCamera.new()
	add_child(cam)
	cam.cam.far = 900.0
	cam.home = Vector3.ZERO
	_home_camera()
	cam.tapped.connect(_on_tap)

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

	tilt = Look.tilt_shift(self)
	_tilt_focus(_home_band.x + (1.0 - _home_band.x - _home_band.y) * 0.5)
	(tilt.material as ShaderMaterial).set_shader_parameter("band", 0.22)
	(tilt.material as ShaderMaterial).set_shader_parameter("top", 0.3)

	view.rebuilt.connect(_on_rebuilt)
	view.tower_changed.connect(_on_tower_changed)
	view.island_changed.connect(_on_island_changed)
	_on_tower_changed()

	if OS.get_name() != "Android":
		# Sur ordinateur, personne n'envoie d'état : le royaume d'exemple.
		get_tree().create_timer(0.3).timeout.connect(_load_sample)


func _process(_delta: float) -> void:
	_sync_clock()
	fx.update(cycle.night, cycle.day)
	life.update_day(cycle.night, sun.light_color)
	Look.tilt_for_distance(tilt, cam.dist)
	tilt.visible = view.placing_size == 0 and not _debug.has("no_tilt")   # pas de flou sur la grille de pose
	(tilt.material as ShaderMaterial).set_shader_parameter("sky_line", _sky_line())
	if OS.get_name() == "Android":
		_debug_t += _delta
		if _debug_t > 2.0:
			_debug_t = 0.0
			_poll_debug()
			if _debug.has("fps"):
				print("[calamity] fps ", Engine.get_frames_per_second(), " heure ", snappedf(cycle.t, 0.01))
	if _flash > 0.0:
		_flash = maxf(_flash - _delta * 2.5, 0.0)
		env.adjustment_brightness = 1.0 + _flash * 1.6


## Interrupteurs de test sur le téléphone : des mots dans DEBUG_FILE, relus toutes les 2 s
## (no_sea no_fx no_life no_view no_tilt no_torch, hour=0.93 pour imposer l'heure, fps pour l'écrire
## dans le journal toutes les 2 s). adb shell "echo no_fx > <DEBUG_FILE>"
const DEBUG_FILE := "/sdcard/Android/data/app.calamity/files/debug.txt"
var _debug := PackedStringArray()
var _debug_hour := false   ## l'heure vient de DEBUG_FILE (hour=)
var _debug_t := 0.0


func _poll_debug() -> void:
	var txt := ""
	if FileAccess.file_exists(DEBUG_FILE):
		txt = FileAccess.get_file_as_string(DEBUG_FILE).strip_edges()
	var f := txt.split(" ", false)
	if f == _debug:
		return
	_debug = f
	var hour := -1.0
	for w in f:
		if w.begins_with("hour="):
			hour = fposmod(w.trim_prefix("hour=").to_float(), 1.0)
	if hour >= 0.0:
		_forced_t = hour
	elif _debug_hour:
		_forced_t = -1.0   # le mot hour= est parti : on rend l'heure du téléphone
	_debug_hour = hour >= 0.0
	if glows:
		if f.has("no_torch"):
			Glows.set_lights(PackedVector3Array(), [])
		else:
			Glows.set_lights(view.tower.torch_points(), view.kilns)
	if sea:
		sea.visible = not f.has("no_sea")
	fx.visible = not f.has("no_fx")
	life.visible = not f.has("no_life")
	view.visible = not f.has("no_view")
	print("[calamity] debug: ", txt)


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
const DESERT_FOV := 62.0
const DESERT_BASE := 0.67      ## le pied de la tour, aux deux tiers de la bande visible (65 % de l'écran à l'accueil)
const DESERT_DEPRESS := 24.0   ## angle sous lequel on voit le pied de la tour
const DESERT_MIN_R := 4.5      ## largeur cadrée au moins, en cases autour de la tour
const DESERT_CROP_R := 9.0     ## au-delà de ce rayon (en cases), une grande ville déborde sur les côtés
const DESERT_CROP := 0.5       ## ... de moitié : on glisse du doigt pour voir ses bords


func _home_camera() -> void:
	_at_home = true
	_home_built = view.built_r
	if KingdomView.DESERT:
		_home_camera_desert()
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
	cam.pitch_near = HOME_PITCH
	cam.pitch_far = HOME_PITCH - 14.0
	cam.fov_near = HOME_FOV
	cam.fov_far = HOME_FOV
	cam.raise_far = 0.0
	cam.yaw = HOME_YAW
	cam.target = Vector3.ZERO
	cam.dist = maxf(maxf(d_height, d_width), GameCamera.DIST_MIN)
	cam.dist_max = cam.dist * 1.8
	var r: float = view.island.radius
	cam.bounds = Rect2(-r, -r, r * 2.0, r * 2.0)
	# Le milieu de ce qu'on veut voir au milieu de la bande (même décalage que la vue de pose).
	var middle := top + band * 0.5
	cam.cam.v_offset = (hi + lo) * 0.5 - (1.0 - 2.0 * middle) * cam.dist * tv
	_tilt_focus(middle)


func _home_camera_desert() -> void:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var tv := tan(deg_to_rad(DESERT_FOV) * 0.5)
	var th := tv * aspect
	var band := clampf(1.0 - _home_band.x - _home_band.y, 0.2, 1.0)
	var base_frac := _home_band.x + band * DESERT_BASE
	var a := deg_to_rad(DESERT_DEPRESS)
	# Inclinaison : le pied de la tour (vu sous `a`) tombe à base_frac. À l'accueil, l'horizon est alors
	# vers 30 % de l'écran, comme la maquette.
	var p := a - atan((2.0 * base_frac - 1.0) * tv)
	var cell := KingdomMap.CELL
	var rv := maxf(view.built_r + cell * 0.5, DESERT_MIN_R * cell)
	if rv > DESERT_CROP_R * cell:
		rv = DESERT_CROP_R * cell + (rv - DESERT_CROP_R * cell) * DESERT_CROP
	# Distance au pied de la tour : la ville tient en largeur, à sa profondeur dans l'image.
	var slant := rv / (0.94 * th * cos(a - p))
	var top_ok := _home_band.x + 0.03
	var bottom_ok := 1.0 - _home_band.y - 0.02
	var h := view.tower.top_y()
	# Puis on recule tant que le haut de la tour passe sous l'interface du haut, ou l'avant de la ville
	# sous celle du bas.
	for k in 40:
		var hc := slant * sin(a)
		var dc := slant * cos(a)
		var top_frac := 0.5 + 0.5 * tan(atan2(hc - h * 1.05, dc) - p) / tv
		var front := dc - rv * 0.85
		var front_frac := 0.5 + 0.5 * tan(atan2(hc, front) - p) / tv if front > 0.5 else 2.0
		if top_frac >= top_ok and front_frac <= bottom_ok:
			break
		slant *= 1.06
	var dist := slant * cos(a - p)
	cam.pitch_near = rad_to_deg(p)
	cam.pitch_far = rad_to_deg(p)
	cam.fov_near = DESERT_FOV
	cam.fov_far = DESERT_FOV
	cam.raise_far = 0.0
	cam.yaw = HOME_YAW
	cam.target = Vector3.ZERO
	cam.dist = maxf(dist, GameCamera.DIST_MIN)
	cam.dist_max = cam.dist * 1.8
	var r: float = view.island.radius + 10.0
	cam.bounds = Rect2(-r, -r, r * 2.0, r * 2.0)
	# Le pied de la tour vu sous DESERT_DEPRESS : la caméra monte le long de son axe vertical.
	cam.cam.v_offset = cam.dist * tan(a - p)
	# Net autour du milieu de la tour.
	_tilt_focus(base_frac - 0.12 * band / 0.69)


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


## La bande nette du flou tilt-shift suit la tour.
func _tilt_focus(middle: float) -> void:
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
	fx.set_kilns(view.kilns)
	if glows:
		glows.rebuild(view.tower.torch_points(), view.kilns)
	# La ville s'est étendue (ou réduite) d'au moins une case : la vue d'accueil recadre.
	if KingdomView.DESERT and _at_home and view.placing_size == 0 and absf(view.built_r - _home_built) >= KingdomMap.CELL:
		_home_camera()


func _on_tower_changed() -> void:
	if glows:
		glows.rebuild(view.tower.torch_points(), view.kilns)
	if view.floor_site >= 0.0:
		fx.set_site(view.tower)
	if fx.site_dust:
		fx.site_dust.emitting = view.floor_site >= 0.0
	life.set_tower(view.tower)
	var grew := not is_equal_approx(cam.tower_top, view.tower.top_y())
	cam.tower_top = view.tower.top_y()
	if grew and view.placing_size == 0:
		_home_camera()   # la tour a changé de hauteur : on recadre


func _on_island_changed() -> void:
	if cam == null:
		return
	_build_sea()
	if view.placing_size == 0:
		_home_camera()


func _on_tap(pos: Vector2) -> void:
	if not _tap_cb.is_valid():
		return
	# Une flèche d'amélioration sous le doigt : c'est son bâtiment qu'on touche, même si elle flotte
	# au-dessus d'une autre case.
	var m := view.mark_at(cam.cam, pos)
	if m.x != -9999:
		_tap_cb.call(m.x, m.y)
		return
	# Hors pose, un bâtiment répond sur toute sa hauteur : toucher le toit d'une maison, c'est la toucher,
	# pas la case derrière elle. Pendant la pose, c'est la case au sol qu'on choisit.
	if view.placing_size == 0:
		var b := view.building_at(cam.cam, pos)
		if b.x != -9999:
			_tap_cb.call(b.x, b.y)
			return
	var p := cam.ground_point(pos)
	if p == Vector3.INF:
		return
	var c := KingdomMap.origin_for(p, maxi(view.placing_size, 1))
	_tap_cb.call(c.x, c.y)


func _load_sample() -> void:
	if not _got_state and FileAccess.file_exists(sample):
		rn_show(FileAccess.get_file_as_string(sample))
	if shots_dir != "":
		_shots()


# --- Pont avec l'appli (app/src/city/godot.ts) ---------------------------------------------------
## L'appli appelle ces fonctions sur le fil de Godot. Les objets passent en JSON.

## Ce que l'appli lit chaque seconde pour savoir si la cité tourne, et si son ciel est de nuit
## (l'interface prend le thème de nuit avec lui, même quand l'heure est imposée).
func rn_state() -> String:
	return JSON.stringify({"fps": Engine.get_frames_per_second(), "ready": _got_state, "night": cycle.night})


## Menu dev : impose l'heure de la cité (0 minuit, 0,5 midi, 0,93 la nuit des captures), ou rend
## l'heure du téléphone avec une valeur négative.
func rn_hour(t: float) -> void:
	_forced_t = fposmod(t, 1.0) if t >= 0.0 else -1.0
	_sync_clock()


## Le royaume à dessiner (CitySnapshot).
func rn_show(json: String) -> void:
	var d = JSON.parse_string(json)
	if d is Dictionary:
		_got_state = true
		view.draw_state(d)
		_on_tower_changed()
		if _marks_json != "[]":
			_show_marks()   # les bâtiments ont pu bouger ou grandir : les flèches suivent leurs toits


## Les flèches dorées au-dessus des bâtiments qu'on peut améliorer (voir showMarks) : [{id, i, j, size}].
## "[]" les cache.
func rn_marks(json: String) -> void:
	if json == _marks_json:
		return
	_marks_json = json
	_show_marks()


func _show_marks() -> void:
	var list = JSON.parse_string(_marks_json)
	view.show_marks(list if list is Array else [])


## Vue d'un bâtiment dont la fiche est ouverte : la caméra glisse vers lui et le pose au milieu de la
## bande que l'interface laisse visible (top, bottom : 0 à 1), son emprise cerclée d'or et, si `type`
## est donné, ce qu'il va devenir en transparence. size 0 enlève le cadre (rn_home ramène la vue).
const FOCUS_SPAN := 4.5    ## cases visibles en largeur autour du bâtiment
const FOCUS_PITCH := 44.0
const FOCUS_FOV := 46.0

func rn_focus(i: int, j: int, size: int, top := 0.1, bottom := 0.45, type := "") -> void:
	if size <= 0:
		view.show_cursor(0, 0, 0, false)
		return
	view.show_cursor(i, j, size, true, type)
	_at_home = false
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var tv := tan(deg_to_rad(FOCUS_FOV) * 0.5)
	var th := tv * aspect
	var span := maxf(FOCUS_SPAN, size * 2.5) * KingdomMap.CELL
	var d := maxf(maxf(span / (2.0 * th), span * sin(deg_to_rad(FOCUS_PITCH)) / (band * 2.0 * tv)), GameCamera.DIST_MIN)
	var middle := top + band * 0.5
	cam.pitch_near = FOCUS_PITCH
	cam.pitch_far = FOCUS_PITCH
	cam.fov_near = FOCUS_FOV
	cam.fov_far = FOCUS_FOV
	cam.raise_far = 0.0
	var goal := KingdomMap.footprint_center(i, j, size) + Vector3(0, 1.0, 0)
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(cam, "target", goal, 0.5)
	_cam_tween.tween_property(cam, "dist", d, 0.5)
	_cam_tween.tween_property(cam.cam, "v_offset", -(0.5 - middle) * 2.0 * d * tv, 0.5)
	_tilt_focus(middle)


## La grille de pose (voir showPlacement) ; size 0 la cache et ramène la vue d'accueil.
## top et bottom : la part de l'écran cachée par l'interface en haut et en bas (0 à 1). La caméra
## se rapproche et cadre la zone dans la bande visible, assez près pour toucher une case du doigt.
## Rappelée avec une autre bande (l'interface vient d'être mesurée), elle recadre.
func rn_place(size: int, radius: int, cells: String, top := 0.08, bottom := 0.4) -> void:
	if _cam_tween:
		_cam_tween.kill()
	var was_placing := view.placing_size > 0
	view.show_grid(size, radius, cells)
	var band := Vector3(radius, top, bottom)
	if size > 0 and (not was_placing or not band.is_equal_approx(_place_band)):
		_place_band = band
		_placing_camera(radius, top, bottom)
	elif size == 0 and was_placing:
		_place_band = Vector3.ZERO
		_home_camera()


func rn_cursor(i: int, j: int, size: int, ok: bool, type := "") -> void:
	view.show_cursor(i, j, size, ok, type)


## Chaque toucher sur la cité est renvoyé à l'appli, en case de la grille.
func rn_on_tap(callback: Callable) -> void:
	_tap_cb = callback


## Une calamité sur la cité : pluie de feu, séisme ou foudre sur la tour.
func rn_calamity(kind: String, ids_json: String, floor_lost: bool) -> void:
	var ids = JSON.parse_string(ids_json)
	var spots: Array[Vector3] = []
	if ids is Array:
		for id in ids:
			if view.centers.has(int(id)):
				spots.append(view.centers[int(id)])
	match kind:
		"fire":
			cam.shake(0.5)
		"quake":
			cam.shake(1.4)
		"lightning":
			cam.shake(0.9)
			_flash = 1.0
	if spots.is_empty() and kind == "quake":
		spots.append(Vector3(4, 0, 4))
	for p in spots:
		fx.burst_dust(p, KingdomMap.CELL * 0.8)
	if floor_lost or kind == "lightning":
		fx.burst_dust(Vector3(0, view.tower.top_y(), 0), 2.5)


## Un palier atteint (playFete) : la cité fait la fête, le miroir des calamités. Des lanternes montent
## des toits et des fusées partent du haut de la tour. Rend la durée des gerbes, en secondes.
func rn_fete() -> float:
	var roofs := PackedVector3Array()
	for id in view.centers:
		roofs.append(view.centers[id] + Vector3(0, 2.0, 0))
	return fx.fete(roofs, Vector3(0, view.tower.top_y(), 0), cycle.night > 0.5)


## Revient sur la tour, vue d'accueil. top et bottom (0 à 1) : la part de l'écran cachée par
## l'interface, mesurée par l'appli (l'accueil et le focus n'ont pas la même). Sans eux : la dernière.
func rn_home(top := -1.0, bottom := -1.0) -> void:
	if _cam_tween:
		_cam_tween.kill()
	if top >= 0.0 and bottom >= 0.0:
		_home_band = Vector2(top, bottom)
	_home_camera()


## Pendant le focus : gros plan sur le chantier que les bâtisseurs montent (maquette « A · Focus »),
## centré dans la bande que l'interface laisse visible. Un étage : le haut de la tour, vu d'un peu
## au-dessus, le fleuve derrière. Un bâtiment : lui, de plus haut. rn_home ramène la vue d'accueil.
const SITE_FLOOR_DIST := 22.0
const SITE_FLOOR_PITCH := 30.0
const SITE_DIST := 16.0         ## pour un bâtiment d'une case ; un de deux cases recule d'autant
const SITE_PITCH := 40.0
const SITE_FOV := 44.0

func rn_site(is_floor: bool, i: int, j: int, size: int, top := 0.15, bottom := 0.3) -> void:
	_at_home = false
	view.show_cursor(0, 0, 0, false)
	var goal: Vector3
	var d: float
	var pitch: float
	if is_floor:
		goal = Vector3(0, maxf(view.tower.top_y() - 1.0, 1.0), 0)
		d = SITE_FLOOR_DIST
		pitch = SITE_FLOOR_PITCH
	else:
		goal = KingdomMap.footprint_center(i, j, maxi(size, 1)) + Vector3(0, 0.6, 0)
		d = SITE_DIST + (maxi(size, 1) - 1) * 4.0
		pitch = SITE_PITCH
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var middle := top + band * 0.5
	var tv := tan(deg_to_rad(SITE_FOV) * 0.5)
	cam.pitch_near = pitch
	cam.pitch_far = pitch
	cam.fov_near = SITE_FOV
	cam.fov_far = SITE_FOV
	cam.raise_far = 0.0
	cam.yaw = HOME_YAW
	cam.dist_max = maxf(cam.dist_max, d * 1.8)
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(cam, "target", goal, 0.8)
	_cam_tween.tween_property(cam, "dist", d, 0.8)
	_cam_tween.tween_property(cam.cam, "v_offset", -(0.5 - middle) * 2.0 * d * tv, 0.8)
	_tilt_focus(middle)


## Vue de pose : plus haut et plus près, la tour au milieu de la bande visible entre l'interface du haut
## et celle du bas. On cadre au plus PLACE_SPAN cases de large : au-delà, on glisse du doigt.
const PLACE_SPAN := 9.0    ## environ 40 dp par case sur un téléphone de 412 dp de large
const PLACE_PITCH := 52.0
const PLACE_FOV := 50.0

func _placing_camera(radius: int, top: float, bottom: float) -> void:
	_at_home = false
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var band := clampf(1.0 - top - bottom, 0.2, 1.0)
	var span := minf(2.0 * radius + 1.0, PLACE_SPAN) * KingdomMap.CELL
	var tv := tan(deg_to_rad(PLACE_FOV) * 0.5)
	var th := tv * aspect
	var d_width := span / (2.0 * th)
	var d_height := span * sin(deg_to_rad(PLACE_PITCH)) / (band * 2.0 * tv)
	cam.pitch_near = PLACE_PITCH
	cam.pitch_far = PLACE_PITCH
	cam.fov_near = PLACE_FOV
	cam.fov_far = PLACE_FOV
	cam.raise_far = 0.0
	cam.target = Vector3.ZERO
	cam.dist = clampf(maxf(d_width, d_height), GameCamera.DIST_MIN, cam.dist_max)
	# La tour au milieu de la bande : on décale l'image vers le haut (ou le bas) sans tourner la caméra.
	var middle := top + band * 0.5
	cam.cam.v_offset = -(0.5 - middle) * 2.0 * cam.dist * tv


# --- Captures (ordinateur) ----------------------------------------------------------------------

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
	rn_place(1, r, cells, 0.08, 0.38)
	view.show_cursor(3, 3, 1, true, "house")
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-grille.png"))
	# Les flèches d'amélioration sur les maisons, puis la caméra sur l'une d'elles (fiche ouverte en bas).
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
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-fleches.png"))
	if not marks.is_empty():
		var b: Dictionary = marks[0]
		rn_marks("[]")
		rn_focus(int(b["i"]), int(b["j"]), int(b["size"]), 0.1, 0.47, "brickHouse")
		for k in 50:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shots_dir.path_join("kingdom-zoom.png"))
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

## La lune : devant la vue d'accueil, 5,5° sur la gauche et 6° au-dessus de l'horizon.
func _moon_dir() -> Vector3:
	var fwd := Vector3(-sin(HOME_YAW), 0, -cos(HOME_YAW))
	var left := Vector3(-cos(HOME_YAW), 0, sin(HOME_YAW))
	var flat := (fwd * cos(deg_to_rad(5.5)) + left * sin(deg_to_rad(5.5))).normalized()
	var el := deg_to_rad(6.0)
	return flat * cos(el) + Vector3.UP * sin(el)


## Le ciel et la brume du désert : des nuages de coton peints dans le ciel, la lune en face de la vue
## d'accueil (en haut à gauche, comme la maquette de nuit) et une brume qui ne prend que le lointain.
func _desert_look(sky_mat: ShaderMaterial) -> void:
	if sky_mat:
		sky_mat.set_shader_parameter("middle", Color("#dfe6e2"))
		sky_mat.set_shader_parameter("zenith", Color("#a9cbe3"))
		sky_mat.set_shader_parameter("zenith_night", Color("#0a1330"))
		sky_mat.set_shader_parameter("middle_at", 0.12)
		sky_mat.set_shader_parameter("zenith_at", 0.4)
		sky_mat.set_shader_parameter("star_lo", 0.02)
		sky_mat.set_shader_parameter("star_hi", 0.12)
		sky_mat.set_shader_parameter("clouds", 1.0)
		sky_mat.set_shader_parameter("view_yaw", HOME_YAW)
		# Comme la maquette de nuit : un croissant fin et net, bien lumineux, un ciel semé de petites étoiles.
		sky_mat.set_shader_parameter("moon_r", 0.04)
		sky_mat.set_shader_parameter("moon_cut", Vector2(0.36, 0.24))
		sky_mat.set_shader_parameter("moon_bright", 1.3)
		sky_mat.set_shader_parameter("moon_halo", 0.35)
		sky_mat.set_shader_parameter("star_density", 0.014)
		sky_mat.set_shader_parameter("moon_dir", _moon_dir())
	# Pas de brume sur la ville ; elle monte au loin et fond les dunes dans l'horizon.
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 55.0
	env.fog_depth_end = 300.0
	env.fog_depth_curve = 1.2
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	# La lumière ambiante vient de DayCycle seule, pas du ciel.
	env.ambient_light_sky_contribution = 0.0
