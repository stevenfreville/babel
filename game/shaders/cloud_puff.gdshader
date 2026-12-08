// Boules de la mer de nuages : des disques toujours tournés vers la caméra, bords doux et
// bosselés, base plate, éclairés par le haut. Posés en grand nombre, ils font un coton épais.
// Un seul maillage (CloudSea) : les 4 sommets d'une boule sont à son centre, UV donne le coin,
// UV2 la largeur et la hauteur, COLOR.r la graine.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

global uniform float night;
uniform vec3 lit : source_color = vec3(1.0, 0.95, 0.92);
uniform vec3 shade : source_color = vec3(0.82, 0.76, 0.9);
uniform vec3 lit_night : source_color = vec3(0.46, 0.55, 0.8);
uniform vec3 shade_night : source_color = vec3(0.17, 0.22, 0.44);
uniform vec3 far_color : source_color = vec3(0.97, 0.86, 0.82);

varying float v_far;
varying float v_seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 size = UV2;
	v_seed = COLOR.r;
	float breath = 1.0 + 0.035 * sin(TIME * 0.25 + v_seed * 40.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
	VERTEX = vec3(vec2(UV.x - 0.5, 0.5 - UV.y) * size * breath, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	v_far = smoothstep(90.0, 420.0, length(world - CAMERA_POSITION_WORLD));
}

void fragment() {
	vec2 d = UV - 0.5;                       // d.y > 0 : vers le bas
	float n = noise(UV * 5.0 + v_seed * 17.0) * 0.6 + noise(UV * 11.0 - v_seed * 9.0) * 0.4;
	float r = length(d * vec2(2.0, 2.2)) + (n - 0.5) * 0.22;
	float a = 1.0 - smoothstep(0.62, 0.98, r);
	a *= 1.0 - smoothstep(0.12, 0.3, d.y);   // base plate
	float k = clamp(0.62 - d.y * 1.9 + (n - 0.5) * 0.35, 0.0, 1.0);
	vec3 day = mix(shade, lit, k);
	vec3 nite = mix(shade_night, lit_night, k);
	vec3 c = mix(day, nite, night);
	ALBEDO = mix(c, far_color, v_far);
	ALPHA = a;
}
