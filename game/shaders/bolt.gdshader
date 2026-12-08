// L'éclair de la foudre (strike.gd) : des rubans tournés vers la caméra, un cœur fin très lumineux et un
// halo large et faible (COLOR.r : l'intensité du ruban). `power` le fait battre et s'éteindre.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float power = 0.0;

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float core = 1.0 - smoothstep(0.0, 1.0, across);
	ALBEDO = vec3(0.84, 0.87, 1.0) * COLOR.r * power * core * core;
}
