class_name CityCamera
extends Node3D
## La caméra de la cité de l'appli (kingdom_city.gd). L'ancien jeu garde la sienne (GameCamera).
##
## Les gestes, comme sur une carte :
## - un doigt fait glisser la cité, qui reste collée sous le doigt et file un peu quand on lâche ;
## - deux doigts : pincer zoome vers le point entre les doigts, les tourner fait pivoter la cité autour
##   de ce point, les glisser la déplace. Un seuil sépare zoom et rotation : on ne tourne pas en zoomant,
##   on ne zoome pas en tournant (l'autre geste reste possible, en appuyant davantage) ;
## - un appui bref sans glisser est un « toucher » (un bâtiment, une case).
## Autour d'un sujet (`orbit` : la fiche d'un bâtiment, un chantier), il reste où il est à l'écran : un
## doigt fait tourner autour de lui, pincer s'en approche, la cité ne glisse pas.
## On tourne d'au plus YAW_SPAN de chaque côté de la vue d'accueil (le ciel et le décor sont peints pour
## elle) et on zoome entre zoom_min et zoom_max. Au-delà, ça résiste, puis ça revient en douceur.
## L'inclinaison suit le zoom : de loin on voit de plus haut, de près un peu plus à plat.
## Souris (ordinateur) : glisser, clic droit pour tourner, molette pour zoomer vers le pointeur.

signal tapped(screen_pos: Vector2)
## Le doigt prend la caméra (glisser, pincer, tourner) : une fois par geste.
signal grabbed

const DIST_MIN := 10.0
const YAW_SPAN := 1.05        ## 60°, en radians, de chaque côté de yaw_home
const TURN_GIVE := 0.2        ## ce qu'on peut tourner de plus en forçant, avant que ça revienne
const ZOOM_GIVE := 0.3        ## pareil pour le zoom (en log de la distance)
const TILT_OUT := 14.0        ## degrés de plus quand la distance double
const TILT_IN := 5.0          ## degrés de moins quand elle est divisée par deux
const PITCH_MIN := 8.0
const PITCH_MAX := 72.0
const TAP_TIME := 0.5
const ZOOM_GO := 0.07         ## écart des doigts (log) qui lance le zoom
const TURN_GO := 0.19         ## angle des doigts (11°) qui lance la rotation
const SECOND := 3.0           ## une fois l'un lancé, l'autre demande trois fois plus
const FRICTION := 4.0         ## la glisse après le lâcher s'éteint en un quart de seconde environ
const GLIDE_STEP := 0.05      ## au plus, ce qu'une image fait avancer une glisse : la cité qu'on redessine n'en mange pas un bout
const REACH := 2.5            ## un point visé plus loin que REACH × dist (vers l'horizon, le ciel) est ramené là
const ORBIT_TURN := 2.4       ## autour d'un sujet : radians par largeur d'écran glissée

var target := Vector3.ZERO
var yaw := 0.0
var dist := 40.0
var pitch_base := 40.0        ## inclinaison (degrés) à la distance dist_base
var dist_base := 40.0
var fov := 46.0
var shift := 0.0              ## décalage vertical de l'image, en part de la distance (Camera3D.v_offset / dist)
var yaw_home := 0.0
var zoom_min := DIST_MIN
var zoom_max := 90.0
var bounds := Rect2(-40, -40, 80, 80)   ## où la cible peut aller (x, z)
var orbit := false
var cam: Camera3D

var _touches := {}           ## doigt -> position à l'écran
var _press_pos := Vector2.ZERO
var _press_at := 0.0
var _moved := 0.0
var _multi := false          ## deux doigts ou plus pendant ce geste : ce n'est plus un toucher
var _stopped := false        ## l'appui a arrêté la cité qui filait : ce n'est pas un toucher
var _grab := false
var _panning := false
var _zooming := false
var _turning := false
var _two_pan := false
var _acc_zoom := 0.0
var _acc_turn := 0.0
var _mid_start := Vector2.ZERO
var _on_city := true         ## deux doigts : le point entre eux est sur la cité (sinon on pivote sur la cible)
var _vel := Vector3.ZERO     ## glisse de la cible après le lâcher, en m/s
var _vel_yaw := 0.0
var _prev_target := Vector3.ZERO
var _prev_yaw := 0.0
var _slop := 14.0            ## en pixels : au-delà, l'appui devient un glissé
var _shake := 0.0            ## secousse d'un séisme, qui s'amortit (le « trauma » : on bouge de son carré)
var _shake_freq := 14.0      ## son rythme : vif pour un impact, lent pour un séisme qui roule
var _shake_t := 0.0
var _glide := {}             ## cadrage en cours (show_view) : départ, arrivée, durée
var _along := Callable()     ## ce qui suit la glisse en cours (show_view) : la lune, la bande nette
var _glide_t := 0.0
var _glide_pitch := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.near = 0.5
	cam.far = 500.0
	add_child(cam)
	# 8 dp, la tolérance d'Android avant qu'un appui devienne un glissé.
	_slop = maxf(14.0, 8.0 * DisplayServer.screen_get_dpi() / 160.0)
	apply()


## Une glisse courte (jusqu'à cette durée, en secondes) prend la courbe de l'anneau de l'appli ; une longue, un
## travelling, accélère et ralentit autant.
const FIL_MAX := 1.0

## La courbe de l'anneau (app/src/ui/kit/motion.ts) : cubic-bezier(0.5, 0, 0.1, 1). L'anneau et la caméra partent
## et se posent ensemble.
static func fil(k: float) -> float:
	var t := k
	for n in 8:
		var u := 1.0 - t
		var x := 1.5 * u * u * t + 0.3 * u * t * t + t * t * t
		var dx := 1.5 * u * u - 2.4 * u * t + 2.7 * t * t
		t = clampf(t - (x - k) / maxf(dx, 0.001), 0.0, 1.0)
	return 3.0 * (1.0 - t) * t * t + t * t * t


## Cadre une vue. Clés : target, dist, pitch (degrés, à cette distance), fov, shift, yaw ; une clé absente
## garde la valeur actuelle. time > 0 : la caméra y glisse en douceur. Le doigt peut la reprendre en route.
## `along` : appelé pendant la glisse avec son avancée (0 à 1), pour ce qui change avec la vue.
func show_view(v: Dictionary, time := 0.0, along := Callable()) -> void:
	_along = along
	_vel = Vector3.ZERO
	_vel_yaw = 0.0
	_grab = false   # le prochain geste reprend la caméra (et le dit)
	var goal := {
		"target": v.get("target", target), "dist": v.get("dist", dist), "pitch": v.get("pitch", _pitch()),
		"fov": v.get("fov", fov), "shift": v.get("shift", shift), "yaw": v.get("yaw", yaw),
	}
	if time <= 0.0:
		_glide = {}
		_land(goal)
		_follow(1.0)
		return
	_glide_pitch = _pitch()
	_glide = {
		"from": {"target": target, "dist": dist, "pitch": _glide_pitch, "fov": fov, "shift": shift, "yaw": yaw},
		"to": goal, "time": time,
	}
	_glide_t = 0.0


## Un cadrage est en route.
func gliding() -> bool:
	return not _glide.is_empty()


func _follow(e: float) -> void:
	if _along.is_valid():
		_along.call(e)
	if e >= 1.0:
		_along = Callable()


func _land(g: Dictionary) -> void:
	target = g["target"]
	dist = g["dist"]
	dist_base = dist
	pitch_base = g["pitch"]
	fov = g["fov"]
	shift = g["shift"]
	yaw = g["yaw"]
	apply()


## Secoue la caméra (séisme).
## Secoue la caméra : `amount` de 0 à 1,6 environ, `freq` le rythme (bas : elle roule plutôt qu'elle tremble).
func shake(amount: float, freq := 14.0) -> void:
	if amount >= _shake:
		_shake_freq = freq
	_shake = maxf(_shake, amount)


func _pitch() -> float:
	if not _glide.is_empty():
		return _glide_pitch
	var r := log(maxf(dist, 0.01) / maxf(dist_base, 0.01)) / log(2.0)
	return clampf(pitch_base + (TILT_OUT if r > 0.0 else TILT_IN) * r, PITCH_MIN, PITCH_MAX)


func apply() -> void:
	var p := deg_to_rad(_pitch())
	cam.fov = fov
	var dir := Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p))
	cam.position = target + dir * dist
	cam.look_at(target, Vector3.UP)
	cam.v_offset = shift * dist
	if _shake > 0.0:
		# Un bruit lisse plutôt qu'un saut au hasard à chaque image : elle roule et penche un peu.
		var a := _shake * _shake * 0.6
		var t := _shake_t * _shake_freq
		var n := Vector3(sin(t) + 0.5 * sin(t * 2.3 + 1.7), sin(t * 1.3 + 0.4) + 0.5 * sin(t * 2.9),
				sin(t * 0.9 + 2.1) + 0.5 * sin(t * 2.1 + 0.3)) / 1.5
		cam.position += Vector3(n.x * a, n.y * a * 0.5, n.z * a)
		cam.rotate_object_local(Vector3.FORWARD, n.y * a * 0.035)


func _process(delta: float) -> void:
	if not _glide.is_empty():
		_glide_t += minf(delta, GLIDE_STEP)
		var k := clampf(_glide_t / float(_glide["time"]), 0.0, 1.0)
		var e := fil(k) if float(_glide["time"]) <= FIL_MAX else 0.5 - 0.5 * cos(PI * k)
		var f: Dictionary = _glide["from"]
		var g: Dictionary = _glide["to"]
		target = (f["target"] as Vector3).lerp(g["target"], e)
		dist = exp(lerpf(log(float(f["dist"])), log(float(g["dist"])), e))
		_glide_pitch = lerpf(f["pitch"], g["pitch"], e)
		fov = lerpf(f["fov"], g["fov"], e)
		shift = lerpf(f["shift"], g["shift"], e)
		yaw = lerpf(f["yaw"], g["yaw"], e)
		_follow(1.0 if k >= 1.0 else e)
		if k >= 1.0:
			_glide = {}
			_land(g)
	elif not _touches.is_empty():
		# On mesure la vitesse du doigt, pour la glisse quand il lâchera.
		if delta > 0.0:
			var k := 1.0 - exp(-delta / 0.05)
			_vel = _vel.lerp((target - _prev_target) / delta, k)
			_vel_yaw = lerpf(_vel_yaw, (yaw - _prev_yaw) / delta, k)
	else:
		_coast(delta)
	_prev_target = target
	_prev_yaw = yaw
	_shake = maxf(_shake - delta * 0.6, 0.0)
	_shake_t += delta
	apply()


## Doigts levés : la cité file encore un peu, puis ce qui a dépassé les bornes revient en douceur.
func _coast(delta: float) -> void:
	var lo := yaw_home - YAW_SPAN
	var hi := yaw_home + YAW_SPAN
	if _vel.length_squared() > 0.0025:
		_vel = _vel.limit_length(dist * 4.0)
		_move_target(_vel * delta)
		_vel *= exp(-delta * FRICTION)
	else:
		_vel = Vector3.ZERO
	if absf(_vel_yaw) > 0.01:
		yaw = clampf(yaw + _vel_yaw * delta, minf(yaw, lo), maxf(yaw, hi))
		_vel_yaw *= exp(-delta * FRICTION)
		if yaw <= lo or yaw >= hi:
			_vel_yaw = 0.0
	else:
		_vel_yaw = 0.0
	var k := 1.0 - exp(-delta * 9.0)
	var y := clampf(yaw, lo, hi)
	if absf(y - yaw) > 0.0005:
		yaw = lerpf(yaw, y, k)
	var d := clampf(dist, zoom_min, zoom_max)
	if absf(log(d / dist)) > 0.0005:
		dist = exp(lerpf(log(dist), log(d), k))


# --- Gestes ------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		_touch(st.index, st.position, st.pressed, st.canceled)
	elif e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		_drag(sd.index, sd.position)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		var mb := e as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_take()
			var dz := 0.1 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1
			_transform(mb.position, mb.position, dz, 0.0, not orbit and _hits_city(mb.position), false)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_touch(0, mb.position, mb.pressed)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag(0, mm.position)
		elif mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_take()
			yaw = clampf(yaw - mm.relative.x * 0.006, yaw_home - YAW_SPAN, yaw_home + YAW_SPAN)


## L'appli passe en arrière-plan au milieu d'un geste : on oublie les doigts posés.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_touches.clear()
		_vel = Vector3.ZERO
		_vel_yaw = 0.0


## `canceled` : Android a repris le geste (il ne compte pas comme un toucher).
func _touch(index: int, pos: Vector2, pressed: bool, canceled := false) -> void:
	if pressed:
		if _touches.is_empty():
			_press_pos = pos
			_press_at = _now()
			_moved = 0.0
			_multi = false
			_grab = false
			_panning = false
			_stopped = _vel.length() > dist * 0.2 or absf(_vel_yaw) > 0.2
			_vel = Vector3.ZERO
			_vel_yaw = 0.0
		_touches[index] = pos
		if _touches.size() >= 2:
			_multi = true
			_start_two()
		return
	if not _touches.has(index):
		return
	_touches.erase(index)
	if _touches.size() == 1:
		_panning = true   # le doigt qui reste continue de glisser, sans seuil
	elif _touches.size() >= 2:
		_start_two()
	elif _touches.is_empty():
		if not canceled and not _multi and not _stopped and _moved < _slop and _now() - _press_at < TAP_TIME:
			tapped.emit(pos)
		if not _panning:
			_vel = Vector3.ZERO
			_vel_yaw = 0.0
		if not orbit:
			_vel_yaw = 0.0


func _drag(index: int, pos: Vector2) -> void:
	if not _touches.has(index):
		return
	var before: Vector2 = _touches[index]
	if _touches.size() == 1:
		_touches[index] = pos
		_moved = maxf(_moved, pos.distance_to(_press_pos))
		if not _panning:
			if _moved < _slop:
				return
			_panning = true
			_take()
			return   # on part d'ici : la cité ne saute pas des quelques pixels du seuil
		if orbit:
			var w := maxf(get_viewport().get_visible_rect().size.x, 1.0)
			_set_yaw(-(pos.x - before.x) / w * ORBIT_TURN)
			apply()
		else:
			var a := _anchor(before)
			var b := _anchor(pos)
			_move_target(a - b)
		return
	var ids := _touches.keys()
	ids.sort()
	if index != ids[0] and index != ids[1]:
		_touches[index] = pos
		return
	var a0: Vector2 = _touches[ids[0]]
	var b0: Vector2 = _touches[ids[1]]
	_touches[index] = pos
	var a1: Vector2 = _touches[ids[0]]
	var b1: Vector2 = _touches[ids[1]]
	var d0 := a0.distance_to(b0)
	var d1 := a1.distance_to(b1)
	if d0 < 1.0 or d1 < 1.0:
		return
	var dz := log(d1 / d0)   # > 0 : les doigts s'écartent, on s'approche
	var dt := wrapf((b1 - a1).angle() - (b0 - a0).angle(), -PI, PI)   # > 0 : ils tournent dans le sens horaire
	_acc_zoom += dz
	_acc_turn += dt
	if not _zooming and absf(_acc_zoom) > ZOOM_GO * (SECOND if _turning else 1.0):
		_zooming = true
	if not _turning and absf(_acc_turn) > TURN_GO * (SECOND if _zooming else 1.0):
		_turning = true
	var m0 := (a0 + b0) * 0.5
	var m1 := (a1 + b1) * 0.5
	if not _two_pan and (_zooming or _turning or m1.distance_to(_mid_start) > _slop):
		_two_pan = true
	if _zooming or _turning or _two_pan:
		_take()
	_transform(m0, m1, dz if _zooming else 0.0, dt if _turning else 0.0, _two_pan and _on_city and not orbit, true)


func _start_two() -> void:
	var ids := _touches.keys()
	ids.sort()
	_mid_start = ((_touches[ids[0]] as Vector2) + (_touches[ids[1]] as Vector2)) * 0.5
	_on_city = _hits_city(_mid_start)
	_acc_zoom = 0.0
	_acc_turn = 0.0
	_zooming = false
	_turning = false
	_two_pan = false


## Zoome de `dz` (log, > 0 : on s'approche) et tourne de `dt` ; avec `pin`, le point de la cité sous m0
## passe sous m1 (il reste sous les doigts). Sans, on pivote sur la cible. `soft` : les bornes résistent
## (les doigts sont posés) au lieu d'arrêter net (molette).
func _transform(m0: Vector2, m1: Vector2, dz: float, dt: float, pin: bool, soft: bool) -> void:
	var a := _anchor(m0) if pin else Vector3.ZERO
	if dz != 0.0:
		var l := log(dist)
		if soft:
			dist = exp(_rubber(l, -dz, log(zoom_min), log(zoom_max), ZOOM_GIVE))
		else:
			dist = clampf(dist * exp(-dz), zoom_min, zoom_max)
	if dt != 0.0:
		_set_yaw(dt)
	apply()
	if pin:
		_move_target(a - _anchor(m1))


func _set_yaw(dt: float) -> void:
	yaw = _rubber(yaw, dt, yaw_home - YAW_SPAN, yaw_home + YAW_SPAN, TURN_GIVE)


## Le doigt prend la caméra : un cadrage en route s'arrête là où il en est.
func _take() -> void:
	if not _glide.is_empty():
		dist_base = dist
		pitch_base = _glide_pitch
		_glide = {}
		_follow(1.0)
	if not _grab:
		_grab = true
		grabbed.emit()


## v + dv, mais au-delà de [lo, hi] le mouvement compte de moins en moins, jusqu'à `give` de plus.
static func _rubber(v: float, dv: float, lo: float, hi: float, give: float) -> float:
	if dv > 0.0 and v + dv > hi:
		var at := maxf(v, hi)
		return at + (v + dv - at) * 0.5 * clampf(1.0 - (at - hi) / give, 0.0, 1.0)
	if dv < 0.0 and v + dv < lo:
		var at := minf(v, lo)
		return at + (v + dv - at) * 0.5 * clampf(1.0 - (lo - at) / give, 0.0, 1.0)
	return v + dv


## Déplace la cible à plat, sans sortir des bornes (la glisse s'arrête contre elles).
func _move_target(d: Vector3) -> void:
	var t := target + Vector3(d.x, 0.0, d.z)
	var x := clampf(t.x, bounds.position.x, bounds.end.x)
	var z := clampf(t.z, bounds.position.y, bounds.end.y)
	if x != t.x:
		_vel.x = 0.0
	if z != t.z:
		_vel.z = 0.0
	target = Vector3(x, target.y, z)
	apply()


## Le point de la cité sous un point de l'écran : le sol (y = 0), ou sur le rayon à REACH × dist au plus
## (vers l'horizon et dans le ciel). Une cité qui glisse sur ce point reste collée sous le doigt.
func _anchor(screen: Vector2) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	var s := dist * REACH
	if n.y < -0.0001:
		s = minf(-o.y / n.y, s)
	return o + n * s


## Le rayon sous ce point de l'écran touche le sol assez près.
func _hits_city(screen: Vector2) -> bool:
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	return n.y < -0.0001 and -o.y / n.y <= dist * REACH


## Point du sol (y = 0) sous un point de l'écran.
func ground_point(screen_pos: Vector2) -> Vector3:
	var o := cam.project_ray_origin(screen_pos)
	var n := cam.project_ray_normal(screen_pos)
	if absf(n.y) < 0.0001:
		return Vector3.INF
	var s := -o.y / n.y
	if s < 0.0:
		return Vector3.INF
	return o + n * s


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
