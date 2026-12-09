// Un bâtiment en chantier, à l'étape des murs : clay.gdshader coupé à la hauteur clip_y (repère du
// modèle), le toit n'est pas encore posé. On voit l'intérieur des murs par le haut, plus sombre.
// À part de clay.gdshader : un discard empêcherait le test de profondeur anticipé sur toute la cité.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

global uniform float night;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float clip_y = 1.0;

#include "res://shaders/clay_grain.gdshaderinc"

varying float v_y;
varying vec3 v_cg_pos;
varying vec3 v_cg_nrm;

void vertex() {
	v_y = VERTEX.y;
	v_cg_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_cg_nrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	if (v_y > clip_y) {
		discard;
	}
	// Godot retourne déjà la normale des faces arrière (cull_disabled).
	ALBEDO = texture(albedo_tex, UV).rgb * (FRONT_FACING ? clay_grain_k(v_cg_pos, normalize(v_cg_nrm)) : vec3(0.45));
	EMISSION = ALBEDO * vec3(1.0, 0.6, 0.35) * 0.12 * night;
}

void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += d * d * ATTENUATION * LIGHT_COLOR / PI;
}
