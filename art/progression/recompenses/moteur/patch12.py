import shutil,re
S={'shaders/city.gdshader':'shaders/city.gdshader.orig','scripts/kingdom/kingdom_view.gd':'kv.orig','scripts/kingdom/rampart.gd':'ra.orig','scripts/models.gd':'mo.orig','scripts/desert.gd':'de.orig','scripts/day_cycle.gd':'dc.orig','scripts/kingdom/town_ground.gd':'tg.orig','scripts/desert_decor.gd':'dd.orig','scripts/kingdom/kingdom_city.gd':'kc.orig'}
T={k:open(v,encoding='utf-8').read() for k,v in S.items()}
def r(f,a,b,n=1):
    assert T[f].count(a)>=1,(f,a[:60]); T[f]=T[f].replace(a,b,n)
PRE='const Et = preload("res://scripts/kingdom/etapes.gd")\n'
# shader
f='shaders/city.gdshader'
r(f,'varying vec3 v_albedo;','''uniform float et_on = 0.0;
uniform float g_in = 0.0;
uniform float g_out = 0.0;
uniform float g_reach = 0.0;
uniform float g_bank = 0.0;
uniform float g_far = 0.0;
uniform float arid = 0.0;
uniform float g_fresh = 0.0;
uniform float g_wall = 20.0;
uniform vec4 riv_p = vec4(0.0);
uniform vec2 riv_n = vec2(0.0);
uniform vec4 riv_w = vec4(0.0);

varying vec3 v_albedo;''')
r(f,'// Le pavage d\'une rue','''float riv_off(vec2 g) {
	vec2 q = g - riv_p.xy;
	float u = dot(q, riv_p.zw);
	return abs(dot(q, riv_n) - riv_w.x * sin(u * riv_w.y + riv_w.z) + riv_w.w * u * u);
}

// Les craquelures : la distance au bord d'une cellule de Voronoi.
float crackle(vec2 g) {
	vec2 i = floor(g);
	vec2 f = fract(g);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 o = vec2(sand_hash(i + c), sand_hash(i + c + 17.3));
			float d = length(c + 0.15 + o * 0.7 - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

vec2 turned(vec2 g, float a) {
	return vec2(g.x * cos(a) - g.y * sin(a), g.x * sin(a) + g.y * cos(a));
}
float soft_noise(vec2 g) {
	vec2 q = g + 1.6 * vec2(sand_noise(turned(g, 0.7) * 0.55), sand_noise(turned(g, 1.9) * 0.55 + 9.0));
	return sand_noise(turned(q, 0.5) * 0.16 + 4.0) * 0.46 + sand_noise(turned(q, 1.4) * 0.4 + 1.7) * 0.3
			+ sand_noise(turned(g, 2.3) * 1.1) * 0.14 + sand_noise(turned(g, 0.9) * 3.1) * 0.1;
}

// x : la part d'herbe ; y : sa teinte (0 sèche, 1 fraîche).
vec2 herb(vec2 g) {
	float d = length(g);
	float off = riv_off(g);
	float ins = 1.0 - smoothstep(g_wall - 0.7, g_wall - 0.1, d);
	float near = (1.0 - ins) * (1.0 - smoothstep(g_wall + g_reach * 0.6, g_wall + g_reach * 1.3 + 2.0, d));
	float bank = g_bank > 0.0 ? 1.0 - smoothstep(4.6 + g_bank * 0.35, 4.8 + g_bank, off) : 0.0;
	float cov = max(ins * g_in, max(near * g_out, max(bank * 0.96, (1.0 - ins) * g_far)));
	float n1 = soft_noise(g);
	float t = 1.0 - cov * 1.08;
	float m = smoothstep(t - 0.07, t + 0.09, n1 * 0.72 + 0.2);
	if (cov > 0.985) { m = 1.0; }
	if (cov < 0.02) { m = 0.0; }
	return vec2(m, sand_noise(g * 0.09 + 11.0) * 0.6 + sand_noise(g * 0.33) * 0.4);
}

// Le pavage d'une rue''')
r(f,'''		float flat_k = 0.0;''','''		float flat_k = 0.0;
		if (et_on > 0.0) {
			float wear2 = trail_k > 0.0 ? texture(trail_map, (v_ground - trail_rect.xy) * trail_rect.zw).r : 0.0;
			if (arid > 0.0) {
				float lum0 = dot(ALBEDO, vec3(0.3, 0.55, 0.15));
				ALBEDO = mix(ALBEDO, vec3(lum0) * vec3(1.02, 0.93, 0.83), arid * 0.62);
				float w0 = fwidth(v_ground.x) + fwidth(v_ground.y);
				float cr = crackle(v_ground * 0.75 + 0.35 * vec2(sand_noise(v_ground * 0.9), sand_noise(v_ground * 0.9 + 5.0)));
				float lined = (1.0 - smoothstep(0.03, 0.1 + w0, cr)) * (1.0 - smoothstep(0.15, 0.7, w0));
				float zone = smoothstep(0.3, 0.55, sand_noise(v_ground * 0.06 + 2.0) * 0.6 + sand_noise(v_ground * 0.2) * 0.4);
				ALBEDO *= 1.0 - lined * zone * (1.0 - wear2 * 0.8) * 0.42 * arid;
			}
			vec2 hb = herb(v_ground);
			float gm = hb.x * (1.0 - smoothstep(0.3, 0.62, wear2));
			vec3 dry = to_linear(vec3(0.83, 0.77, 0.56));
			vec3 lush = to_linear(mix(vec3(0.77, 0.76, 0.56), vec3(0.69, 0.768, 0.545), g_fresh));
			float tuft = sand_noise(v_ground * 5.0) * 0.6 + sand_noise(v_ground * 11.0) * 0.4;
			float fd = 1.0 - smoothstep(0.1, 0.5, fwidth(v_ground.x) + fwidth(v_ground.y));
			vec3 gr = mix(dry, lush, clamp(g_fresh * 1.1 + hb.y * 0.7 - 0.25, 0.0, 1.0));
			gr *= 0.9 + hb.y * 0.2 + (tuft - 0.5) * 0.26 * fd;
			ALBEDO = mix(ALBEDO, gr, gm);
		}''')
# view
f='scripts/kingdom/kingdom_view.gd'
r(f,'const CELL := KingdomMap.CELL\n','const CELL := KingdomMap.CELL\n'+PRE)
r(f,'	var emb := int(d.get("embellish", 0))','''	var et := int(d.get("etape", -1))
	if et != Et.n:
		Et.n = et
		_shown_ground = ""
		_shown_town = ""
		_shown_sand = ""
		_shown_floors = -1
		Models.bands_for = Et.age() if et >= 0 else -1
	var emb := int(d.get("embellish", 0))''')
r(f,'''	_decor = DesertDecor.make(island, map, mat, _palm_feet, _decor_free)
	add_child(_decor)''','''	_decor = Node3D.new()
	add_child(_decor)
	if Et.n < 0 or Et.n <= 1:
		_decor.add_child(DesertDecor.make(island, map, mat, _palm_feet, _decor_free))
	_decor.add_child(Et.make(self))
	rebuilt.emit()''')
r(f,'	sand_mat.set_shader_parameter("ripple_clear", built_r + 1.0)','	Et.sand(sand_mat, map)\n	sand_mat.set_shader_parameter("ripple_clear", built_r + 1.0)')
r(f,'''		_water.material_override = water_mat
		_deco = Node3D.new()''','''		_water.material_override = water_mat
		_water.visible = Et.n != 0
		_deco = Node3D.new()''')
r(f,'''	var desert_spots: Array[Vector3] = _desert_palm_spots(rng) if DESERT else []''','''	var desert_spots: Array[Vector3] = _desert_palm_spots(rng) if DESERT else []
	if Et.n >= 0:
		desert_spots.clear()''')
# le pavage : terre, dalles de cuivre, lapis, or
r(f,'''	sand_mat.set_shader_parameter("pave_k", pave)''','''	if Et.n >= 0:
		pave = [0.0, 2.0, 3.0, 4.0][Et.age()]
	sand_mat.set_shader_parameter("pave_k", pave)''')
r(f,'''	var marble := embellish >= EMB_MARBLE''','''	var marble := embellish >= EMB_MARBLE or Et.n >= Et.E_OR''')
r(f,'''		_tile_ring(st, r0, r0 + step - joint, 0.74, joint, 0.06, k * 0.37, Geo.col("#efe6d8" if marble else "#ecd9bf"), rects, rng)''','''		var tone := Geo.col("#efe6d8" if marble else "#ecd9bf")
		if Et.age() > 0 and k == courses - 2:
			tone = Et.metal()
		if Et.age() == 0 and Et.n >= 0:
			tone = Geo.col("#dcc4a0")
		_tile_ring(st, r0, r0 + step - joint, 0.74, joint, 0.06, k * 0.37, tone, rects, rng)''')
r(f,'	if emb_changed and _plaza:','	if (emb_changed or true) and _plaza:')
# models : la ceinture aux lions à l'âge de lapis seulement
f='scripts/models.gd'
r(f,'static var _band_mat: ShaderMaterial','static var _band_mat: ShaderMaterial\nstatic var bands_for := -1')
r(f,'	if tower.floors < 2 or not ResourceLoader.exists(BAND_TEX):','	if tower.floors < 2 or not ResourceLoader.exists(BAND_TEX) or (bands_for >= 0 and bands_for < 2):')
# desert : les dunes s'éloignent quand on cultive, et le lit à sec
f='scripts/desert.gd'
r(f,'const FAR := 420.0',PRE+'const FAR := 420.0')
r(f,'	var k := smoothstep(radius + 1.0, radius + 22.0, d)','	var open := 16.0 if Et.n >= Et.E_CANAL else 0.0\n	var k := smoothstep(radius + 1.0 + open, radius + 22.0 + open * 1.5, d)')
r(f,'	col = col.lerp(Color(BANK), (1.0 - smoothstep(half + 0.2, half + 2.4, off)) * 0.85)','	col = col.lerp(Color("#b79a78") if Et.n == 0 else Color(BANK), (1.0 - smoothstep(half + 0.2, half + 2.4, off)) * 0.85)')
# ciel et lumière
f='scripts/day_cycle.gd'
r(f,'var desert := false',PRE+'var desert := false')
r(f,'''		if desert:
			sky_mat.set_shader_parameter("sun_side", clear * clear)''','''		if desert and Et.n >= 0:
			var fr: float = Et.fresh() * day
			sky = Color("#e6cfae").lerp(Color("#f6e3c2"), minf(fr * 2.5, 1.0)).lerp(Color("#e9ecdf"), fr * 0.75) if day > 0.5 else sky
			sky_mat.set_shader_parameter("horizon", sky)
			sky_mat.set_shader_parameter("below", sky)
			var mid: Color = Color("#dccbb0").lerp(Color("#f1e0bf"), minf(fr * 2.5, 1.0)).lerp(Color("#dde3dc"), fr)
			var zen: Color = Color("#cfc0a8").lerp(Color("#dfd6bd"), minf(fr * 2.5, 1.0)).lerp(Color("#b4cbd4"), fr)
			sky_mat.set_shader_parameter("middle", Vector3(mid.r, mid.g, mid.b))
			sky_mat.set_shader_parameter("zenith", Vector3(zen.r, zen.g, zen.b))
		if desert:
			sky_mat.set_shader_parameter("sun_side", clear * clear * (1.0 if Et.n < 0 else 0.8 - 0.45 * Et.fresh()))''')
r(f,'	sun.light_color = _sand_light.sample(t) if desert else _light.sample(t)','	sun.light_color = _sand_light.sample(t) if desert else _light.sample(t)\n	if desert and Et.n >= 0 and h > 0.0:\n		sun.light_color = sun.light_color.lerp(Color("#ffeacb"), Et.fresh() * 0.7)')
# rempart
f='scripts/kingdom/rampart.gd'
r(f,'const H := 1.0 ',PRE+'const H := 1.0 ')
r(f,'''	built_emb = emb
	var stone := emb >= KingdomView.EMB_STONE_WALL''','''	if Et.n >= 0:
		emb = [0, KingdomView.EMB_GOLD, KingdomView.EMB_GOLD, KingdomView.EMB_GOLD][Et.age()]
	built_emb = emb
	var stone := emb >= KingdomView.EMB_STONE_WALL''')
r(f,'''	mesh = st.commit()


## Un pan de pierre''','''	if Et.age() >= 1:
		# Un bandeau de l'âge sur toute la longueur du mur : cuivre, briques lapis, or.
		var band := Et.metal()
		var tall: float = [0.0, 0.14, 0.42, 0.2][Et.age()]
		var yb: float = [0.0, 0.72, 0.42, 0.7][Et.age()]
		for q in n:
			if keep[q]:
				for s: float in [1.0, -1.0]:
					var ri := r + s * T * 0.5 - (0.0 if s > 0 else 0.035)
					Geo.arc_wall(st, Vector3(0, yb, 0), ri, ri + 0.035, tall, TAU * q / n, TAU * (q + 1) / n, 1, band, band)
	mesh = st.commit()


## Un pan de pierre''')
r(f,'''	Geo.cylinder(st, p + Vector3(0, -0.05, 0), 0.78, 0.68, H + 0.8, 12, wall, true, false, top)''','''	if Et.n >= Et.E_LAPIS:
		_great_tower(st, p, out, along)
		return
	Geo.cylinder(st, p + Vector3(0, -0.05, 0), 0.78, 0.68, H + 0.8, 12, wall, true, false, top)''')
r(f,'Geo.col(GOLD)','Geo.col(METAL())',9)
r(f,'Geo.col(GOLD if gold else LEAF_WOOD)','Geo.col(METAL() if gold else LEAF_WOOD)')
T[f]+='''

static func METAL() -> String:
	return GOLD if Et.n < 0 else [GOLD, Et.CUIVRE, Et.LAPIS, Et.OR][Et.age()]


## La porte des âges nobles : deux grandes tours carrées de briques lapis, frise et créneaux ivoire ; à l'âge d'or,
## une coiffe dorée sur chacune.
func _great_tower(st: SurfaceTool, p: Vector3, out: Vector3, along: Vector3) -> void:
	var rot := -atan2(out.z, out.x)
	var lapis := Geo.col(Et.LAPIS)
	var ivory := Geo.col(Et.PIERRE)
	var gold := Geo.col(Et.OR)
	var h := 3.3
	var c := p - along * 0.15
	Geo.box(st, c + Vector3(0, 0.25, 0), Vector3(1.75, 0.6, 1.75), ivory, 0.0, rot)
	Geo.box(st, c + Vector3(0, h * 0.5, 0), Vector3(1.5, h, 1.5), lapis, 0.0, rot, ivory)
	for y: float in [1.15, 2.05, 2.75]:
		Geo.box(st, c + Vector3(0, y, 0), Vector3(1.56, 0.13, 1.56), gold if Et.age() == 3 else ivory, 0.0, rot)
	Geo.box(st, c + Vector3(0, h, 0), Vector3(1.78, 0.18, 1.78), ivory, 0.0, rot)
	for a in [-1.0, 0.0, 1.0]:
		for b in [-1.0, 0.0, 1.0]:
			if a == 0.0 and b == 0.0:
				continue
			_merlon(st, c + out * a * 0.7 + along * b * 0.7 + Vector3(0, h + 0.09, 0), Vector3(0.4, 0.34, 0.3), rot + (PI * 0.5 if b == 0.0 else 0.0), ivory, ivory)
	lions.append([c, out, along])
	if Et.age() == 3:
		_dome(st, c + Vector3(0, h + 0.3, 0), 0.66, gold)
		Geo.cylinder(st, c + Vector3(0, h + 0.09, 0), 0.7, 0.66, 0.24, 14, ivory)
		Geo.cylinder(st, c + Vector3(0, h + 0.9, 0), 0.06, 0.02, 0.55, 6, gold)
	else:
		_pennant(st, c + Vector3(0, h + 0.1, 0), atan2(out.z, out.x), 1.5, lapis)
	fires.append(c + Vector3(0, h + 0.6, 0))
'''
r(f,'var fires := PackedVector3Array()','var lions: Array = []\nvar fires := PackedVector3Array()')
r(f,'	fires.clear()','	fires.clear()\n	lions.clear()\n	for ch in get_children():\n		ch.queue_free()')
r(f,'''	mesh = st.commit()


## Un pan de pierre''','''	mesh = st.commit()
	_hang_lions()


## Un pan de pierre''')
T[f]+='''

## Les lions de la frise de la tour, sur les deux faces des tours des portes.
func _hang_lions() -> void:
	if lions.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	for l: Array in lions:
		for s: float in [1.0, -1.0]:
			var o: Vector3 = l[1] * s
			var r := Vector3.UP.cross(o)
			var c: Vector3 = l[0] + o * 0.765 + Vector3(0, 1.6, 0)
			var q := [c - r * 0.74 - Vector3.UP * 0.37, c + r * 0.74 - Vector3.UP * 0.37, c + r * 0.74 + Vector3.UP * 0.37, c - r * 0.74 + Vector3.UP * 0.37]
			var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for k in [0, 2, 1, 0, 3, 2]:
				st.set_normal((o + Vector3.UP * 0.5).normalized())
				st.set_uv(uv[k])
				st.add_vertex(q[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var src := StandardMaterial3D.new()
	var img := (load(Models.BAND_TEX) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	src.albedo_texture = ImageTexture.create_from_image(img)
	mi.material_override = Models._clay(src)
	add_child(mi)
'''
r('scripts/kingdom/town_ground.gd','	if map.radius != _radius or embellish != rampart.built_emb:','	if true:')
# la ville : pas de fontaine du jeu
f='scripts/kingdom/kingdom_city.gd'
r(f,'const HAZE_MAX := 0.92',PRE+'const HAZE_MAX := 0.92')
r(f,'	env.fog_depth_end = far + mid * HAZE_SPAN','''	env.fog_depth_end = far + mid * HAZE_SPAN
	if Et.n >= 0:
		var hz: float = [1.0, 0.95, 0.92, 0.9, 0.86, 0.82, 0.78, 0.72, 0.66, 0.63, 0.46, 0.42][Et.n]
		env.fog_density = HAZE_MAX * hz
		env.adjustment_saturation = lerpf(1.0, 0.92, smoothstep(0.4, 0.8, Et.fresh()))
		env.fog_depth_end = far + mid * HAZE_SPAN * lerpf(1.0, 2.6, Et.fresh())
		var wm := view.water_mat
		wm.set_shader_parameter("deep", Color("#8a98a4").lerp(Color("#7c9aa8"), Et.fresh()))
		wm.set_shader_parameter("light", Color("#aab8c4").lerp(Color("#b2c8cf"), Et.fresh()))
		if mist:
			mist.visible = Et.n < Et.E_COLLINES''')
for k,v in T.items(): open(k,'w',encoding='utf-8',newline='\n').write(v)
