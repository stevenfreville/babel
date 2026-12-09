// Ville et tour : couleurs de sommets en sRGB, éclairage mat.
// Alpha sous 0,5 : surface qui s'allume la nuit. L'alpha donne l'ordre d'allumage,
// décalé pour chaque maison par INSTANCE_CUSTOM.x (0 hors MultiMesh).
shader_type spatial;
render_mode specular_disabled;

global uniform float night;
// Désert de l'appli (DayCycle.desert) : la nuit, le sable et l'argile passent au bleu de lune,
// comme sur la maquette de nuit. Seules les fenêtres et les torches restent chaudes. 0 ailleurs.
global uniform float night_blue;
// Plus de soleil reçu le jour : le sable du désert, plus clair que l'argile des maisons.
uniform float light_gain = 1.0;
// La nuit au désert, l'albédo est multiplié par ce nombre (le sable, plus sombre que l'argile).
uniform float night_dim = 1.0;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.64, 0.3);
uniform float lamp_energy = 1.8;
// Le sable du désert seulement (0 ailleurs) : des rides de vent et de grandes taches à peine plus
// claires ou plus sombres, comme sur la maquette du sol. ripple_dir : d'où souffle le vent (x, z).
uniform float ripple = 0.0;
uniform vec2 ripple_dir = vec2(1.0, 0.0);
uniform float ripple_len = 0.85;     // écart entre deux rides, en mètres
uniform vec3 night_tint = vec3(0.8, 0.88, 1.0);   // la teinte de nuit (la pluie de feu la tire vers le mauve)
uniform float blue_min = 0.0;   // le sable garde toujours sa nuit, même quand l'argile la perd (pluie de feu)
// Pas de rides dans la ville (jusqu'à ce rayon autour de la tour, en mètres) : elles reviennent
// doucement au-delà, sur ripple_fade mètres (Steven, 9 décembre : les rainures coupaient les maisons du sol).
uniform float ripple_clear = 0.0;
uniform float ripple_fade = 8.0;
// La texture du sable (Steven, 9 décembre : A + B + C, art/progression/rendu-godot/sol-texture-propositions.jpg),
// réglée par KingdomView._ground_texture : grain_k, un grain fin, des marbrures et de petits cailloux
// peints ; relief_k, de petites bosses que le soleil modèle ; trail_k, la terre tassée des chemins
// (trail_map, l'usure posée au sol par trail_rect : x0, z0, 1 / côté).
uniform float grain_k = 0.0;
uniform float relief_k = 0.0;
uniform float trail_k = 0.0;
uniform sampler2D trail_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 trail_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Les rues de la ville, qui s'embellissent avec la tour (KingdomView.EMB_*) : pave_k 1, une bordure de pierre
// sur la terre ; 2, des pavés ; 3, de grandes dalles ; 4, du marbre ivoire. street_map : 0,5 au bord de la
// rue, plus vers son milieu (KingdomView._street_map, STREET_SOFT 1,2 m), posé par street_rect.
uniform float pave_k = 0.0;
uniform sampler2D street_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 street_rect = vec4(0.0, 0.0, 1.0, 1.0);

varying vec3 v_albedo;
varying vec3 v_albedo_day;   // la couleur de jour : celle que les torches éclairent
varying float v_lamp;
varying vec2 v_ground;       // position au sol (x, z) pour les rides du sable
varying vec3 v_sand;         // sable : décalage lent des rides, leur netteté, la tache (voir sand_slow)
varying vec2 v_slope;        // sable : la pente des petites bosses (sand_bump), prise aux sommets
varying vec2 v_grain;        // sable : la teinte des grandes marbrures et où sèment les cailloux (sand_grain)

#include "res://shaders/torch_light.gdshaderinc"
#include "res://shaders/tremor.gdshaderinc"
#include "res://shaders/sun_map.gdshaderinc"

varying float v_sun;         // au soleil (1) ou à l'ombre (0), pris dans fragment() pour light()

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

float sand_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sand_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sand_hash(i), sand_hash(i + vec2(1.0, 0.0)), f.x),
			mix(sand_hash(i + vec2(0.0, 1.0)), sand_hash(i + vec2(1.0, 1.0)), f.y), f.y);
}

// Ce qui change lentement sur le sable, calculé aux sommets (le sol est fin près de la ville) :
// x, le décalage qui tord les rides ; y, leur force : par plaques aux bords flous, rien entre elles ni
// dans la ville ; z, de grandes taches à peine plus claires ou plus sombres.
vec3 sand_slow(vec2 g) {
	vec2 w = normalize(ripple_dir);
	float a = dot(g, w);
	float b = dot(g, vec2(-w.y, w.x));
	float warp = 1.1 * sin(b * 0.21 + 0.8 * sin(a * 0.09))
			+ 0.45 * sin(b * 0.57 + a * 0.13 + 1.7)
			+ 0.6 * (sand_noise(g * 0.18) - 0.5);
	// Des plaques de rides de 10 à 25 m, aux contours tordus (deux bruits), qui se fondent dans le sable lisse.
	float clump = sand_noise(g * 0.05 + 3.1) * 0.7 + sand_noise(g * 0.13 + 8.4) * 0.3;
	float strength = smoothstep(0.46, 0.72, clump);
	strength *= smoothstep(ripple_clear, ripple_clear + ripple_fade, length(g));
	float patch = (sand_noise(g * 0.07) - 0.5) * 0.07 + (sand_noise(g * 0.023 + 7.3) - 0.5) * 0.05;
	return vec3(warp, strength, patch);
}

// Les rides de vent, toutes dans le même sens : un flanc clair face au vent, un creux plus sombre
// derrière la crête, en pentes douces (pas de trait net). Elles s'effacent quand elles deviennent trop
// fines à l'écran (pas de moiré).
float sand_shade(vec2 g, vec3 slow) {
	float phase = dot(g, normalize(ripple_dir)) / ripple_len + slow.x;
	float f = fract(phase);
	float lee = smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.2, 0.55, f));
	float stoss = smoothstep(0.5, 0.85, f) * (1.0 - smoothstep(0.85, 1.0, f));
	float fade = 1.0 - smoothstep(0.12, 0.3, fwidth(phase));
	float r = (stoss * 0.03 - lee * 0.06) * fade * slow.y;
	return 1.0 + (r + slow.z) * ripple;
}

// A : un grain fin qui s'efface au loin, des marbrures de 1 à 3 m un peu plus roses ou plus jaunes,
// et de petits cailloux sombres ou clairs, semés par endroits seulement (des plaques de quelques mètres).
// slow : ce qui change lentement, pris aux sommets (grain_slow) : x la teinte, y où sèment les cailloux.
vec2 grain_slow(vec2 g) {
	return vec2(smoothstep(0.35, 0.75, sand_noise(g * 0.33 + 9.0)), smoothstep(0.55, 0.75, sand_noise(g * 0.25 + 5.0)));
}

vec3 sand_grain(vec2 g, vec2 slow) {
	float fine = sand_noise(g * 7.0) - 0.5;
	fine *= 1.0 - smoothstep(0.25, 0.7, fwidth(g.x * 7.0) + fwidth(g.y * 7.0));
	float mott = sand_noise(g * 0.7 + 2.0) * 0.6 + sand_noise(g * 2.1) * 0.4 - 0.5;
	vec3 k = vec3(1.0 + fine * 0.1 + mott * 0.12);
	k *= mix(vec3(1.0), vec3(1.035, 0.97, 0.92), slow.x);
	vec2 cell = floor(g * 2.5);
	float h = sand_hash(cell);
	if (h > 1.0 - 0.22 * slow.y) {
		vec2 at = (cell + 0.2 + 0.6 * vec2(sand_hash(cell + 3.1), sand_hash(cell + 7.7))) / 2.5;
		float r = 0.025 + 0.045 * sand_hash(cell + 1.3) * sand_hash(cell + 4.2);
		float d = length((g - at) * vec2(1.0, 1.0 + 0.6 * sand_hash(cell + 2.2)));
		float aa = fwidth(d) + 0.004;
		float dot_k = 1.0 - smoothstep(r - aa, r + aa, d);
		k *= mix(vec3(1.0), sand_hash(cell + 9.9) > 0.7 ? vec3(1.06, 1.04, 1.01) : vec3(0.8, 0.73, 0.68), dot_k);
	}
	return k;
}

// B : la hauteur des petites bosses du sable, de 2 à 6 m, allongées en travers du vent. Des ondes
// lisses tordues les unes par les autres (un bruit par cases laisserait des cassures en escalier).
float sand_bump(vec2 g) {
	vec2 w = normalize(ripple_dir);
	float a = dot(g, w);
	float b = dot(g, vec2(-w.y, w.x));
	float h = sin(a * 1.1 + 1.6 * sin(b * 0.31 + 0.7 * sin(a * 0.23)));
	h += 0.6 * sin(a * 0.57 - b * 0.42 + 2.0 * sin(b * 0.19 + a * 0.11) + 1.3);
	h += 0.35 * sin(b * 0.83 + a * 0.36 + 1.5 * sin(a * 0.41 - 0.6));
	return h * 0.5;
}

// La pente des bosses, prise en avant sur 20 cm. Aux sommets : les bosses font plusieurs mètres et le
// sol est fin près de la ville ; trois fois sand_bump par pixel coûterait cher au téléphone.
vec2 bump_slope(vec2 g) {
	float e = 0.2;
	float h0 = sand_bump(g);
	return vec2(sand_bump(g + vec2(e, 0.0)) - h0, sand_bump(g + vec2(0.0, e)) - h0) / e;
}

// Le pavage d'une rue (pave_k 2 à 4), tiré de la couleur du sable `base` (linéaire, teinte de nuit comprise) :
// le sable est plus éclairé que le reste (light_gain), une couleur fixe y paraît sombre. Plus pâle et plus
// grise que lui, d'autant plus que la marche est haute ; le marbre ivoire a des joints d'or doux.
// Des rangs décalés d'un demi-pavé, chaque pierre de sa teinte ; quand les joints deviennent trop fins à
// l'écran, la teinte moyenne (pas de moiré).
vec3 pave_color(vec2 g, float k, vec3 base) {
	float size = k < 2.5 ? 0.3 : (k < 3.5 ? 0.62 : 0.8);
	float lum = dot(base, vec3(0.3, 0.55, 0.15));
	vec3 stone = mix(base, vec3(lum), k < 2.5 ? 0.42 : (k < 3.5 ? 0.5 : 0.62)) * (k < 2.5 ? 1.04 : (k < 3.5 ? 1.08 : 1.11));
	vec3 joint = k < 3.5 ? stone * 0.78 : base * 0.95;
	float jw = k < 2.5 ? 0.075 : 0.04;
	vec2 q = g / size;
	float row = floor(q.y);
	q.x += mod(row, 2.0) * 0.5;
	vec2 cell = vec2(floor(q.x), row);
	vec2 f = fract(q);
	float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float aa = fwidth(q.x) + fwidth(q.y);
	float j = 1.0 - smoothstep(jw - aa * 0.5, jw + aa * 0.5, e);
	float fade = 1.0 - smoothstep(0.2, 0.5, aa);
	vec3 c = stone * (1.0 + (sand_hash(cell) - 0.5) * (k < 2.5 ? 0.12 : 0.06));
	// Les pavés sont bombés : un peu plus sombres vers leurs bords.
	c *= k < 2.5 ? 0.94 + 0.06 * smoothstep(0.0, 0.3, e) : 1.0;
	float frac = 1.0 - (1.0 - 2.0 * jw) * (1.0 - 2.0 * jw);
	vec3 avg = mix(stone, joint, frac);
	return mix(avg, mix(c, joint, j), fade);
}

void vertex() {
	VERTEX = tremor(VERTEX, MODEL_MATRIX, TIME);
	// Au désert (night_blue), presque toutes les fenêtres s'allument, comme sur la maquette de nuit.
	float th = fract(COLOR.a * 2.0833 + INSTANCE_CUSTOM.x) * mix(1.8, 1.05, night_blue);
	v_lamp = step(COLOR.a, 0.49) * smoothstep(th, th + 0.08, night);
	v_albedo = to_linear(COLOR.rgb);
	v_albedo_day = v_albedo;
	float lum = dot(v_albedo, vec3(0.3, 0.55, 0.15));
	v_albedo = mix(v_albedo, lum * night_tint * night_dim, night * max(night_blue, blue_min));
	v_ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	v_sand = vec3(0.0);
	v_slope = vec2(0.0);
	v_grain = vec2(0.0);
	if (ripple > 0.0) {
		v_sand = sand_slow(v_ground);
		if (relief_k > 0.0) {
			v_slope = bump_slope(v_ground);
		}
		if (grain_k > 0.0) {
			v_grain = grain_slow(v_ground);
		}
	}
}

void fragment() {
	ALBEDO = v_albedo;
	if (ripple > 0.0) {
		ALBEDO *= sand_shade(v_ground, v_sand);
		if (grain_k > 0.0) {
			ALBEDO *= mix(vec3(1.0), sand_grain(v_ground, v_grain), grain_k);
		}
		if (trail_k > 0.0) {
			// La terre tassée des chemins : plus sombre et plus rose, aux bords effilochés.
			float wear = texture(trail_map, (v_ground - trail_rect.xy) * trail_rect.zw).r;
			wear = smoothstep(0.3, 0.75, wear + (sand_noise(v_ground * 2.2) - 0.5) * 0.45);
			float steps = sand_noise(v_ground * 5.0);
			ALBEDO *= mix(vec3(1.0), vec3(0.88, 0.8, 0.74) * (0.96 + steps * 0.08), wear * trail_k);
		}
		float flat_k = 0.0;
		if (pave_k > 0.0) {
			// Les rues : un bord net (la distance au bord, lissée au pixel), une bordure de pierre de 16 cm,
			// et dedans la terre (pave_k 1) ou le pavage.
			float s = texture(street_map, (v_ground - street_rect.xy) * street_rect.zw).r;
			float aa = max(fwidth(s), 0.004);
			float inside = smoothstep(0.5 - aa, 0.5 + aa, s);
			if (inside > 0.0) {
				float curb = 1.0 - smoothstep(0.633 - aa, 0.633 + aa, s);
				float lum = dot(v_albedo, vec3(0.3, 0.55, 0.15));
				vec3 kerb = mix(v_albedo, vec3(lum), 0.45) * (pave_k < 1.5 ? 1.1 : 0.86) * (0.95 + 0.1 * sand_hash(floor(v_ground * 3.3)));
				vec3 fill = pave_k < 1.5 ? ALBEDO : pave_color(v_ground, pave_k, v_albedo);
				ALBEDO = mix(ALBEDO, mix(fill, kerb, curb), inside);
				flat_k = pave_k < 1.5 ? inside * curb : inside;
			}
		}
		if (relief_k > 0.0) {
			// Le modelé des bosses : leur pente penche la normale du sol ; au loin, il s'efface. Plat sous les pavés.
			vec2 slope = v_slope * 0.22 * relief_k * (1.0 - flat_k) * (1.0 - smoothstep(0.15, 0.6, fwidth(v_ground.x) + fwidth(v_ground.y)));
			vec3 nw = normalize(vec3(-slope.x, 1.0, -slope.y));
			NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		}
	}
	EMISSION = lamp_color * lamp_energy * v_lamp;
	v_sun = sun_lit((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (night > 0.01) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		EMISSION += v_albedo_day * torch_light(wp, wn, night);
	}
	vec4 burn = burn_at((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ALBEDO *= 1.0 - burn.a;
	EMISSION += burn.rgb;
}

// Lumière enveloppante (demi-Lambert) : les faces à l'ombre gardent un modelé doux
// au lieu de tomber dans le brun foncé, comme sur les planches de la bible.
// La nuit au désert, un reflet de lune doux, vers la lune telle qu'on la voit (basse sur l'horizon) :
// le sable s'éclaire vers le fleuve et le haut des toits brille un peu, le premier plan reste sombre.
void moon_sheen(vec3 n, vec3 l, vec3 v, vec3 col, float att, mat4 inv_view, mat4 view, inout vec3 diff) {
	float k = night * night_blue;
	if (k > 0.0) {
		vec3 lw = (inv_view * vec4(l, 0.0)).xyz;
		lw = normalize(vec3(lw.x, lw.y * 0.3, lw.z));
		vec3 lv = (view * vec4(lw, 0.0)).xyz;
		float h = max(dot(n, normalize(lv + v)), 0.0);
		diff += col * att * (pow(h, 16.0) * 0.9 + pow(h, 120.0) * 0.5) * k;
	}
}

void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += sun_wrap(d, v_sun) * ATTENUATION * LIGHT_COLOR / PI * mix(light_gain, 1.0, night);
	moon_sheen(NORMAL, LIGHT, VIEW, LIGHT_COLOR / PI, ATTENUATION * v_sun, INV_VIEW_MATRIX, VIEW_MATRIX, DIFFUSE_LIGHT);
}
