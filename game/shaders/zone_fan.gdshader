// Les parcelles en éventail où l'on peut poser le bâtiment choisi : les mêmes pointillés dorés que zone_grid, mais
// chaque parcelle est une part d'anneau, avec son propre maillage (KingdomView.show_lots). UV : de 0 à 1 le long de
// l'arc, puis du rayon ; UV2 : le milieu de la parcelle, en mètres. Rien sur les parcelles prises : elles n'ont pas
// de maillage. Les pointillés s'effacent loin du dernier toucher (focus, reach).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform float cell = 2.5;
uniform vec3 gold : source_color = vec3(1.0, 0.94, 0.78);
uniform float strength = 0.75;
uniform vec2 focus = vec2(0.0);    // en mètres (x, z) : là où le doigt a touché
uniform float reach = 1000.0;      // en cases : au-delà, plus de pointillés

void fragment() {
	vec2 f = UV - 0.5;
	// La part d'anneau aux coins arrondis, en retrait de son bord.
	float half_side = 0.4;
	float r = 0.1;
	vec2 q = abs(f) - vec2(half_side - r);
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	float aa = max(fwidth(sd), 0.002);
	float line = 1.0 - smoothstep(0.014, 0.014 + aa * 1.5, abs(sd));
	// Trois tirets par côté, un vide à chaque coin.
	float t = abs(f.x) > abs(f.y) ? f.y : f.x;
	float s = fract((t + half_side) / (2.0 * half_side / 3.0));
	float dash = smoothstep(0.14, 0.24, s) * (1.0 - smoothstep(0.76, 0.86, s));
	float fill = (1.0 - smoothstep(-aa, aa, sd)) * 0.07;
	float fade = 1.0 - smoothstep(reach * 0.55, reach, length(UV2 - focus) / cell);
	ALBEDO = gold;
	ALPHA = clamp(line * dash + fill, 0.0, 1.0) * strength * fade;
}
