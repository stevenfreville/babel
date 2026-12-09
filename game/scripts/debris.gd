class_name Debris
extends Node3D
## De vrais morceaux qui volent (Strike) : briques et planches en petites boîtes 3D, lancées d'un point,
## qui tournent, retombent, rebondissent un peu sur le sable, restent un moment puis s'y enfoncent. Assez
## gros pour se lire de la vue d'accueil (maquettes nuit-6-tour, jour-6-tour : le haut de la tour qui
## explose en briques et en planches). Un réservoir fixe de boîtes : rien n'est créé pendant la scène.

const POOL := 64
const GRAVITY := 14.0
const STAY := 1.6        ## secondes posé au sol avant de s'enfoncer
const SINK := 0.5

var ground_at := Callable()
var _pieces: Array[Dictionary] = []
var _brick: StandardMaterial3D
var _wood: StandardMaterial3D
var _next := 0


func _ready() -> void:
	_brick = _material(Color(0.64, 0.46, 0.34))
	_wood = _material(Color(0.5, 0.33, 0.2))
	var box := BoxMesh.new()
	for k in POOL:
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_pieces.append({"mi": mi, "on": false})


func _material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.1
	return m


## La nuit, la lune seule les laisse presque noirs (des confettis sombres sur le Pixel) : ils gardent une
## lueur propre, comme les murs de la cité. `night` de 0 (jour) à 1.
func set_night(night: float) -> void:
	for m in [_brick, _wood]:
		(m as StandardMaterial3D).emission_energy_multiplier = lerpf(0.1, 0.55, night)


## Lance `bricks` briques et `planks` planches de `p`, vers le haut et en couronne, à `speed` m/s.
func burst(p: Vector3, bricks: int, planks: int, speed: float, size := 1.0) -> void:
	for k in bricks + planks:
		var d := _pieces[_next]
		_next = (_next + 1) % POOL
		var plank := k >= bricks
		var mi: MeshInstance3D = d.mi
		mi.material_override = _wood if plank else _brick
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		d.on = true
		d.pos = p + out * randf_range(0.0, 0.6) * size
		d.vel = out * speed * randf_range(0.35, 1.0) + Vector3.UP * speed * randf_range(0.5, 1.1)
		d.spin = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(6.0, 14.0)
		d.rot = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
		d.dims = (Vector3(1.3, 0.1, 0.24) if plank else Vector3(0.5, 0.24, 0.26) * randf_range(0.8, 1.3)) * size
		d.age = 0.0
		d.rest = -1.0
		mi.visible = true


func clear() -> void:
	for d in _pieces:
		d.on = false
		(d.mi as MeshInstance3D).visible = false


func _process(delta: float) -> void:
	for d in _pieces:
		if not d.on:
			continue
		var mi: MeshInstance3D = d.mi
		d.age += delta
		var g := float(ground_at.call(d.pos)) if ground_at.is_valid() else 0.0
		var dims: Vector3 = d.dims
		var floor_y := g + dims.y * 0.5
		if d.rest < 0.0:
			d.vel += Vector3.DOWN * GRAVITY * delta
			d.pos += d.vel * delta
			d.rot = (d.rot as Basis).rotated((d.spin as Vector3).normalized(), (d.spin as Vector3).length() * delta).orthonormalized()
			if d.pos.y <= floor_y:
				d.pos.y = floor_y
				# Un petit rebond, puis il se couche.
				if absf(d.vel.y) > 3.0:
					d.vel = Vector3(d.vel.x * 0.4, -d.vel.y * 0.25, d.vel.z * 0.4)
					d.spin *= 0.4
				else:
					d.rest = d.age
		var sink := 0.0
		if d.rest >= 0.0:
			sink = clampf((d.age - d.rest - STAY) / SINK, 0.0, 1.0)
			if sink >= 1.0:
				d.on = false
				mi.visible = false
				continue
		mi.transform = Transform3D((d.rot as Basis) * Basis.from_scale(dims), d.pos - Vector3(0, dims.y * sink, 0))
