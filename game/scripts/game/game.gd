extends Node3D
## Calamités : assemble le jeu (simulation, cité à l'écran, habitants, caméra, interface),
## fait avancer le temps, sauvegarde, et rattrape le temps passé quand on revient.
## En fond d'écran Android, la même cité tourne sans interface, en lecture seule.

const SAVE := "user://partie.json"
const RECORDS := "user://records.json"
const MAX_ABSENCE := 7.0 * 86400.0
const SPEEDS := [1, 10, 100]

var sim := Sim.new()
var speed := 1
var env: Environment
var sun: DirectionalLight3D
var tilt: ColorRect
var view: MapView
var walkers: Walkers
var fx: Fx
var life: Life
var clouds: Clouds
var sea: CloudSea            ## mer de nuages sous l'île (Island.ON)
var cam: GameCamera
var cycle: DayCycle
var ui: GameUI
var zone: MeshInstance3D
var zone_mat: StandardMaterial3D

var build_type := ""
var wallpaper_mode := false
var _save_timer := 0.0
var _quake_seen := -1.0
var _report_seen := -1.0
var _ended := false
var _choosing := false       ## nouvelle partie : le temps attend le choix du rythme
var _records := {}           ## record de chaque rythme : {"rapide": étage, "longue": étage}
var shots_dir := ""         ## « -- --shots=<dossier> » : partie de test, captures, puis on quitte
var look_mode := false      ## « -- --look=<dossier> » : captures de la direction artistique (LookShots)
var clock_override := -1.0
const WallpaperScript := preload("res://addons/Android/LiveWallpaper/LiveWallpaper.gd")
var wallpaper: WallpaperScript


func _ready() -> void:
	Engine.max_fps = 60
	wallpaper = WallpaperScript.new()
	add_child(wallpaper)
	# Sans le plugin Java (jeu intégré dans une appli Expo), get_plugin() renverrait null.
	wallpaper_mode = OS.get_name() == "Android" and Engine.has_singleton("LiveWallpaper") \
			and wallpaper.is_live_wallpaper()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			shots_dir = arg.trim_prefix("--shots=")
		if arg.begins_with("--look="):
			shots_dir = arg.trim_prefix("--look=")
			look_mode = true

	var away := _load_or_new()
	if look_mode:
		LookShots.prepare(self)
	var parts := Look.environment(self)
	env = parts[0]
	sun = parts[1]

	var city_mat := ShaderMaterial.new()
	city_mat.shader = load("res://shaders/city.gdshader")
	var person_mat := ShaderMaterial.new()
	person_mat.shader = load("res://shaders/person.gdshader")
	var water_mat := ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")

	view = MapView.new()
	add_child(view)
	view.setup(sim, city_mat, water_mat)

	clouds = Clouds.new()
	add_child(clouds)
	clouds.build()
	if view.island:
		sea = CloudSea.new()
		add_child(sea)
		sea.build(view.island.radius, view.island.center)

	life = Life.new()
	add_child(life)
	if view.island:
		# Le ruisseau de l'île : des lanternes sur ses rives, pas de barques.
		life.build_all(_river_points(), WorldMap.CREEK_HALF + 0.5, 0.6, 45.0, view.tower, view.temple_pos, city_mat, 0)
	else:
		life.build_all(_river_points(), 3.6, 1.0, 45.0, view.tower, view.temple_pos, city_mat)

	walkers = Walkers.new()
	add_child(walkers)
	walkers.setup(sim, view, person_mat, city_mat)

	fx = Fx.new()
	add_child(fx)
	fx.init_materials()
	fx.set_kilns(view.kilns, view.kiln_top)
	if view.temple_pos != Vector3.ZERO:
		fx.add_brazier(view.temple_pos + Vector3(0.7, 2.75, 0.3))
	fx.set_site(view.tower)
	if view.island:
		# La poussière reste au-dessus de l'île, pas dans le vide au-dessus des nuages.
		var r := view.island.radius * 0.7
		fx.add_ambient(view.island.center + Vector3(0, 6, 0), Vector3(r, 6, r))
	else:
		fx.add_ambient(Vector3(0, 6, 0), Vector3(36, 6, 36))
	fx.add_fireflies(view.bank_points)
	view.rebuilt.connect(func() -> void: fx.set_kilns(view.kilns, view.kiln_top))
	view.tower_changed.connect(_on_tower_changed)

	_zone()

	cam = GameCamera.new()
	add_child(cam)
	var lo := WorldMap.cell_center(0, 0)
	var hi := WorldMap.cell_center(Defs.N - 1, Defs.N - 1)
	cam.bounds = Rect2(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z)
	cam.tower_top = view.tower.top_y()
	cam.tapped.connect(_on_tap)
	if view.island:
		# Plus loin et plus bas, avec un peu plus d'angle : l'île entière et le ciel au-dessus.
		# Vue d'accueil comme sur la maquette : l'île entière en bas, le ciel au-dessus.
		cam.dist_max = home_dist() + 4.0
		cam.pitch_near = 34.0
		cam.pitch_far = 9.0
		cam.raise_far = home_dist() * 0.26
		cam.fov_near = 45.0
		cam.fov_far = 72.0
		cam.cam.far = 900.0
		cam.home = view.island.center
		cam.target = view.island.center
		cam.yaw = WorldMap.HOME_YAW
		cam.dist = home_dist()
		clouds.visible = false   # les nuages du ciel flottaient au-dessus de la cité : la mer de nuages les remplace
	cam.hovered.connect(_on_hover)

	cycle = DayCycle.new()
	cycle.sun = sun
	cycle.env = env
	cycle.sky_mat = parts[2]
	cycle.sea = sea
	cycle.speed = 0.0
	add_child(cycle)
	_sync_clock()
	cycle.apply()

	tilt = Look.tilt_shift(self)
	if view.island:
		(tilt.material as ShaderMaterial).set_shader_parameter("focus", 0.62)
		(tilt.material as ShaderMaterial).set_shader_parameter("band", 0.22)
		(tilt.material as ShaderMaterial).set_shader_parameter("top", 0.3)

	if wallpaper_mode:
		_wallpaper_setup()
		return
	ui = GameUI.new()
	add_child(ui)
	ui.setup(self, sim)
	cam.blocker = ui.blocks
	if look_mode:
		LookShots.run(self, shots_dir)
		return
	if shots_dir != "":
		_shots()
		return
	if _choosing:
		_ask_mode()
	elif away > 60.0:
		_absence_summary(away)
	if sim.collapsed:
		_game_over()


## Distance de la vue d'accueil sur l'île : l'île entière, la tour et le ciel au-dessus.
func home_dist() -> float:
	return view.island.radius * 3.0


## Ligne du fleuve pour les barques et les lanternes : seulement sur l'île, s'il y en a une.
func _river_points() -> PackedVector3Array:
	var pts := sim.map.river_line()
	if not view.island:
		return pts
	var kept := PackedVector3Array()
	for p in pts:
		if view.island.inside(p, 2.0):
			kept.append(p)
	return kept


# --- Sauvegarde et absence -------------------------------------------------------------------

var _events_before := 0


## Charge la partie (et rattrape le temps passé), ou en commence une. Renvoie la durée de l'absence.
## En partie rapide, le temps s'arrête quand on quitte : rien à rattraper.
func _load_or_new() -> float:
	if shots_dir != "":
		sim.new_game(12345, Defs.TEMPO_FAST)
		_events_before = sim.events.size()
		return 0.0
	var data := _read_save()
	if not data.is_empty():
		sim.from_dict(data)
		_events_before = sim.events.size()
		_report_seen = sim.report.get("t", -1.0)
		if sim.is_fast():
			return 0.0
		var away := clampf(Time.get_unix_time_from_system() - float(data.get("saved_unix", 0.0)), 0.0, MAX_ABSENCE)
		sim.advance(away)
		_report_seen = sim.report.get("t", -1.0)
		return away
	sim.new_game(randi(), Defs.TEMPO_FAST)
	_choosing = true
	_events_before = sim.events.size()
	return 0.0


## La sauvegarde, ou sa copie de secours si elle est abîmée. {} s'il n'y a rien de lisible.
static func _read_save() -> Dictionary:
	for path in [SAVE, SAVE + ".bak"]:
		if FileAccess.file_exists(path):
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if data is Dictionary and int(data.get("v", 0)) == 1:
				return data
	return {}


## Écrit d'abord un fichier à part, puis le met en place : une coupure pendant l'écriture
## ne peut pas abîmer la partie. L'ancienne sauvegarde reste en copie de secours.
func save() -> void:
	if wallpaper_mode or shots_dir != "" or _choosing:
		return
	var d := sim.to_dict()
	d["saved_unix"] = Time.get_unix_time_from_system()
	var tmp := SAVE + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	var abs_save := ProjectSettings.globalize_path(SAVE)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(abs_save + ".bak")
		DirAccess.rename_absolute(abs_save, abs_save + ".bak")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_save)


# --- Rythme et record ---------------------------------------------------------------------------

func _ask_mode() -> void:
	ui.show_dialog("Une nouvelle cité.\n\nPartie rapide : une journée de la cité passe en un quart d'heure, et le temps s'arrête quand tu quittes.\n\nPartie longue : la cité vit en temps réel, même appli fermée, pendant plusieurs jours.",
		"Partie rapide", choose_mode.bind(true), true, "Partie longue", choose_mode.bind(false))


func choose_mode(fast: bool) -> void:
	sim.set_tempo(Defs.TEMPO_FAST if fast else 1.0)
	_choosing = false
	save()
	ui.refresh()


func _mode_key() -> String:
	return "rapide" if sim.is_fast() else "longue"


func record() -> int:
	if _records.is_empty() and FileAccess.file_exists(RECORDS):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECORDS))
		if d is Dictionary:
			_records = d
	return int(_records.get(_mode_key(), 0))


## Garde l'étage atteint s'il bat le record de ce rythme. Renvoie l'ancien record.
func _keep_record() -> int:
	var before := record()
	if sim.floors > before:
		_records[_mode_key()] = sim.floors
		var f := FileAccess.open(RECORDS, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(_records))
	return before


## En partie rapide, le temps s'arrête pendant qu'on lit une carte ou qu'on choisit un bonus.
func paused() -> bool:
	return _choosing or (sim.is_fast() and ui != null and ui.is_modal())


func _absence_summary(away: float) -> void:
	var lines: Array[String] = ["Pendant ton absence (%s) :" % GameUI.duration(away)]
	var n := 0
	for k in range(_events_before, sim.events.size()):
		var e: Dictionary = sim.events[k]
		if e["kind"] in ["floor", "quake", "danger", "end", "good", "omen"]:
			lines.append("• " + e["text"])
			n += 1
	if n == 0:
		lines.append("La cité a travaillé tranquillement.")
	lines.append("\nÉtage %d, solidité %d, %d habitants." % [sim.floors, ceili(sim.solidity), sim.pop])
	ui.show_dialog("\n".join(lines))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save()


# --- Chaque image -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not sim.collapsed and not paused():
		sim.advance(delta * speed * sim.tempo)
	view.update(delta)
	_sync_clock()
	fx.update(cycle.night, cycle.day)
	life.update_day(cycle.night, sun.light_color)
	walkers.night = cycle.night
	Look.tilt_for_distance(tilt, cam.dist)
	_update_zone()
	if not sim.last_quake.is_empty() and sim.last_quake["t"] != _quake_seen:
		_quake_seen = sim.last_quake["t"]
		var c := WorldMap.cell_center(sim.last_quake["i"], sim.last_quake["j"])
		fx.burst_dust(c, Defs.QUAKE_RADIUS * Defs.CELL * 0.6)
		cam.shake(1.4)
	if sim.collapsed and not _ended and not wallpaper_mode:
		_report_seen = sim.report.get("t", -1.0)
		_game_over()
	elif ui and not sim.report.is_empty() and sim.report["t"] != _report_seen:
		_report_seen = sim.report["t"]
		ui.show_report(sim.report)
	_save_timer -= delta
	if _save_timer <= 0.0:
		_save_timer = 20.0
		save()


## L'heure du jeu suit l'heure réelle du joueur (plus vite en temps accéléré).
func _sync_clock() -> void:
	if clock_override >= 0.0:
		cycle.t = clock_override
		return
	var bias: float = float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0
	cycle.t = fposmod((sim.start_unix + bias + sim.t) / 86400.0, 1.0)


func _on_tower_changed() -> void:
	fx.set_site(view.tower)
	life.set_tower(view.tower)
	cam.tower_top = view.tower.top_y()


# --- Zone du présage -----------------------------------------------------------------------------

func _zone() -> void:
	zone_mat = StandardMaterial3D.new()
	zone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	zone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone_mat.albedo_color = Color(1.0, 0.42, 0.18, 0.25)
	var r := Defs.QUAKE_RADIUS * Defs.CELL
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.05
	c.radial_segments = 48
	c.rings = 1
	zone = MeshInstance3D.new()
	zone.mesh = c
	zone.material_override = zone_mat
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.visible = false
	add_child(zone)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(1.0, 0.5, 0.25)
	var ring := TorusMesh.new()
	ring.inner_radius = r - 0.35
	ring.outer_radius = r
	ring.rings = 48
	ring.ring_segments = 4
	var ring_mi := MeshInstance3D.new()
	ring_mi.mesh = ring
	ring_mi.material_override = ring_mat
	ring_mi.scale = Vector3(1, 0.4, 1)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(ring_mi)


func _update_zone() -> void:
	zone.visible = not sim.omen.is_empty()
	if zone.visible:
		zone.position = WorldMap.cell_center(sim.omen["i"], sim.omen["j"]) + Vector3(0, 0.09, 0)
		zone_mat.albedo_color.a = 0.16 + 0.1 * sin(Time.get_ticks_msec() / 300.0)


# --- Construire ----------------------------------------------------------------------------------

func start_build(type: String) -> void:
	build_type = type
	view.show_grid(type)
	ui.drawer_text()


func cancel_build() -> void:
	if build_type == "":
		return
	build_type = ""
	view.show_grid("")
	ui.drawer_text()


func _on_tap(pos: Vector2) -> void:
	if ui.dismiss():
		return
	var p := cam.ground_point(pos)
	if p == Vector3.INF:
		return
	if build_type == "parcelle":
		var c := WorldMap.world_to_cell(p)
		var err := sim.unlock(WorldMap.parcel_of(c.x, c.y))
		if err != "":
			ui.toast(err)
		else:
			view.show_grid("parcelle")
		return
	if build_type != "":
		var size: int = Defs.B[build_type]["size"]
		var o := WorldMap.origin_for(p, size)
		var err := sim.place(build_type, o.x, o.y)
		view.show_cursor(WorldMap.footprint_center(o.x, o.y, size), Vector2(size, size), err == "")
		if err != "":
			ui.toast(err)
		else:
			view.show_grid(build_type)
		return
	var cell := WorldMap.world_to_cell(p)
	if not WorldMap.inside(cell.x, cell.y):
		return
	if sim.map.occ[WorldMap.idx(cell.x, cell.y)] == WorldMap.TOWER_ID:
		ui.toggle_panel("tower")
		return
	var b := sim.building_at(cell.x, cell.y)
	if not b.is_empty():
		ui.show_info(b)
		return
	var r := sim.ruin_at(cell.x, cell.y)
	if not r.is_empty():
		ui.show_ruin(r)


## À la souris (ordinateur), le curseur suit le pointeur pendant la construction.
func _on_hover(pos: Vector2) -> void:
	if build_type == "" or build_type == "parcelle":
		return
	var p := cam.ground_point(pos)
	if p == Vector3.INF:
		return
	var size: int = Defs.B[build_type]["size"]
	var o := WorldMap.origin_for(p, size)
	var ok := sim.map.check_place(build_type, o.x, o.y) == "" and sim.can_pay(Defs.B[build_type]["cost"])
	view.show_cursor(WorldMap.footprint_center(o.x, o.y, size), Vector2(size, size), ok)


# --- Actions de l'interface ----------------------------------------------------------------------

func do_train(kind: String, n: int) -> void:
	var k := sim.train(kind, n)
	if k == 0:
		ui.toast("Aucun ouvrier libre à former")
	elif k < n:
		ui.toast("Seulement %d ouvrier%s libre%s" % [k, "" if k == 1 else "s", "" if k == 1 else "s"])
	ui.refresh()


func do_dismiss(kind: String) -> void:
	if not sim.dismiss(kind):
		ui.toast("Personne à renvoyer")
	ui.refresh()


func do_upgrade(kind: String) -> void:
	var err := sim.upgrade(kind)
	if err != "":
		ui.toast(err)
	ui.refresh()


func do_toggle_site() -> void:
	sim.site_paused = not sim.site_paused
	ui.refresh()


func do_evacuate() -> void:
	sim.evacuate()
	ui.refresh()


func do_reinforce() -> void:
	var err := sim.reinforce()
	if err != "":
		ui.toast(err)
	ui.refresh()


func do_demolish(id: int) -> void:
	sim.demolish(id)


func do_rebuild(ruin: Dictionary) -> void:
	var err := sim.rebuild(ruin)
	if err != "":
		ui.toast(err)
	ui.refresh()


func do_choose(k: int) -> void:
	sim.choose(k)
	ui.refresh()


## Centre la vue sur la zone du présage.
func show_omen() -> void:
	if sim.omen.is_empty():
		return
	cam.target = WorldMap.cell_center(sim.omen["i"], sim.omen["j"]) + Vector3(0, 1.5, 0)
	cam._lift_goal = 0.0
	cam.dist = clampf(cam.dist, 35.0, 55.0)


func focus_top() -> void:
	ui.close_panel()
	cam.focus_top()


## Temps accéléré, pour les tests : ×1, ×10, ×100.
func cycle_speed() -> void:
	speed = SPEEDS[(SPEEDS.find(speed) + 1) % SPEEDS.size()]
	ui.refresh()


func _game_over() -> void:
	_ended = true
	ui.close_drawer()
	ui.close_panel()
	var before := _keep_record()
	var rec := "Nouveau record ! L'ancien était l'étage %d." % before if sim.floors > before else "Ton record reste l'étage %d." % before
	if before == 0:
		rec = "C'est ton premier record."
	ui.show_dialog("La tour s'est effondrée.\n\nTon peuple a bâti %d étages en %s, puis s'est dispersé sur la terre.\n\n%s\n\nUne nouvelle cité t'attend ailleurs." % [sim.floors, GameUI.duration(sim.t / sim.tempo), rec],
		"Nouvelle partie", new_game)


func set_wallpaper() -> void:
	save()
	wallpaper.start_live_wallpaper_service()


func new_game() -> void:
	for path in [SAVE, SAVE + ".bak", SAVE + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	get_tree().reload_current_scene()


# --- Fond d'écran Android ------------------------------------------------------------------------

## Sans interface ni toucher : la caméra tourne autour de la tour, 30 images par seconde,
## et la cité est relue depuis la sauvegarde chaque fois que le fond d'écran réapparaît.
func _wallpaper_setup() -> void:
	Engine.max_fps = 30
	cam.contemplate = true
	cam.set_process_unhandled_input(false)
	wallpaper.visibility_changed.connect(_on_wallpaper_shown)


func _on_wallpaper_shown(shown: bool) -> void:
	RenderingServer.render_loop_enabled = shown
	Engine.max_fps = 30 if shown else 2
	if shown:
		var data := _read_save()
		if not data.is_empty():
			sim.from_dict(data)
			if not sim.is_fast():
				sim.advance(clampf(Time.get_unix_time_from_system() - float(data.get("saved_unix", 0.0)), 0.0, MAX_ABSENCE))


# --- Captures de test -------------------------------------------------------------------------------

func _wait(frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _wait()
	DirAccess.make_dir_recursive_absolute(shots_dir)
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))


## Joue une partie accélérée et prend des captures à chaque étape.
func _shots() -> void:
	clock_override = 0.42
	_ask_mode()
	await _shot("00-choix")
	ui.dialog.visible = false
	await _shot("01-debut")
	ui.toggle_panel("build")
	await _shot("02-menu-construire")
	start_build("briqueterie")
	await _shot("03-grille-briqueterie")
	# Pose quelques bâtiments près du centre (premières cases libres valables).
	for type in ["maison", "maison", "maison", "maison", "ferme", "briqueterie", "puits", "entrepot", "loge"]:
		_place_near(type)
	ui.close_drawer()
	sim.res[Defs.BRICKS] = 600.0
	sim.res[Defs.BITUMEN] = 300.0
	sim.res[Defs.COPPER] = 60.0
	sim.advance(70.0)
	sim.train("builder", 6)
	sim.train("priest", 2)
	sim.advance(700.0)
	await _shot("04-cite-construite")
	ui.toggle_panel("people")
	await _shot("05-peuple")
	ui.toggle_panel("tower")
	await _shot("06-tour")

	# Un vrai toucher au centre de l'écran, en mode construction de maison.
	var before := sim.buildings.size()
	ui.close_panel()
	ui.open_drawer()
	start_build("maison")
	var vp := get_viewport().get_visible_rect().size
	for spot in [Vector2(0.2, 0.45), Vector2(0.85, 0.42), Vector2(0.55, 0.3)]:
		_on_tap(vp * spot)
	print("toucher : ", sim.buildings.size() - before, " maison(s) posée(s)")
	await _shot("06b-pose-maison")
	ui.close_drawer()
	for b: Dictionary in sim.buildings:
		if b["type"] == "briqueterie":
			ui.show_info(b)
			break
	await _shot("06c-bulle")
	ui.dismiss()
	sim.advance(3.0 * 3600.0)
	cam.dist = 30.0
	await _shot("07-trois-heures")
	ui.toggle_panel("cards")
	await _shot("07b-cartes")
	while not sim.offers.is_empty():
		sim.choose(0)
	ui.toggle_panel("tower")
	await _shot("07c-tour-voies")
	ui.close_panel()
	cam.focus_top()
	await _shot("08-sommet")
	cam.dist = 50.0
	cam._lift_goal = 0.0
	# Présage, puis séisme.
	sim.next_calamity = sim.t + Defs.OMEN - 10.0
	sim.advance(30.0)
	show_omen()
	await _shot("09-presage")
	clock_override = 0.93
	await _shot("10-nuit")
	clock_override = 0.42
	sim.advance(Defs.OMEN)
	await _shot("11-seisme")
	ui.dialog.visible = false
	if not sim.ruins.is_empty():
		var r: Dictionary = sim.ruins[0]
		for c: Dictionary in sim.ruins:
			if Vector2(c["i"] - Defs.CENTER, c["j"] - Defs.CENTER).length() > Vector2(r["i"] - Defs.CENTER, r["j"] - Defs.CENTER).length():
				r = c
		cam.target = WorldMap.cell_center(r["i"], r["j"]) + Vector3(0, 1.5, 0)
		cam._lift_goal = 0.0
		cam.dist = 22.0
		cam.yaw = atan2(float(r["i"] - Defs.CENTER), float(r["j"] - Defs.CENTER))
		await _wait(120)
		ui.show_ruin(r)
	await _shot("12-ruines")
	print("Étage ", sim.floors, " progrès ", sim.progress, " solidité ", sim.solidity, " pop ", sim.pop, " menace ", sim.menace)
	for e in sim.events.slice(-12):
		print("  ", e["text"])
	get_tree().quit()


func _place_near(type: String) -> void:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for j in Defs.N:
		for i in Defs.N:
			if sim.map.check_place(type, i, j) == "":
				var d := Vector2(i - Defs.CENTER, j - Defs.CENTER).length()
				if d < best_d:
					best_d = d
					best = Vector2i(i, j)
	if best.x >= 0:
		var err := sim.place(type, best.x, best.y)
		if err != "":
			print("place ", type, " : ", err)


# --- Pont avec l'appli Expo (test technique Scroll Kingdom) -----------------------------------------
## L'appli React Native appelle ces fonctions depuis TypeScript, sur le fil de Godot.

## Ce que l'appli affiche par-dessus la cité, relu chaque seconde (en JSON : plus simple à passer).
func rn_state() -> String:
	return JSON.stringify({"fps": Engine.get_frames_per_second(), "floors": sim.floors,
			"pop": sim.pop, "ruins": sim.ruins.size()})


## Un séisme tout de suite, comme si le scroll venait d'attirer une calamité.
func rn_quake() -> void:
	if sim.omen.is_empty():
		sim._start_omen()
	sim._quake()
	sim.omen = {}


## Chaque toucher sur la cité est renvoyé à l'appli (callback venu de TypeScript).
func rn_on_tap(callback: Callable) -> void:
	cam.tapped.connect(func(pos: Vector2) -> void: callback.call(pos.x, pos.y))
