// Cascade au bord de l'île : un rideau clair, des filets qui descendent, effacé vers le bas.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

global uniform float night;
uniform vec3 water : source_color = vec3(0.72, 0.88, 0.95);
uniform vec3 water_night : source_color = vec3(0.25, 0.33, 0.55);

void fragment() {
	float streak = sin(UV.x * 40.0 + sin(UV.x * 9.0) * 2.0) * 0.5 + 0.5;
	float flow = fract(UV.y * 3.0 - TIME * 1.4 + streak * 0.4);
	vec3 c = mix(water, water_night, night);
	ALBEDO = c * (0.85 + 0.25 * streak * flow);
	float edge = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	ALPHA = edge * (1.0 - smoothstep(0.45, 1.0, UV.y)) * (0.75 + 0.2 * flow);
}
