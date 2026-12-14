extends Node3D
## Trois fêtes d'essai, hors de game/ : a = lanternes de papier, b = pluie d'or, c = gerbes d'étincelles.
## Comme Fx : des maillages fixes que la carte graphique anime seule (pas de particules de Godot).

const FMT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

var rng := RandomNumberGenerator.new()
var mats: Array[ShaderMaterial] = []
var t := 0.0
var on := false
var _shaders := {}


func play(city, v: String, night: bool) -> void:
	rng.seed = 11
	var roofs := PackedVector3Array()
	for id in city.view.centers:
		roofs.append(city.view.centers[id] + Vector3(0, 2.0, 0))
	var top := Vector3(0, city.view.tower.top_y(), 0)
	match v:
		"a": _a(roofs, top, night)
		"b": _b(roofs, top, night)
		"c": _c(roofs, top, night)
	on = true


func _process(delta: float) -> void:
	if not on:
		return
	t += delta
	for m in mats:
		m.set_shader_parameter("clock", t)


# --- A : lanternes de papier --------------------------------------------------------------------

func _a(roofs: PackedVector3Array, top: Vector3, night: bool) -> void:
	var items := []
	var n := clampi(roofs.size() * 4, 24, 64)
	for i in n:
		var r := roofs[i % roofs.size()]
		items.append({"p": r + Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(-0.5, 0.2), rng.randf_range(-1.1, 1.1)),
			"seed": (i + rng.randf()) / n, "speed": rng.randf_range(1.5, 2.3), "sc": rng.randf_range(0.95, 1.4)})
	_emit(_lantern_mesh(items), LANTERN, {"start": 0.2, "spread_delay": 3.8, "lifetime": 9.0, "night": 1.0 if night else 0.0})
	# De la terrasse de la tour : une couronne de grandes lanternes.
	items = []
	for k in 10:
		var a := TAU * k / 10.0 + rng.randf() * 0.4
		items.append({"p": top + Vector3(cos(a), 0, sin(a)) * 1.1 + Vector3(0, 0.2, 0), "seed": (k * 7 % 10 + rng.randf()) / 10.0,
			"speed": rng.randf_range(1.6, 2.2), "sc": rng.randf_range(1.5, 1.9)})
	_emit(_lantern_mesh(items), LANTERN, {"start": 1.2, "spread_delay": 3.6, "lifetime": 8.5, "night": 1.0 if night else 0.0})


## Une lanterne : un fût à six pans, plus large aux deux tiers, coiffé d'un petit chapeau.
func _lantern_mesh(items: Array) -> Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var cols := PackedColorArray()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var rings := [[0.15, 0.0], [0.26, 0.36], [0.2, 0.6]]
	var cap := Vector3(0, 0.68, 0)
	for it: Dictionary in items:
		var ph := rng.randf()
		var tris := []
		for k in 6:
			var a0 := TAU * k / 6.0
			var a1 := TAU * (k + 1) / 6.0
			for s in 2:
				var lo: Array = rings[s]
				var hi: Array = rings[s + 1]
				var p00 := Vector3(cos(a0) * lo[0], lo[1], sin(a0) * lo[0])
				var p01 := Vector3(cos(a1) * lo[0], lo[1], sin(a1) * lo[0])
				var p10 := Vector3(cos(a0) * hi[0], hi[1], sin(a0) * hi[0])
				var p11 := Vector3(cos(a1) * hi[0], hi[1], sin(a1) * hi[0])
				tris.append([p00, p01, p11])
				tris.append([p00, p11, p10])
			var q0 := Vector3(cos(a0) * 0.2, 0.6, sin(a0) * 0.2)
			var q1 := Vector3(cos(a1) * 0.2, 0.6, sin(a1) * 0.2)
			tris.append([q0, q1, cap])
		for tri: Array in tris:
			var nrm: Vector3 = ((tri[1] - tri[0]) as Vector3).cross(tri[2] - tri[0]).normalized()
			var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
			if nrm.dot(Vector3(mid.x, 0.15, mid.z)) < 0.0:
				nrm = -nrm
			for p: Vector3 in tri:
				verts.append(p)
				normals.append(nrm)
				cols.append(Color(p.y / 0.68, 0, 0, 1))
				c0.append_array(PackedFloat32Array([it["p"].x, it["p"].y, it["p"].z, it["seed"]]))
				c1.append_array(PackedFloat32Array([it["speed"], it["sc"], ph, 0.0]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	return arrays


const LANTERN := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float clock = 0.0;
uniform float start = 0.0;
uniform float spread_delay = 0.0;
uniform float lifetime = 8.0;
uniform vec3 wind = vec3(0.4, 0.0, 0.2);
uniform float night = 0.0;
varying vec3 v_col;

void vertex() {
	vec3 spawn = CUSTOM0.xyz;
	float seed = CUSTOM0.w;
	float t = clock - start - seed * spread_delay;
	float age = t / lifetime;
	bool alive = age >= 0.0 && age <= 1.0;
	float tt = max(t, 0.0);
	float ph = CUSTOM1.z * 6.283;
	// Elle décolle doucement, puis monte à sa vitesse.
	float rise = CUSTOM1.x * (tt - 1.3 * (1.0 - exp(-tt / 1.3)));
	vec3 own = vec3(cos(ph * 5.0), 0.0, sin(ph * 5.0)) * 0.32;
	vec3 p = spawn + vec3(0.0, rise, 0.0) + (wind + own) * tt * (0.25 + 0.07 * tt);
	p.xz += vec2(sin(tt * 0.9 + ph), cos(tt * 0.7 + ph * 1.3)) * 0.24 * smoothstep(0.0, 2.0, tt);
	float s = alive ? CUSTOM1.y * smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(0.84, 1.0, age)) : 0.0;
	// Elle se balance et tourne lentement sur elle-même.
	float yaw = ph + tt * 0.35;
	float tz = 0.13 * sin(tt * 0.9 + ph + 1.2);
	float tx = 0.1 * cos(tt * 0.7 + ph * 1.3);
	mat3 ry = mat3(vec3(cos(yaw), 0.0, -sin(yaw)), vec3(0.0, 1.0, 0.0), vec3(sin(yaw), 0.0, cos(yaw)));
	mat3 rz = mat3(vec3(cos(tz), sin(tz), 0.0), vec3(-sin(tz), cos(tz), 0.0), vec3(0.0, 0.0, 1.0));
	mat3 rx = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, cos(tx), sin(tx)), vec3(0.0, -sin(tx), cos(tx)));
	mat3 r = rz * rx * ry;
	vec3 n = r * NORMAL;
	float h = COLOR.r;
	float warm = fract(CUSTOM1.z * 7.31);
	// Le jour : du papier éclairé par le soleil. La nuit : il luit de l'intérieur, plus clair près de la flamme.
	float sun = dot(n, normalize(vec3(-0.5, 0.55, 0.65)));
	vec3 paper = mix(vec3(1.0, 0.8, 0.42), mix(vec3(0.95, 0.47, 0.16), vec3(0.88, 0.3, 0.14), warm), smoothstep(0.0, 0.9, h));
	vec3 day = paper * (0.74 + 0.26 * sun);
	vec3 glow = mix(vec3(3.2, 2.0, 0.8), mix(vec3(1.9, 0.72, 0.18), vec3(1.7, 0.45, 0.14), warm), smoothstep(0.0, 0.85, h));
	glow *= (0.86 + 0.14 * sun) * (0.92 + 0.08 * sin(tt * 9.0 + ph * 3.0));
	v_col = mix(day, glow, night);
	VERTEX = p + r * (VERTEX * s);
	NORMAL = n;
}

void fragment() {
	ALBEDO = v_col;
}
"""


# --- B : pluie d'or -----------------------------------------------------------------------------

func _b(roofs: PackedVector3Array, top: Vector3, night: bool) -> void:
	var gold := Color(1.0, 0.74, 0.2)
	var pal: Array[Color] = [gold, gold, Color(0.1, 0.22, 0.62), Color(0.1, 0.58, 0.56), Color(1.0, 0.95, 0.82)]
	var nf := 1.0 if night else 0.0
	# Quatre salves partent du haut de la tour, puis retombent sur la cité en tournoyant.
	for k in 5:
		var items := []
		var az := TAU * (k * 2 % 5) / 5.0 + 0.6
		var aim := Vector3(cos(az) * 0.62, 1.0, sin(az) * 0.62)
		for i in 72:
			var c := pal[rng.randi() % pal.size()]
			items.append({"p": _rand_dir() * 0.2, "v": _cone(aim, 30.0) * rng.randf_range(8.0, 17.0), "seed": rng.randf(),
				"sc": rng.randf_range(0.75, 1.3), "col": Color(c.r, c.g, c.b, 1.0 if c == gold else 0.45)})
		_emit(_quads(items), FLAKE, {"start": 0.3 + k * 0.7, "spread_delay": 0.14, "lifetime": 7.0, "damping": 1.25,
			"fall": Vector3(0.55, -2.0, 0.28), "size": 0.46, "night": nf}, top + Vector3(0, 0.6, 0))
	# Chaque toit en lance une poignée.
	if not roofs.is_empty():
		var items := []
		var n := clampi(roofs.size() * 8, 30, 140)
		for i in n:
			var c := pal[rng.randi() % pal.size()]
			var r := roofs[i % roofs.size()]
			items.append({"p": r + Vector3(rng.randf_range(-0.6, 0.6), -0.3, rng.randf_range(-0.6, 0.6)),
				"v": _cone(Vector3.UP, 34.0) * rng.randf_range(5.5, 9.5), "seed": (i / roofs.size() + rng.randf() * 0.3) / (n / roofs.size()),
				"sc": rng.randf_range(0.7, 1.2), "col": Color(c.r, c.g, c.b, 1.0 if c == gold else 0.45)})
		_emit(_quads(items), FLAKE, {"start": 0.0, "spread_delay": 3.4, "lifetime": 4.6, "damping": 2.0,
			"fall": Vector3(0.4, -1.6, 0.2), "size": 0.42, "night": nf})


const FLAKE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float clock = 0.0;
uniform float start = 0.0;
uniform float spread_delay = 0.0;
uniform float lifetime = 6.0;
uniform float damping = 1.6;
uniform vec3 fall = vec3(0.5, -1.8, 0.25);   // sa vitesse une fois freinée
uniform float size = 0.3;
uniform float night = 0.0;
varying vec3 v_col;

void vertex() {
	vec3 vel = CUSTOM0.xyz;
	float seed = CUSTOM0.w;
	float t = clock - start - seed * spread_delay;
	float age = t / lifetime;
	bool alive = age >= 0.0 && age <= 1.0;
	float tt = clamp(t, 0.0, lifetime);
	float drag = (1.0 - exp(-damping * tt)) / damping;
	float ph = fract(seed * 91.7) * 6.283;
	vec3 local = VERTEX + vel * drag + fall * (tt - drag);
	local.xz += vec2(sin(tt * 2.3 + ph), cos(tt * 1.9 + ph * 1.7)) * 0.3 * smoothstep(0.3, 1.5, tt);
	vec3 world = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	float landed = step(world.y, 0.06);
	world.y = max(world.y, 0.06);
	float s = alive ? size * UV2.x * smoothstep(0.0, 0.03, age) * (1.0 - smoothstep(0.86, 1.0, age)) : 0.0;
	// Elle tournoie : le quad pivote et s'écrase sur un axe, comme une feuille qui se retourne.
	float spin = ph + tt * (1.5 + 3.0 * fract(seed * 17.3));
	float flip = mix(cos(tt * (5.0 + 6.0 * fract(seed * 53.1)) + ph * 2.0), 1.0, landed);
	vec2 c = (UV - 0.5) * vec2(1.0, 0.6) * s;
	c.y *= flip;
	c = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * c;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
	VERTEX = vec3(c, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	// Face au regard, elle accroche la lumière ; de dos, elle est plus sombre.
	float face = abs(flip);
	float glint = smoothstep(0.82, 1.0, face) * CUSTOM1.a;
	vec3 col = CUSTOM1.rgb * mix(0.5, 1.0, face) * (flip > 0.0 ? 1.0 : 0.78) + glint * vec3(1.0, 0.93, 0.7) * 0.55;
	v_col = (col + glint * vec3(1.0, 0.9, 0.6) * night) * mix(1.0, 1.3, night);
}

void fragment() {
	ALBEDO = v_col;
}
"""


# --- C : gerbes d'étincelles --------------------------------------------------------------------

func _c(roofs: PackedVector3Array, top: Vector3, night: bool) -> void:
	var colors: Array[Color] = [Color(2.8, 2.0, 0.8), Color(0.6, 2.4, 1.9), Color(2.9, 1.05, 0.4), Color(2.5, 2.3, 1.9)]
	if not night:
		colors = [Color(1.0, 0.5, 0.02), Color(0.0, 0.45, 0.42), Color(0.86, 0.16, 0.05), Color(0.1, 0.2, 0.62)]
	var spark := SPARK.replace("BLEND", "blend_add" if night else "blend_mix")
	var star := STAR.replace("BLEND", "blend_add" if night else "blend_mix")
	var from := top + Vector3(0, 0.6, 0)
	var sky := maxf(top.y, 8.0)
	for k in 5:
		var at := 0.5 + k * 0.55
		var c := colors[k % colors.size()]
		var goal := Vector3(rng.randf_range(-6.0, 6.0), sky + rng.randf_range(8.0, 13.0), rng.randf_range(-6.0, 6.0))
		var rise := 0.7
		# La fusée : un trait qui monte.
		_emit(_quads([{"p": Vector3.ZERO, "v": (goal - from) / rise, "seed": 0.0, "sc": 1.0, "col": c}]), spark,
			{"start": at, "lifetime": rise, "size": 0.2, "stretch": 0.1, "fade": 0.0}, from)
		# L'éclat au moment où elle éclate : une étoile à quatre branches.
		_emit(_quads([{"p": Vector3.ZERO, "v": Vector3.ZERO, "seed": 0.0, "sc": 1.0, "col": Color(c.r, c.g, c.b).lerp(Color(2.6, 2.4, 2.0) if night else Color(1, 1, 1), 0.6)}]), star,
			{"start": at + rise, "lifetime": 0.42, "size": 4.2}, goal)
		# La gerbe : des traits qui partent en boule, freinent, puis retombent en scintillant.
		var items := []
		for i in 84:
			var inner := i >= 60
			items.append({"p": Vector3.ZERO, "v": _rand_dir() * (rng.randf_range(2.5, 4.5) if inner else rng.randf_range(6.6, 8.4)),
				"seed": rng.randf(), "sc": rng.randf_range(0.8, 1.2), "col": c})
		_emit(_quads(items), spark, {"start": at + rise, "spread_delay": 0.04, "lifetime": 2.1, "damping": 1.7,
			"gravity": Vector3(0, -2.4, 0), "size": 0.2, "stretch": 0.11, "fade": 1.0}, goal)
	# Sur les toits : des fontaines d'étincelles.
	if not roofs.is_empty():
		var items := []
		var gold := Color(2.8, 1.9, 0.7) if night else Color(1.0, 0.62, 0.08)
		for j in mini(roofs.size(), 12):
			for i in 16:
				items.append({"p": roofs[j] + Vector3(0, -0.3, 0), "v": _cone(Vector3.UP, 15.0) * rng.randf_range(5.6, 8.2),
					"seed": rng.randf(), "sc": rng.randf_range(0.7, 1.2), "col": gold})
		_emit(_quads(items), spark, {"start": 0.1, "lifetime": 0.9, "loop_for": 4.4, "damping": 0.3,
			"gravity": Vector3(0, -9.5, 0), "size": 0.13, "stretch": 0.075, "fade": 0.6})


const SPARK := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, BLEND, shadows_disabled;
uniform float clock = 0.0;
uniform float start = 0.0;
uniform float spread_delay = 0.0;
uniform float lifetime = 2.0;
uniform float loop_for = 0.0;      // > 0 : une fontaine, qui recommence pendant tant de secondes
uniform float damping = 0.0;
uniform vec3 gravity = vec3(0.0);
uniform float size = 0.1;          // épaisseur du trait
uniform float stretch = 0.06;      // longueur du trait, en secondes de trajet
uniform float fade = 1.0;          // 1 : il s'éteint en scintillant
varying vec4 v_col;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	vec3 vel = CUSTOM0.xyz;
	float seed = CUSTOM0.w;
	float t = clock - start;
	float age;
	bool alive;
	if (loop_for > 0.0) {
		float k = t / lifetime - seed;
		float cyc = floor(k);
		age = fract(k);
		alive = k >= 0.0 && (cyc + seed) * lifetime < loop_for;
		float a = (hash(cyc + seed * 91.7) - 0.5) * 6.283;
		vel.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * vel.xz;
	} else {
		age = (t - seed * spread_delay) / lifetime;
		alive = age >= 0.0 && age <= 1.0;
	}
	float tt = clamp(age, 0.0, 1.0) * lifetime;
	float drag = damping > 0.0 ? (1.0 - exp(-damping * tt)) / damping : tt;
	vec3 local = VERTEX + vel * drag + 0.5 * gravity * tt * tt;
	vec3 now = vel * exp(-damping * tt) + gravity * tt;
	vec3 world = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	vec2 sv = (VIEW_MATRIX * vec4(now, 0.0)).xy;
	float l = length(sv);
	vec2 along = l > 1e-4 ? sv / l : vec2(0.0, 1.0);
	float w = alive ? size * UV2.x * (1.0 - 0.45 * age) : 0.0;
	float len = w * 1.4 + l * stretch;
	vec2 c = vec2(-along.y, along.x) * (UV.x - 0.5) * w + along * (UV.y - 1.0) * (alive ? len : 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
	VERTEX = vec3(c, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	float twinkle = mix(1.0, step(0.4, fract(tt * 13.0 + seed * 7.0)), fade * smoothstep(0.55, 0.75, age));
	float out_a = 1.0 - smoothstep(0.8, 1.0, age) * step(0.01, fade + loop_for);
	v_col = vec4(CUSTOM1.rgb, twinkle * out_a);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.45, 1.0, x);
	float tail = UV.y * UV.y;
	ALBEDO = v_col.rgb;
	ALPHA = v_col.a * core * tail;
}
"""

const STAR := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, BLEND, shadows_disabled;
uniform float clock = 0.0;
uniform float start = 0.0;
uniform float lifetime = 0.4;
uniform float size = 4.0;
varying vec4 v_col;

void vertex() {
	float age = (clock - start) / lifetime;
	bool alive = age >= 0.0 && age <= 1.0;
	float s = alive ? size * sin(clamp(age, 0.0, 1.0) * 3.1416) : 0.0;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
	VERTEX = vec3((UV - 0.5) * s, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	v_col = vec4(CUSTOM1.rgb, 1.0);
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float d = pow(p.x, 0.5) + pow(p.y, 0.5);
	ALBEDO = v_col.rgb;
	ALPHA = v_col.a * (1.0 - smoothstep(0.86, 1.0, d));
}
"""


# --- Outils -------------------------------------------------------------------------------------

## Un quad par particule : VERTEX le point de départ, CUSTOM0 la vitesse et la graine, CUSTOM1 la couleur.
func _quads(items: Array) -> Array:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var idx := PackedInt32Array()
	var corners := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	var i := 0
	for it: Dictionary in items:
		var v: Vector3 = it["v"]
		var col: Color = it["col"]
		for k in 4:
			verts.append(it["p"])
			uvs.append(corners[k])
			uv2s.append(Vector2(it["sc"], 0))
			c0.append_array(PackedFloat32Array([v.x, v.y, v.z, it["seed"]]))
			c1.append_array(PackedFloat32Array([col.r, col.g, col.b, col.a]))
		var b := i * 4
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
		i += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = c1
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


func _emit(arrays: Array, code: String, params: Dictionary, pos := Vector3.ZERO) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, FMT)
	if not _shaders.has(code):
		var sh := Shader.new()
		sh.code = code
		_shaders[code] = sh
	var mat := ShaderMaterial.new()
	mat.shader = _shaders[code]
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	mat.set_shader_parameter("clock", 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.custom_aabb = AABB(Vector3(-80, -80, -80), Vector3(160, 160, 160))
	add_child(mi)
	mats.append(mat)


func _rand_dir() -> Vector3:
	var z := rng.randf_range(-1.0, 1.0)
	var a := rng.randf() * TAU
	var s := sqrt(1.0 - z * z)
	return Vector3(s * cos(a), z, s * sin(a))


func _cone(dir: Vector3, spread: float) -> Vector3:
	var d := dir.normalized()
	var side := d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
	var a := deg_to_rad(spread) * sqrt(rng.randf())
	return d.rotated(side, a).rotated(d, rng.randf() * TAU)
