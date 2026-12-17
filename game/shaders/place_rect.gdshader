// L'emprise du bâtiment qu'on pose (ou qu'on regarde) dans les quartiers : un rectangle doré qui luit, aux coins
// arrondis, bordé d'un filet clair, avec un halo doux autour. Braise quand le bâtiment ne tient pas.
// Posé sur un plan qui couvre l'emprise et une marge `pad` (en mètres) pour le halo.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform vec2 size = vec2(2.5);     // l'emprise, en mètres (le long de sa façade, en profondeur)
uniform float pad = 0.8;
uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.36);
uniform vec3 rim : source_color = vec3(1.0, 0.96, 0.8);
uniform float k = 1.0;             // il arrive et s'en va en fondu (KingdomView._set_mark_k)

void fragment() {
	vec2 f = (UV - 0.5) * (size + 2.0 * pad);
	float r = 0.34;
	vec2 q = abs(f) - (size * 0.5 - r);
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	float aa = max(fwidth(sd), 0.004);
	float inside = 1.0 - smoothstep(-aa, aa, sd);
	float edge = 1.0 - smoothstep(0.05, 0.05 + aa * 2.0, abs(sd + 0.08));
	float halo = (1.0 - smoothstep(0.0, pad, sd)) * smoothstep(-aa, aa, sd);
	float pulse = 0.88 + 0.12 * sin(TIME * 3.2);
	ALBEDO = mix(tint, rim, edge);
	ALPHA = clamp(inside * 0.42 + edge * 0.95 + halo * halo * 0.4, 0.0, 1.0) * pulse * k;
}
