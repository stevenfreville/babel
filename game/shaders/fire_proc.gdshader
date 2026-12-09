// Le feu fait par le calcul (FireCards) : les langues des flammes qui lèchent, montent et se détachent,
// leur halo, l'éclat d'un impact qui enfle et se déchire en fumée, les étincelles, la trace brûlée au sol
// et la fumée. Une seule matière, une seule passe : COLOR.g dit ce que c'est (FireCards.KIND_*),
// COLOR.r l'éclat, COLOR.b la graine, COLOR.a le fondu, UV2.x l'avancée (0 à 1) de ce qui vit peu.
// En alpha prémultiplié : le rgb s'ajoute à l'image, l'alpha cache ce qui est derrière (la fumée, la suie,
// et un peu le sable clair derrière les flammes, pour qu'elles restent lisibles le jour).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

global uniform float night;
uniform float gain = 1.7;   // l'éclat du feu : au-dessus de 1, le glow de la scène le fait baver
uniform float cover = 0.6;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return vn(p) * 0.5 + vn(p * 2.03 + 1.7) * 0.3 + vn(p * 4.01 + 4.1) * 0.2;
}

// Du rouge sombre au blanc chaud, en bandes douces : le feu dessiné de la maquette.
vec3 fire_ramp(float h) {
	vec3 c = mix(vec3(0.6, 0.07, 0.02), vec3(1.0, 0.36, 0.05), smoothstep(0.0, 0.28, h));
	c = mix(c, vec3(1.0, 0.7, 0.18), smoothstep(0.3, 0.58, h));
	return mix(c, vec3(1.0, 0.95, 0.72), smoothstep(0.66, 0.95, h));
}

// La fumée : brun gris le jour, gris bleuté la nuit (la lune l'éclaire), jamais un trou noir. La poussière
// (UV2.y à 1, le séisme) : beige rosé le jour.
vec3 smoke_col(float dusty) {
	vec3 smoke = mix(vec3(0.3, 0.26, 0.24), vec3(0.17, 0.15, 0.19), night);
	vec3 dust = mix(vec3(0.62, 0.5, 0.44), vec3(0.2, 0.18, 0.21), night);
	return mix(smoke, dust, dusty);
}

void fragment() {
	int kind = int(COLOR.g * 8.0);
	float seed = COLOR.b * 31.0;
	float fade = COLOR.a;
	float q = UV2.x;
	float t = TIME;
	vec3 rgb = vec3(0.0);
	float a = 0.0;
	if (kind == 0) {
		// Une langue de feu. Le bruit monte : les pointes se déchirent et des lambeaux se détachent.
		vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
		// Elle ondule, de plus en plus vers le haut ; des remous montent le long du corps.
		p.x += (fbm(vec2(p.y * 2.2 - t * 1.6, seed)) - 0.5) * 0.5 * p.y;
		// Une goutte ronde en bas, effilée en haut.
		float w = 0.44 * sqrt(max(1.0 - p.y * 0.95, 0.0)) * smoothstep(-0.25, 0.3, p.y);
		float body = 1.0 - smoothstep(w * 0.3, w, abs(p.x));
		// Le bruit qui monte la ronge par plaques : des lambeaux se détachent du haut et s'envolent.
		float n = fbm(vec2(p.x * 2.4 + seed, p.y * 1.9 - t * 2.1));
		float n2 = vn(vec2(p.x * 5.5 - seed, p.y * 4.5 - t * 3.4));
		float h = body * (1.05 - p.y * 0.25) - (n * 0.7 + n2 * 0.3) * mix(0.25, 1.05, p.y);
		h *= smoothstep(0.0, 0.12, p.y);
		float on = smoothstep(0.02, 0.1, h);
		rgb = fire_ramp(h * 1.25) * on * gain * COLOR.r;
		a = on * cover;
	} else if (kind == 1) {
		// Le halo autour d'un feu : il ne fait qu'ajouter de la lumière.
		float r = length(UV - 0.5) * 2.0;
		float g = exp(-r * r * 3.5) * (1.0 - smoothstep(0.75, 1.0, r));
		g *= 0.85 + 0.15 * sin(t * 7.0 + seed) * sin(t * 4.3 + seed * 2.0);
		rgb = vec3(1.0, 0.42, 0.12) * g * 0.55 * COLOR.r * mix(0.35, 1.0, night);
	} else if (kind == 2) {
		// L'éclat de l'impact : une boule qui enfle vite, blanchit puis rougit, se déchire et part en fumée.
		vec2 d = (UV - 0.5) * 2.0;
		float r = length(d);
		float grow = 0.3 + 0.7 * (1.0 - pow(1.0 - q, 3.0));
		float n = fbm(d * 2.4 / grow + vec2(seed, -q * 2.5 - t * 0.3));
		float edge = 1.0 - r / grow + (n - 0.5) * 0.7;
		float heat = (edge * 1.9 + 0.15) * (1.0 - q * 1.15);
		float fa = smoothstep(0.02, 0.12, heat) * step(0.0, edge);
		float sa = smoothstep(0.0, 0.25, edge) * smoothstep(0.2, 0.5, q) * (1.0 - smoothstep(0.65, 1.0, q)) * 0.75;
		rgb = fire_ramp(heat) * fa * gain * COLOR.r + smoke_col(0.0) * sa * (1.0 - fa);
		a = max(fa * cover, sa);
	} else if (kind == 3) {
		// Une étincelle : un trait fin, la tête plus chaude que la queue (UV.y 1 à la tête).
		float g = (1.0 - smoothstep(0.05, 0.5, abs(UV.x - 0.5))) * smoothstep(0.0, 0.5, UV.y);
		rgb = fire_ramp(0.45 + UV.y * 0.5) * g * gain * 1.4 * COLOR.r;
		a = g * 0.25;
	} else if (kind == 4) {
		// La trace au sol : de la suie qui s'effiloche, et des braises qui rougeoient puis refroidissent.
		vec2 d = (UV - 0.5) * 2.0;
		float r = length(d);
		float n = fbm(d * 2.2 + seed);
		float soot = smoothstep(1.0, 0.4, r + (n - 0.5) * 0.55) * 0.25;
		float hot = 1.0 - q;
		// Pas d'anneau de lave : un cœur qui rougeoit et quelques braises, qui refroidissent vite.
		float spots = smoothstep(0.6, 0.78, fbm(d * 4.5 + seed * 2.0 + vec2(0.0, t * 0.15))) * smoothstep(0.6, 0.1, r);
		float core = smoothstep(0.35, 0.0, r);
		float h = (spots * 0.15 + core * 0.55) * hot * hot * hot;
		// Le jour, une suie brune et plus légère : sur le sable clair, du noir ferait des trous.
		a = soot * mix(0.5, 1.0, night);
		rgb = fire_ramp(h) * smoothstep(0.02, 0.15, h) * gain * COLOR.r + vec3(0.17, 0.12, 0.09) * a * (1.0 - night);
	} else if (kind == 7) {
		// L'éclat de la foudre : un cœur blanc et un halo bleuté, qui papillote et s'éteint vite.
		float r = length(UV - 0.5) * 2.0;
		float flick = 0.75 + 0.25 * step(0.5, fract(t * 23.0 + seed));
		float k = pow(1.0 - q, 2.0) * flick;
		float halo = exp(-r * r * 5.0) * (1.0 - smoothstep(0.7, 1.0, r));
		float core = exp(-r * r * 40.0);
		rgb = (vec3(0.55, 0.7, 1.0) * halo * mix(0.6, 1.2, night) + vec3(1.0) * core * 2.5) * k * COLOR.r;
	} else if (kind == 6) {
		// Une fissure dans le sol : UV.x en travers, UV.y le long (0 à son départ), q la part ouverte. La
		// pointe avance, la fente s'élargit et se resserre au hasard, ses lèvres claires, son fond noir.
		float along = UV.y;
		float open = smoothstep(along - 0.02, along + 0.06, q * 1.08);
		float n = vn(vec2(along * 38.0, seed)) * 0.7 + vn(vec2(along * 110.0, seed * 3.0)) * 0.3;
		float half = (0.25 + 0.75 * n) * open * smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.82, along);
		float sx = (UV.x - 0.5) * 2.0;
		float x = abs(sx);
		float core = (1.0 - smoothstep(half * 0.5, half * 0.9, x)) * step(0.001, half);
		// Une fente creuse : une paroi dans l'ombre, l'autre qui prend un peu de jour, le fond très sombre.
		float wall = smoothstep(half * 0.1, half * 0.85, x) * core;
		vec3 deep = mix(vec3(0.1, 0.06, 0.05), vec3(0.03, 0.025, 0.03), night);
		vec3 lit_wall = mix(vec3(0.42, 0.3, 0.24), vec3(0.1, 0.09, 0.11), night);
		vec3 inside = mix(deep, sx < 0.0 ? lit_wall : deep * 0.6, wall);
		// Les lèvres : le sable soulevé et éclairé au bord, puis une ombre douce sur le sol autour.
		float lip = (1.0 - smoothstep(half * 0.9, half * 1.5 + 0.06, x)) * (1.0 - core) * step(0.001, half);
		float shade = (1.0 - smoothstep(half, half * 2.6 + 0.12, x)) * (1.0 - core) * step(0.001, half);
		vec3 lip_col = mix(vec3(0.95, 0.82, 0.66), vec3(0.22, 0.2, 0.25), night);
		a = core * 0.95 + shade * 0.18;
		rgb = inside * core * 0.95 + lip_col * lip * (sx < 0.0 ? 0.28 : 0.1);
	} else {
		// Une bouffée de fumée qui monte, s'étale et se dissout.
		vec2 d = (UV - 0.5) * 2.0;
		float r = length(d);
		float n = fbm(d * 1.7 + vec2(seed, -q * 1.2 - t * 0.15));
		float s = smoothstep(1.0, 0.2, r + (n - 0.5) * 1.3) * smoothstep(0.0, 0.15, q) * (1.0 - smoothstep(0.4, 1.0, q));
		// Le bas de la bouffée garde un peu de la lueur de l'impact au début (UV2.y à 2 : la foudre, blanche
		// et bleutée, dans de la poussière claire).
		bool zap = UV2.y > 1.5;
		vec3 glow = zap ? vec3(0.95, 0.97, 1.0) : vec3(0.9, 0.35, 0.1);
		vec3 base = zap ? mix(vec3(0.7, 0.64, 0.6), vec3(0.42, 0.42, 0.5), night) : smoke_col(UV2.y);
		vec3 lit = mix(base, glow, smoothstep(zap ? 0.5 : 0.4, 0.0, q) * smoothstep(0.3, 1.0, UV.y) * (zap ? 0.8 : 0.5));
		rgb = lit * s * 0.45;
		a = s * 0.45;
	}
	ALBEDO = rgb * fade;
	ALPHA = clamp(a * fade, 0.0, 1.0);
}
