// Fleuve : couleur unie, petites vagues pour les reflets du soleil et de la lune.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

global uniform float night;
uniform vec3 deep : source_color = vec3(0.24, 0.52, 0.6);
uniform vec3 light : source_color = vec3(0.42, 0.7, 0.7);
uniform vec3 deep_night : source_color = vec3(0.04, 0.07, 0.15);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float t = TIME;
	float w1 = sin(p.x * 0.8 + p.y * 0.3 + t * 1.2);
	float w2 = sin(p.y * 1.3 - p.x * 0.4 - t * 0.9);
	vec3 n_world = normalize(vec3(w1 * 0.08, 1.0, w2 * 0.08));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	vec3 day_col = mix(deep, light, 0.5 + 0.2 * (w1 + w2));
	ALBEDO = mix(day_col, deep_night, night);
	ROUGHNESS = 0.4;
	SPECULAR = 0.35;
}
