// Ville et tour : couleurs de sommets en sRGB, éclairage mat.
// Alpha sous 0,5 : surface qui s'allume la nuit. L'alpha donne l'ordre d'allumage,
// décalé pour chaque maison par INSTANCE_CUSTOM.x (0 hors MultiMesh).
shader_type spatial;
render_mode specular_disabled;

global uniform float night;
// Désert de l'appli (DayCycle.desert) : la nuit, le sable et l'argile passent au bleu de lune,
// comme sur la maquette de nuit. Seules les fenêtres et les torches restent chaudes. 0 ailleurs.
global uniform float night_blue;
// Plus de soleil reçu le jour : le sable du désert, plus clair que l'argile des maisons.
uniform float light_gain = 1.0;
// La nuit au désert, l'albédo est multiplié par ce nombre (le sable, plus sombre que l'argile).
uniform float night_dim = 1.0;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.64, 0.3);
uniform float lamp_energy = 1.8;
// Le sable du désert seulement (0 ailleurs) : des rides de vent et de grandes taches à peine plus
// claires ou plus sombres, comme sur la maquette du sol. ripple_dir : d'où souffle le vent (x, z).
uniform float ripple = 0.0;
uniform vec2 ripple_dir = vec2(1.0, 0.0);
uniform float ripple_len = 0.85;     // écart entre deux rides, en mètres
uniform vec3 night_tint = vec3(0.8, 0.88, 1.0);   // la teinte de nuit (la pluie de feu la tire vers le mauve)
uniform float blue_min = 0.0;   // le sable garde toujours sa nuit, même quand l'argile la perd (pluie de feu)

varying vec3 v_albedo;
varying vec3 v_albedo_day;   // la couleur de jour : celle que les torches éclairent
varying float v_lamp;
varying vec2 v_ground;       // position au sol (x, z) pour les rides du sable
varying vec3 v_sand;         // sable : décalage lent des rides, leur netteté, la tache (voir sand_slow)

#include "res://shaders/torch_light.gdshaderinc"
#include "res://shaders/tremor.gdshaderinc"

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

float sand_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sand_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sand_hash(i), sand_hash(i + vec2(1.0, 0.0)), f.x),
			mix(sand_hash(i + vec2(0.0, 1.0)), sand_hash(i + vec2(1.0, 1.0)), f.y), f.y);
}

// Ce qui change lentement sur le sable, calculé aux sommets (le sol est fin près de la ville) :
// x, le décalage qui tord les rides ; y, leur netteté (presque effacées par endroits) ;
// z, de grandes taches à peine plus claires ou plus sombres.
vec3 sand_slow(vec2 g) {
	vec2 w = normalize(ripple_dir);
	float a = dot(g, w);
	float b = dot(g, vec2(-w.y, w.x));
	float warp = 1.1 * sin(b * 0.21 + 0.8 * sin(a * 0.09))
			+ 0.45 * sin(b * 0.57 + a * 0.13 + 1.7)
			+ 0.6 * (sand_noise(g * 0.18) - 0.5);
	float strength = mix(0.45, 1.0, sand_noise(g * 0.06 + 3.1));
	float patch = (sand_noise(g * 0.07) - 0.5) * 0.07 + (sand_noise(g * 0.023 + 7.3) - 0.5) * 0.05;
	return vec3(warp, strength, patch);
}

// Les rides de vent, toutes dans le même sens : un flanc clair face au vent, un creux fin et plus
// sombre derrière la crête. Elles s'effacent quand elles deviennent trop fines à l'écran (pas de moiré).
float sand_shade(vec2 g, vec3 slow) {
	float phase = dot(g, normalize(ripple_dir)) / ripple_len + slow.x;
	float f = fract(phase);
	float lee = smoothstep(0.0, 0.1, f) * (1.0 - smoothstep(0.1, 0.38, f));
	float stoss = smoothstep(0.45, 0.85, f) * (1.0 - smoothstep(0.88, 1.0, f));
	float fade = 1.0 - smoothstep(0.12, 0.3, fwidth(phase));
	float r = (stoss * 0.045 - lee * 0.085) * fade * slow.y;
	return 1.0 + (r + slow.z) * ripple;
}

void vertex() {
	VERTEX = tremor(VERTEX, MODEL_MATRIX, TIME);
	// Au désert (night_blue), presque toutes les fenêtres s'allument, comme sur la maquette de nuit.
	float th = fract(COLOR.a * 2.0833 + INSTANCE_CUSTOM.x) * mix(1.8, 1.05, night_blue);
	v_lamp = step(COLOR.a, 0.49) * smoothstep(th, th + 0.08, night);
	v_albedo = to_linear(COLOR.rgb);
	v_albedo_day = v_albedo;
	float lum = dot(v_albedo, vec3(0.3, 0.55, 0.15));
	v_albedo = mix(v_albedo, lum * night_tint * night_dim, night * max(night_blue, blue_min));
	v_ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_sand = vec3(0.0);
	if (ripple > 0.0) {
		v_sand = sand_slow(v_ground);
	}
}

void fragment() {
	ALBEDO = v_albedo;
	if (ripple > 0.0) {
		ALBEDO *= sand_shade(v_ground, v_sand);
	}
	EMISSION = lamp_color * lamp_energy * v_lamp;
	if (night > 0.01) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		EMISSION += v_albedo_day * torch_light(wp, wn, night);
	}
	vec4 burn = burn_at((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ALBEDO *= 1.0 - burn.a;
	EMISSION += burn.rgb;
}

// Lumière enveloppante (demi-Lambert) : les faces à l'ombre gardent un modelé doux
// au lieu de tomber dans le brun foncé, comme sur les planches de la bible.
// La nuit au désert, un reflet de lune doux, vers la lune telle qu'on la voit (basse sur l'horizon) :
// le sable s'éclaire vers le fleuve et le haut des toits brille un peu, le premier plan reste sombre.
void moon_sheen(vec3 n, vec3 l, vec3 v, vec3 col, float att, mat4 inv_view, mat4 view, inout vec3 diff) {
	float k = night * night_blue;
	if (k > 0.0) {
		vec3 lw = (inv_view * vec4(l, 0.0)).xyz;
		lw = normalize(vec3(lw.x, lw.y * 0.3, lw.z));
		vec3 lv = (view * vec4(lw, 0.0)).xyz;
		float h = max(dot(n, normalize(lv + v)), 0.0);
		diff += col * att * (pow(h, 16.0) * 0.9 + pow(h, 120.0) * 0.5) * k;
	}
}

void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += d * d * ATTENUATION * LIGHT_COLOR / PI * mix(light_gain, 1.0, night);
	moon_sheen(NORMAL, LIGHT, VIEW, LIGHT_COLOR / PI, ATTENUATION, INV_VIEW_MATRIX, VIEW_MATRIX, DIFFUSE_LIGHT);
}
