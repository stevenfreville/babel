class_name GameCamera
extends Node3D
## Caméra du jeu, vue de trois quarts. Un doigt fait glisser la carte, deux doigts zooment
## et font tourner. Un appui bref, sans glisser, est un « toucher » : construire, choisir.
## Souris : glisser (clic gauche), tourner (clic droit), molette pour zoomer.

signal tapped(screen_pos: Vector2)
signal hovered(screen_pos: Vector2)

const DIST_MIN := 10.0
var dist_max := 90.0
var pitch_near := 28.0   ## inclinaison de près, en degrés
var pitch_far := 52.0    ## inclinaison de loin
var raise_far := 0.0     ## de loin, on vise plus haut que la cible : l'île descend, le ciel apparaît
var fov_near := 40.0
var fov_far := 40.0      ## de loin, un champ plus large : l'île en entier, un peu de perspective
var home := Vector3.INF  ## île : le centre de l'île, visé de loin (vue d'accueil et fond d'écran)
const TAP_MOVE := 14.0     ## au-delà, en pixels, l'appui devient un glissé
const TAP_TIME := 0.5

var target := Vector3(0, 1.5, 4)
var yaw := 0.3
var pitch := deg_to_rad(45.0)
var dist := 50.0
var cam: Camera3D
var contemplate := false   ## fond d'écran : la caméra tourne seule autour de la tour
var tower_top := 1.5
var bounds := Rect2(-40, -40, 80, 80)
var blocker := Callable()  ## renvoie vrai si un point de l'écran est sur l'interface : on l'ignore

var _touches := {}
var _pinch := 0.0
var _twist := 0.0
var _press_pos := Vector2.ZERO
var _press_at := 0.0
var _moved := 0.0
var _multi := false
var _lift := 0.0           ## la caméra peut remonter le long de la tour
var _lift_goal := 0.0
var _ignore := false       ## l'appui a commencé sur l'interface
var _shake := 0.0          ## secousse d'un séisme, qui s'amortit


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.5
	cam.far = 500.0
	add_child(cam)
	apply()


func _process(delta: float) -> void:
	if contemplate:
		yaw += delta * 0.025
		if home != Vector3.INF:
			target = home
			dist = dist_max - 4.0
		else:
			target = Vector3(0, tower_top * 0.45 + 2.0, 0)
			dist = 52.0 + tower_top * 0.4
	_lift = lerpf(_lift, _lift_goal, 1.0 - exp(-delta * 3.0))
	_shake = maxf(_shake - delta * 0.6, 0.0)
	apply()


func apply() -> void:
	var k := clampf((dist - DIST_MIN) / (dist_max - DIST_MIN), 0.0, 1.0)
	pitch = deg_to_rad(lerpf(pitch_near, pitch_far, k))
	cam.fov = lerpf(fov_near, fov_far, k)
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var look := target + Vector3(0, _lift + raise_far * k, 0)
	cam.position = look + dir * dist
	cam.look_at(look, Vector3.UP)
	if _shake > 0.0:
		var a := _shake * _shake * 0.6
		cam.position += Vector3(randf_range(-a, a), randf_range(-a, a) * 0.5, randf_range(-a, a))


## Secoue la caméra (séisme).
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


## Monte voir le sommet de la tour.
func focus_top() -> void:
	target = Vector3(0, 1.5, 0)
	_lift_goal = tower_top
	dist = maxf(18.0, minf(dist, 30.0))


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


func _pan(rel: Vector2) -> void:
	var h := maxf(get_viewport().get_visible_rect().size.y, 1.0)
	var k := 0.8 * dist / h
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	target += -right * rel.x * k + fwd * rel.y * k * 1.4
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.y, bounds.end.y)
	_lift_goal = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if contemplate:
		return
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			if _touches.is_empty():
				_ignore = blocker.is_valid() and blocker.call(st.position)
			_touches[st.index] = st.position
			if _touches.size() == 1:
				_press_pos = st.position
				_press_at = Time.get_ticks_msec() / 1000.0
				_moved = 0.0
				_multi = false
			else:
				_multi = true
		else:
			_touches.erase(st.index)
			if _touches.is_empty() and not _ignore and not _multi and _moved < TAP_MOVE and Time.get_ticks_msec() / 1000.0 - _press_at < TAP_TIME:
				tapped.emit(st.position)
		_pinch = 0.0
	elif e is InputEventScreenDrag:
		if _ignore:
			return
		var sd := e as InputEventScreenDrag
		_touches[sd.index] = sd.position
		if _touches.size() == 1:
			_moved = maxf(_moved, sd.position.distance_to(_press_pos))
			if _moved >= TAP_MOVE:
				_pan(sd.relative)
		elif _touches.size() >= 2:
			var pts: Array = _touches.values()
			var a: Vector2 = pts[0]
			var b: Vector2 = pts[1]
			var d := a.distance_to(b)
			var ang := (b - a).angle()
			if _pinch > 0.0 and d > 1.0:
				dist = clampf(dist * _pinch / d, DIST_MIN, dist_max)
				yaw -= wrapf(ang - _twist, -PI, PI)
			_pinch = d
			_twist = ang
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = maxf(DIST_MIN, dist * 0.9)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = minf(dist_max, dist * 1.1)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_ignore = blocker.is_valid() and blocker.call(mb.position)
				_press_pos = mb.position
				_press_at = Time.get_ticks_msec() / 1000.0
				_moved = 0.0
			elif _moved < TAP_MOVE and not _ignore:
				tapped.emit(mb.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _ignore:
				return
			_moved = maxf(_moved, mm.position.distance_to(_press_pos))
			if _moved >= TAP_MOVE:
				_pan(mm.relative)
		elif mm.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= mm.relative.x * 0.006
		else:
			hovered.emit(mm.position)
