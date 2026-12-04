// Ombre douce et approximative : un carré ou un rond flou posé au sol,
// étiré dans la direction opposée au soleil. Pas de calcul d'ombre par pixel.
// INSTANCE_CUSTOM : x = hauteur de l'objet, y = largeur du bout de l'ombre (1 = pas de rétrécissement),
// z = opacité propre, w = 1 pour une ombre détachée de l'objet (couronne de palmier, nuage).
shader_type spatial;
render_mode unshaded, world_vertex_coords, depth_draw_never, cull_disabled, blend_mix, fog_disabled;

global uniform vec2 shadow_dir;
global uniform float shadow_len;
global uniform float shadow_alpha;
uniform sampler2D mask : filter_linear, repeat_disable, hint_default_white;
uniform vec3 tint : source_color = vec3(0.24, 0.2, 0.36);
uniform float max_alpha = 0.72;
uniform bool debug_mask = false;

varying vec2 v_uv;
varying float v_fade;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	vec2 d = normalize(shadow_dir + vec2(1e-5, 0.0));
	float l = INSTANCE_CUSTOM.x * shadow_len;
	if (INSTANCE_CUSTOM.w > 0.5) {
		VERTEX.xz += d * l;
	} else {
		vec2 rel = VERTEX.xz - c.xz;
		float along = dot(rel, d);
		if (along > 0.001) {
			vec2 side = rel - d * along;
			VERTEX.xz += d * l - side * (1.0 - INSTANCE_CUSTOM.y);
		}
	}
	v_uv = UV;
	v_fade = INSTANCE_CUSTOM.z * shadow_alpha;
}

void fragment() {
	float m = texture(mask, v_uv).a;
	float a = clamp(m * v_fade, 0.0, 1.0);
	ALBEDO = debug_mask ? vec3(m) : tint;
	ALPHA = debug_mask ? 1.0 : a * max_alpha;
}
