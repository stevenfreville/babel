// Les boules de feu de la pluie de feu (FireCards), peintes par l'IA sur fond noir (textures/vfx). Sur
// fond noir la couleur est déjà prémultipliée : elle s'ajoute à l'image, et cache un peu ce qu'il y a
// derrière (cover), pour rester lisible sur le sable clair du jour.
// COLOR : r intensité, a fondu.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float gain = 1.0;
uniform float cover = 0.5;
/** Le cœur de la boule chauffé à blanc : de loin, la boule craquelée se lit comme un point brûlant (maquette). */
uniform float hot = 0.9;
/** Le centre de la boule sur l'image, depuis le haut. */
uniform float ball_y = 0.9;

void fragment() {
	// UV2.x : la carte est tant de fois plus longue que l'image. Le bas (la boule) garde ses proportions,
	// seule la queue s'étire.
	float st = max(UV2.x, 1.0);
	float s = (1.0 - UV.y) * st;
	float b = min((1.0 - ball_y) * 2.2, 0.4);
	float ty = s < b ? s : b + (s - b) * (1.0 - b) / max(st - b, 1e-3);
	vec2 uv = vec2(UV.x, 1.0 - ty);
	vec3 c = texture(tex, uv).rgb;
	vec2 sz = vec2(textureSize(tex, 0));
	vec2 d = vec2(uv.x - 0.5, (uv.y - ball_y) * sz.y / sz.x);
	float core = exp(-dot(d, d) * 12.0);
	c = mix(c, vec3(1.25, 1.0, 0.62), core * hot);
	float f = COLOR.a;
	ALBEDO = c * gain * COLOR.r * f;
	ALPHA = clamp(max(c.r, max(c.g, c.b)) * 1.5, 0.0, 1.0) * cover * f;
}
