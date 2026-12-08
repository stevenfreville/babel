class_name Fx
extends Node3D
## Particules : fumée des fours, braises, poussière dorée le jour, lucioles la nuit,
## poussière de chantier au sommet, bouffées des séismes.
## Chaque émetteur est un maillage fixe (un quad par particule) que la carte graphique anime seule
## (shaders/fx_particle.gdshaderinc) : rien n'est renvoyé au processeur à chaque image. Les
## CPUParticles3D d'avant étaient dessinées en grosses boules sur le Pixel (PowerVR, ANGLE).

## Un émetteur. `emitting` l'allume ou l'éteint (comme les particules de Godot).
class Emitter extends MeshInstance3D:
	var kind := ""
	var mat: ShaderMaterial
	var lit := true            ## faux quand sa teinte est transparente (lucioles le jour…)
	var emitting := true:
		set(v):
			emitting = v
			visible = emitting and lit


var all: Array[Emitter] = []
var kiln_fx := {}   ## position du four -> [fumée, braises]
var site_dust: Emitter
var rng := RandomNumberGenerator.new()
var _shader: Shader
var _shader_add: Shader
var _tints := {}    ## sorte -> teinte du moment (update)
var _bursts: Array = []   ## [émetteur, secondes depuis le départ]


## Démo : une cité figée.
func setup(city: City, tower: Tower) -> void:
	init_materials()
	set_kilns(city.kilns)
	add_brazier(city.brazier)
	set_site(tower)
	add_ambient(Vector3(0, 6, 0), Vector3(30, 6, 30))
	add_fireflies(city.bank_points)


func init_materials() -> void:
	_shader = load("res://shaders/fx_particle.gdshader")
	_shader_add = load("res://shaders/fx_particle_add.gdshader")
	rng.seed = 77


## Fumée et braises au-dessus de chaque four, `top` étant la hauteur de la cheminée.
## Peut être rappelé quand les fours changent : les fours déjà là gardent leur fumée,
## sinon elle sauterait à chaque bâtiment posé.
func set_kilns(kilns: Array[Vector3], top := 1.75) -> void:
	for k: Vector3 in kiln_fx.keys():
		if not kilns.has(k):
			for p: Emitter in kiln_fx[k]:
				_drop(p)
			kiln_fx.erase(k)
	for k in kilns:
		if kiln_fx.has(k):
			continue
		var chimney := k + Vector3(0, top + 0.1, 0)
		var s := _make({
			"kind": "smoke", "amount": 14, "life": 6.0, "size": 1.0, "pos": chimney + Vector3(0, 0.15, 0),
			"sphere": 0.15, "dir": Vector3.UP, "spread": 10.0, "vmin": 0.45, "vmax": 0.75,
			"gravity": Vector3(0.22, 0.06, 0.08), "smin": 1.2, "smax": 1.7, "from": 0.35, "to": 1.0,
			"ramp": _ramp([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)], [0.0, 0.2, 1.0]),
			"turn": 0.6,
		})
		var e := _make(_ember({"amount": 6, "life": 1.6, "size": 0.12, "pos": chimney, "sphere": 0.1}))
		kiln_fx[k] = [s, e]


func add_brazier(pos: Vector3) -> void:
	_make(_ember({"amount": 10, "life": 2.0, "size": 0.09, "pos": pos, "sphere": 0.2}))


## Poussière de chantier au sommet de la tour. Peut être rappelé quand la tour grandit.
func set_site(tower: Tower) -> void:
	var top_y := tower.top_y()
	var on := true
	if site_dust:
		on = site_dust.emitting
		_drop(site_dust)
	site_dust = _make({
		"kind": "smoke", "amount": 8, "life": 2.5, "size": 0.6, "pos": Vector3(0, top_y + 0.4, 0),
		"sphere": maxf(tower.radius_at(top_y) - 1.0, 0.4), "dir": Vector3.UP, "spread": 60.0,
		"vmin": 0.2, "vmax": 0.5, "gravity": Vector3(0.15, -0.05, 0), "from": 0.4, "to": 1.0,
		"ramp": _ramp([Color(1, 0.92, 0.8, 0), Color(1, 0.92, 0.8, 0.35), Color(1, 0.92, 0.8, 0)], [0.0, 0.3, 1.0]),
		"turn": 2.0, "turn_spawn": true,
	})
	site_dust.emitting = on


## Poussière dorée qui flotte dans la lumière du jour. Même densité quelle que soit la taille de la boîte.
func add_ambient(center: Vector3, extents: Vector3) -> void:
	_make({
		"kind": "dust", "add": true, "amount": clampi(int(extents.x * extents.z * 0.054), 12, 70),
		"life": 9.0, "size": 0.14, "pos": center, "box": extents, "dir": Vector3(1, 0.2, 0), "spread": 180.0,
		"vmin": 0.05, "vmax": 0.2, "gravity": Vector3(0.04, 0.02, 0),
		"ramp": _ramp([Color(1, 0.9, 0.6, 0), Color(1, 0.9, 0.6, 0.5), Color(1, 0.9, 0.6, 0)], [0.0, 0.5, 1.0]),
		"turn": TAU, "turn_spawn": true,
	})


## Lucioles le long du fleuve, la nuit.
func add_fireflies(points: PackedVector3Array) -> void:
	if points.is_empty():
		return
	var g := Color(1.6, 2.0, 0.6)
	_make({
		"kind": "fly", "add": true, "amount": 60, "life": 4.0, "size": 0.13, "pos": Vector3.ZERO,
		"points": points, "dir": Vector3(1, 0.3, 0), "spread": 180.0, "vmin": 0.1, "vmax": 0.35,
		"damping": 0.08,
		"ramp": _ramp([Color(g, 0), Color(g, 1), Color(g, 0.2), Color(g, 1), Color(g, 0)], [0.0, 0.2, 0.45, 0.7, 1.0]),
		"turn": TAU,
	})


## Nuage de poussière d'un séisme : une seule bouffée, puis le nœud disparaît.
func burst_dust(pos: Vector3, radius: float) -> void:
	var d := _make({
		"kind": "smoke", "amount": 60, "life": 4.0, "size": 2.2, "pos": pos + Vector3(0, 0.6, 0),
		"sphere": radius, "dir": Vector3.UP, "spread": 70.0, "vmin": 0.6, "vmax": 1.6,
		"gravity": Vector3(0.2, -0.15, 0.05), "damping": 0.45, "from": 0.5, "to": 1.4,
		"ramp": _ramp([Color(0.85, 0.74, 0.6, 0), Color(0.85, 0.74, 0.6, 0.7), Color(0.85, 0.74, 0.6, 0)], [0.0, 0.15, 1.0]),
	})
	d.mat.set_shader_parameter("clock", 0.0)
	d.mat.set_shader_parameter("spread_delay", 4.0 * (1.0 - 0.85))
	_bursts.append([d, 0.0])


## Test sur le téléphone (provisoire) : « fx_night » affiche les particules de nuit (lucioles,
## braises vives) en plein jour, dans le même fichier que les interrupteurs de kingdom_city.gd.
const DEBUG_FILE := "/sdcard/Android/data/app.calamity/files/debug.txt"
var _debug_t := 0.0
var _force_night := false


func _poll_debug() -> void:
	var txt := ""
	if FileAccess.file_exists(DEBUG_FILE):
		txt = FileAccess.get_file_as_string(DEBUG_FILE).strip_edges()
	var on := txt.split(" ", false).has("fx_night")
	if on != _force_night:
		_force_night = on
		print("[calamity] fx debug: fx_night ", on)


func _process(delta: float) -> void:
	if OS.get_name() == "Android":
		_debug_t += delta
		if _debug_t > 2.0:
			_debug_t = 0.0
			_poll_debug()
	for b: Array in _bursts.duplicate():
		b[1] += delta
		var d: Emitter = b[0]
		if b[1] > 5.0:
			_bursts.erase(b)
			_drop(d)
		else:
			d.mat.set_shader_parameter("clock", b[1])


func _drop(p: Emitter) -> void:
	all.erase(p)
	p.queue_free()


## Règle la teinte des particules selon l'heure (et cache celles qu'on ne voit pas).
func update(night: float, day: float) -> void:
	if _force_night:
		night = 1.0
		day = 0.0
	_tint("smoke", Color("#d9d0c4").lerp(Color("#4a4a5a"), night))
	_tint("ember", Color(1, 1, 1, 0.25 + 0.75 * night))
	_tint("dust", Color(1, 1, 1, day * 0.8))
	_tint("fly", Color(1, 1, 1, night))


func _tint(kind: String, c: Color) -> void:
	var old: Color = _tints.get(kind, Color(-1, -1, -1, -1))
	if old.is_equal_approx(c):
		return
	_tints[kind] = c
	for p in all:
		if p.kind == kind:
			_apply_tint(p, c)


func _apply_tint(p: Emitter, c: Color) -> void:
	p.mat.set_shader_parameter("tint", c)
	p.lit = c.a > 0.01
	p.visible = p.emitting and p.lit


func _ember(spec: Dictionary) -> Dictionary:
	var hot := Color(2.4, 1.1, 0.35)
	spec.merge({
		"kind": "ember", "add": true, "dir": Vector3.UP, "spread": 25.0, "vmin": 0.8, "vmax": 1.5,
		# Elles montent et s'éteignent : en retombant, elles se plantaient dans le dôme du four.
		"gravity": Vector3(0.3, 0.05, 0.1), "damping": 0.4,
		"ramp": _ramp([Color(hot, 1), Color(hot * 0.8, 0.8), Color(1.2, 0.3, 0.1, 0)], [0.0, 0.5, 1.0]),
		"turn": 1.0,
	})
	return spec


## Construit un émetteur : les points de départ (sphère, boîte ou liste de points), les vitesses
## dans un cône autour de `dir`, et les phases réparties sur la vie, comme des particules émises
## en continu.
func _make(spec: Dictionary) -> Emitter:
	var n: int = spec["amount"]
	var life: float = spec["life"]
	var dir: Vector3 = spec.get("dir", Vector3.UP)
	var spread: float = spec.get("spread", 0.0)
	var vmin: float = spec.get("vmin", 0.0)
	var vmax: float = spec.get("vmax", 0.0)
	var smin: float = spec.get("smin", 1.0)
	var smax: float = spec.get("smax", 1.0)
	var pts: PackedVector3Array = spec.get("points", PackedVector3Array())
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var custom := PackedFloat32Array()
	var idx := PackedInt32Array()
	var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var reach := 0.0
	for i in n:
		var p := Vector3.ZERO
		if spec.has("sphere"):
			p = _rand_dir() * float(spec["sphere"]) * pow(rng.randf(), 1.0 / 3.0)
		elif spec.has("box"):
			var e: Vector3 = spec["box"]
			p = Vector3(rng.randf_range(-e.x, e.x), rng.randf_range(-e.y, e.y), rng.randf_range(-e.z, e.z))
		elif not pts.is_empty():
			p = pts[rng.randi() % pts.size()]
		var v := _cone(dir, spread) * rng.randf_range(vmin, vmax)
		var phase := (i + rng.randf() * 0.5) / n
		var sc := rng.randf_range(smin, smax)
		reach = maxf(reach, p.length())
		for k in 4:
			verts.append(p)
			uvs.append(corners[k])
			uv2s.append(Vector2(sc, 0))
			custom.append_array(PackedFloat32Array([v.x, v.y, v.z, phase]))
		var b := i * 4
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)

	var mat := ShaderMaterial.new()
	mat.shader = _shader_add if spec.get("add", false) else _shader
	var g: Vector3 = spec.get("gravity", Vector3.ZERO)
	var size: float = spec["size"]
	mat.set_shader_parameter("lifetime", life)
	mat.set_shader_parameter("gravity", g)
	mat.set_shader_parameter("damping", spec.get("damping", 0.0))
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("scale_from", spec.get("from", 1.0))
	mat.set_shader_parameter("scale_to", spec.get("to", 1.0))
	mat.set_shader_parameter("turn", spec.get("turn", 0.0))
	mat.set_shader_parameter("turn_spawn", spec.get("turn_spawn", false))
	if spec.has("ramp"):
		var tex := GradientTexture1D.new()
		tex.gradient = spec["ramp"]
		tex.use_hdr = true
		tex.width = 64
		mat.set_shader_parameter("ramp", tex)

	var em := Emitter.new()
	em.kind = spec["kind"]
	em.mat = mat
	em.mesh = mesh
	em.material_override = mat
	em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	em.position = spec["pos"]
	# Les sommets ne portent que les points de départ : la boîte englobe tout le trajet.
	var r := reach + vmax * life + 0.5 * g.length() * life * life + size * maxf(smax, 1.0) * 2.0
	em.custom_aabb = AABB(Vector3(-r, -r, -r), Vector3(r, r, r) * 2.0)
	add_child(em)
	all.append(em)
	if _tints.has(em.kind):
		_apply_tint(em, _tints[em.kind])
	return em


func _rand_dir() -> Vector3:
	var z := rng.randf_range(-1.0, 1.0)
	var a := rng.randf() * TAU
	var s := sqrt(1.0 - z * z)
	return Vector3(s * cos(a), z, s * sin(a))


## Une direction au hasard à moins de `spread` degrés de `dir`.
func _cone(dir: Vector3, spread: float) -> Vector3:
	var d := dir.normalized()
	if spread <= 0.0:
		return d
	if spread >= 180.0:
		return _rand_dir()
	var side := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
	var a := deg_to_rad(spread) * sqrt(rng.randf())
	return d.rotated(side, a).rotated(d, rng.randf() * TAU)


func _ramp(colors: Array[Color], offsets: Array[float]) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	g.colors = PackedColorArray(colors)
	return g
