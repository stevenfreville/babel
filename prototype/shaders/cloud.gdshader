// Nuages : blancs et doux, l'ombre propre reste légère pour garder un aspect cotonneux.
// Un nuage qui passe tout près de la caméra s'efface pour ne pas boucher la vue.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, depth_draw_always;

global uniform float night;
uniform vec3 color : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 night_color : source_color = vec3(0.32, 0.36, 0.52);

varying float v_fade;

void vertex() {
	v_fade = smoothstep(14.0, 30.0, length(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD));
}

void fragment() {
	vec3 c = mix(color, night_color, night);
	ALBEDO = c;
	EMISSION = c * 0.35 * (1.0 - night * 0.7);
	ALPHA = v_fade;
}
