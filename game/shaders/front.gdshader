// La calamité qui vient (Front, scripts/front.gd) : un mur de volutes sombres, tournées vers la caméra,
// qui marche de l'horizon vers la cité. Les sommets d'une volute sont tous à son centre, dans le repère
// du mur (x sur le côté, y en hauteur, z en profondeur) ; UV donne le coin, UV2 la largeur et la hauteur,
// COLOR.r la graine, COLOR.g la hauteur dans le mur (0 en bas), COLOR.b 1 pour la jupe de sable.
// Gris mauve le jour, presque noire la nuit, le haut de chaque volute pris par la lumière (soleil ou lune).
// Pas de forme reconnaissable : ni éclair, ni pluie, ni feu (docs/calamites.md).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, fog_disabled;

global uniform float night;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec3 fwd = vec3(0.0, 0.0, -1.0);
uniform vec3 side = vec3(1.0, 0.0, 0.0);
uniform float dist = 300.0;
uniform float grow = 0.3;
uniform float left_edge = 0.0;
uniform float haze = 0.0;
uniform float squash = 1.0;   // < 1 : volutes écrasées, la bande basse de l'horizon
uniform float soft = 0.0;     // 1 : bords fondus et peu de relief, une fumée lointaine
uniform float fade = 0.0;
uniform float ground[9];
uniform float half_width = 300.0;
uniform vec3 day_body : source_color = vec3(0.45, 0.38, 0.41);
uniform vec3 day_top : source_color = vec3(0.74, 0.66, 0.65);
uniform vec3 day_sand : source_color = vec3(0.8, 0.67, 0.53);
uniform vec3 day_haze : source_color = vec3(0.86, 0.82, 0.81);
uniform vec3 night_body : source_color = vec3(0.06, 0.07, 0.11);
uniform vec3 night_top : source_color = vec3(0.3, 0.35, 0.48);
uniform vec3 night_sand : source_color = vec3(0.15, 0.17, 0.25);
uniform vec3 night_haze : source_color = vec3(0.17, 0.22, 0.36);
// Dévoilée à la frappe (Front.reveal) : les couleurs de la calamité du soir, la lueur du dedans (feu),
// les rideaux de pluie sous elle (crue).
uniform float reveal = 0.0;
uniform vec3 r_body : source_color = vec3(0.45, 0.38, 0.41);
uniform vec3 r_top : source_color = vec3(0.74, 0.66, 0.65);
uniform vec3 r_body_night : source_color = vec3(0.06, 0.07, 0.11);
uniform vec3 r_top_night : source_color = vec3(0.3, 0.35, 0.48);
uniform float glow = 0.0;
uniform float rain = 0.0;

varying float v_seed;
varying float v_alpha;
varying float v_low;
varying float v_skirt;

float ground_at(float x) {
	float f = clamp((x + half_width) / (2.0 * half_width), 0.0, 1.0) * 8.0;
	int i = int(min(floor(f), 7.0));
	return mix(ground[i], ground[i + 1], f - float(i));
}

void vertex() {
	vec3 p = VERTEX;
	v_seed = COLOR.r;
	v_low = COLOR.g;
	v_skirt = COLOR.b;
	// Les volutes gonflent et dérivent lentement : la masse bouillonne sans bouger de place.
	float breathe = 1.0 + 0.06 * sin(TIME * 0.25 + v_seed * 31.0);
	// Vers son bord gauche, le mur s'abaisse et ses volutes rapetissent : une pente, pas un voile.
	float edge = smoothstep(left_edge - 20.0, left_edge + 70.0, p.x);
	float g = mix(grow, 0.6 + 0.4 * grow, v_skirt) * mix(0.25, 1.0, edge);
	// Les volutes grandissent moins vite que le mur : de près, on en voit encore beaucoup.
	vec2 size = UV2 * pow(g, 0.75) * breathe * vec2(1.0, mix(squash, 1.0, v_skirt));
	float x = p.x + sin(TIME * 0.06 + v_seed * 13.0) * 3.0;
	float y = ground_at(p.x) - 2.0 + p.y * g + sin(TIME * 0.15 + v_seed * 17.0) * 1.2 * g;
	vec3 center = fwd * (dist + p.z) + side * x + vec3(0.0, y, 0.0);
	// Debout : la largeur suit la droite de la caméra à plat, la hauteur reste verticale.
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	right = normalize(vec3(right.x, 0.0, right.z));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = center + right * (UV.x - 0.5) * size.x + vec3(0.0, (0.5 - UV.y) * size.y, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	// Loin, elle ne couvre que la droite de l'horizon ; le bord gauche s'ouvre en approchant.
	v_alpha = fade * smoothstep(0.0, 0.25, edge);
	// Sa jupe de poussière s'efface en arrivant sur la cité : au-dessus, elle la voilerait toute.
	v_alpha *= mix(1.0, smoothstep(6.0, 30.0, dist + p.z), v_skirt);
}

void fragment() {
	vec2 d = UV - 0.5;   // d.y > 0 : vers le bas
	vec2 drift = vec2(TIME * 0.006, -TIME * 0.004);
	float n = texture(noise_tex, UV * 0.45 + v_seed * 3.7 + drift).r;
	float n2 = texture(noise_tex, UV * 1.1 - v_seed * 2.3 - drift).r;
	float rough = (n - 0.5) * 0.5 + (n2 - 0.5) * 0.25;
	// Une boule au bord bosselé et fondu : de la fumée épaisse plutôt que du coton. Loin, plus fondue.
	float r = length(d * vec2(2.0, 2.1)) + rough;
	float a = 1.0 - smoothstep(mix(0.5, 0.3, soft), mix(0.9, 1.0, soft), r);
	// Le haut de la volute prend la lumière, le bas reste dans son ombre, et un liseré clair court sur
	// son bord du haut. Des creux plus sombres dans la matière.
	float lit = clamp(0.5 - d.y * 1.5 + rough * 1.1, 0.0, 1.0) * (1.0 - 0.5 * soft);
	float rim = smoothstep(0.5, 0.8, r) * smoothstep(0.05, -0.3, d.y);
	vec3 body = mix(mix(day_body, night_body, night), mix(r_body, r_body_night, night), reveal);
	vec3 top = mix(mix(day_top, night_top, night), mix(r_top, r_top_night, night), reveal);
	vec3 col = mix(body * 0.78, top, lit * lit * 0.85 + rim * 0.2);
	col *= mix(0.86, 1.08, n2);
	// La pluie de feu : elle rougeoie de l'intérieur, dans ses creux, en battant doucement.
	float beat = 0.75 + 0.25 * sin(TIME * 2.3 + v_seed * 40.0) * sin(TIME * 0.9 + v_seed * 11.0);
	float inner = (1.0 - lit) * (1.0 - lit) * smoothstep(0.35, 0.75, n) * beat;
	col += vec3(1.0, 0.36, 0.1) * mix(0.9, 1.1, night) * inner * glow * reveal * (1.0 - v_skirt);
	// La crue : sous la masse, des rideaux de pluie plus sombres, en traits verticaux qui tombent.
	float streak = smoothstep(0.55, 0.9, texture(noise_tex, vec2(UV.x * 0.6 + v_seed * 5.1, UV.y * 0.06 - TIME * 0.35)).r);
	col *= 1.0 - rain * reveal * (0.12 + 0.22 * streak) * smoothstep(-0.1, 0.4, d.y);
	// Plus sombre vers le pied du mur.
	col *= mix(0.8, 1.06, v_low);
	// La jupe : du sable soulevé, entre le sable et la masse, plus léger, qui se fond dans le sol.
	col = mix(col, mix(mix(day_sand, day_body, 0.35), night_sand, night), v_skirt * 0.9);
	a = mix(a, (1.0 - smoothstep(0.2, 0.95, r)) * 0.75 * (1.0 - smoothstep(0.05, 0.45, d.y)), v_skirt);
	// Au loin, l'air la pâlit, et son pied se perd dans la poussière de la plaine : pas de bord net
	// au-dessus de l'horizon.
	float low_haze = soft * 0.55 * (1.0 - smoothstep(0.0, 0.3, v_low)) * (1.0 - v_skirt);
	col = mix(col, mix(day_haze, night_haze, night), clamp(haze + low_haze, 0.0, 1.0));
	a *= 1.0 - low_haze * 0.5;
	ALBEDO = col;
	ALPHA = a * v_alpha;
}
