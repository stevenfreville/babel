// Grille de pose de l'appli : une couleur par case (petite texture N x N), des lignes fines seulement
// sur les cases de la zone (alpha > 0) : rien au-delà de l'île.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D cells : filter_nearest, repeat_disable;
uniform float cell = 2.5;
uniform float center = 15.0;
uniform float n = 30.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 c = wp.xz / cell + center + 0.5;
	if (c.x < 0.0 || c.y < 0.0 || c.x >= n || c.y >= n) {
		discard;
	}
	vec2 f = fract(c);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float line = 1.0 - smoothstep(0.0, 0.045, edge);
	vec4 s = texture(cells, (floor(c) + 0.5) / n);
	ALBEDO = mix(s.rgb, vec3(1.0, 0.97, 0.9), line * 0.7);
	ALPHA = s.a > 0.0 ? max(s.a, line * 0.3) : 0.0;
}
