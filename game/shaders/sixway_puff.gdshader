// Une bouffée de poussière cuite dans Blender (tools/blender/vfx_sixway.py, tools/vfx_sixway_pack.py) :
// une planche de 8 x 8 images, chacune éclairée de six côtés. On mélange les six éclairages selon la
// direction du soleil vue depuis la carte : la poussière garde son relief, ses dessous sombres et son
// bord clair à contre-jour, à toute heure, pour le prix d'une carte (FireCards.dust).
// Planche A : droite, dessus, derrière, couverture. Planche B : gauche, dessous, devant, couverture.
// COLOR : r l'avancée de la bouffée (0 à 1), g retournée (1) ou non, b fondu.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D sheet_a : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sheet_b : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);      // vers le soleil, dans le monde
uniform vec3 sun_col : source_color = vec3(1.0);
uniform vec3 amb_col : source_color = vec3(0.4);
uniform vec3 tint : source_color = vec3(0.8, 0.7, 0.6);
uniform float gain = 1.2;
uniform float grid = 8.0;
/** La poussière laisse deviner les maisons qu'elle enveloppe (maquette). */
uniform float opacity = 1.0;
/** L'air chargé entre la caméra et la bouffée : vers `haze_col`, de `haze` (0 à 1). */
uniform vec3 haze_col : source_color = vec3(0.9, 0.8, 0.6);
uniform float haze = 0.0;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 cell(float f, vec2 uv) {
	return (vec2(mod(f, grid), floor(f / grid)) + uv) / grid;
}

void fragment() {
	float n = grid * grid;
	float f = clamp(COLOR.r, 0.0, 1.0) * (n - 1.0);
	float f0 = floor(f);
	float f1 = min(f0 + 1.0, n - 1.0);
	float t = f - f0;
	vec2 uv = vec2(COLOR.g > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	vec4 a = mix(texture(sheet_a, cell(f0, uv)), texture(sheet_a, cell(f1, uv)), t);
	vec4 b = mix(texture(sheet_b, cell(f0, uv)), texture(sheet_b, cell(f1, uv)), t);
	// Le repère de la carte : à droite à l'écran, en haut, vers la caméra.
	vec3 fwd = CAMERA_POSITION_WORLD - v_world;
	fwd = normalize(vec3(fwd.x, 0.0, fwd.z));
	vec3 right = cross(vec3(0.0, 1.0, 0.0), fwd);
	vec3 l = normalize(sun_dir);
	float lx = dot(l, right) * (COLOR.g > 0.5 ? -1.0 : 1.0);
	float ly = l.y;
	float lz = dot(l, fwd);
	// Poids au carré : leur somme fait 1 quelle que soit la direction.
	float lit = a.r * max(lx, 0.0) * max(lx, 0.0) + b.r * max(-lx, 0.0) * max(-lx, 0.0)
			+ a.g * max(ly, 0.0) * max(ly, 0.0) + b.g * max(-ly, 0.0) * max(-ly, 0.0)
			+ a.b * max(-lz, 0.0) * max(-lz, 0.0) + b.b * max(lz, 0.0) * max(lz, 0.0);
	// Le ciel éclaire surtout le dessus, le sol renvoie un peu sur le dessous.
	vec3 amb = amb_col * (a.g * 0.7 + b.b * 0.3 + b.g * 0.15);
	vec3 col = tint * (sun_col * lit * gain + amb);
	ALBEDO = mix(col, haze_col, haze);
	// Les bords de la carte s'estompent : le filtrage lit sinon le bas de l'image voisine de la planche,
	// un trait fin en haut de la carte.
	float edge = smoothstep(0.0, 0.05, UV.y) * smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
	ALPHA = a.a * COLOR.b * opacity * edge;
}
