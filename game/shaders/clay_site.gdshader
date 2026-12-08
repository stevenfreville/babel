// Un bâtiment en chantier, à l'étape des murs : clay.gdshader coupé à la hauteur clip_y (repère du
// modèle), le toit n'est pas encore posé. On voit l'intérieur des murs par le haut, plus sombre.
// À part de clay.gdshader : un discard empêcherait le test de profondeur anticipé sur toute la cité.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

global uniform float night;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float clip_y = 1.0;

varying float v_y;

void vertex() {
	v_y = VERTEX.y;
}

void fragment() {
	if (v_y > clip_y) {
		discard;
	}
	// Godot retourne déjà la normale des faces arrière (cull_disabled).
	ALBEDO = texture(albedo_tex, UV).rgb * (FRONT_FACING ? 1.0 : 0.45);
	EMISSION = ALBEDO * vec3(1.0, 0.6, 0.35) * 0.12 * night;
}

void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += d * d * ATTENUATION * LIGHT_COLOR / PI;
}
