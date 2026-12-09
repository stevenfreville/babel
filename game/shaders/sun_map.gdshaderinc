// Les ombres portées de la cité (SunMap) : sun_lit dit si un point reçoit le soleil (1) ou s'il est à l'ombre
// (0), avec un bord adouci d'une dizaine de centimètres. Hors de l'image (le désert, le haut d'une très
// grande tour), tout est au soleil, et l'ombre s'efface en douceur avant le bord.

global uniform sampler2D sun_map : filter_nearest, repeat_disable;
global uniform mat4 sun_map_xf;     // du monde à l'image : x, y (0 à 1), z la distance au soleil (0 à 1)
global uniform float sun_map_k;     // la force des ombres, 0 : pas d'ombre (et rien à lire)

// Ce qu'une face à l'ombre garde de la lumière du soleil : celle que le ciel et le sable lui renvoient.
const float SUN_SHADE = 0.13;

float sun_tap(ivec2 at, float z) {
	vec2 c = texelFetch(sun_map, at, 0).rg;
	return step(z, c.r + c.g / 255.0);
}

float sun_lit(vec3 wp, vec3 wn) {
	if (sun_map_k <= 0.0) {
		return 1.0;
	}
	vec3 q = (sun_map_xf * vec4(wp + wn * 0.06, 1.0)).xyz;
	vec2 edge = min(q.xy, 1.0 - q.xy);
	float inside = smoothstep(0.0, 0.04, min(edge.x, edge.y));
	if (inside <= 0.0) {
		return 1.0;
	}
	float z = q.z - 0.00025;   // 6 cm de marge : une face ne se fait pas d'ombre à elle-même
	vec2 p = q.xy * vec2(textureSize(sun_map, 0)) - 0.5;
	ivec2 b = ivec2(floor(p));
	vec2 f = p - vec2(b);
	// 3 x 3 points pesés par la place exacte : un bord lisse, sans marches.
	float s = 0.0;
	s += sun_tap(b + ivec2(-1, -1), z) * (1.0 - f.x) * (1.0 - f.y);
	s += sun_tap(b + ivec2(0, -1), z) * (1.0 - f.y);
	s += sun_tap(b + ivec2(1, -1), z) * f.x * (1.0 - f.y);
	s += sun_tap(b + ivec2(-1, 0), z) * (1.0 - f.x);
	s += sun_tap(b, z);
	s += sun_tap(b + ivec2(1, 0), z) * f.x;
	s += sun_tap(b + ivec2(-1, 1), z) * (1.0 - f.x) * f.y;
	s += sun_tap(b + ivec2(0, 1), z) * f.y;
	s += sun_tap(b + ivec2(1, 1), z) * f.x * f.y;
	return mix(1.0, s * 0.25, inside * sun_map_k);
}

// La lumière enveloppante (demi-Lambert, d entre 0 et 1) avec son ombre : une face tournée vers le soleil
// mais à l'ombre tombe à SUN_SHADE ; une face qui lui tourne le dos garde son modelé doux.
float sun_wrap(float d, float lit) {
	float full = d * d;
	return mix(min(full, SUN_SHADE), full, mix(1.0, lit, smoothstep(0.5, 0.62, d)));
}
