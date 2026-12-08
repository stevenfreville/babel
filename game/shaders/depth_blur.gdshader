// Le flou très léger du lointain, au désert : la ville et la tour nettes, le fond (plaine, fleuve,
// dunes) un peu adouci, selon la vraie distance de chaque point. La brume fait le reste (env.fog).
// Les distances sont posées à chaque image par kingdom_city.gd (_far_look).
//
// Un carré plein écran devant la caméra, dessiné avant les objets transparents (brume, ombres douces,
// nuages, lueurs), qui passent nets par-dessus. Chaque point flou mélange des voisins pris sur un disque,
// mais seulement ceux qui sont flous eux aussi : la tour ne bave pas sur le fond, ses bords restent propres.
// Le ciel reste net (étoiles, lune), mais le haut des dunes s'y fond.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
// Distances le long de la visée, en mètres : net jusqu'à far_sharp, flou complet après far_full.
uniform float far_sharp = 80.0;
uniform float far_full = 140.0;
// Rayon du flou complet, en part de la hauteur de l'écran : le même rendu à toute résolution.
uniform float far_blur = 0.0025;
// Au-delà, c'est le ciel (la caméra ne dessine rien plus loin) : la distance de son plan du fond, ou presque.
uniform float sky_z = 890.0;
// L'image lue a déjà reçu l'exposition de l'environnement, et ce carré la reçoit encore (en lumière
// linéaire, sur des couleurs sRVB) : on la retire, pour rendre l'image nette telle quelle.
uniform float exposure = 1.0;

const int TAPS = 16;

vec3 linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec3 srgb(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

float view_z(vec2 uv, float depth, mat4 inv_proj) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.z / v.w;
}

/** Rayon du flou à cette distance, en part de la hauteur de l'écran (le ciel compte comme le fond). */
float blur_at(float z) {
	return smoothstep(far_sharp, far_full, z) * far_blur;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float z = view_z(uv, textureLod(depth_tex, uv, 0.0).r, INV_PROJECTION_MATRIX);
	float c = z > sky_z ? 0.0 : blur_at(z) * VIEWPORT_SIZE.y;
	if (c < 0.6) {
		ALBEDO = srgb(linear(textureLod(screen_tex, uv, 0.0).rgb) / exposure);
	} else {
		// Des points sur un disque (spirale au nombre d'or), tournée d'un pixel à l'autre : pas de
		// motif, et lus dans une image réduite à l'écart entre deux points, pour ne pas faire de pavés.
		float lod = clamp(log2(c * 0.44) - 0.5, 0.0, 5.0);
		vec2 px = 1.0 / VIEWPORT_SIZE;
		float turn = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
		vec3 sum = linear(textureLod(screen_tex, uv, lod).rgb);
		float weight = 1.0;
		for (int i = 0; i < TAPS; i++) {
			float k = float(i) + 0.5;
			float r = sqrt(k / float(TAPS)) * c;
			float a = k * 2.3999632 + turn;
			vec2 s = uv + vec2(cos(a), sin(a)) * r * px;
			// Un voisin compte s'il est assez flou pour déborder jusqu'ici : un point net (la tour) non.
			float cs = blur_at(view_z(s, textureLod(depth_tex, s, 0.0).r, INV_PROJECTION_MATRIX)) * VIEWPORT_SIZE.y;
			float w = clamp(cs - r + 1.0, 0.0, 1.0);
			sum += linear(textureLod(screen_tex, s, lod).rgb) * w;
			weight += w;
		}
		ALBEDO = srgb(sum / (weight * exposure));
	}
}
