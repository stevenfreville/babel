// Le corps commun de clay.gdshader (un bâtiment intact) et de clay_hurt.gdshader (un bâtiment abîmé).
// Modèles faits dans Blender (tools/blender/models.py, meshy_import.py) : la couleur et les ombres douces
// des creux viennent d'une texture cuite. Alpha de la couleur de sommet sous 0,5 : surface qui s'allume la
// nuit, comme city.gdshader (décalé pour chaque maison par INSTANCE_CUSTOM.x).
//
// Avec HURT défini (clay_hurt.gdshader) : taches de suie, fissures, fenêtres éteintes, et au plus abîmé un
// morceau de toit arraché (on voit l'intérieur des murs, sombre). Tout est lisible sans barre ni chiffre :
// la vue par défaut n'affiche rien au-dessus des bâtiments (docs/ui-guidelines.md, la première règle).

global uniform float night;
global uniform float night_blue;   // désert : la nuit passe au bleu de lune (voir city.gdshader)
#include "res://shaders/tremor.gdshaderinc"
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.64, 0.3);
uniform float lamp_energy = 1.8;

varying float v_lamp;
varying vec3 v_tint;   // la teinte d'une pièce de maison (Homes._tinted) ; blanc partout ailleurs

#ifdef HURT
/** 1 : abîmé ; 2 : très abîmé (plus de la moitié de sa solidité perdue) */
uniform float hurt = 1.0;
uniform vec3 soot : source_color = vec3(0.2, 0.15, 0.12);
/** le morceau de toit arraché, dans le repère du modèle ; rayon 0 : aucun */
uniform vec3 bite_at = vec3(0.0);
uniform float bite_r = 0.0;
uniform float clip_y = 100000.0;   // une ruine : rien ne tient au-dessus (repère du modèle), au bord irrégulier
/** le bas et le haut du modèle, dans son repère : la suie monte vers le toit */
uniform vec2 span_y = vec2(0.0, 2.0);

varying vec3 v_local;
varying vec3 v_world;

float hurt_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float hurt_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hurt_hash(i), hurt_hash(i + vec3(1, 0, 0)), f.x), mix(hurt_hash(i + vec3(0, 1, 0)), hurt_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hurt_hash(i + vec3(0, 0, 1)), hurt_hash(i + vec3(1, 0, 1)), f.x), mix(hurt_hash(i + vec3(0, 1, 1)), hurt_hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}
#endif

#include "res://shaders/torch_light.gdshaderinc"
#include "res://shaders/clay_grain.gdshaderinc"
#include "res://shaders/sun_map.gdshaderinc"

varying float v_sun;     // au soleil (1) ou à l'ombre (0), pris dans fragment() pour light()

varying vec3 v_cg_pos;   // pour le grain : la position et la normale dans le monde, avant la secousse
varying vec3 v_cg_nrm;

// La peinture de la maison (TownGround.PAINTS, INSTANCE_CUSTOM.y ; 0 : celle du modèle) : elle remplace
// le bleu des portes de villa et du bandeau des palais, à la même clarté.
varying flat float v_paint;
varying flat float v_tone;   // la nuance d'argile de la maison (INSTANCE_CUSTOM.z, KingdomView.variant ; 0 : aucune)

vec3 paint_color(float k) {
	int i = int(k * 6.0);
	if (i == 1) return vec3(0.114, 0.275, 0.258);
	if (i == 2) return vec3(0.462, 0.136, 0.072);
	if (i == 3) return vec3(0.238, 0.319, 0.147);
	if (i == 4) return vec3(0.552, 0.323, 0.078);
	return vec3(0.117, 0.184, 0.332);
}

void vertex() {
	v_paint = INSTANCE_CUSTOM.y;
	v_tone = INSTANCE_CUSTOM.z;
	v_cg_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_cg_nrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	// Les maisons d'un coin de ville ne font qu'un maillage : le pied de chacune est dans UV2 (0 ailleurs).
	VERTEX = tremor_at(VERTEX, (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xyz, TIME);
	v_tint = COLOR.rgb;
	// Au désert (night_blue), presque toutes les fenêtres s'allument, comme sur la maquette de nuit.
	float th = fract(COLOR.a * 2.0833 + INSTANCE_CUSTOM.x) * mix(1.8, 1.05, night_blue);
	v_lamp = step(COLOR.a, 0.49) * smoothstep(th, th + 0.08, night);
#ifdef HURT
	// Abîmé, il loge moitié moins : une fenêtre sur deux s'éteint ; très abîmé, toutes.
	v_lamp *= hurt > 1.5 ? 0.0 : step(0.5, fract(COLOR.a * 7.31 + INSTANCE_CUSTOM.x * 3.0));
	v_local = VERTEX;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
}

void fragment() {
#ifdef HURT
	if (v_local.y > clip_y + hurt_noise(v_local * 3.5) * 0.4 - 0.2) {
		discard;
	}
	if (bite_r > 0.0) {
		// Un bord irrégulier, en grosses dents (un bruit fin laissait des trous en poivre autour).
		float jag = hurt_noise(v_local * 3.5) * 0.5;
		if (length(v_local - bite_at) < bite_r * (0.75 + jag)) {
			discard;
		}
	}
#endif
	ALBEDO = texture(albedo_tex, UV).rgb * v_tint;
	if (v_paint > 0.0) {
		vec3 c = ALBEDO;
		float mx = max(c.r, max(c.g, c.b));
		float sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, 0.001);
		float m = smoothstep(0.01, 0.05, c.b - c.r) * smoothstep(0.18, 0.32, sat);
		vec3 paint = paint_color(v_paint);
		float lum = dot(c, vec3(0.3, 0.55, 0.15));
		ALBEDO = mix(c, paint * (lum / max(dot(paint, vec3(0.3, 0.55, 0.15)), 0.001)), m);
	}
	if (v_tone > 0.0) {
		int t = int(v_tone * 5.0);
		vec3 k = t == 1 ? vec3(1.07, 1.04, 0.98) : t == 2 ? vec3(0.93, 0.91, 0.90) : t == 3 ? vec3(1.04, 0.97, 0.92) : vec3(0.98, 1.0, 0.95);
		ALBEDO *= k;
	}
	ALBEDO *= clay_grain_k(v_cg_pos, normalize(v_cg_nrm));
	v_sun = sun_lit(v_cg_pos, normalize(v_cg_nrm));
#ifdef HURT
	// Noirci par le haut, comme après un feu : la suie monte vers le toit, en bord doux et irrégulier
	// (bruit pris dans le monde : deux bâtiments abîmés n'ont pas le même), plus haut et plus sombre
	// quand il est très abîmé. Pas de taches partout : ça faisait un pelage de vache.
	float h = (v_local.y - span_y.x) / max(span_y.y - span_y.x, 0.01);
	float n = hurt_noise(v_world * 1.3) * 0.65 + hurt_noise(v_world * 3.1) * 0.35;
	float reach = hurt > 1.5 ? 0.35 : 0.6;
	float stain = smoothstep(reach, reach + 0.45, h + (n - 0.5) * 0.55) * (hurt > 1.5 ? 0.72 : 0.5);
	// Fissures : les crêtes fines d'un bruit étiré en hauteur, sur une partie des murs seulement.
	float ridge = abs(hurt_noise(v_world * vec3(2.2, 1.1, 2.2)) - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.025, ridge)) * smoothstep(0.5, 0.6, hurt_noise(v_world * 0.7 + 7.0));
	ALBEDO = mix(ALBEDO, soot, max(stain, crack * (hurt > 1.5 ? 0.6 : 0.4)));
	// Par le trou du toit, l'intérieur des murs (faces arrière, retournées par Godot) : dans l'ombre.
	ALBEDO *= FRONT_FACING ? vec3(1.0) : vec3(0.5, 0.42, 0.36);
#endif
	vec4 burn = burn_at((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ALBEDO *= 1.0 - burn.a;
	float lum = dot(ALBEDO, vec3(0.3, 0.55, 0.15));
	float blue = night * night_blue;
	// La nuit, l'argile garde un peu de chaleur (la lueur des fenêtres et des torches alentour).
	// Au désert, elle passe plutôt au bleu de lune.
	EMISSION = lamp_color * lamp_energy * v_lamp + ALBEDO * vec3(1.0, 0.6, 0.35) * 0.12 * night * (1.0 - blue);
	if (night > 0.01) {
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		EMISSION += ALBEDO * torch_light(wp, wn, night);
	}
	ALBEDO = mix(ALBEDO, lum * vec3(0.8, 0.88, 1.0), blue);
	EMISSION += burn.rgb;
}

// Même lumière enveloppante que la cité faite en code.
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
	DIFFUSE_LIGHT += sun_wrap(d, v_sun) * ATTENUATION * LIGHT_COLOR / PI;
	moon_sheen(NORMAL, LIGHT, VIEW, LIGHT_COLOR / PI, ATTENUATION * v_sun, INV_VIEW_MATRIX, VIEW_MATRIX, DIFFUSE_LIGHT);
}
