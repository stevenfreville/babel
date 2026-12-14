class_name Strike
extends Node3D
## Les frappes des calamités (docs/calamites.md, étape 5) : ce que la cité montre quand la calamité du
## soir s'abat, joué par rn_calamity. Pluie de feu, séisme, tempête de sable, crue, et la foudre sur la
## tour quand elle perd un étage, toujours en dernier. La masse se dévoile d'abord (Front.reveal).
##
## Tout est fait de bouffées de Fx (pas de particules de Godot, que le Pixel dessine mal), du brouillard
## de l'environnement (le sable) et de deux maillages faits à la main : la nappe de boue de la crue
## (shaders/flood.gdshader) et l'éclair (shaders/bolt.gdshader).
## play() rend la durée de la scène, en secondes.

const FALL := 0.85          ## secondes de chute d'une boule de feu

var fx: Fx
var cam: CityCamera
var env: Environment
var front: Front
var view: KingdomView
var cycle: DayCycle
var flash := Callable()     ## (force 0 à 1) : l'éclair blanchit l'image

var _t := -1.0              ## secondes depuis le début de la scène (négatif : rien en cours)
var _end := 0.0
var _events: Array = []     ## [instant, Callable], triés
var _rng := RandomNumberGenerator.new()
var _night := 0.0
# La tempête de sable : le brouillard monte de `_sand.x` à `_sand.y`, tient, et retombe de `_sand.z` à `_sand.w`.
var _sand := Vector4.ZERO
var _sand_on := false
var _fog_end := 300.0
var _fog_sky := 0.0
var _sand_fx: Array = []    ## les traînées de sable, continues le temps de la tempête
# La crue : la boue monte de `_flood_t.x` à `_flood_t.y`, tient, et redescend de `_flood_t.z` à `_flood_t.w`.
var _flood: MeshInstance3D
var _flood_mat: ShaderMaterial
var _flood_t := Vector4.ZERO
var _flood_reach := 30.0    ## jusqu'où la boue sort du lit, en mètres de la ligne du fleuve : toute la cité
var _rain: Fx.Emitter
var _rain_far: Fx.Emitter  ## le rideau de pluie qui tombe de la masse, derrière la cité
var _rain_t := Vector2.ZERO  ## la pluie : pleine à x, éteinte à y
var _bolt: MeshInstance3D
var _bolt_mat: ShaderMaterial
var _bolt_at := -1.0
## La pluie de feu en images générées (FireCards, et la masse en MassCards si `mass` est donnée) ;
## false : l'ancienne, en points (_fire).
var painted := true
var mass: MassCards
var fire_cards: FireCards
var gusts: GustCards        ## les rafales de la tempête de sable
var _fire_on := false
var _quake_on := false
var _burns: Array = []     ## [pied du bâtiment touché, instant de l'impact]
var debris: Debris          ## briques et planches qui volent
var _tremors: Array = []    ## [point, instant, amplitude (m), durée] : les bâtiments qui vibrent sous le choc
var _sway := 0.0            ## toute la cité qui oscille (séisme)
const RAIN := 1.8          ## secondes de chute d'une boule de feu peinte
const QUAKE_ROLL := 1.4    ## séisme : la grande secousse arrive après le premier coup sec


func setup(p_fx: Fx, p_cam: CityCamera, p_env: Environment, p_front: Front, p_view: KingdomView,
		p_cycle: DayCycle, p_flash: Callable) -> void:
	fx = p_fx
	cam = p_cam
	env = p_env
	front = p_front
	view = p_view
	cycle = p_cycle
	flash = p_flash
	_fog_end = env.fog_depth_end
	_fog_sky = env.fog_sky_affect

	_flood_mat = ShaderMaterial.new()
	_flood_mat.shader = load("res://shaders/flood.gdshader")
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.03
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = noise
	_flood_mat.set_shader_parameter("noise_tex", tex)
	var plane := PlaneMesh.new()
	plane.size = Vector2(110, 110)
	_flood = MeshInstance3D.new()
	_flood.mesh = plane
	_flood.material_override = _flood_mat
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flood.position = Vector3(0, 0.14, 0)
	_flood.visible = false
	add_child(_flood)

	_bolt_mat = ShaderMaterial.new()
	_bolt_mat.shader = load("res://shaders/bolt.gdshader")
	fire_cards = FireCards.new()
	fire_cards.ground_at = func(q: Vector3) -> float: return view.island.height(q)
	add_child(fire_cards)
	gusts = GustCards.new()
	gusts.ground_at = fire_cards.ground_at
	add_child(gusts)
	debris = Debris.new()
	debris.ground_at = fire_cards.ground_at
	add_child(debris)

	_bolt = MeshInstance3D.new()
	_bolt.material_override = _bolt_mat
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)


func playing() -> bool:
	return _t >= 0.0


## La frappe de `kind` (fire, quake, sand, flood) sur les bâtiments en `spots` (leur pied), et la foudre
## sur `tower_top` (le haut de la tour) quand elle perd un étage. Sans bâtiment touché, elle s'abat
## quand même sur la cité.
func play(kind: String, spots: Array[Vector3], tower_top: Variant = null) -> float:
	_finish()
	Sound.hush()
	_rng.randomize()
	_t = 0.0
	_night = cycle.night
	if front and kind != "":
		front.reveal(kind)
	var hits: Array[Vector3] = spots.duplicate()
	if hits.is_empty() and kind != "":
		for k in 3:
			hits.append(_random_spot())
	var end := 0.0
	match kind:
		"fire":
			end = _fire_painted(hits) if painted else _fire(hits)
		"quake":
			end = _quake(hits)
		"sand":
			end = _sand_storm(hits)
		"flood":
			end = _flood_scene(hits)
	if tower_top is Vector3:
		var at := maxf(end - 1.4, 0.3) if end > 0.0 else 0.3
		end = maxf(end, _lightning(tower_top, at))
	_events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_end = end
	return end


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	while not _events.is_empty() and _events[0][0] <= _t:
		var e: Array = _events.pop_front()
		(e[1] as Callable).call()
	_apply_sand()
	_apply_quake()
	_apply_fire()
	if not _fire_on:
		fire_cards.dim = clampf((_end - _t) / 1.2, 0.0, 1.0)
	_apply_flood()
	_apply_bolt()
	_apply_tremors()
	if _t > _end and _events.is_empty():
		_finish()


func _at(t: float, f: Callable) -> void:
	_events.append([t, f])


## L'arrêt sur l'impact : tout se fige presque `dur` secondes (vraies), puis repart. Le coup se lit,
## surtout vu de loin.
func _hitstop(at: float, dur: float) -> void:
	_at(at, func() -> void:
		Engine.time_scale = 0.05
		get_tree().create_timer(dur, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0))


## Ce qui est à moins de 5 m de `p` vibre d'un côté à l'autre à partir de `at`, de `amp` mètres au
## sommet, et s'apaise en `length` secondes.
func _tremble(p: Vector3, at: float, amp := 0.12, length := 0.7) -> void:
	_tremors.append([p, at, amp, length])


func _apply_tremors() -> void:
	var pts: Array[Vector4] = []
	for tr: Array in _tremors:
		var age := _t - float(tr[1])
		if age < 0.0 or age > float(tr[3]):
			continue
		var k := 1.0 - age / float(tr[3])
		var p: Vector3 = tr[0]
		pts.append(Vector4(p.x, p.y, p.z, float(tr[2]) * k * k))
	pts.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.w > b.w)
	Glows.set_tremors(pts, _sway)


## Remet tout en place : brouillard, nappe, éclair, pluie.
func _finish() -> void:
	_t = -1.0
	_events.clear()
	Engine.time_scale = 1.0
	_tremors.clear()
	_sway = 0.0
	Glows.set_tremors([], 0.0)
	if _sand_on:
		_sand_on = false
		env.fog_depth_end = _fog_end
		env.fog_sky_affect = _fog_sky
		gusts.amount = 0.0
	cycle.grade = 0.0
	_quake_on = false
	for e: Fx.Emitter in _sand_fx:
		fx.drop(e)
	_sand_fx.clear()
	_sand = Vector4.ZERO
	if _rain:
		fx.drop(_rain)
		_rain = null
	if _rain_far:
		fx.drop(_rain_far)
		_rain_far = null
	_flood_t = Vector4.ZERO
	if _flood:
		_flood.visible = false
	_bolt_at = -1.0
	if _bolt:
		_bolt.visible = false
	if _fire_on:
		_fire_on = false
		cycle.fire = 0.0
		Glows.set_fires([])
		Glows.set_burns([])
		_burns.clear()
		if mass:
			mass.set_fire(0.0)
	# Le sable reprend sa nuit (le feu et la crue la changent), les effets calculés s'effacent.
	_sand_fire(0.0)
	fire_cards.clear()


func _random_spot() -> Vector3:
	var r0 := view.tower.radius_at(0.0) + 2.5
	var r1 := maxf(view.map.build_radius() * 0.85, r0 + 3.0)
	var a := _rng.randf() * TAU
	var r := sqrt(_rng.randf_range(r0 * r0, r1 * r1))
	return Vector3(cos(a) * r, 0.0, sin(a) * r)


## Une teinte de jour ou de nuit.
func _dn(day: Color, night: Color) -> Color:
	return day.lerp(night, _night)


func _ramp(colors: Array[Color], offsets: Array[float]) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colors)
	return g


## Le pied et le haut d'un bâtiment touché.
func _roof(p: Vector3) -> Vector3:
	return p + Vector3(0, 1.6, 0)


## Des gravats qui sautent et retombent.
func _debris(p: Vector3, at: float, amount: int, radius: float, up: float, size := 0.26) -> void:
	var c := _dn(Color(0.56, 0.43, 0.32), Color(0.2, 0.17, 0.16))
	fx.burst({
		"kind": "strike", "amount": amount, "life": 1.3, "size": size, "pos": p, "sphere": radius,
		"dir": Vector3.UP, "spread": 60.0, "vmin": up * 0.6, "vmax": up, "gravity": Vector3(0, -11.0, 0),
		"smin": 0.6, "smax": 1.4, "stretch": 0.01,
		"ramp": _ramp([Color(c, 1), Color(c, 1), Color(c, 0)], [0.0, 0.8, 1.0]),
	}, at, 0.12, at + 1.6)


# --- Pluie de feu --------------------------------------------------------------------------------

## Des boules de feu tombent de la masse en traînées, l'une après l'autre ; chaque bâtiment touché
## s'embrase et fume. Quelques-unes s'écrasent dans le sable autour, pour la pluie.
func _fire(hits: Array[Vector3]) -> float:
	var targets: Array = []
	for p in hits.slice(0, 6):
		targets.append([p, true])
	for k in maxi(0, 4 - targets.size()):
		targets.append([_random_spot(), false])
	targets.shuffle()
	var end := 0.0
	for k in targets.size():
		var at := 0.5 + k * 0.42 + _rng.randf_range(-0.08, 0.08)
		end = maxf(end, _meteor(targets[k][0], at, targets[k][1]))
	return end


func _meteor(spot: Vector3, at: float, building: bool) -> float:
	var night := _night > 0.5
	var side := front.forward().cross(Vector3.UP).normalized() if front else Vector3.RIGHT
	var fwd := front.forward() if front else Vector3.FORWARD
	var from := spot + fwd * 16.0 + side * _rng.randf_range(-6.0, 6.0) + Vector3(0, 30, 0)
	var land := _roof(spot) if building else spot + Vector3(0, 0.3, 0)
	var speed := from.distance_to(land) / FALL
	var hot := Color(3.0, 1.9, 0.7) if night else Color(1.0, 0.86, 0.45)
	var warm := Color(2.4, 0.8, 0.2) if night else Color(1.0, 0.45, 0.12)
	# La boule et sa traînée : des points partis du même endroit à la même vitesse, un peu décalés.
	fx.burst({
		"kind": "strike", "add": night, "amount": 14, "life": FALL, "size": 1.3, "pos": from, "sphere": 0.0,
		"dir": land - from, "vmin": speed, "vmax": speed, "smin": 0.4, "smax": 1.3, "stretch": 0.02,
		"ramp": _ramp([Color(hot, 1), Color(warm, 1)], [0.0, 1.0]),
	}, at, 0.14, at + FALL + 0.2)
	# Son halo, qui s'ajoute à la lumière : de jour aussi, elle brûle.
	fx.burst({
		"kind": "strike", "add": true, "amount": 2, "life": FALL, "size": 4.0, "pos": from, "sphere": 0.0,
		"dir": land - from, "vmin": speed, "vmax": speed,
		"ramp": _ramp([Color(warm, 0.55), Color(warm, 0.7)], [0.0, 1.0]),
	}, at, 0.03, at + FALL + 0.1)
	# La fumée qu'elle laisse derrière elle, posée le long du trajet à mesure qu'elle passe.
	var trail := PackedVector3Array()
	for i in 16:
		trail.append(from.lerp(land, i / 16.0) - from)
	var smoke := _dn(Color(0.34, 0.29, 0.27), Color(0.07, 0.06, 0.07))
	fx.burst({
		"kind": "strike", "amount": 16, "life": 1.8, "size": 1.3, "pos": from, "points": trail, "ordered": true,
		"dir": Vector3.UP, "spread": 30.0, "vmin": 0.2, "vmax": 0.6, "from": 0.45, "to": 1.7,
		"ramp": _ramp([Color(smoke, 0), Color(smoke, 0.5), Color(smoke, 0)], [0.0, 0.2, 1.0]),
	}, at, FALL * 0.9, at + FALL + 2.0)
	var hit := at + FALL
	_at(hit, func() -> void: cam.shake(0.45 if building else 0.25))
	# L'impact : un éclat de lumière et des braises.
	fx.burst({
		"kind": "strike", "add": true, "amount": 5, "life": 0.45, "size": 5.5 if building else 3.5,
		"pos": land, "sphere": 0.3, "from": 0.5, "to": 1.4,
		"ramp": _ramp([Color(warm * 1.2, 0.9), Color(warm, 0)], [0.0, 1.0]),
	}, hit, 0.05, hit + 0.6)
	fx.burst({
		"kind": "strike", "add": night, "amount": 36, "life": 1.2, "size": 0.16, "pos": land, "sphere": 0.3,
		"dir": Vector3.UP, "spread": 75.0, "vmin": 3.0, "vmax": 7.0, "gravity": Vector3(0, -8.0, 0),
		"stretch": 0.015,
		"ramp": _ramp([Color(hot, 1), Color(warm, 1), Color(warm, 0)], [0.0, 0.6, 1.0]),
	}, hit, 0.08, hit + 1.4)
	if not building:
		var sand := _dn(Color(0.8, 0.68, 0.53), Color(0.2, 0.19, 0.2))
		fx.burst({
			"kind": "strike", "amount": 14, "life": 1.6, "size": 1.6, "pos": spot + Vector3(0, 0.4, 0), "sphere": 0.6,
			"dir": Vector3.UP, "spread": 70.0, "vmin": 0.6, "vmax": 1.4, "damping": 0.8, "from": 0.5, "to": 1.4,
			"ramp": _ramp([Color(sand, 0), Color(sand, 0.6), Color(sand, 0)], [0.0, 0.15, 1.0]),
		}, hit, 0.1, hit + 1.8)
		return hit + 1.8
	# Le toit s'embrase un moment, et une colonne de fumée noire monte, couchée par le vent.
	var flame_hi := Color(2.6, 1.4, 0.4) if night else Color(1.0, 0.72, 0.26)
	var flame_lo := Color(2.0, 0.5, 0.12) if night else Color(0.92, 0.3, 0.06)
	fx.burst({
		"kind": "strike", "add": night, "amount": 54, "life": 0.85, "size": 1.5, "pos": land, "sphere": 0.9,
		"dir": Vector3.UP, "spread": 18.0, "vmin": 1.4, "vmax": 2.4, "from": 1.0, "to": 0.25,
		"ramp": _ramp([Color(flame_hi, 0), Color(flame_hi, 1), Color(flame_lo, 0.9), Color(flame_lo, 0)], [0.0, 0.1, 0.6, 1.0]),
	}, hit, 3.2, hit + 4.2)
	var wind := front.wind_dir() if front else Vector3.LEFT
	var black := _dn(Color(0.24, 0.21, 0.2), Color(0.03, 0.03, 0.04))
	fx.burst({
		"kind": "strike", "amount": 26, "life": 3.6, "size": 1.5, "pos": land + Vector3(0, 0.6, 0), "sphere": 0.4,
		"dir": Vector3.UP, "spread": 12.0, "vmin": 0.9, "vmax": 1.4, "gravity": wind * 0.5 + Vector3(0, 0.05, 0),
		"from": 0.6, "to": 2.4,
		"ramp": _ramp([Color(black, 0), Color(black, 0.78), Color(black, 0)], [0.0, 0.2, 1.0]),
	}, hit + 0.1, 3.4, hit + 7.5)
	return hit + 4.5


## La pluie de feu peinte, comme la maquette (art/ui/calamites-phases/fonds/nuit-4-frappe.jpg) : la masse
## rougeoie par en dessous et une vingtaine de boules de feu en tombent en traînées parallèles, en biais.
## La plupart s'écrasent dans le sable autour de la cité ; chaque bâtiment touché en prend une et
## s'embrase. Les flammes et les impacts éclairent les murs (Glows) et toute la scène tire vers l'orangé.
func _fire_painted(hits: Array[Vector3]) -> float:
	fire_cards.clear()
	_fire_on = true
	_burns.clear()
	var fwd := front.forward() if front else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP).normalized()
	# D'où elles tombent : de la masse, derrière la cité et un peu à droite, toutes du même côté.
	var back := (side * 0.62 + fwd * 0.5 + Vector3.UP).normalized()
	# Le bord de la cité bâtie (pas de la zone constructible, bien plus large) : les impacts tombent tout près.
	var r_city := 6.0
	for c: Vector3 in view.centers.values():
		r_city = maxf(r_city, Vector2(c.x, c.z).length() + 2.5)
	# Comme la maquette : beaucoup de petites boules à longue traînée fine, toutes du même côté, et une
	# grosse qui tombe tout près de la cité (le temps fort : arrêt sur l'image, onde de choc, cailloux).
	var targets: Array = []
	var hit_n := mini(hits.size(), 6)
	for k in hit_n:
		targets.append([hits[k], true, lerpf(0.9, 3.2, (k + 0.5) / hit_n)])
	for k in 40:
		targets.append([_miss_spot(fwd, side, r_city), false, _rng.randf_range(0.0, 4.0)])
	var hero_at := 1.2
	var hero_spot := fwd.rotated(Vector3.UP, 0.45 * (1.0 if _rng.randf() < 0.5 else -1.0)) * (r_city + 3.0)
	_fire_hero(hero_spot, hero_at, back, side)
	var last := hero_at + RAIN
	for tg: Array in targets:
		last = maxf(last, float(tg[2]) + RAIN)
	var end := last + 3.5
	var burning := false
	for tg: Array in targets:
		var spot: Vector3 = tg[0]
		var building: bool = tg[1]
		var at: float = tg[2]
		var land := _roof(spot) if building else spot + Vector3(0, 0.2, 0)
		var from := land + back * _rng.randf_range(44.0, 52.0) + side * _rng.randf_range(-3.0, 3.0)
		var big := building or _rng.randf() < 0.4
		fire_cards.meteor(from, land, at, RAIN * _rng.randf_range(0.92, 1.08),
				2.2 if building else _rng.randf_range(0.9, 1.6), big, _rng.randf_range(3.0, 3.8))
		var hit := at + RAIN
		if building:
			# Le toit visé rougeoit avant le coup, puis la maison tremble sous l'impact.
			fire_cards.warn(land, hit - 1.4, hit, 3.0)
			# Le son : le sifflement part avant l'impact, les gravats suivent, et le feu prend au premier toit touché.
			_at(hit - Sound.METEOR_LEAD, func() -> void: Sound.vary("meteore"))
			_at(hit + 0.05, func() -> void: Sound.vary("debris", -5.0))
			if not burning:
				burning = true
				_at(hit, func() -> void: Sound.play("brasier"))
				_at(hit + 3.2, func() -> void: Sound.play("brasier", -3.0, 0.9))
			_tremble(spot, hit, 0.09, 0.6)
			fire_cards.impact(land, hit, 4.5, false)
			_embers(land, hit, 20)
			_at(hit, func() -> void: cam.shake(0.45, 16.0))
			_debris(land, hit, 14, 0.5, 6.0)
			fire_cards.flame(land, hit, end, 3.2)
			_burns.append([spot, hit])
			fire_cards.flame(land + side * 0.9, hit + 0.35, end, 2.3)
			var wind := front.wind_dir() if front else Vector3.LEFT
			# Une fumée grise que le feu éclaire par en dessous : orangée en sortant du toit, grise en montant.
			var lit := _dn(Color(0.62, 0.4, 0.28), Color(0.62, 0.32, 0.18))
			var grey := _dn(Color(0.42, 0.4, 0.41), Color(0.26, 0.25, 0.29))
			fx.burst({
				"kind": "strike", "amount": 36, "life": 3.6, "size": 2.4, "pos": land + Vector3(0, 1.6, 0), "sphere": 0.6,
				"dir": Vector3.UP, "spread": 12.0, "vmin": 1.0, "vmax": 1.6, "gravity": wind * 0.6 + Vector3(0, 0.05, 0),
				"from": 0.5, "to": 3.2,
				"ramp": _ramp([Color(lit, 0), Color(lit, 0.45), Color(grey, 0.4), Color(grey, 0)], [0.0, 0.12, 0.45, 1.0]),
			}, hit + 0.3, end - hit - 0.8, end)
		else:
			fire_cards.impact(spot, hit, _rng.randf_range(3.4, 4.6))
			# Un météore sur trois se fait entendre : quarante sifflements ne feraient qu'un seul bruit.
			if _rng.randf() < 0.33:
				_at(hit - Sound.METEOR_LEAD, func() -> void: Sound.vary("meteore", -9.0, 0.2))
			if _rng.randf() < 0.3:
				_at(hit, func() -> void: cam.shake(0.15))
			var sand := _dn(Color(0.8, 0.68, 0.53), Color(0.24, 0.21, 0.24))
			fx.burst({
				"kind": "strike", "amount": 10, "life": 1.6, "size": 1.8, "pos": spot + Vector3(0, 0.4, 0), "sphere": 0.6,
				"dir": Vector3.UP, "spread": 70.0, "vmin": 0.6, "vmax": 1.4, "damping": 0.8, "from": 0.5, "to": 1.5,
				"ramp": _ramp([Color(sand, 0), Color(sand, 0.55), Color(sand, 0)], [0.0, 0.15, 1.0]),
			}, hit, 0.1, hit + 1.8)
	return end


## La grosse boule de feu : elle tombe tout près de la cité, la lueur au sol la précède ; à l'impact,
## l'image s'arrête un instant, une onde de sable file au ras du sol, des cailloux volent, la caméra roule.
func _fire_hero(spot: Vector3, at: float, back: Vector3, side: Vector3) -> void:
	var land := spot + Vector3(0, 0.2, 0)
	var from := land + back * 50.0 + side * 2.0
	fire_cards.meteor(from, land, at, RAIN, 3.4, true, 2.8)
	var hit := at + RAIN
	_at(hit - Sound.HERO_LEAD, func() -> void: Sound.play("meteore_gros"))
	fire_cards.warn(land, hit - 0.9, hit, 5.0)
	fire_cards.impact(land, hit, 7.5)
	_embers(land, hit, 40)
	_hitstop(hit + 0.01, 0.14)
	_at(hit, func() -> void:
		cam.shake(1.0, 11.0)
		flash.call(lerpf(0.08, 0.18, _night)))
	_tremble(spot, hit, 0.12, 0.8)
	_at(hit + 0.02, func() -> void:
		debris.set_night(_night)
		debris.burst(land, 12, 0, 7.0, 0.8))
	var sand := _dn(Color(0.8, 0.68, 0.53), Color(0.3, 0.26, 0.28))
	var ring := PackedVector3Array()
	for i in 32:
		var a := TAU * i / 32.0
		ring.append(Vector3(cos(a) * 1.2, 0.3, sin(a) * 1.2))
	fx.burst({
		"kind": "strike", "amount": 64, "life": 1.4, "size": 2.6, "pos": land, "points": ring,
		"radial": true, "lift": 0.4, "vmin": 10.0, "vmax": 14.0, "damping": 0.8, "from": 0.4, "to": 1.6,
		"ramp": _ramp([Color(sand, 0), Color(sand, 0.6), Color(sand, 0)], [0.0, 0.1, 1.0]),
	}, hit, 0.05, hit + 1.6)


## Un point de chute dans le sable autour de la cité, dans le champ de la vue d'accueil. Comme la
## maquette, la plupart tout près des maisons, sur les côtés, derrière et même devant ; quelques-uns plus
## loin derrière, sous la masse. Jamais dans l'axe de la caméra, tout près d'elle : la boule emplirait l'écran.
func _miss_spot(fwd: Vector3, side: Vector3, r_city: float) -> Vector3:
	if _rng.randf() < 0.8:
		# Un tiers derrière, un tiers sur les côtés, un tiers devant, de biais.
		var band := _rng.randi_range(0, 2)
		var a := _rng.randf_range([0.0, 0.35, 0.6][band], [0.35, 0.6, 0.84][band]) * PI * (1.0 if _rng.randf() < 0.5 else -1.0)
		var dir := fwd.rotated(Vector3.UP, a)
		# Devant la cité (vers la caméra), plus près des maisons encore.
		var reach := lerpf(5.0, 2.5, smoothstep(0.4, 0.82, absf(a) / PI))
		return dir * (r_city + _rng.randf_range(0.6, reach))
	var p := side * _rng.randf_range(-16.0, 16.0) + fwd * _rng.randf_range(r_city + 4.0, r_city + 16.0)
	return Vector3(p.x, 0.0, p.z)


## Des braises qui jaillissent d'un impact.
func _embers(p: Vector3, at: float, amount: int) -> void:
	var night := _night > 0.5
	var hot := Color(3.0, 1.9, 0.7) if night else Color(1.0, 0.86, 0.45)
	var warm := Color(2.4, 0.8, 0.2) if night else Color(1.0, 0.45, 0.12)
	fx.burst({
		"kind": "strike", "add": night, "amount": amount, "life": 1.2, "size": 0.16, "pos": p, "sphere": 0.3,
		"dir": Vector3.UP, "spread": 75.0, "vmin": 3.0, "vmax": 7.0, "gravity": Vector3(0, -8.0, 0),
		"stretch": 0.015,
		"ramp": _ramp([Color(hot, 1), Color(warm, 1), Color(warm, 0)], [0.0, 0.6, 1.0]),
	}, at, 0.08, at + 1.4)


## La lueur sous la masse dès le début, la scène qui rougeoie dès les premiers impacts, la lumière des
## flammes sur les murs.
func _apply_fire() -> void:
	if not _fire_on:
		return
	var down := clampf((_end - _t) / 1.5, 0.0, 1.0)
	fire_cards.dim = down
	if front:
		fire_cards.wind = front.wind_dir()
	if mass:
		mass.set_fire(clampf(_t / 0.8, 0.0, 1.0) * down)
	cycle.fire = smoothstep(1.2, 2.4, _t) * down
	_sand_fire(cycle.fire * cycle.night)
	var pts: Array[Vector4] = []
	var lights := fire_cards.lights()
	lights.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for l: Array in lights.slice(0, Glows.FIRES):
		var p: Vector3 = l[0]
		pts.append(Vector4(p.x, p.y, p.z, 15.0 * float(l[1])))
	Glows.set_fires(pts)
	# Le feu prend sur les murs touchés : la suie et les fissures s'étendent en une seconde.
	var burns: Array[Vector4] = []
	for b: Array in _burns:
		var age: float = _t - float(b[1])
		if age > 0.0:
			var p: Vector3 = b[0]
			burns.append(Vector4(p.x, p.y + 1.2, p.z, 3.2 * smoothstep(0.0, 1.2, age) * down))
	Glows.set_burns(burns)


## La nuit de la pluie de feu, le sable tire vers le mauve de la maquette et ses rides se creusent.
func _sand_fire(k: float) -> void:
	_sand_night(k, Vector3(1.0, 0.8, 1.02), 1.0 - 0.22 * k, 1.0 + 1.8 * k)


## La nuit du sable pendant une calamité : `k` la part prise, sa teinte, son éclat et ses rides.
func _sand_night(k: float, tint: Vector3, dim: float, ripple: float) -> void:
	if view.sand_mat == null:
		return
	view.sand_mat.set_shader_parameter("ripple", ripple)
	view.sand_mat.set_shader_parameter("night_tint", Vector3(0.8, 0.88, 1.0).lerp(tint, k))
	view.sand_mat.set_shader_parameter("night_dim", Desert.NIGHT_DIM * dim)


# --- Séisme ---------------------------------------------------------------------------------------

## Le sol gronde, puis la grande secousse : une vague de poussière roule depuis le pied de la tour, les
## bâtiments touchés s'affaissent dans un nuage, et une réplique.
func _quake(hits: Array[Vector3]) -> float:
	_quake_on = true
	# D'abord un coup sec (la cité sursaute, un peu de poussière tombe des toits), un silence, puis la
	# vraie secousse qui roule (QUAKE_ROLL), et une réplique.
	_at(0.0, func() -> void: cam.shake(0.6, 24.0))
	_at(0.0, func() -> void: Sound.play("seisme_coup"))
	for k in mini(hits.size(), 4):
		var p := hits[k]
		_at(0.05 + 0.04 * k, func() -> void: fx.burst_dust(p, KingdomMap.CELL * 0.4))
	var T := QUAKE_ROLL
	_at(T, func() -> void: cam.shake(1.6, 6.0))
	_at(T, func() -> void: Sound.play("seisme"))
	_hitstop(T + 0.01, 0.08)
	_at(T + 1.6, func() -> void: cam.shake(0.8, 9.0))
	var dust := _dn(Color(0.72, 0.6, 0.54), Color(0.24, 0.23, 0.26))
	var r0 := view.tower.radius_at(0.0) + 1.0
	# Une vague basse et rapide file au ras du sol depuis le pied de la tour.
	var ring := PackedVector3Array()
	for i in 48:
		var a := TAU * i / 48.0
		ring.append(Vector3(cos(a) * r0, 0.3, sin(a) * r0))
	fx.burst({
		"kind": "strike", "amount": 96, "life": 1.6, "size": 2.4, "pos": Vector3.ZERO, "points": ring,
		"radial": true, "lift": 0.3, "vmin": 12.0, "vmax": 17.0, "damping": 0.75, "from": 0.5, "to": 1.4,
		"ramp": _ramp([Color(dust, 0), Color(dust, 0.4), Color(dust, 0)], [0.0, 0.12, 1.0]),
	}, T, 0.1, T + 1.8)
	# La poussière cuite (Blender) : elle jaillit autour de la tour, le long des fissures et des maisons
	# touchées, roule et s'étale, éclairée par le soleil du moment.
	fire_cards.clear()
	fire_cards.sun = cycle.sun
	fire_cards.dust_tint = _dn(Color(0.8, 0.63, 0.48), Color(0.5, 0.47, 0.52))
	fire_cards.dust_amb = _dn(Color(0.5, 0.47, 0.5), Color(0.13, 0.14, 0.22))
	fire_cards.dust_haze.a = 0.0
	var ground: Callable = fire_cards.ground_at
	for i in 9:
		var a := TAU * i / 9.0 + _rng.randf_range(-0.2, 0.2)
		var p := Vector3(cos(a), 0, sin(a)) * (r0 + 0.8)
		p.y = float(ground.call(p)) if ground.is_valid() else 0.0
		fire_cards.dust(p, T + _rng.randf_range(0.0, 0.15), _rng.randf_range(6.0, 7.5), 3.0)
	# Des fissures profondes partent du pied de la tour, fendent la place et le sable (maquette
	# jour-x-seisme) ; la poussière jaillit là où elles s'ouvrent.
	var cam_dir := get_viewport().get_camera_3d().global_position
	cam_dir = Vector3(cam_dir.x, 0, cam_dir.z).normalized()
	var base_a := atan2(cam_dir.z, cam_dir.x)
	for k in 3:
		# Vers la caméra et sur les côtés : on les voit traverser l'image.
		var offs: Array[float] = [-0.55, 0.35, 1.5]
		var a: float = base_a + offs[k] + _rng.randf_range(-0.25, 0.25)
		var start := Vector3(cos(a), 0, sin(a)) * (r0 + 0.5)
		var path := _crack_path(start, Vector3(cos(a), 0, sin(a)), _rng.randf_range(18.0, 30.0), ground)
		var at := T + 0.08 * k
		var dur := 0.9
		# Des fentes fines qui courent loin (maquette), pas des tranchées.
		fire_cards.crack(path, at, dur, _rng.randf_range(0.7, 0.95))
		if k < 4:
			_at(at, func() -> void: Sound.vary("fissure", -4.0, 0.15))
		for j in range(2, path.size(), 4):
			fire_cards.dust(path[j], at + dur * float(j) / path.size(), _rng.randf_range(3.6, 5.6), 2.6)
		# Deux branches, de plus en plus fines.
		for b in 2:
			var j0 := path.size() * (b + 1) / 3
			var d := (path[j0 + 1] - path[j0]).normalized().rotated(Vector3.UP, _rng.randf_range(0.6, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0))
			fire_cards.crack(_crack_path(path[j0], d, _rng.randf_range(5.0, 10.0), ground), at + dur * (b + 1) / 3.0, 0.6, 0.45)
	for k in hits.size():
		var p := hits[k]
		var at := T + 0.1 + 0.12 * k + _rng.randf_range(0.0, 0.1)
		_tremble(p, at, 0.1, 1.2)
		_debris(_roof(p), at, 12, 0.6, 4.5)
		if k < 4:
			_at(at, func() -> void: Sound.vary("debris", -3.0))
		fire_cards.dust(p, at, 9.0, 3.2)
		fire_cards.dust(p + Vector3(1.2, 0, 0.8), at + 0.2, 7.0, 3.0)
	return T + 3.7


## Un chemin de fissure qui part de `start` vers `dir`, sur `length` mètres, en zigzag, collé au sol.
func _crack_path(start: Vector3, dir: Vector3, length: float, ground: Callable) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var p := start
	var d := dir.normalized()
	var step := 0.9
	for k in int(length / step) + 1:
		var y := float(ground.call(p)) if ground.is_valid() else 0.0
		# Sur la place, au-dessus des dalles.
		var lift := 0.2 if Vector2(p.x, p.z).length() < KingdomView.PLAZA_R + 0.3 else 0.1
		pts.append(Vector3(p.x, y + lift, p.z))
		d = d.rotated(Vector3.UP, _rng.randf_range(-0.45, 0.45)).lerp(dir, 0.35).normalized()
		p += d * step
	return pts


## La lumière poussiéreuse du séisme monte avec la grande secousse et retombe à la fin.
func _apply_quake() -> void:
	if not _quake_on:
		return
	cycle.grade_kind = "quake"
	cycle.grade = smoothstep(QUAKE_ROLL - 0.2, QUAKE_ROLL + 0.5, _t) * clampf((_end - _t) / 1.2, 0.0, 1.0)
	# Toute la cité oscille : un sursaut au premier coup, puis elle roule avec la grande secousse.
	var thud := exp(-_t * 9.0) * 0.07
	var roll := smoothstep(QUAKE_ROLL, QUAKE_ROLL + 0.25, _t) * (1.0 - smoothstep(QUAKE_ROLL + 1.2, QUAKE_ROLL + 3.0, _t))
	_sway = thud + roll * 0.1


# --- Tempête de sable -----------------------------------------------------------------------------

## Le mur de sable arrive sur la cité : le brouillard monte jusqu'à la cacher, des traînées de sable
## filent devant la caméra, puis il retombe et la cité réapparaît, les bâtiments touchés dans la poussière.
func _sand_storm(hits: Array[Vector3]) -> float:
	_sand = Vector4(0.2, 1.4, 4.6, 6.2)
	_sand_on = true
	_at(0.4, func() -> void: cam.shake(0.5))
	_at(0.0, func() -> void: Sound.play("sable"))
	var eye := get_viewport().get_camera_3d().global_position
	var mid := eye.lerp(Vector3(0, 2, 0), 0.5)
	var wind := front.wind_dir() if front else Vector3.LEFT
	var grain := _dn(Color(0.86, 0.66, 0.42), Color(0.32, 0.29, 0.29))
	var thick := _dn(Color(0.72, 0.52, 0.32), Color(0.24, 0.21, 0.21))
	_sand_fx = [
		fx.emitter({
			"kind": "strike", "amount": 260, "life": 0.7, "size": 0.16, "pos": mid - wind * 12.0,
			"box": Vector3(26, 9, 26), "dir": wind + Vector3(0, -0.08, 0), "spread": 6.0, "vmin": 17.0, "vmax": 23.0,
			"smin": 0.6, "smax": 1.6, "stretch": 0.05,
			"ramp": _ramp([Color(grain, 0), Color(grain, 0.8), Color(grain, 0)], [0.0, 0.3, 1.0]),
		}),
		fx.emitter({
			"kind": "strike", "amount": 30, "life": 2.5, "size": 7.0, "pos": mid - wind * 10.0,
			"box": Vector3(26, 6, 26), "dir": wind, "spread": 10.0, "vmin": 8.0, "vmax": 11.0,
			"from": 0.7, "to": 1.3,
			"ramp": _ramp([Color(thick, 0), Color(thick, 0.2), Color(thick, 0)], [0.0, 0.4, 1.0]),
		}),
	]
	for e: Fx.Emitter in _sand_fx:
		e.mat.set_shader_parameter("tint", Color(1, 1, 1, 0))
	# Des rafales de sable balaient les rues, au ras du sol.
	var r_city := 6.0
	for c: Vector3 in view.centers.values():
		r_city = maxf(r_city, Vector2(c.x, c.z).length() + 2.5)
	gusts.sun = cycle.sun
	gusts.start(wind, r_city)
	# Du ton du sable au sol, la crête plus claire, le creux plus sombre (maquette jour-4-frappe) ;
	# la nuit, du bleu de la lune sur le sable.
	gusts.tint = _dn(Color(0.84, 0.64, 0.4), Color(0.24, 0.25, 0.36))
	# La lisière du mur, posée au sol derrière le fleuve : des volutes cuites (Blender) qui montent et
	# roulent vers la cité, relancées tout le long de la tempête (maquette jour-4-frappe).
	fire_cards.clear()
	fire_cards.sun = cycle.sun
	# Du beige pâle de la maquette, voilé par l'air chargé comme le mur derrière.
	fire_cards.dust_tint = _dn(Color(0.8, 0.7, 0.56), Color(0.6, 0.55, 0.55))
	fire_cards.dust_amb = _dn(Color(0.72, 0.6, 0.48), Color(0.35, 0.33, 0.38))
	fire_cards.dust_haze = _dn(Color(0.92, 0.78, 0.55, 0.3), Color(0.42, 0.37, 0.3, 0.55))
	if front:
		var ground: Callable = fire_cards.ground_at
		var fwd := front.forward()
		var side := fwd.cross(Vector3.UP).normalized()
		var t := _sand.x - 0.6
		while t < _sand.z - 1.0:
			var p := fwd * (front.dist - _rng.randf_range(0.0, 10.0)) + side * _rng.randf_range(-45.0, 45.0)
			p.y = (float(ground.call(p)) if ground.is_valid() else 0.0) - 2.5
			fire_cards.dust(p, t, _rng.randf_range(26.0, 42.0), _rng.randf_range(3.2, 4.2), "sable")
			t += 0.3
	# Quand le plus fort passe, les bâtiments touchés fument encore de sable.
	for k in hits.size():
		var p := hits[k]
		_at(_sand.z - 0.4 + 0.1 * k, func() -> void: fx.burst_dust(p, KingdomMap.CELL * 0.8))
		if k < 4:
			_at(_sand.z - 0.4 + 0.1 * k, func() -> void: Sound.vary("rafale", -4.0))
	return _sand.w + 0.3


## La tempête monte et retombe : la lumière ocre, l'air chargé de sable (sans effacer la cité, comme la
## maquette art/ui/calamites-phases/fonds/jour-4-frappe.jpg), les grains et les rafales.
func _apply_sand() -> void:
	if not _sand_on:
		return
	var a := smoothstep(_sand.x, _sand.y, _t) * (1.0 - smoothstep(_sand.z, _sand.w, _t))
	var fog := _dn(Color(0.94, 0.77, 0.48), Color(0.19, 0.16, 0.15))
	env.fog_light_color = env.fog_light_color.lerp(fog, a)
	# Le brouillard reste derrière la cité (la vue le pose là) : seul le lointain se noie dans le sable.
	env.fog_depth_end = lerpf(_fog_end, env.fog_depth_begin + 100.0, a)
	env.fog_sky_affect = lerpf(_fog_sky, 0.6, a)
	cycle.grade_kind = "sand"
	cycle.grade = a
	gusts.amount = a
	for e: Fx.Emitter in _sand_fx:
		e.mat.set_shader_parameter("tint", Color(1, 1, 1, a))


# --- Crue -----------------------------------------------------------------------------------------

## La masse crève en pluie, puis une nappe de boue sort du lit du fleuve, traverse les cases et se
## retire. Les bâtiments touchés éclaboussent quand elle les atteint.
func _flood_scene(hits: Array[Vector3]) -> float:
	_flood_t = Vector4(1.0, 2.4, 4.0, 5.6)
	_rain_t = Vector2(0.6, 5.4)
	var m := view.map
	_flood_mat.set_shader_parameter("p0", m.r_p0)
	_flood_mat.set_shader_parameter("rdir", m.r_dir)
	_flood_mat.set_shader_parameter("rn", m.r_n)
	_flood_mat.set_shader_parameter("ra", m.r_a)
	_flood_mat.set_shader_parameter("rf", m.r_f)
	_flood_mat.set_shader_parameter("rph", m.r_ph)
	_flood_mat.set_shader_parameter("rb", m.r_b)
	_flood.visible = true
	# Elle sort du lit et entre par l'arrière de la cité, jusqu'un peu après la tour (maquette nuit-x-crue).
	_flood_reach = absf(m.river_offset(Vector3.ZERO)) + 4.0
	_flood_mat.set_shader_parameter("reach", m.build_radius() + 16.0)
	# Les fenêtres des maisons se reflètent dans l'eau la nuit.
	var lamps := PackedVector4Array()
	for c: Vector3 in view.centers.values():
		if lamps.size() < 12:
			lamps.append(Vector4(c.x, c.y, c.z, 1.0))
	lamps.resize(12)
	_flood_mat.set_shader_parameter("lamps", lamps)
	var eye :=get_viewport().get_camera_3d().global_position
	var wind := front.wind_dir() if front else Vector3.LEFT
	var drop := _dn(Color(0.78, 0.82, 0.9), Color(0.56, 0.58, 0.64))
	_rain = fx.emitter({
		"kind": "strike", "amount": 960, "life": 0.75, "size": 0.1,
		"pos": eye.lerp(Vector3.ZERO, 0.62) + Vector3(0, 14, 0), "box": Vector3(30, 4, 30),
		"dir": Vector3.DOWN + wind * 0.22, "spread": 3.0, "vmin": 24.0, "vmax": 28.0, "stretch": 0.04,
		"ramp": _ramp([Color(drop, 0), Color(drop, 0.75), Color(drop, 0.7), Color(drop, 0)], [0.0, 0.1, 0.85, 1.0]),
	})
	_rain.mat.set_shader_parameter("tint", Color(1, 1, 1, 0))
	# Le rideau du fond : de longues traînées grises sous la masse, comme la maquette.
	var back := -Vector3(eye.x, 0, eye.z).normalized()
	_rain_far = fx.emitter({
		"kind": "strike", "amount": 560, "life": 1.4, "size": 0.4,
		"pos": back * 34.0 + Vector3(0, 24, 0), "box": Vector3(46, 6, 14),
		"dir": Vector3.DOWN + wind * 0.3, "spread": 2.0, "vmin": 22.0, "vmax": 26.0, "stretch": 0.05,
		"ramp": _ramp([Color(drop, 0), Color(drop, 0.55), Color(drop, 0.5), Color(drop, 0)], [0.0, 0.1, 0.8, 1.0]),
	})
	_rain_far.mat.set_shader_parameter("tint", Color(1, 1, 1, 0))
	_at(_flood_t.x + 0.2, func() -> void: cam.shake(0.4))
	_at(0.0, func() -> void: Sound.play("crue"))
	var mud := _dn(Color(0.47, 0.35, 0.24), Color(0.1, 0.09, 0.09))
	var splashes := 0
	for p in hits:
		# La boue atteint le bâtiment quand elle a parcouru son écart au fleuve.
		var off := absf(m.river_offset(p))
		var k := clampf((off - KingdomMap.CREEK_HALF) / (_flood_reach - KingdomMap.CREEK_HALF), 0.0, 1.0)
		var at := lerpf(_flood_t.x, _flood_t.y, k)
		splashes += 1
		if splashes <= 4:
			_at(at, func() -> void: Sound.vary("vague", -3.0))
		fx.burst({
			"kind": "strike", "amount": 22, "life": 1.0, "size": 0.4, "pos": p + Vector3(0, 0.4, 0), "sphere": 0.9,
			"dir": Vector3.UP, "spread": 40.0, "vmin": 2.5, "vmax": 4.5, "gravity": Vector3(0, -9.0, 0),
			"stretch": 0.015, "from": 1.0, "to": 0.6,
			"ramp": _ramp([Color(mud, 0.9), Color(mud, 0.8), Color(mud, 0)], [0.0, 0.7, 1.0]),
		}, at, 0.2, at + 1.3)
	return _flood_t.w + 0.2


func _apply_flood() -> void:
	if _flood_t == Vector4.ZERO:
		return
	# La lumière grise et basse de l'orage (maquette nuit-x-crue).
	cycle.grade_kind = "flood"
	cycle.grade = smoothstep(0.2, 1.2, _t) * (1.0 - smoothstep(_flood_t.w - 0.8, _flood_t.w + 0.2, _t))
	var k := cycle.grade * cycle.night
	_sand_night(k, Vector3(1.1, 0.95, 0.85), 1.0 - 0.05 * k, 1.0 + 0.8 * k)
	var rise := smoothstep(_flood_t.x, _flood_t.y, _t)
	var fall := smoothstep(_flood_t.z, _flood_t.w, _t)
	var level := lerpf(KingdomMap.CREEK_HALF - 0.5, _flood_reach, rise * (1.0 - fall * 0.85))
	_flood_mat.set_shader_parameter("level", level)
	_flood_mat.set_shader_parameter("alpha", smoothstep(_flood_t.x - 0.3, _flood_t.x + 0.2, _t) * (1.0 - fall))
	if _rain:
		var r := smoothstep(0.0, _rain_t.x, _t) * (1.0 - smoothstep(_rain_t.y - 1.0, _rain_t.y, _t))
		_rain.mat.set_shader_parameter("tint", Color(1, 1, 1, r))
		if _rain_far:
			_rain_far.mat.set_shader_parameter("tint", Color(1, 1, 1, r))


# --- Foudre ---------------------------------------------------------------------------------------

## Un éclair tombe de la masse sur le haut de la tour. D'abord des étincelles qui grimpent au sommet
## (la tour appelle la foudre), puis le coup : trois éclats (l'éclair repasse), un arrêt sur l'impact, la
## tour tremble, le haut explose en briques, en planches et en poussière claire, et fume.
func _lightning(top: Vector3, at: float) -> float:
	var r := view.tower.radius_at(top.y)
	_lightning_omen(top, at, maxf(r, 1.2))
	var lead := minf(at, Sound.BOLT_LEAD)
	_at(at - lead, func() -> void: Sound.play("foudre", 0.0, 1.0, 0.0, Sound.BOLT_LEAD - lead))
	_at(at + 0.05, func() -> void: Sound.play("debris", 0.0, 0.8))
	_at(at, func() -> void:
		_make_bolt(top)
		_bolt_at = _t
		# L'image ne blanchit qu'à peine : la lumière est au sommet de la tour, pas sur tout l'écran
		# (maquettes nuit-6-tour et jour-6-tour).
		flash.call(lerpf(0.1, 0.22, _night))
		cam.shake(1.1, 18.0))
	_hitstop(at + 0.01, 0.2)
	_at(at + 0.07, func() -> void: flash.call(lerpf(0.04, 0.1, _night)))
	_at(at + 0.17, func() -> void: flash.call(lerpf(0.06, 0.14, _night)))
	_tremble(Vector3(top.x, 0, top.z), at, 0.1, 0.9)
	_at(at + 0.02, func() -> void:
		debris.set_night(_night)
		debris.burst(top + Vector3(0, 0.4, 0), 30, 9, 10.0, 1.35))
	# Un éclat blanc au point d'impact, trois fois, et le sommet qui saute dans un nuage de poussière claire.
	fire_cards.zap(top + Vector3(0, 0.6, 0), at, 10.0, 0.5)
	fire_cards.zap(top + Vector3(0, 0.6, 0), at + 0.08, 6.0, 0.3)
	fire_cards.zap(top + Vector3(0, 0.6, 0), at + 0.17, 8.0, 0.35)
	for k in 9:
		var a := TAU * k / 9.0 + _rng.randf_range(-0.4, 0.4)
		var o := Vector3(cos(a), _rng.randf_range(-0.6, 0.8), sin(a)) * maxf(r, 1.2) * _rng.randf_range(0.5, 1.4)
		fire_cards.puff(top + o, at + 0.01 + 0.015 * k, _rng.randf_range(7.0, 11.0), true, _rng.randf_range(2.4, 3.6), true)
	_at(at + 0.05, func() -> void: fx.burst_dust(top, maxf(r, 1.5) + 1.0))
	_debris(top + Vector3(0, 0.6, 0), at + 0.05, 30, maxf(r * 0.8, 0.8), 8.0, 0.5)
	var night := _night > 0.5
	var hot := Color(3.0, 1.9, 0.7) if night else Color(1.0, 0.86, 0.45)
	fx.burst({
		"kind": "strike", "add": true, "amount": 30, "life": 1.0, "size": 0.14, "pos": top + Vector3(0, 0.5, 0),
		"sphere": 0.5, "dir": Vector3.UP, "spread": 80.0, "vmin": 3.0, "vmax": 6.5, "gravity": Vector3(0, -8.0, 0),
		"stretch": 0.015, "ramp": _ramp([Color(hot, 1), Color(hot, 0)], [0.0, 1.0]),
	}, at + 0.02, 0.06, at + 1.2)
	var smoke := _dn(Color(0.36, 0.33, 0.32), Color(0.06, 0.06, 0.07))
	var wind := front.wind_dir() if front else Vector3.LEFT
	fx.burst({
		"kind": "strike", "amount": 20, "life": 4.0, "size": 1.6, "pos": top + Vector3(0, 0.8, 0), "sphere": maxf(r * 0.5, 0.5),
		"dir": Vector3.UP, "spread": 20.0, "vmin": 0.7, "vmax": 1.2, "gravity": wind * 0.45,
		"from": 0.6, "to": 2.2,
		"ramp": _ramp([Color(smoke, 0), Color(smoke, 0.55), Color(smoke, 0)], [0.0, 0.2, 1.0]),
	}, at + 0.3, 3.5, at + 8.0)
	return at + 2.5


## Avant le coup : des étincelles bleutées grimpent sur le haut de la tour, de petits arcs crépitent de
## plus en plus vite, la tour frémit.
func _lightning_omen(top: Vector3, at: float, r: float) -> void:
	var spark := Color(1.6, 1.8, 2.4) if _night > 0.5 else Color(0.85, 0.92, 1.0)
	var ring := PackedVector3Array()
	for i in 24:
		var a := TAU * i / 24.0
		ring.append(Vector3(cos(a) * r, _rng.randf_range(-1.6, 0.3), sin(a) * r))
	fx.burst({
		"kind": "strike", "add": true, "amount": 70, "life": 0.5, "size": 0.26, "pos": top, "points": ring,
		"dir": Vector3.UP, "spread": 25.0, "vmin": 1.5, "vmax": 3.5, "stretch": 0.02,
		"ramp": _ramp([Color(spark, 0), Color(spark, 1), Color(spark, 0)], [0.0, 0.3, 1.0]),
	}, at - 0.9, 0.85, at + 0.2)
	for k in 6:
		var a := _rng.randf() * TAU
		var t := at - 0.8 + 0.8 * sqrt(float(k) / 6.0)
		fire_cards.zap(top + Vector3(cos(a) * r * 0.8, _rng.randf_range(-0.8, 0.6), sin(a) * r * 0.8), t, 3.6, 0.14)
	_tremble(Vector3(top.x, 0, top.z), at - 0.6, 0.025, 0.6)


## L'éclair : une ligne brisée du ciel au haut de la tour, avec deux branches, en rubans tournés vers la
## caméra (un cœur fin et un halo large), construite une fois au moment de la frappe.
func _make_bolt(top: Vector3) -> void:
	var eye := get_viewport().get_camera_3d().global_position
	var fwd := front.forward() if front else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP).normalized()
	var from := top + Vector3(0, 46, 0) + fwd * 12.0 + side * _rng.randf_range(-8.0, 8.0)
	var main := _zigzag(from, top + Vector3(0, 0.3, 0), 18, 2.4)
	var lines: Array = [[main, 1.0]]
	for b in 2:
		var i := _rng.randi_range(4, 10)
		var start: Vector3 = main[i]
		var away := side * (1.0 if b == 0 else -1.0) * _rng.randf_range(5.0, 9.0)
		lines.append([_zigzag(start, start + away + Vector3(0, -_rng.randf_range(8.0, 14.0), 0), 7, 1.4), 0.45])
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for l: Array in lines:
		var pts: PackedVector3Array = l[0]
		var weight: float = l[1]
		for layer in [[0.16, 3.0], [1.3, 0.32]]:   # [demi-largeur, intensité]
			for i in pts.size() - 1:
				var a := pts[i]
				var b2 := pts[i + 1]
				var d := (b2 - a).normalized()
				var to_eye := (eye - (a + b2) * 0.5).normalized()
				var perp: Vector3 = d.cross(to_eye).normalized() * float(layer[0]) * weight
				var base := verts.size()
				verts.append_array(PackedVector3Array([a - perp, a + perp, b2 + perp, b2 - perp]))
				uvs.append_array(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
				var c := Color(float(layer[1]) * weight, 0, 0)
				cols.append_array(PackedColorArray([c, c, c, c]))
				idx.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_bolt.mesh = m
	_bolt.visible = true


## Une ligne brisée de `a` à `b` en `n` segments : elle s'écarte au hasard au milieu et retombe juste.
func _zigzag(a: Vector3, b: Vector3, n: int, amp: float) -> PackedVector3Array:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	var out := PackedVector3Array()
	var off := Vector2.ZERO
	for i in n + 1:
		var k := float(i) / n
		off = off * 0.55 + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * amp
		var o := off * (1.0 - k * k * k)
		out.append(a.lerp(b, k) + u * o.x + v * o.y)
	return out


func _apply_bolt() -> void:
	if _bolt_at < 0.0:
		return
	# Trois passages (20 à 50 ms d'écart dans un vrai éclair), puis il s'éteint.
	var s := _t - _bolt_at
	var p := 0.0
	if s < 0.05:
		p = 1.0
	elif s < 0.08:
		p = 0.1
	elif s < 0.12:
		p = 0.9
	elif s < 0.17:
		p = 0.15
	elif s < 0.24:
		p = 1.0
	else:
		p = 1.0 - smoothstep(0.24, 0.42, s)
	_bolt_mat.set_shader_parameter("power", p)
	if s > 0.5:
		_bolt.visible = false
		_bolt_at = -1.0
