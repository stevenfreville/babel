class_name CameraRig
extends Node3D
## Caméra de contemplation, vue de trois quarts autour de la tour.
## Un doigt : tourner (et incliner). Deux doigts : zoomer. Souris : glisser et molette.
## Sans contact pendant un moment, la caméra tourne doucement toute seule.

const DIST_MIN := 12.0
const DIST_MAX := 80.0
const PITCH_MIN := 0.3
const PITCH_MAX := 1.2

var target := Vector3(0, 8.0, 0)
var yaw := 0.3
var pitch := deg_to_rad(42.0)
var dist := 56.0
var auto_turn := true
var idle_delay := 8.0   ## secondes sans contact avant que la caméra tourne seule
var cam: Camera3D

var _touches := {}
var _pinch := 0.0
var _idle := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.5
	cam.far = 400.0
	add_child(cam)
	apply()


func _process(delta: float) -> void:
	_idle += delta
	if auto_turn and _idle > idle_delay:
		yaw += delta * 0.025
	apply()


func apply() -> void:
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	# De près, on regarde un peu plus bas pour garder la ville dans le cadre.
	var look := target - Vector3(0, remap(clampf(dist, DIST_MIN, 40.0), DIST_MIN, 40.0, 3.0, 0.0), 0)
	cam.position = look + dir * dist
	cam.look_at(look, Vector3.UP)


func _turn(rel: Vector2) -> void:
	var k := 0.006 * 720.0 / maxf(get_viewport().get_visible_rect().size.x, 1.0)
	yaw -= rel.x * k
	pitch = clampf(pitch + rel.y * k * 0.6, PITCH_MIN, PITCH_MAX)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			_touches[st.index] = st.position
		else:
			_touches.erase(st.index)
		_pinch = 0.0
		_idle = 0.0
	elif e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		_touches[sd.index] = sd.position
		_idle = 0.0
		if _touches.size() == 1:
			_turn(sd.relative)
		elif _touches.size() >= 2:
			var pts: Array = _touches.values()
			var d: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch > 0.0 and d > 1.0:
				dist = clampf(dist * _pinch / d, DIST_MIN, DIST_MAX)
			_pinch = d
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		var mb := e as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(DIST_MIN, dist * 0.9)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(DIST_MAX, dist * 1.1)
		_idle = 0.0
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		var mm := e as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_turn(mm.relative)
			_idle = 0.0
