// Flou de maquette (tilt-shift) : net au centre de l'écran, flou en haut et en bas.
// Ajoute un léger vignettage et un peu de saturation.
// Et le verre de l'appli : sous chaque pilule et chaque panneau, la cité est floutée fort (verre dépoli).
// L'appli ne peut pas flouter la cité elle-même (sur Android, Godot dessine dans une surface à part).
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float focus = 0.45;
uniform float band = 0.18;
uniform float strength = 1.0;
uniform float top = 1.0;      // force du flou au-dessus de la bande nette
uniform float vignette = 0.28;
uniform float saturation = 1.05;
// Le fond flou, comme sur la maquette du désert (kingdom_city.gd _back_blur) : plus haut que back_line
// à l'écran (la plaine derrière la ville, le fleuve), le flou monte jusqu'à `back` sur back_fade.
// La tour reste nette : un cône à l'écran, de tower_base à tower_top (x, y, demi-largeur). 0 : rien.
uniform float back = 0.0;
uniform float back_line = 0.5;
uniform float back_fade = 0.12;
uniform vec3 tower_base = vec3(0.0);
uniform vec3 tower_top = vec3(0.0);
// Ligne d'horizon (0 en haut de l'écran, 1 en bas) : au-dessus, le ciel n'est jamais flou, pour garder
// les étoiles et la lune nettes. -1 : pas de ligne.
uniform float sky_line = -1.0;
// Les rectangles de verre (kingdom_city.gd rn_glass) : x, y, largeur, hauteur en fraction de l'écran,
// et le rayon des coins en fraction de la hauteur de l'écran. Au plus 16.
uniform int glass_count = 0;
uniform vec4 glass_rect[16];
uniform float glass_round[16];
uniform float glass_blur = 1.0;

/** Distance signée au bord d'un rectangle arrondi (négative dedans), en pixels. */
float rounded(vec2 p, vec4 r, float rad) {
	vec2 half_size = r.zw * 0.5;
	vec2 q = abs(p - (r.xy + half_size)) - half_size + rad;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
}

/** Le verre dépoli : la cité très floue, sur un grand disque de points. */
vec3 frost(sampler2D tex, vec2 uv, vec2 px) {
	float lod = 3.2 * glass_blur;
	vec2 r = px * 26.0 * glass_blur;
	vec3 c = textureLod(tex, uv, lod + 0.6).rgb * 0.2;
	for (int k = 0; k < 8; k++) {
		float a = float(k) * 0.7853982;
		vec2 d = vec2(cos(a), sin(a));
		vec2 e = vec2(cos(a + 0.3927), sin(a + 0.3927));
		c += textureLod(tex, uv + d * r, lod).rgb * 0.06;
		c += textureLod(tex, uv + e * r * 0.5, lod).rgb * 0.04;
	}
	return c;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float d = max(abs(uv.y - focus) - band, 0.0) / max(0.5 - band, 0.01);
	float amt = clamp(d, 0.0, 1.0);
	amt = amt * amt * strength * (uv.y < focus ? top : 1.0);
	if (back > 0.0) {
		float t = clamp((uv.y - tower_top.y) / max(tower_base.y - tower_top.y, 0.0001), 0.0, 1.0);
		float hw = mix(tower_top.z, tower_base.z, t);
		float tower = (1.0 - smoothstep(hw, hw + 0.03, abs(uv.x - mix(tower_top.x, tower_base.x, t))))
				* smoothstep(tower_top.y - 0.04, tower_top.y + 0.01, uv.y);
		float far = smoothstep(back_line, back_line - back_fade, uv.y) * back * strength;
		amt = max(amt, far * (1.0 - tower));
	}
	amt *= smoothstep(sky_line - 0.03, sky_line + 0.01, uv.y);
	vec3 col;
	if (amt < 0.02) {
		col = textureLod(screen_tex, uv, 0.0).rgb;
	} else {
		float lod = amt * 2.2;
		vec2 r = SCREEN_PIXEL_SIZE * (1.0 + amt * 9.0);
		col = textureLod(screen_tex, uv, lod).rgb * 0.2;
		col += textureLod(screen_tex, uv + vec2(1.0, 0.0) * r, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(-1.0, 0.0) * r, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(0.0, 1.0) * r, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(0.0, -1.0) * r, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(0.7, 0.7) * r * 1.8, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(-0.7, 0.7) * r * 1.8, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(0.7, -0.7) * r * 1.8, lod).rgb * 0.1;
		col += textureLod(screen_tex, uv + vec2(-0.7, -0.7) * r * 1.8, lod).rgb * 0.1;
	}
	if (glass_count > 0) {
		vec2 screen = 1.0 / SCREEN_PIXEL_SIZE;
		vec2 p = uv * screen;
		float inside = 0.0;
		for (int k = 0; k < 16; k++) {
			if (k >= glass_count) break;
			vec4 r = glass_rect[k] * vec4(screen, screen);
			float dist = rounded(p, r, glass_round[k] * screen.y);
			inside = max(inside, 1.0 - smoothstep(-1.0, 1.0, dist));
		}
		if (inside > 0.0) {
			col = mix(col, frost(screen_tex, uv, SCREEN_PIXEL_SIZE), inside);
		}
	}
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	vec2 v = uv - 0.5;
	col *= 1.0 - vignette * dot(v, v) * 1.6;
	COLOR = vec4(col, 1.0);
}
