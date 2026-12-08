// Les boules de feu de la pluie de feu (FireCards), peintes par l'IA sur fond noir (textures/vfx). Sur
// fond noir la couleur est déjà prémultipliée : elle s'ajoute à l'image, et cache un peu ce qu'il y a
// derrière (cover), pour rester lisible sur le sable clair du jour.
// COLOR : r intensité, a fondu.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float gain = 1.0;
uniform float cover = 0.5;

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float f = COLOR.a;
	ALBEDO = c * gain * COLOR.r * f;
	ALPHA = clamp(max(c.r, max(c.g, c.b)) * 1.5, 0.0, 1.0) * cover * f;
}
