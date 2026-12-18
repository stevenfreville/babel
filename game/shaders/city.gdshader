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
// Les rues de la ville, qui s'embellissent avec la tour (KingdomView.EMB_*) : pave_k 2, des pavés ; 3, de
// grandes dalles ; 4, du marbre ivoire. street_map : 0,5 au bord de la
// rue, plus vers son milieu (KingdomView._street_map, STREET_SOFT 1,2 m), posé par street_rect.
uniform float pave_k = 0.0;
uniform sampler2D street_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 street_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Le pied des bâtiments (scripts/kingdom/yards.gd ; Steven, 18 décembre : la terre battue). yard_map : rouge, la
// distance à l'emprise de chaque bâtiment (1 au mur, 0 à 1,6 m) ; vert, pareil pour l'allée de sa porte à sa rue ;
// bleu, la distance au pied exact de ses murs (0,8 au mur, 0 à 55 cm), pour l'ombre de contact. Posée par yard_rect.
uniform float yard_k = 0.0;
uniform sampler2D yard_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 yard_rect = vec4(0.0, 0.0, 1.0, 1.0);

// Le désert qui reverdit avec la tour (scripts/kingdom/greening.gd, Greening.ROWS) : la part d'herbe dans les murs,
// autour d'eux et partout ailleurs ; jusqu'où elle va autour des murs et depuis l'eau, en mètres ; la terre
// craquelée du début ; la fraîcheur de l'herbe ; le lit à sec. riv_* : le tracé du fleuve (KingdomMap).
// Tout ce qui varie lentement est pris aux sommets ; le détail vient d'une tuile faite d'avance (ground_noise :
// rouge, les plaques ; vert, les craquelures ; bleu, les brins), lue deux fois : pas un bruit calculé par pixel.
uniform float green_on = 0.0;
uniform vec3 green_cov = vec3(0.0);
uniform vec2 green_reach = vec2(4.0, 0.0);
uniform float green_arid = 0.0;
uniform float green_fresh = 0.0;
uniform float green_bed = 0.0;
uniform float green_wall = 20.0;
uniform vec4 riv_line = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec2 riv_side = vec2(0.0, 1.0);
uniform vec4 riv_wave = vec4(0.0);
uniform sampler2D ground_noise : filter_linear_mipmap, repeat_enable, hint_default_black;
const float GREEN_TILE = 24.0;   // côté de la tuile, en mètres (tools/sol_verdure_texture.py)
const float CREEK_HALF = 4.5;    // demi-largeur de l'eau (KingdomMap)

varying vec3 v_albedo;
varying vec3 v_albedo_day;   // la couleur de jour : celle que les torches éclairent
varying float v_lamp;
varying vec2 v_ground;       // position au sol (x, z) pour les rides du sable
varying vec3 v_sand;         // sable : décalage lent des rides, leur netteté, la tache (voir sand_slow)
varying vec2 v_slope;        // sable : la pente des petites bosses (sand_bump), prise aux sommets
varying vec2 v_grain;        // sable : la teinte des grandes marbrures et où sèment les cailloux (sand_grain)
varying vec3 v_green;        // sable : la part d'herbe hors des murs, celle des berges, et la teinte (grandes plaques)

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

// La distance au bord de l'eau, en mètres (négative dans le lit). Le fleuve s'élargit au loin, comme Desert.river_half.
float river_bank(vec2 g) {
	vec2 q = g - riv_line.xy;
	float u = dot(q, riv_line.zw);
	float off = abs(dot(q, riv_side) - riv_wave.x * sin(u * riv_wave.y + riv_wave.z) + riv_wave.w * u * u);
	return off - CREEK_HALF * mix(1.0, 2.2, smoothstep(green_wall + 9.0, 140.0, length(g)));
}

// L'herbe, là où la tuile passe sous la part voulue : `cov` 0 rien, 1 partout, des bords doux entre les deux
// (`soft`), plus fondus au loin : sur les collines, des taches nettes feraient une carte.
float grass_at(float cov, float patches, float soft) {
	float t = mix(1.0 + soft, -soft, cov);
	return smoothstep(t - soft, t + soft, patches);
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
	v_green = vec3(0.0);
	if (ripple > 0.0) {
		if (green_on > 0.0) {
			float bank_d = river_bank(v_ground);
			float around = 1.0 - smoothstep(green_wall + green_reach.x * 0.6, green_wall + green_reach.x * 1.3 + 2.0, length(v_ground));
			float bank = green_reach.y > 0.0 ? 1.0 - smoothstep(0.1 + green_reach.y * 0.35, 0.3 + green_reach.y, bank_d) : 0.0;
			v_green = vec3(max(around * green_cov.y, max(bank, green_cov.z)), bank,
					sand_noise(v_ground * 0.09 + 11.0) * 0.6 + sand_noise(v_ground * 0.33) * 0.4);
			// Le lit à sec : une terre grise, un peu plus sombre que le sable.
			float bed = green_bed * (1.0 - smoothstep(0.2, 2.4, bank_d));
			v_albedo_day *= mix(vec3(1.0), vec3(0.68, 0.6, 0.56), bed);
			v_albedo *= mix(vec3(1.0), mix(vec3(0.68, 0.6, 0.56), vec3(0.64), night), bed);
		}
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
	vec3 day_col = v_albedo_day;   // la couleur de jour : celle que les torches éclairent
	if (ripple > 0.0) {
		ALBEDO *= sand_shade(v_ground, v_sand);
		if (grain_k > 0.0) {
			ALBEDO *= mix(vec3(1.0), sand_grain(v_ground, v_grain), grain_k);
		}
		float foot = 0.0;   // l'usure brute des chemins : l'herbe et les craquelures s'y arrêtent
		float yard = 0.0;   // la terre battue au pied des bâtiments : pareil
		float contact = 0.0;
		if (yard_k > 0.0) {
			vec3 feet = texture(yard_map, (v_ground - yard_rect.xy) * yard_rect.zw).rgb;
			contact = clamp(feet.b * 1.25, 0.0, 1.0);
			if (feet.r + feet.g > 0.0) {
				// Le sol s'use là où l'on vit : pleine au pied des murs, la terre se fond vers 55 cm, d'un bord qui
				// ondule un peu ; l'allée de la porte, plus étroite, va jusqu'à la rue.
				vec2 d = (1.0 - feet.rg) * 1.6;
				float rag = sand_noise(v_ground * 1.1 + 4.0) * 0.65 + sand_noise(v_ground * 2.9) * 0.35 - 0.5;
				yard = 1.0 - smoothstep(0.1, 1.0, d.x + rag * 0.45);
				yard = max(yard, 1.0 - smoothstep(0.0, 0.6, d.y + rag * 0.3)) * yard_k;
				// Tassée, un peu plus sombre et plus rose que le sable, comme les chemins.
				ALBEDO *= mix(vec3(1.0), vec3(0.9, 0.83, 0.77), smoothstep(0.25, 0.75, yard));
			}
		}
		if (trail_k > 0.0) {
			// La terre tassée des chemins : plus sombre et plus rose, aux bords effilochés.
			foot = texture(trail_map, (v_ground - trail_rect.xy) * trail_rect.zw).r;
			float wear = foot;
			wear = smoothstep(0.3, 0.75, wear + (sand_noise(v_ground * 2.2) - 0.5) * 0.45);
			float steps = sand_noise(v_ground * 5.0);
			ALBEDO *= mix(vec3(1.0), vec3(0.88, 0.8, 0.74) * (0.96 + steps * 0.08), wear * trail_k);
		}
		if (green_on > 0.0) {
			vec3 tile = texture(ground_noise, v_ground / GREEN_TILE).rgb;
			// La même tuile, tournée et plus petite : les brins, et de quoi cacher la répétition des plaques.
			vec3 fine = texture(ground_noise, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * v_ground / 6.3).rgb;
			if (green_arid > 0.0) {
				// La terre morte : moins de couleur, et des craquelures par plaques.
				vec3 dead = dot(ALBEDO, vec3(0.3, 0.55, 0.15)) * vec3(1.02, 0.93, 0.83);
				ALBEDO = mix(ALBEDO, dead, green_arid * 0.62 * (1.0 - night));
				float crack = (1.0 - smoothstep(0.05, 0.24, tile.g)) * smoothstep(0.3, 0.6, v_green.z);
				ALBEDO *= 1.0 - crack * (1.0 - foot * 0.8) * (1.0 - smoothstep(0.2, 0.6, yard)) * 0.4 * green_arid;
			}
			float dist = length(v_ground);
			float walls = 1.0 - smoothstep(green_wall - 0.7, green_wall - 0.1, dist);
			float cov = mix(v_green.x, max(green_cov.x, v_green.y), walls);
			float grass = grass_at(cov, tile.r * 0.84 + fine.r * 0.16, mix(0.2, 0.75, smoothstep(green_wall + 18.0, 110.0, dist))) * (1.0 - smoothstep(0.3, 0.62, foot));
			// L'herbe s'éclaircit vers les murs : des brins d'abord (la tuile fine), puis plus rien.
			grass *= 1.0 - smoothstep(0.3, 0.7, yard + (fine.b - 0.5) * 0.5);
			if (grass > 0.0) {
				// Sèche et blonde d'abord, puis un vert sauge, jamais vif.
				vec3 lush = mix(vec3(0.554, 0.538, 0.274), vec3(0.434, 0.551, 0.259), green_fresh);
				vec3 col = mix(vec3(0.656, 0.554, 0.274), lush, clamp(green_fresh * 1.1 + v_green.z * 0.7 - 0.25, 0.0, 1.0));
				col *= 0.9 + v_green.z * 0.2 + (fine.b - 0.5) * 0.17;
				day_col = mix(day_col, col, grass);
				col = mix(col, dot(col, vec3(0.3, 0.55, 0.15)) * night_tint * night_dim, night * max(night_blue, blue_min));
				ALBEDO = mix(ALBEDO, col, grass);
			}
		}
		float flat_k = 0.0;
		if (pave_k > 0.0) {
			// Les rues : un bord net (la distance au bord, lissée au pixel), une bordure de pierre de 16 cm,
			// et dedans le pavage.
			float s = texture(street_map, (v_ground - street_rect.xy) * street_rect.zw).r;
			float aa = max(fwidth(s), 0.004);
			float inside = smoothstep(0.5 - aa, 0.5 + aa, s);
			if (inside > 0.0) {
				float gold = step(3.5, pave_k);   // l'âge d'or : une bordure dorée, deux fois plus large
				float edge = mix(0.633, 0.75, gold);
				float curb = 1.0 - smoothstep(edge - aa, edge + aa, s);
				float lum = dot(v_albedo, vec3(0.3, 0.55, 0.15));
				vec3 kerb = mix(v_albedo, vec3(lum), 0.45) * 0.86 * (0.95 + 0.1 * sand_hash(floor(v_ground * 3.3)));
				kerb = mix(kerb, mix(v_albedo, vec3(lum), 0.6) * vec3(1.1, 0.95, 0.61), gold);
				vec3 fill = pave_color(v_ground, pave_k, v_albedo);
				ALBEDO = mix(ALBEDO, mix(fill, kerb, curb), inside);
				flat_k = inside;
			}
		}
		if (relief_k > 0.0) {
			// Le modelé des bosses : leur pente penche la normale du sol ; au loin, il s'efface. Plat sous les pavés.
			vec2 slope = v_slope * 0.22 * relief_k * (1.0 - flat_k) * (1.0 - smoothstep(0.15, 0.6, fwidth(v_ground.x) + fwidth(v_ground.y)));
			vec3 nw = normalize(vec3(-slope.x, 1.0, -slope.y));
			NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
		}
		if (contact > 0.0) {
			// L'ombre de contact : serrée au ras des murs, fondue en 50 cm. Sur les pavés comme sur le sable.
			vec3 dim = mix(vec3(1.0), vec3(0.46, 0.42, 0.52), contact * contact * 0.85 * yard_k);
			ALBEDO *= dim;
			day_col *= dim;
		}
	}
	EMISSION = lamp_color * lamp_energy * v_lamp;
	v_sun = sun_lit((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (night > 0.01) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		EMISSION += day_col * torch_light(wp, wn, night);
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
