// L'emprise du bâtiment qu'on pose (ou qu'on regarde) : une case = un losange doré qui luit, plein et
// bordé d'un filet clair, avec un halo doux autour. Braise quand le bâtiment ne tient pas.
// Posé sur un plan qui couvre l'emprise et une marge `pad` (en cases) pour le halo.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform vec2 dims = vec2(1.0);     // l'emprise, en cases (le long de x, de z)
uniform float pad = 0.35;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.36);
uniform vec3 rim : source_color = vec3(1.0, 0.96, 0.8);
uniform float k = 1.0;             // il arrive et s'en va en fondu (KingdomView._set_mark_k)

void fragment() {
	vec2 g = UV * (dims + 2.0 * pad) - pad;          // en cases, de 0 à dims sur l'emprise
	vec2 cc = clamp(floor(g), vec2(0.0), dims - 1.0) + 0.5;
	vec2 f = g - cc;
	float half_side = 0.44;
	float r = 0.12;
	vec2 q = abs(f) - vec2(half_side - r);
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	float aa = max(fwidth(sd), 0.002);
	float inside = 1.0 - smoothstep(-aa, aa, sd);
	float edge = 1.0 - smoothstep(0.02, 0.02 + aa * 2.0, abs(sd + 0.035));
	float halo = (1.0 - smoothstep(0.0, 0.32, sd)) * smoothstep(-aa, aa, sd);
	float pulse = 0.88 + 0.12 * sin(TIME * 3.2);
	ALBEDO = mix(tint, rim, edge);
	ALPHA = clamp(inside * 0.42 + edge * 0.95 + halo * halo * 0.4, 0.0, 1.0) * pulse * k;
}
