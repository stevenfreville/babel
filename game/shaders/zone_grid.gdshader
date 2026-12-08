// Les cases où l'on peut poser le bâtiment choisi : de fins pointillés dorés, en losange à l'écran (la
// caméra voit les cases en biais), un peu en retrait du bord pour que deux cases ne se touchent pas.
// Rien sur les cases prises ou hors zone. Les pointillés s'effacent loin du dernier toucher (focus, reach),
// pour que seule la place autour du doigt se lise.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D cells : filter_nearest, repeat_disable;   // r > 0.5 : on peut y poser
uniform float cell = 2.5;
uniform float center = 15.0;
uniform float n = 30.0;
uniform vec3 gold : source_color = vec3(1.0, 0.94, 0.78);
uniform float strength = 0.75;
uniform vec2 focus = vec2(0.0);    // en mètres (x, z) : là où le doigt a touché
uniform float reach = 1000.0;      // en cases : au-delà, plus de pointillés

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 c = wp.xz / cell + center + 0.5;
	if (c.x < 0.0 || c.y < 0.0 || c.x >= n || c.y >= n) {
		discard;
	}
	if (texture(cells, (floor(c) + 0.5) / n).r < 0.5) {
		discard;
	}
	vec2 f = fract(c) - 0.5;
	// Un carré aux coins arrondis, en retrait du bord de la case.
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
	vec2 fc = focus / cell + center + 0.5;
	float fade = 1.0 - smoothstep(reach * 0.55, reach, length(floor(c) + 0.5 - fc));
	ALBEDO = gold;
	ALPHA = clamp(line * dash + fill, 0.0, 1.0) * strength * fade;
}
