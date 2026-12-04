// Rayons de soleil : longues bandes de lumière douce dirigées vers le soleil,
// visibles surtout au lever et au coucher (global rays).
// INSTANCE_CUSTOM : x = longueur, y = largeur, z = intensité propre.
shader_type spatial;
render_mode unshaded, world_vertex_coords, blend_add, depth_draw_never, cull_disabled, fog_disabled;

global uniform vec2 shadow_dir;
global uniform float shadow_len;
global uniform float rays;
uniform vec3 color : source_color = vec3(1.0, 0.82, 0.58);

varying vec2 v_uv;
varying float v_k;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 sd = normalize(shadow_dir + vec2(1e-5, 0.0));
	vec3 to_sun = normalize(vec3(-sd.x * shadow_len, 1.0, -sd.y * shadow_len));
	vec3 view = normalize(CAMERA_POSITION_WORLD - o);
	vec3 side = normalize(cross(to_sun, view) + vec3(0.0, 1e-4, 0.0));
	VERTEX = o + side * (UV.x - 0.5) * INSTANCE_CUSTOM.y + to_sun * UV.y * INSTANCE_CUSTOM.x;
	v_uv = UV;
	v_k = INSTANCE_CUSTOM.z;
}

void fragment() {
	float across = sin(v_uv.x * PI);
	float along = smoothstep(0.0, 0.2, v_uv.y) * (1.0 - smoothstep(0.45, 1.0, v_uv.y));
	float flicker = 0.75 + 0.25 * sin(TIME * 0.4 + v_k * 7.0);
	ALBEDO = color;
	ALPHA = across * across * along * flicker * rays * 0.2 * v_k;
}
