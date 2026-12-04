class_name Fx
extends Node3D
## Particules : fumée des fours, braises, poussière dorée le jour, lucioles la nuit,
## poussière de chantier au sommet. Particules CPU, les plus sûres sur les vieux téléphones.

var smoke_mat: StandardMaterial3D
var ember_mat: StandardMaterial3D
var dust_mat: StandardMaterial3D
var fly_mat: StandardMaterial3D
var all: Array[CPUParticles3D] = []


var kiln_fx: Array[CPUParticles3D] = []
var site_dust: CPUParticles3D


## Démo : une cité figée.
func setup(city: City, tower: Tower) -> void:
	init_materials()
	set_kilns(city.kilns)
	add_brazier(city.brazier)
	set_site(tower)
	add_ambient(Vector3(0, 6, 0), Vector3(30, 6, 30))
	add_fireflies(city.bank_points)


func init_materials() -> void:
	var soft := _soft_texture()
	smoke_mat = _material(soft, false)
	ember_mat = _material(soft, true)
	dust_mat = _material(soft, true)
	fly_mat = _material(soft, true)


## Fumée et braises au-dessus de chaque four. Peut être rappelé quand les fours changent.
func set_kilns(kilns: Array[Vector3]) -> void:
	for p in kiln_fx:
		all.erase(p)
		p.queue_free()
	kiln_fx.clear()
	for k in kilns:
		var top := k + Vector3(0, 1.75, 0)
		var s := _emitter(smoke_mat, 14, 6.0, 1.0, top)
		s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		s.emission_sphere_radius = 0.15
		s.direction = Vector3.UP
		s.spread = 10.0
		s.initial_velocity_min = 0.45
		s.initial_velocity_max = 0.75
		s.gravity = Vector3(0.22, 0.06, 0.08)
		s.scale_amount_min = 1.2
		s.scale_amount_max = 1.7
		s.scale_amount_curve = _curve(0.35, 1.0)
		s.color_ramp = _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)], [0.0, 0.2, 1.0])
		var e := _emitter(ember_mat, 8, 2.2, 0.09, top)
		_ember(e)
		kiln_fx.append(s)
		kiln_fx.append(e)


func add_brazier(pos: Vector3) -> void:
	var b := _emitter(ember_mat, 10, 2.0, 0.09, pos)
	_ember(b)


## Poussière de chantier au sommet de la tour. Peut être rappelé quand la tour grandit.
func set_site(tower: Tower) -> void:
	var top_y := tower.top_y()
	if site_dust == null:
		site_dust = _emitter(smoke_mat, 8, 2.5, 0.6, Vector3.ZERO)
		site_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		site_dust.direction = Vector3.UP
		site_dust.spread = 60.0
		site_dust.initial_velocity_min = 0.2
		site_dust.initial_velocity_max = 0.5
		site_dust.gravity = Vector3(0.15, -0.05, 0)
		site_dust.scale_amount_curve = _curve(0.4, 1.0)
		site_dust.color_ramp = _ramp([Color(1, 0.92, 0.8, 0), Color(1, 0.92, 0.8, 0.35), Color(1, 0.92, 0.8, 0)], [0.0, 0.3, 1.0])
	site_dust.position = Vector3(0, top_y + 0.4, 0)
	site_dust.emission_sphere_radius = maxf(tower.radius_at(top_y) - 1.0, 0.4)


## Poussière dorée qui flotte dans la lumière du jour.
func add_ambient(center: Vector3, extents: Vector3) -> void:
	var m := _emitter(dust_mat, 70, 9.0, 0.14, center)
	m.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	m.emission_box_extents = extents
	m.direction = Vector3(1, 0.2, 0)
	m.spread = 180.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.2
	m.gravity = Vector3(0.04, 0.02, 0)
	m.color_ramp = _ramp([Color(1, 0.9, 0.6, 0), Color(1, 0.9, 0.6, 0.5), Color(1, 0.9, 0.6, 0)], [0.0, 0.5, 1.0])


## Lucioles le long du fleuve, la nuit.
func add_fireflies(points: PackedVector3Array) -> void:
	var f := _emitter(fly_mat, 60, 4.0, 0.13, Vector3.ZERO)
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	f.emission_points = points
	f.direction = Vector3(1, 0.3, 0)
	f.spread = 180.0
	f.initial_velocity_min = 0.1
	f.initial_velocity_max = 0.35
	f.gravity = Vector3.ZERO
	f.damping_min = 0.05
	f.damping_max = 0.1
	var g := Color(1.6, 2.0, 0.6)
	f.color_ramp = _ramp([Color(g, 0), Color(g, 1), Color(g, 0.2), Color(g, 1), Color(g, 0)], [0.0, 0.2, 0.45, 0.7, 1.0])


## Nuage de poussière d'un séisme : une seule bouffée, puis le nœud disparaît.
func burst_dust(pos: Vector3, radius: float) -> void:
	var d := _emitter(smoke_mat, 60, 4.0, 2.2, pos + Vector3(0, 0.6, 0))
	d.one_shot = true
	d.preprocess = 0.0
	d.explosiveness = 0.85
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = radius
	d.direction = Vector3.UP
	d.spread = 70.0
	d.initial_velocity_min = 0.6
	d.initial_velocity_max = 1.6
	d.gravity = Vector3(0.2, -0.15, 0.05)
	d.damping_min = 0.3
	d.damping_max = 0.6
	d.scale_amount_curve = _curve(0.5, 1.4)
	d.color_ramp = _ramp([Color(0.85, 0.74, 0.6, 0), Color(0.85, 0.74, 0.6, 0.7), Color(0.85, 0.74, 0.6, 0)], [0.0, 0.15, 1.0])
	d.emitting = true
	get_tree().create_timer(5.0).timeout.connect(_drop.bind(d))


func _drop(p: CPUParticles3D) -> void:
	all.erase(p)
	p.queue_free()


## Règle la visibilité des particules selon l'heure.
func update(night: float, day: float) -> void:
	smoke_mat.albedo_color = Color("#d9d0c4").lerp(Color("#4a4a5a"), night)
	ember_mat.albedo_color = Color(1, 1, 1, 0.25 + 0.75 * night)
	dust_mat.albedo_color = Color(1, 1, 1, day * 0.8)
	fly_mat.albedo_color = Color(1, 1, 1, night)


func _ember(e: CPUParticles3D) -> void:
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	e.emission_sphere_radius = 0.2
	e.direction = Vector3.UP
	e.spread = 25.0
	e.initial_velocity_min = 0.8
	e.initial_velocity_max = 1.5
	e.gravity = Vector3(0.3, -0.3, 0.1)
	e.damping_min = 0.2
	e.damping_max = 0.4
	var hot := Color(2.4, 1.1, 0.35)
	e.color_ramp = _ramp([Color(hot, 1), Color(hot * 0.8, 0.8), Color(1.2, 0.3, 0.1, 0)], [0.0, 0.5, 1.0])


func _emitter(mat: StandardMaterial3D, amount: int, lifetime: float, size: float, pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	p.mesh = q
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.local_coords = false
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	all.append(p)
	return p


func _material(tex: Texture2D, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	return m


func _soft_texture() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


func _ramp(colors: Array[Color], offsets: Array[float]) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colors)
	return g


func _curve(from: float, to: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, from))
	c.add_point(Vector2(1, to))
	return c
