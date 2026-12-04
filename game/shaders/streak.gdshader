// Reflet d'une lumière sur l'eau, la nuit : une traînée tremblante qui s'allonge vers la caméra.
// INSTANCE_CUSTOM : x = longueur, y = largeur, z = intensité.
shader_type spatial;
render_mode unshaded, world_vertex_coords, blend_add, depth_draw_never, cull_disabled, fog_disabled;

global uniform float night;
uniform vec3 color : source_color = vec3(1.0, 0.62, 0.28);
uniform float energy = 2.2;

varying vec2 v_uv;
varying float v_i;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 toc = normalize(CAMERA_POSITION_WORLD.xz - o.xz + vec2(1e-4, 0.0));
	vec2 side = vec2(-toc.y, toc.x);
	vec2 xz = o.xz + side * (UV.x - 0.5) * INSTANCE_CUSTOM.y + toc * UV.y * INSTANCE_CUSTOM.x;
	VERTEX = vec3(xz.x, o.y, xz.y);
	v_uv = UV;
	v_i = INSTANCE_CUSTOM.z;
}

void fragment() {
	float across = 1.0 - abs(v_uv.x - 0.5) * 2.0;
	float along = v_uv.y;
	float ripple = 0.5 + 0.5 * sin(along * 38.0 - TIME * 3.0 + v_i * 9.0) * sin(along * 11.0 + TIME * 1.7);
	ALBEDO = color * energy;
	ALPHA = across * across * (1.0 - along) * smoothstep(0.0, 0.1, along) * ripple * night * v_i;
}
