// Une masse de la calamité en image plate (MassCards) : la forme et la matière viennent d'une image
// générée (grise, sans lumière peinte, détourée), la lumière vient de la scène. Le relief est déduit de
// l'image : l'opacité floutée donne le gros volume, le gris (les creux plus sombres) le détail. Le carré se
// tient debout face à la caméra ; il est éclairé par le soleil, la lune et l'ambiance du jeu.
// La pluie de feu l'éclaire par en dessous (fire) : une lueur orangée qui vacille, par plaques.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled, diffuse_lambert, fog_disabled, shadows_disabled;

global uniform float night;
uniform sampler2D mass_tex : source_color, filter_linear_mipmap, repeat_disable;
// La matière de la calamité dévoilée (le sable, la poussière, l'orage), fondue sur celle de la masse sans nom.
uniform sampler2D look_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float look_mix = 0.0;
uniform vec3 tint : source_color = vec3(0.72, 0.68, 0.78);
uniform float relief = 6.0;     // force du relief déduit de l'image
uniform float detail = 1.2;     // part du gris (les creux) dans le relief
uniform float ao = 0.65;        // assombrissement des creux
uniform float under = 0.35;     // le dessous de la masse, plus sombre
uniform float fade = 1.0;
uniform bool flip = false;
uniform float backlight = 0.25;
uniform float seed = 0.0;
uniform float boil = 1.0;       // la fumée roule sur elle-même
uniform bool grounded = true;   // posée au sol : le pied se fond dans la poussière
uniform float base_y = 0.0;     // la hauteur du sable sous la carte : le pied s'efface en y arrivant
uniform float foot_h = 6.0;     // sur cette hauteur (m)
uniform float edge = 0.0;
uniform float up_normal = 0.0;  // le relief penche vers le ciel : une carte debout prend le soleil comme le sol       // les bords gauche et droit de l'image s'effacent (le sable : ses côtés sont nets)
uniform float foot_veil = 0.6;  // le voile de l'air au pied
uniform float self_lit = 0.0;   // 1 : la carte porte sa couleur (tint) sans attendre la lumière de la scène
                                // (les traînées de sable, que le GPU du Pixel éclairait mal)
uniform float soft = 0.0;       // loin, les détails se perdent (0 net, 1 très flou)
// Le brouillard de la scène délavait la masse : on n'en garde qu'une part, à la couleur du ciel (MassCards).
uniform vec3 haze : source_color = vec3(0.75);
uniform float haze_amount = 0.3;
uniform float fire = 0.0;
uniform vec3 fire_col : source_color = vec3(1.0, 0.42, 0.18);

varying vec3 v_right;
varying vec3 v_world;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	right = normalize(vec3(right.x, 0.0, right.z));
	v_right = right;
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 world = center + right * VERTEX.x * s.x + vec3(0.0, VERTEX.y * s.y, 0.0);
	v_world = world;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = world;
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
}

// Une seule image lue quand l'autre ne se voit pas : les deux seulement pendant le fondu.
vec4 tex_lod(vec2 uv, float lod) {
	if (look_mix <= 0.0) {
		return textureLod(mass_tex, uv, lod);
	} else if (look_mix >= 1.0) {
		return textureLod(look_tex, uv, lod);
	}
	return mix(textureLod(mass_tex, uv, lod), textureLod(look_tex, uv, lod), look_mix);
}

float height(vec2 uv, float lod) {
	vec4 c = tex_lod(uv, lod);
	vec4 f = tex_lod(uv, max(lod - 2.0, 0.0));
	return c.a + detail * f.a * f.r;
}

void fragment() {
	vec2 uv = UV;
	if (flip) {
		uv.x = 1.0 - uv.x;
	}
	// Elle roule : un lent remous des formes, plus fort vers le haut, chaque carte à son rythme.
	float k = boil * mix(1.0, 0.4, uv.y);
	uv += vec2(sin(uv.y * 9.0 + TIME * 0.55 + seed * 6.0) + 0.6 * sin(uv.y * 3.0 - TIME * 0.23 + seed),
			cos(uv.x * 7.0 - TIME * 0.42 + seed * 3.0)) * 0.0045 * k;
	vec4 t = look_mix <= 0.0 ? texture(mass_tex, uv, soft * 3.0)
			: (look_mix >= 1.0 ? texture(look_tex, uv, soft * 3.0) : mix(texture(mass_tex, uv, soft * 3.0), texture(look_tex, uv, soft * 3.0), look_mix));
	vec2 e = vec2(3.0) / vec2(textureSize(mass_tex, 0));
	float lod = 2.5 + soft * 1.5;
	float hl = height(uv - vec2(e.x, 0.0), lod);
	float hr = height(uv + vec2(e.x, 0.0), lod);
	float hu = height(uv - vec2(0.0, e.y), lod);
	float hd = height(uv + vec2(0.0, e.y), lod);
	float sx = flip ? -1.0 : 1.0;
	vec3 n = normalize(vec3((hl - hr) * relief * sx, (hd - hu) * relief, 1.0));
	// Du carré (x à droite, y en haut, z vers la caméra) à la vue.
	vec3 rv = (VIEW_MATRIX * vec4(v_right, 0.0)).xyz;
	vec3 uvv = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec3 zv = normalize(cross(rv, uvv));
	NORMAL = normalize(mix(normalize(n.x * rv + n.y * uvv + n.z * zv), uvv, up_normal));
	// La lumière du ciel vient toujours d'en haut : les dessus des boules plus clairs, de jour comme de nuit.
	float sky = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	ALBEDO = tint * mix(1.0 - ao, 1.0, smoothstep(0.3, 0.85, t.r)) * mix(1.0 - under, 1.0, smoothstep(0.0, 0.6, 1.0 - UV.y)) * mix(0.6, 1.25, sky);
	if (fire > 0.0) {
		// Le feu l'éclaire d'en bas : le bas de la masse et les dessous des boules, par plaques qui vacillent.
		// Seul le bas de la masse rougeoit, au-dessus des feux (maquette nuit-4-frappe) : le haut reste une
		// fumée grise. À la hauteur du monde : les cartes en l'air ne s'allument pas par leur bord bas.
		float low = 1.0 - smoothstep(6.0, 50.0, v_world.y);
		float below = clamp(0.5 - n.y * 0.5, 0.0, 1.0);
		float patch = 0.55 + 0.45 * sin(v_world.x * 0.045 + seed * 5.0 + TIME * 0.3) * sin(v_world.z * 0.05 + TIME * 0.21 + seed);
		float flick = 0.85 + 0.15 * sin(TIME * 3.1 + seed * 7.0) * sin(TIME * 4.7 + seed);
		float g = fire * (0.22 + 0.78 * low) * (0.3 + 0.7 * below) * patch * flick * mix(0.45, 1.0, smoothstep(0.2, 0.8, t.r));
		// Le jour, la lueur se voit moins : sans quoi la fumée prend l'air d'un coucher de soleil.
		EMISSION = fire_col * g * 3.0 * mix(0.4, 1.0, night);
	}
	ROUGHNESS = 1.0;
	BACKLIGHT = tint * backlight * (1.0 - self_lit);
	EMISSION += ALBEDO * self_lit;
	ALBEDO *= 1.0 - self_lit;
	// Le pied se perd dans la poussière de la plaine.
	float rise = v_world.y - base_y;
	ALPHA = t.a * fade * (grounded ? smoothstep(0.0, foot_h, rise) : smoothstep(0.0, 0.15, 1.0 - UV.y));
	if (edge > 0.0) {
		ALPHA *= smoothstep(0.0, edge, UV.x) * smoothstep(1.0, 1.0 - edge, UV.x);
	}
	float foot = grounded ? 1.0 - smoothstep(0.0, foot_h * 2.5, rise) : 0.0;
	// Le voile de l'air, fait ici plutôt que par le brouillard (fog_disabled) : la lumière reçue est
	// proportionnelle à l'albédo, donc le rendu final est exactement mélangé à la couleur du ciel.
	float veil = mix(haze_amount, foot_veil, foot);
	BACKLIGHT *= 1.0 - veil;
	ALBEDO *= 1.0 - veil;
	EMISSION = EMISSION * (1.0 - veil) + haze * veil;
}
