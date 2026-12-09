// La brume de la cité (CityMist) : un anneau de brume à mi-hauteur de la tour, qui s'enroule lentement
// autour de ses étages et passe devant ses murs. Le volume est un cylindre autour de la tour, entre `low`
// et `high` ; on en dessine les faces du fond, sans test de profondeur, et chaque pixel suit son rayon dans
// le volume jusqu'à ce qu'il touche quelque chose (la profondeur de la scène) : la brume devant la tour
// reste devant, celle de derrière se cache, sans coupe nette. Quatre pas par rayon, une lecture par pas.
// Le haut des nappes et le côté du soleil prennent la lumière, le dessous reste dans une ombre mauve.
// Plus épaisse au lever et au coucher (rays), bleu de lune la nuit.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;

const int STEPS = 4;

global uniform float night;
global uniform float rays;          // le soleil bas du matin et du soir (DayCycle)
global uniform vec2 shadow_dir;     // le sens de la lumière, à plat
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float low = 6.0;            // le bas de l'anneau (m)
uniform float high = 12.0;          // son haut
uniform float wall = 4.0;           // le rayon de la tour à mi-hauteur de l'anneau
uniform float radius = 11.0;        // au-delà, plus rien
uniform float cover = 0.56;         // plus haut, moins de brume
uniform float thick = 0.45;         // densité (1/m)
uniform float turn = 0.03;          // vitesse autour de la tour (rad/s)
uniform float scale = 0.02;         // le décalage des rubans d'un rayon à l'autre (1/m)
uniform float amount = 1.0;         // 0 : rien (le mode Bâtir)
uniform vec3 lit_color : source_color = vec3(1.0, 0.96, 0.9);
uniform vec3 shade_color : source_color = vec3(0.86, 0.78, 0.78);
uniform vec3 night_color : source_color = vec3(0.45, 0.53, 0.72);
uniform float opacity = 0.8;
uniform float low_sun = 0.3;        // en plus, le soleil bas (fois rays)
uniform float opacity_night = 0.65;
uniform float storm = 0.0;
uniform vec3 storm_day : source_color = vec3(0.6, 0.53, 0.55);
uniform vec3 storm_night : source_color = vec3(0.12, 0.14, 0.21);

float view_z(vec2 uv, float depth, mat4 inv_proj) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.z / v.w;
}

/** La brume en ce point : des rubans couchés autour de la tour, à des hauteurs différentes, qui tournent ;
 * presque les mêmes d'un rayon à l'autre, pour rester nets vus à travers l'anneau. Fondus en haut et en
 * bas de l'anneau et vers son bord. Lu sans mip : l'angle saute à son raccord. */
float density(vec3 p) {
	float r = length(p.xz);
	float k = (p.y - low) / (high - low);
	float ang = atan(p.z, p.x) / TAU + TIME * turn / TAU;
	vec3 n = textureLod(noise_tex, vec2(ang * 2.0 + r * scale, k * 0.9 + r * scale * 0.6), 0.0).rgb;
	float f = n.r * 0.75 + n.g * 0.25;
	float band = smoothstep(0.0, 0.3, k) * (1.0 - smoothstep(0.7, 1.0, k));
	float ring = 1.0 - smoothstep(wall + 0.5, radius, r);
	return smoothstep(cover - 0.08, cover + 0.14, f) * band * ring;
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = wp - cam;
	float t_frag = max(length(d), 0.001);
	d /= t_frag;
	// Le rayon s'arrête sur ce qu'il touche.
	float scene = view_z(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	float t0 = 0.0;
	float t1 = t_frag * scene / max(-VERTEX.z, 0.001);
	// Sa part entre le bas et le haut de l'anneau...
	if (abs(d.y) > 1e-4) {
		float ta = (low - cam.y) / d.y;
		float tb = (high - cam.y) / d.y;
		t0 = max(t0, min(ta, tb));
		t1 = min(t1, max(ta, tb));
	} else if (cam.y < low || cam.y > high) {
		t1 = -1.0;
	}
	// ... et dans le cylindre.
	float a = max(dot(d.xz, d.xz), 1e-6);
	float b = dot(cam.xz, d.xz);
	float disc = b * b - a * (dot(cam.xz, cam.xz) - radius * radius);
	float s = sqrt(max(disc, 0.0));
	t0 = max(t0, (-b - s) / a);
	t1 = disc > 0.0 ? min(t1, (-b + s) / a) : -1.0;
	float seg = max(t1 - t0, 0.0) / float(STEPS);
	float tau = 0.0;
	float height = 0.0;
	for (int i = 0; i < STEPS; i++) {
		if (seg <= 0.0) {
			break;
		}
		vec3 p = cam + d * (t0 + seg * (float(i) + 0.5));
		float de = density(p) * seg;
		tau += de;
		height += de * (p.y - low) / (high - low);
	}
	float al = 1.0 - exp(-thick * tau);
	// Le haut des nappes et le côté du soleil dans la lumière, le dessous dans l'ombre.
	float k = tau > 0.0 ? height / tau : 0.5;
	vec3 mid = cam + d * (t0 + t1) * 0.5;
	float sunward = dot(normalize(mid.xz + vec2(1e-4)), -normalize(shadow_dir + vec2(1e-4)));
	float lit = clamp(0.15 + k * 0.9 + sunward * 0.25, 0.0, 1.0);
	vec3 col = mix(shade_color, lit_color, lit);
	col = mix(col, night_color * mix(0.8, 1.1, lit), night);
	col = mix(col, mix(storm_day, storm_night, night), storm * 0.7);
	// Une caméra tout près (une fiche ouverte) : plus fine, ce qu'on regarde reste lisible.
	float near = mix(0.25, 1.0, smoothstep(6.0, 20.0, t0));
	float op = mix(opacity * (1.0 + low_sun * rays), opacity_night, night);
	ALBEDO = col;
	ALPHA = clamp(al * op * near * amount, 0.0, 1.0);
}
