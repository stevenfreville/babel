// Nuages : blancs et doux, l'ombre propre reste légère pour garder un aspect cotonneux.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

global uniform float night;
uniform vec3 color : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 night_color : source_color = vec3(0.32, 0.36, 0.52);

void fragment() {
	vec3 c = mix(color, night_color, night);
	ALBEDO = c;
	EMISSION = c * 0.35 * (1.0 - night * 0.7);
}
