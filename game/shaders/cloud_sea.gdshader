// Mer de nuages sous l'île : des bosses douces qui dérivent lentement, claires sur le dessus,
// lavande dans les creux, qui se fondent au loin dans la couleur du ciel.
shader_type spatial;
render_mode unshaded, cull_disabled;

global uniform float night;
uniform vec3 lit : source_color = vec3(0.99, 0.93, 0.9);
uniform vec3 shade : source_color = vec3(0.84, 0.78, 0.9);
uniform vec3 lit_night : source_color = vec3(0.36, 0.43, 0.66);
uniform vec3 shade_night : source_color = vec3(0.14, 0.18, 0.36);
uniform vec3 far_color : source_color = vec3(0.97, 0.86, 0.82);

varying vec3 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int k = 0; k < 4; k++) {
		v += noise(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz * 0.035 + vec2(TIME * 0.004, TIME * 0.0015);
	float n = fbm(p);
	// Lumière venue du haut à gauche : on compare avec un point décalé pour modeler les bosses.
	float n2 = fbm(p + vec2(0.06, 0.04));
	float relief = clamp((n - n2) * 6.0 + 0.5, 0.0, 1.0);
	float top = smoothstep(0.3, 0.75, n);
	vec3 day = mix(shade, lit, clamp(top * 0.7 + relief * 0.5, 0.0, 1.0));
	vec3 nite = mix(shade_night, lit_night, clamp(top * 0.7 + relief * 0.5, 0.0, 1.0));
	vec3 c = mix(day, nite, night);
	float d = length(v_world - CAMERA_POSITION_WORLD);
	ALBEDO = mix(c, far_color, smoothstep(60.0, 300.0, d));
}
