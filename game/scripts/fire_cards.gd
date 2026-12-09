class_name FireCards
extends Node3D
## La pluie de feu (docs/calamites.md, refonte des visuels). Les boules de feu sont des images générées sur
## fond noir (textures/vfx, shaders/fire_card.gdshader). Le reste est calculé (shaders/fire_proc.gdshader) :
## les langues des flammes, leur halo et leurs braises, l'éclat de chaque impact, ses étincelles, la trace
## brûlée au sol et sa fumée. Un ImmediateMesh par matière, refait à chaque image : quelques centaines de
## quads, un appel de dessin par matière. Les instants sont comptés depuis clear(), comme la scène de Strike.

const TEX := {
	"meteor_a": "res://textures/vfx/meteore-c.png",
	"meteor_b": "res://textures/vfx/meteore-a.png",
}
## Le centre de la boule sur chaque image (depuis le haut, de 0 à 1).
const BALL_Y := {"meteor_a": 0.87, "meteor_b": 0.9}
const TRAIL := 1.8     ## la traînée, plus longue que sur l'image (seule la queue s'étire : la boule reste ronde)

## Ce que dessine fire_proc.gdshader (COLOR.g).
const KIND_FLAME := 0
const KIND_HALO := 1
const KIND_BALL := 2
const KIND_SPARK := 3
const KIND_SCORCH := 4
const KIND_SMOKE := 5
const KIND_CRACK := 6
const KIND_ZAP := 7

const FLASH := 0.35         ## l'éclair de l'impact
const BALL_LIFE := 0.75     ## la boule qui enfle et part en fumée
const SPARK_LIFE := 1.2
const SMOKE_AT := 0.3
const SMOKE_LIFE := 3.2
const COOL := 4.0           ## les braises de la trace s'éteignent
const GRAVITY := Vector3(0, -9.0, 0)
const EMBERS := 7           ## les braises qui montent d'un feu

## Les poussières cuites dans Blender (dust) : planches six directions, shaders/sixway_puff.gdshader
## (tools/blender/vfx_sixway.py). Par planche : le fichier, et la part du début qu'on saute (les toutes
## premières images sont une galette plate).
const DUST_SHEETS := {
	"seisme": ["res://textures/vfx/poussiere-seisme-%s.png", 0.1],
	"sable": ["res://textures/vfx/volutes-sable-%s.png", 0.38],
}

## Les langues d'un feu : [décalage, largeur, hauteur] en part de sa largeur.
const TONGUES := [[0.0, 1.0, 1.2], [-0.24, 0.75, 0.8], [0.26, 0.7, 0.9]]

var ground_at := Callable()   ## la hauteur du sable : la trace s'y pose
var dim := 1.0                ## tout s'éteint à la fin de la frappe (Strike)
var wind := Vector3.ZERO      ## la fumée part avec le vent
var sun: DirectionalLight3D   ## la poussière cuite prend sa lumière du soleil (ou de la lune)
var dust_tint := Color(0.8, 0.7, 0.6)
var dust_amb := Color(0.45, 0.45, 0.5)
var dust_haze := Color(0.9, 0.8, 0.6, 0.0)   ## l'air chargé devant la poussière (a : sa part)
var _dust_mats := {}   ## planche -> ShaderMaterial
var _t := 0.0
var _items: Array[Dictionary] = []
var _batches := {}     ## clé -> [ImmediateMesh, MeshInstance3D, aspect (largeur / hauteur)]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for key: String in TEX:
		var tex: Texture2D = load(TEX[key])
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/fire_card.gdshader")
		mat.set_shader_parameter("tex", tex)
		mat.set_shader_parameter("gain", 1.15)
		mat.set_shader_parameter("cover", 0.45)
		mat.set_shader_parameter("ball_y", BALL_Y[key])
		mat.render_priority = 3
		_add_batch(key, mat, float(tex.get_width()) / tex.get_height())
	var proc := ShaderMaterial.new()
	proc.shader = load("res://shaders/fire_proc.gdshader")
	proc.render_priority = 2
	_add_batch("proc", proc, 1.0)
	for sheet: String in DUST_SHEETS:
		var path: String = DUST_SHEETS[sheet][0]
		if not ResourceLoader.exists(path % "a"):
			continue
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/sixway_puff.gdshader")
		mat.set_shader_parameter("sheet_a", load(path % "a"))
		mat.set_shader_parameter("sheet_b", load(path % "b"))
		mat.render_priority = 2
		_dust_mats[sheet] = mat
		_add_batch("sixway-" + sheet, mat, 1.0)


func _add_batch(key: String, mat: Material, aspect: float) -> void:
	var mesh := ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16384.0
	add_child(mi)
	_batches[key] = [mesh, mi, aspect]


## Tout s'efface, l'horloge repart de zéro.
func clear() -> void:
	_items.clear()
	_t = 0.0
	dim = 1.0
	for key: String in _batches:
		(_batches[key][0] as ImmediateMesh).clear_surfaces()


## Une boule de feu de `from` à `to`, lâchée à `at`, `dur` secondes de chute, `width` mètres de large.
func meteor(from: Vector3, to: Vector3, at: float, dur: float, width: float, big: bool, trail := TRAIL) -> void:
	_items.append({"kind": "meteor", "key": "meteor_a" if big else "meteor_b", "from": from, "to": to,
			"at": at, "dur": dur, "w": width, "seed": _rng.randf(), "trail": trail})


## Un toit visé qui rougeoit avant le coup, de `at` jusqu'à l'impact `until` : la lueur monte et bat de
## plus en plus vite (on voit où ça va tomber).
func warn(p: Vector3, at: float, until: float, width: float) -> void:
	_items.append({"kind": "warn", "p": p, "at": at, "until": until, "w": width, "seed": _rng.randf()})


## Un impact en `p`, `width` mètres : l'éclair, la boule qui enfle, les étincelles, la fumée ; `scorch` :
## au sol, la trace brûlée qui rougeoie (pas sur un toit).
func impact(p: Vector3, at: float, width: float, scorch := true) -> void:
	var sparks: Array[Vector3] = []
	for k in 16:
		var a := _rng.randf() * TAU
		var up := _rng.randf_range(0.35, 1.0)
		var dir := Vector3(cos(a) * (1.0 - up * 0.6), up, sin(a) * (1.0 - up * 0.6)).normalized()
		sparks.append(dir * _rng.randf_range(4.0, 10.0) * clampf(width / 4.5, 0.7, 1.3))
	var g := p.y
	if scorch and ground_at.is_valid():
		g = float(ground_at.call(p))
	_items.append({"kind": "impact", "p": p, "at": at, "w": width, "seed": _rng.randf(), "sparks": sparks,
			"scorch": scorch, "ground": g})


## Un feu sur un toit en `p`, de `at` à `until`, `width` mètres de large.
func flame(p: Vector3, at: float, until: float, width: float) -> void:
	var seeds := []
	for k in TONGUES.size() + EMBERS:
		seeds.append(_rng.randf())
	_items.append({"kind": "flame", "p": p, "at": at, "until": until, "w": width, "seed": _rng.randf(),
			"seeds": seeds})


## Une fissure qui s'ouvre le long de `points` (au sol), de `at` en `dur` secondes, `width` mètres au
## plus large. Elle reste ouverte jusqu'à la fin de la scène.
func crack(points: PackedVector3Array, at: float, dur: float, width: float) -> void:
	var lengths := PackedFloat32Array([0.0])
	for k in range(1, points.size()):
		lengths.append(lengths[k - 1] + points[k].distance_to(points[k - 1]))
	_items.append({"kind": "crack", "points": points, "lengths": lengths, "at": at, "dur": dur, "w": width,
			"seed": _rng.randf()})


## Une bouffée qui monte en `p`, `size` mètres : de la fumée, ou de la poussière (`dust`). `zap` : de la
## poussière claire que la foudre éclaire en blanc au début.
func puff(p: Vector3, at: float, size: float, dust := true, life := SMOKE_LIFE, zap := false) -> void:
	_items.append({"kind": "puff", "p": p, "at": at, "w": size, "dust": dust, "life": life, "seed": _rng.randf(),
			"zap": zap})


## Une bouffée de poussière cuite (Blender) posée au sol en `p` : elle jaillit, roule et s'étale sur
## `size` mètres en `life` secondes. `sheet` : la planche (DUST_SHEETS). Sans elle, une bouffée
## calculée la remplace.
func dust(p: Vector3, at: float, size: float, life := 2.6, sheet := "seisme") -> void:
	if not _dust_mats.has(sheet):
		puff(p, at, size * 0.55, true, life)
		return
	_items.append({"kind": "dust", "p": p, "at": at, "w": size, "life": life, "seed": _rng.randf(),
			"flip": 1.0 if _rng.randf() < 0.5 else 0.0, "sheet": sheet})


## L'éclat blanc de la foudre en `p`, `size` mètres, `life` secondes.
func zap(p: Vector3, at: float, size: float, life := 0.6) -> void:
	_items.append({"kind": "zap", "p": p, "at": at, "w": size, "life": life, "seed": _rng.randf()})


## Les feux et les impacts encore visibles : [position, force], pour la lumière sur les murs et le sable.
func lights() -> Array:
	var out := []
	for it in _items:
		var age: float = _t - it.at
		if age < 0.0:
			continue
		if it.kind == "flame" and _t < it.until:
			out.append([it.p + Vector3(0, 1.0, 0), _flame_on(it, age) * dim])
		elif it.kind == "impact":
			var s := maxf(1.5 * (1.0 - age / 0.5), 0.4 * (1.0 - age / COOL) if it.scorch else 0.0)
			if s > 0.0:
				out.append([Vector3(it.p.x, it.ground + 1.0, it.p.z), s * dim])
	return out


func _flame_on(it: Dictionary, age: float) -> float:
	return clampf(age / 0.6, 0.0, 1.0) * clampf((it.until - _t) / 0.8, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var right := cam.global_transform.basis.x
	right = Vector3(right.x, 0.0, right.z).normalized()
	var quads := {}
	# Le calcul est dessiné par couches, dans l'ordre : le sol, la fumée, puis ce qui brille.
	var layers := [[], [], [], []]
	var dusts: Array = []
	for it in _items:
		var age: float = _t - it.at
		if age < 0.0:
			continue
		match it.kind:
			"meteor":
				_draw_meteor(quads, it, age, eye)
			"impact":
				_draw_impact(layers, it, age, eye, right)
			"flame":
				if _t < it.until:
					_draw_flame(layers, it, age, eye, right)
			"crack":
				_draw_crack(layers, it, age)
			"warn":
				if _t < it.until:
					var s: float = age / (it.until - it.at)
					var beat := 0.75 + 0.25 * sin(_t * lerpf(9.0, 26.0, s) + it.seed * 6.0)
					_center(layers[2], it.p + Vector3(0, it.w * 0.2, 0), right, it.w * (1.6 + s * 0.8),
							_kc(KIND_HALO, (0.4 + 2.6 * s * s) * beat, it.seed, dim))
			"puff":
				if age < it.life:
					var q: float = age / it.life
					var sw: float = it.w * (0.7 + q * 1.0)
					var c: Vector3 = it.p + Vector3(0, it.w * q * 0.9, 0) + wind * q * 2.0
					_billboard(layers[1], c - Vector3(0, sw * 0.25, 0), right, sw, sw * 1.2,
							_kc(KIND_SMOKE, 1.0, it.seed, dim), Vector2(q, 2.0 if it.zap else (1.0 if it.dust else 0.0)))
			"dust":
				if age < it.life:
					dusts.append([it, age, eye.distance_squared_to(it.p)])
			"zap":
				if age < it.life:
					_billboard(layers[2], it.p - Vector3(0, it.w * 0.5, 0), right, it.w, it.w,
							_kc(KIND_ZAP, 1.0, it.seed, 1.0), Vector2(age / it.life, 0))
	quads["proc"] = layers[0] + layers[1] + layers[2] + layers[3]
	if not dusts.is_empty():
		_draw_dust(quads, dusts, right)
	for key: String in _batches:
		var mesh: ImmediateMesh = _batches[key][0]
		mesh.clear_surfaces()
		if not quads.has(key) or (quads[key] as Array).is_empty():
			continue
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Array in quads[key]:
			mesh.surface_set_color(v[2])
			mesh.surface_set_uv(v[1])
			mesh.surface_set_uv2(v[3])
			mesh.surface_add_vertex(v[0])
		mesh.surface_end()


## Les bouffées cuites, de la plus loin à la plus proche (elles se fondent l'une dans l'autre).
func _draw_dust(quads: Dictionary, dusts: Array, right: Vector3) -> void:
	dusts.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	for d: Array in dusts:
		var it: Dictionary = d[0]
		var q: float = d[1] / it.life
		var fade := smoothstep(0.0, 0.06, q) * (1.0 - smoothstep(0.8, 1.0, q)) * dim
		var skip: float = DUST_SHEETS[it.sheet][1]
		var key: String = "sixway-" + it.sheet
		if not quads.has(key):
			quads[key] = []
		_billboard(quads[key], it.p, right, it.w, it.w, Color(skip + (1.0 - skip) * q, it.flip, fade, 1.0))
	for sheet: String in _dust_mats:
		var mat: ShaderMaterial = _dust_mats[sheet]
		if sun:
			mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)
			mat.set_shader_parameter("sun_col", sun.light_color * sun.light_energy)
		mat.set_shader_parameter("tint", dust_tint)
		mat.set_shader_parameter("amb_col", dust_amb)
		mat.set_shader_parameter("haze_col", Color(dust_haze, 1.0))
		mat.set_shader_parameter("haze", dust_haze.a)


func _draw_meteor(quads: Dictionary, it: Dictionary, age: float, eye: Vector3) -> void:
	var aspect: float = _batches[it.key][2]
	var s: float = age / it.dur
	var fade := 1.0
	if s >= 1.0:
		# Au sol : la traînée s'éteint aussitôt.
		fade = 1.0 - (age - it.dur) / 0.18
		s = 1.0
		if fade <= 0.0:
			return
	var head: Vector3 = it.from.lerp(it.to, s)
	var back: Vector3 = (it.from - it.to).normalized()
	var w: float = it.w
	var natural := w / aspect
	var length := natural * float(it.trail)
	# La traînée sort de la masse : elle s'allonge pendant le premier tiers de la chute.
	var shown := clampf(s / 0.35, 0.05, 1.0)
	var bottom := head - back * (natural * (1.0 - float(BALL_Y[it.key])))
	var side := back.cross(eye - head).normalized() * w * 0.5
	var top := bottom + back * length * shown
	if not quads.has(it.key):
		quads[it.key] = []
	_quad(quads[it.key], bottom - side, bottom + side, top + side, top - side,
			Vector2(0, 1), Vector2(1, 1), Vector2(1, 1.0 - shown), Vector2(0, 1.0 - shown),
			Color(1, 0, it.seed, clampf(age / 0.15, 0.0, 1.0) * fade * dim), Vector2(it.trail, 0))


func _draw_impact(layers: Array, it: Dictionary, age: float, eye: Vector3, right: Vector3) -> void:
	var p: Vector3 = it.p
	var w: float = it.w
	var seed: float = it.seed
	# La trace au sol : posée dès l'impact, ses braises refroidissent.
	if it.scorch:
		var g := Vector3(p.x, float(it.ground) + 0.05, p.z)
		var r := w * 0.55 * (0.6 + 0.4 * clampf(age / 0.25, 0.0, 1.0))
		var x := Vector3(r, 0, 0)
		var z := Vector3(0, 0, r)
		_quad(layers[0], g - x - z, g + x - z, g + x + z, g - x + z,
				Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0),
				_kc(KIND_SCORCH, 1.0, seed, dim), Vector2(clampf(age / COOL, 0.0, 1.0), 0))
	# La fumée qui monte de l'impact et part avec le vent.
	var sa := age - SMOKE_AT
	if sa > 0.0 and sa < SMOKE_LIFE:
		var q := sa / SMOKE_LIFE
		var sw := w * (0.7 + q * 1.0)
		var c := p + Vector3(0, w * (0.1 + q * 1.1), 0) + wind * q * 2.5
		_billboard(layers[1], c, right, sw, sw * 1.5, _kc(KIND_SMOKE, 1.0, seed, dim), Vector2(q, 0))
	# L'éclair, puis la boule.
	if age < FLASH:
		var f := 1.0 - age / FLASH
		_center(layers[2], p + Vector3(0, w * 0.25, 0), right, w * (2.2 + age * 3.0), _kc(KIND_HALO, 3.0 * f * f, seed, dim))
	if age < BALL_LIFE:
		var q := age / BALL_LIFE
		_center(layers[2], p + Vector3(0, w * (0.22 + q * 0.2), 0), right, w * 0.85, _kc(KIND_BALL, 1.0, seed, dim), Vector2(q, 0))
	# Les étincelles : des traits qui jaillissent et retombent.
	if age < SPARK_LIFE:
		var f := 1.0 - age / SPARK_LIFE
		for v: Vector3 in it.sparks:
			var pos: Vector3 = p + Vector3(0, 0.3, 0) + v * age + GRAVITY * (0.5 * age * age)
			if pos.y < float(it.ground):
				continue
			var vel: Vector3 = v + GRAVITY * age
			_streak(layers[3], pos, vel.normalized(), clampf(vel.length() * 0.05, 0.15, 0.6), 0.09, eye,
					_kc(KIND_SPARK, 1.0, seed, f * dim))


func _draw_flame(layers: Array, it: Dictionary, age: float, eye: Vector3, right: Vector3) -> void:
	var on := _flame_on(it, age) * dim
	if on <= 0.0:
		return
	var w: float = it.w
	# Posé sur le bord du toit tourné vers la caméra, pour ne pas s'enfoncer dans les murs.
	var toward: Vector3 = eye - it.p
	toward = Vector3(toward.x, 0.0, toward.z).normalized()
	var base: Vector3 = it.p + toward * 1.1
	var seeds: Array = it.seeds
	_center(layers[2], base + Vector3(0, w * 0.45, 0), right, w * 2.6, _kc(KIND_HALO, on, it.seed, 1.0))
	# Les langues : elles naissent par le bas, chacune à son rythme ; le shader les fait lécher.
	for k in TONGUES.size():
		var tg: Array = TONGUES[k]
		var grow := clampf(on * 1.3 - k * 0.1, 0.0, 1.0)
		if grow <= 0.0:
			continue
		var tw: float = w * float(tg[1])
		var th: float = w * float(tg[2]) * grow
		var c: Vector3 = base + right * (w * float(tg[0])) + toward * (0.05 * k)
		_billboard(layers[2], c, right, tw, th, _kc(KIND_FLAME, 1.0, seeds[k], 1.0))
	# Les braises qui montent en tournoyant, et s'éteignent.
	for k in EMBERS:
		var period := 1.6 + float(seeds[TONGUES.size() + k]) * 0.8
		var ph := age / period + float(k) / EMBERS
		var u := fmod(ph, 1.0)
		var cycle := floorf(ph)
		var h := fmod(float(seeds[TONGUES.size() + k]) * 17.3 + cycle * 0.618, 1.0)
		var x := (h - 0.5) * w * 0.8 + sin(u * 5.0 + k) * 0.35 * u * w
		var pos := base + right * x + Vector3(0, w * (0.4 + u * 1.8), 0)
		var f := on * smoothstep(0.0, 0.1, u) * (1.0 - u)
		_streak(layers[3], pos, Vector3(0.15 * cos(u * 5.0 + k), 1.0, 0).normalized(), 0.16, 0.08, eye,
				_kc(KIND_SPARK, 0.8, 0.0, f))


func _draw_crack(layers: Array, it: Dictionary, age: float) -> void:
	var q := clampf(age / float(it.dur), 0.0, 1.0)
	var pts: PackedVector3Array = it.points
	var lens: PackedFloat32Array = it.lengths
	var total: float = lens[lens.size() - 1]
	if total <= 0.0:
		return
	var half: float = it.w * 0.5
	var col := _kc(KIND_CRACK, 1.0, it.seed, dim)
	for k in pts.size() - 1:
		var v0: float = lens[k] / total
		if v0 > q * 1.08 + 0.05:
			break
		var v1: float = lens[k + 1] / total
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var side := (b - a).cross(Vector3.UP).normalized() * half
		_quad(layers[0], a - side, a + side, b + side, b - side,
				Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1), col, Vector2(q, 0))


func _kc(kind: int, strength: float, seed: float, fade: float) -> Color:
	return Color(strength, (kind + 0.5) / 8.0, seed, fade)


## Une carte debout, face à la caméra autour de la verticale, posée par le milieu de son bas en `p`.
func _billboard(out: Array, p: Vector3, right: Vector3, w: float, h: float, c: Color, uv2 := Vector2.ZERO) -> void:
	var r := right * w * 0.5
	var up := Vector3(0, h, 0)
	_quad(out, p - r, p + r, p + r + up, p - r + up,
			Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), c, uv2)


## Une carte carrée de `size` mètres, face à la caméra autour de la verticale, centrée en `c`.
func _center(out: Array, c: Vector3, right: Vector3, size: float, col: Color, uv2 := Vector2.ZERO) -> void:
	_billboard(out, c - Vector3(0, size * 0.5, 0), right, size, size, col, uv2)


## Un trait de `length` mètres finissant en `head`, dans la direction `dir`, tourné vers la caméra.
func _streak(out: Array, head: Vector3, dir: Vector3, length: float, width: float, eye: Vector3, col: Color) -> void:
	var side := dir.cross(eye - head).normalized() * width * 0.5
	var tail := head - dir * length
	_quad(out, tail - side, tail + side, head + side, head - side,
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), col)


func _quad(out: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col: Color, uv2 := Vector2.ZERO) -> void:
	for v in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		out.append([v[0], v[1], col, uv2])
