class_name Fx
extends Node3D
## Particules : fumée des fours, braises, poussière dorée le jour, lucioles la nuit,
## poussière de chantier au sommet, bouffées des séismes, fontaines et gerbes d'étincelles des fêtes.
## Chaque émetteur est un maillage fixe (un quad par particule) que la carte graphique anime seule
## (shaders/fx_particle.gdshaderinc) : rien n'est renvoyé au processeur à chaque image. Les
## CPUParticles3D d'avant étaient dessinées en grosses boules sur le Pixel (PowerVR, ANGLE).

## Un émetteur. `emitting` l'allume ou l'éteint (comme les particules de Godot).
class Emitter extends MeshInstance3D:
	var kind := ""
	var mat: ShaderMaterial
	var gravity := Vector3.ZERO   ## celle de la recette, sans le vent
	var lit := true            ## faux quand sa teinte est transparente (lucioles le jour…)
	var emitting := true:
		set(v):
			emitting = v
			visible = emitting and lit


var all: Array[Emitter] = []
var kiln_fx := {}   ## position du four -> [fumée, braises]
var hurt_fx := {}   ## « x,y,z,très abîmé » -> le filet de fumée d'un bâtiment abîmé
var site_dust: Emitter
var rng := RandomNumberGenerator.new()
var _shader: Shader
var _shader_add: Shader
var _tints := {}    ## sorte -> teinte du moment (update)
var _bursts: Array = []   ## [émetteur, secondes depuis le départ (négatif : pas encore parti), fin]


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
func set_kilns(kilns: Array[Vector3], top := 1.15) -> void:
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


## Un filet de fumée grise au-dessus de chaque bâtiment abîmé, plus épais s'il est très abîmé :
## `spots` [{pos, heavy}] (KingdomView.hurt). Comme les fours, ceux qui restent gardent leur fumée.
func set_hurt(spots: Array) -> void:
	var want := {}
	for h: Dictionary in spots:
		var p: Vector3 = h["pos"]
		want["%.2f,%.2f,%.2f,%d" % [p.x, p.y, p.z, int(h["heavy"])]] = h
	for k: String in hurt_fx.keys():
		if not want.has(k):
			_drop(hurt_fx[k])
			hurt_fx.erase(k)
	for k: String in want:
		if hurt_fx.has(k):
			continue
		var heavy: bool = want[k]["heavy"]
		var grey := Color(0.5, 0.47, 0.45)
		hurt_fx[k] = _make({
			"kind": "smoke", "amount": 9 if heavy else 5, "life": 5.0, "size": 0.8, "pos": want[k]["pos"],
			"sphere": 0.2, "dir": Vector3.UP, "spread": 12.0, "vmin": 0.3, "vmax": 0.55,
			"gravity": Vector3(0.16, 0.05, 0.06), "smin": 0.9, "smax": 1.4, "from": 0.3, "to": 1.0,
			"ramp": _ramp([Color(grey, 0), Color(grey, 0.5 if heavy else 0.32), Color(grey, 0)], [0.0, 0.25, 1.0]),
			"turn": 0.6,
		})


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
	_burst(d, 0.0, 4.0 * (1.0 - 0.85), 5.0)


## Une bouffée unique faite d'une recette de `_make` (les frappes des calamités, strike.gd) : elle part
## dans `start` secondes, ses particules s'étalent sur `spread` secondes, elle disparaît à `end`.
func burst(spec: Dictionary, start: float, spread: float, end: float) -> Emitter:
	var e := _make(spec)
	_burst(e, start, spread, end)
	return e


## Un émetteur continu fait d'une recette de `_make`, qu'on retire avec `drop` (la pluie d'une crue).
func emitter(spec: Dictionary) -> Emitter:
	return _make(spec)


func drop(e: Emitter) -> void:
	if all.has(e):
		_drop(e)


## Joue un émetteur une seule fois : il part dans `start` secondes, ses particules s'étalent sur
## `spread` secondes, et il disparaît à `end` secondes.
## (Une horloge négative remettrait le shader en émission continue : avant son départ, l'émetteur est
## seulement caché.)
func _burst(e: Emitter, start: float, spread: float, end: float) -> void:
	e.mat.set_shader_parameter("clock", 0.0)
	e.mat.set_shader_parameter("spread_delay", spread)
	e.visible = start <= 0.0
	_bursts.append([e, -start, end])


## La fête d'un palier (rn_fete), le miroir des calamités : des fontaines d'étincelles s'allument sur
## les toits, puis des fusées partent du haut de la tour et éclatent en gerbes, l'une après l'autre. Une
## gerbe : un éclat en étoile, puis des traits de lumière qui partent en boule, freinent et retombent en
## scintillant. Rien n'est un rond flou (Steven, 2026-12-14 : « des espèces de lucioles »). Tout est joué
## par la carte graphique, avec les shaders des autres particules : rien de neuf à compiler au moment de
## la fête. La nuit, les étincelles s'ajoutent à la lumière ; le jour, elles sont peintes en couleurs
## franches (ajoutées au ciel clair, elles s'y perdraient). Rend la durée des gerbes, en secondes.
const FETE_GERBES := 5
const FETE_EVERY := 0.55   ## secondes entre deux fusées
const FETE_RISE := 0.7     ## secondes de montée d'une fusée
const FETE_ROOFS := 12     ## au plus tant de toits portent une fontaine

func fete(roofs: PackedVector3Array, top: Vector3, night: bool) -> float:
	Sound.play("fete")   # le tambour, le sistre et la corne ; les fontaines et les fusées ont leur son plus bas
	if not roofs.is_empty():
		# Dans une grande cité, un toit sur deux, sur trois… : les fontaines restent réparties.
		var spots := PackedVector3Array()
		for k in range(0, roofs.size(), ceili(float(roofs.size()) / FETE_ROOFS)):
			spots.append(roofs[k] + Vector3(0, -0.3, 0))
		fountains(spots, 16, 4.4, 1.0, night, 0.1)
	var colors: Array[Color] = [Color(2.8, 2.0, 0.8), Color(0.6, 2.4, 1.9), Color(2.9, 1.05, 0.4), Color(2.5, 2.3, 1.9)]
	if not night:
		colors = [Color(1.0, 0.5, 0.02), Color(0.0, 0.45, 0.42), Color(0.86, 0.16, 0.05), Color(0.1, 0.2, 0.62)]
	var from := top + Vector3(0, 0.6, 0)
	# Les gerbes éclatent haut dans le ciel, même quand la tour n'a pas encore d'étage : sinon elles
	# s'ouvrent devant les dunes, au ras des toits.
	var sky := maxf(top.y, 8.0)
	for k in FETE_GERBES:
		var goal := Vector3(rng.randf_range(-6.0, 6.0), sky + rng.randf_range(8.0, 13.0), rng.randf_range(-6.0, 6.0))
		gerbe(from, goal, colors[k % colors.size()], night, 0.5 + k * FETE_EVERY)
	return 0.5 + (FETE_GERBES - 1) * FETE_EVERY + FETE_RISE + 2.1


## Une fusée part de `from` dans `at` secondes, monte jusqu'à `goal` et y éclate en gerbe de couleur `c`.
## `scale` : la taille de la gerbe (1 : celles d'un palier, vues de loin ; plus petit de près, pour un étage).
func gerbe(from: Vector3, goal: Vector3, c: Color, night: bool, at: float, scale := 1.0) -> void:
	var speed := from.distance_to(goal) / FETE_RISE
	Sound.vary("fusee", -3.0 + linear_to_db(scale), 0.1, at)
	Sound.vary("eclat", -1.0 + linear_to_db(scale), 0.1, at + FETE_RISE)
	# La fusée : un trait qui monte jusqu'à la gerbe.
	var rocket := _make({
		"kind": "fete", "add": night, "shape": 1, "amount": 1, "life": FETE_RISE, "size": 0.2 * scale, "stretch": 0.1,
		"pos": from, "sphere": 0.0, "dir": goal - from, "vmin": speed, "vmax": speed,
		"ramp": _ramp([Color(c, 1), Color(c, 1)], [0.0, 1.0]),
	})
	_burst(rocket, at, 0.0, at + FETE_RISE)
	# L'éclat, à l'instant où elle éclate.
	var flash := c.lerp(Color(2.6, 2.4, 2.0) if night else Color(1, 1, 1), 0.6)
	var star := _make({
		"kind": "fete", "add": night, "shape": 2, "amount": 1, "life": 0.42, "size": 4.2 * scale, "pos": goal, "sphere": 0.0,
		"ramp": _ramp([Color(flash, 1), Color(flash, 1)], [0.0, 1.0]),
	})
	_burst(star, at + FETE_RISE, 0.0, at + FETE_RISE + 0.45)
	# La gerbe : une coque de traits rapides, et un cœur plus lent qui la remplit.
	var speeds := PackedFloat32Array()
	for i in 84:
		speeds.append((rng.randf_range(6.6, 8.4) if i < 60 else rng.randf_range(2.5, 4.5)) * scale)
	var sparks_out := _make({
		"kind": "fete", "add": night, "shape": 1, "amount": 84, "life": 2.1, "size": 0.2 * scale, "stretch": 0.11,
		"pos": goal, "sphere": 0.0, "dir": Vector3.UP, "spread": 180.0, "speeds": speeds, "damping": 1.7,
		"gravity": Vector3(0, -2.4 * scale, 0), "smin": 0.8, "smax": 1.2, "from": 1.0, "to": 0.55, "twinkle": 1.0,
		"ramp": _ramp([Color(c, 1), Color(c, 1), Color(c, 0)], [0.0, 0.8, 1.0]),
	})
	_burst(sparks_out, at + FETE_RISE, 0.04, at + FETE_RISE + 2.2)


## L'or des étincelles : il s'ajoute à la lumière la nuit, il est peint franc le jour.
static func gold(night: bool) -> Color:
	return Color(2.8, 1.9, 0.7) if night else Color(1.0, 0.62, 0.08)


## Des fontaines d'étincelles : de chaque point de `spots` jaillissent des traits dorés qui retombent, pendant
## `seconds` (les toits d'une fête de palier, le haut de la tour quand un étage est fini). `each` : étincelles
## par fontaine. `scale` : leur taille et leur hauteur. Elles partent dans `start` secondes.
func fountains(spots: PackedVector3Array, each: int, seconds: float, scale: float, night: bool, start := 0.0) -> void:
	if spots.is_empty():
		return
	Sound.play("fontaine" if seconds > 3.8 else "fontaine_courte", -2.0 + linear_to_db(scale), 1.0, start)
	var c := gold(night)
	var f := _make({
		"kind": "fete", "add": night, "shape": 1, "amount": spots.size() * each, "life": 0.9, "size": 0.13 * scale,
		"stretch": 0.075, "pos": Vector3.ZERO, "points": spots, "dir": Vector3.UP, "spread": 15.0,
		"vmin": 5.6 * scale, "vmax": 8.2 * scale, "gravity": Vector3(0, -9.5 * scale, 0), "damping": 0.3,
		"smin": 0.7, "smax": 1.2, "from": 1.0, "to": 0.55, "turn": TAU, "twinkle": 0.6, "loop": seconds,
		"ramp": _ramp([Color(c, 1), Color(c, 1), Color(c, 0)], [0.0, 0.8, 1.0]),
	})
	_burst(f, start, 0.0, start + seconds + 1.0)


## Une gerbe d'éclats dorés en `pos` : des traits qui jaillissent vers le haut et retombent (la dernière
## brique d'un chantier, la palme plantée sur le toit).
func sparks(pos: Vector3, amount: int, night: bool) -> void:
	Sound.vary("gerbe", -2.0 if amount > 40 else -6.0)
	var c := gold(night)
	var e := _make({
		"kind": "fete", "add": night, "shape": 1, "amount": amount, "life": 1.3, "size": 0.085, "stretch": 0.06,
		"pos": pos, "sphere": 0.2, "dir": Vector3.UP, "spread": 75.0, "vmin": 1.8, "vmax": 4.6,
		"gravity": Vector3(0, -4.2, 0), "damping": 0.7, "smin": 0.6, "smax": 1.3, "from": 1.0, "to": 0.5, "twinkle": 0.8,
		"ramp": _ramp([Color(c, 1), Color(c, 1), Color(c, 0)], [0.0, 0.75, 1.0]),
	})
	_burst(e, 0.0, 0.05, 1.5)


## Test sur le téléphone (provisoire) : « fx_night » affiche les particules de nuit (lucioles,
## braises vives) en plein jour, dans le même fichier que les interrupteurs de kingdom_city.gd.
const DEBUG_FILES := ["/sdcard/Android/data/app.calamity.dev/files/debug.txt",
	"/sdcard/Android/data/app.calamity/files/debug.txt"]
var _debug_t := 0.0
var _force_night := false


func _poll_debug() -> void:
	var txt := ""
	for p: String in DEBUG_FILES:
		if FileAccess.file_exists(p):
			txt = FileAccess.get_file_as_string(p).strip_edges()
			break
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
		if b[1] > b[2]:
			_bursts.erase(b)
			_drop(d)
		elif b[1] >= 0.0:
			d.visible = true
			d.mat.set_shader_parameter("clock", b[1])


## Le vent de la calamité qui approche (Front.wind, 0 à 1) : la fumée des fours se couche dans sa
## direction. `dir` : où il souffle, à plat.
var _wind := 0.0
var _wind_dir := Vector3.LEFT

func set_wind(w: float, dir: Vector3) -> void:
	if is_equal_approx(w, _wind) and dir.is_equal_approx(_wind_dir):
		return
	_wind = w
	_wind_dir = dir
	for p in all:
		if p.kind == "smoke":
			p.mat.set_shader_parameter("gravity", p.gravity + _wind_push(p.kind))


func _wind_push(kind: String) -> Vector3:
	return _wind_dir * _wind * 0.9 + Vector3.DOWN * _wind * 0.05 if kind == "smoke" else Vector3.ZERO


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
	# `speeds` : une vitesse par particule, à la place d'un tirage entre vmin et vmax (la coque et le cœur d'une gerbe).
	var speeds: PackedFloat32Array = spec.get("speeds", PackedFloat32Array())
	for sp in speeds:
		vmax = maxf(vmax, sp)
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
			# Dans l'ordre : la particule i part du point i (une traînée laissée le long d'un trajet).
			p = pts[mini(i * pts.size() / n, pts.size() - 1)] if spec.get("ordered", false) else pts[rng.randi() % pts.size()]
		var v := _cone(dir, spread) * (speeds[i] if i < speeds.size() else rng.randf_range(vmin, vmax))
		if spec.get("radial", false):
			# Vers l'extérieur, à plat, depuis le centre de l'émetteur (la vague de poussière d'un séisme).
			v = Vector3(p.x, 0, p.z).normalized() * rng.randf_range(vmin, vmax) + Vector3(0, spec.get("lift", 0.0), 0)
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
	mat.set_shader_parameter("gravity", g + _wind_push(spec.get("kind", "")))
	mat.set_shader_parameter("damping", spec.get("damping", 0.0))
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("scale_from", spec.get("from", 1.0))
	mat.set_shader_parameter("scale_to", spec.get("to", 1.0))
	mat.set_shader_parameter("turn", spec.get("turn", 0.0))
	mat.set_shader_parameter("turn_spawn", spec.get("turn_spawn", false))
	mat.set_shader_parameter("stretch", spec.get("stretch", 0.0))
	mat.set_shader_parameter("shape", spec.get("shape", 0))
	mat.set_shader_parameter("twinkle", spec.get("twinkle", 0.0))
	mat.set_shader_parameter("loop_for", spec.get("loop", 0.0))
	if spec.has("ramp"):
		var tex := GradientTexture1D.new()
		tex.gradient = spec["ramp"]
		tex.use_hdr = true
		tex.width = 64
		mat.set_shader_parameter("ramp", tex)

	var em := Emitter.new()
	em.kind = spec["kind"]
	em.mat = mat
	em.gravity = g
	em.mesh = mesh
	em.material_override = mat
	em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	em.position = spec["pos"]
	# Les sommets ne portent que les points de départ : la boîte englobe tout le trajet.
	var r := reach + vmax * life + 0.5 * (g.length() + (0.95 if em.kind == "smoke" else 0.0)) * life * life 			+ size * maxf(smax, 1.0) * 2.0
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
