// Nappes de brume (Mist) : des voiles très doux, debout et tournés vers la caméra, posés sur le fleuve
// et sur les dunes lointaines, comme sur la maquette. Crème le jour, bleu de lune la nuit. Ils
// dérivent lentement. Un seul maillage : les 4 sommets d'une nappe sont à son centre, UV donne le
// coin, UV2 la largeur et la hauteur, COLOR.r la graine, COLOR.g la force.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

global uniform float night;
uniform vec3 day_color : source_color = vec3(0.97, 0.94, 0.89);
uniform vec3 night_color : source_color = vec3(0.4, 0.47, 0.66);
uniform float opacity = 0.55;
uniform float opacity_night = 0.6;
// La calamité qui vient (Front) : la brume s'efface derrière son front, et s'assombrit avec le ciel.
uniform vec3 front_fwd = vec3(0.0, 0.0, -1.0);
uniform vec3 front_side = vec3(1.0, 0.0, 0.0);
uniform float front_dist = 100000.0;
uniform float front_left = 300.0;
uniform float storm = 0.0;
uniform vec3 storm_day : source_color = vec3(0.6, 0.53, 0.55);
uniform vec3 storm_night : source_color = vec3(0.12, 0.14, 0.21);

varying float v_seed;
varying float v_force;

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
	v_seed = COLOR.r;
	vec2 size = UV2;
	world.x += sin(TIME * 0.04 + v_seed * 20.0) * size.x * 0.06;
	world.z += cos(TIME * 0.03 + v_seed * 11.0) * size.x * 0.04;
	// Debout : la largeur suit la droite de la caméra à plat, la hauteur reste verticale.
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	right = normalize(vec3(right.x, 0.0, right.z));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = world + right * (UV.x - 0.5) * size.x + vec3(0.0, (0.5 - UV.y) * size.y, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	// Près de la caméra, on s'efface : pas de grand voile flou devant la ville.
	float d = length(world - CAMERA_POSITION_WORLD);
	v_force = COLOR.g * smoothstep(25.0, 60.0, d);
	float along = dot(world.xz, front_fwd.xz);
	float across = dot(world.xz, front_side.xz);
	v_force *= 1.0 - smoothstep(front_dist - 40.0, front_dist, along) * smoothstep(front_left - 30.0, front_left + 30.0, across);
}

void fragment() {
	vec2 d = UV - 0.5;   // d.y > 0 : vers le bas
	float n = noise(UV * vec2(3.0, 1.6) + v_seed * 17.0 + vec2(TIME * 0.015, 0.0)) * 0.6
		+ noise(UV * vec2(7.0, 3.0) - v_seed * 9.0) * 0.4;
	float r = length(d * vec2(2.0, 2.3)) + (n - 0.5) * 0.45;
	float a = 1.0 - smoothstep(0.15, 0.95, r);
	a *= 1.0 - smoothstep(0.1, 0.45, d.y);   // le bas se fond dans le sol
	a *= mix(opacity, opacity_night, night) * v_force;
	ALBEDO = mix(mix(day_color, night_color, night), mix(storm_day, storm_night, night), storm * 0.7);
	ALPHA = a;
}
