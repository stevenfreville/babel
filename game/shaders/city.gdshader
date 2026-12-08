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

varying vec3 v_albedo;
varying vec3 v_albedo_day;   // la couleur de jour : celle que les torches éclairent
varying float v_lamp;

#include "res://shaders/torch_light.gdshaderinc"

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	// Au désert (night_blue), presque toutes les fenêtres s'allument, comme sur la maquette de nuit.
	float th = fract(COLOR.a * 2.0833 + INSTANCE_CUSTOM.x) * mix(1.8, 1.05, night_blue);
	v_lamp = step(COLOR.a, 0.49) * smoothstep(th, th + 0.08, night);
	v_albedo = to_linear(COLOR.rgb);
	v_albedo_day = v_albedo;
	float lum = dot(v_albedo, vec3(0.3, 0.55, 0.15));
	v_albedo = mix(v_albedo, lum * vec3(0.8, 0.88, 1.0) * night_dim, night * night_blue);
}

void fragment() {
	ALBEDO = v_albedo;
	EMISSION = lamp_color * lamp_energy * v_lamp;
	if (night > 0.01) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		EMISSION += v_albedo_day * torch_light(wp, wn, night);
	}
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
