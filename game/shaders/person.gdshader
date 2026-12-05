// Habitants : la robe (alpha 1) prend la couleur propre à chaque habitant (INSTANCE_CUSTOM).
shader_type spatial;
render_mode specular_disabled;

varying vec3 v_albedo;

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	vec3 c = COLOR.a > 0.9 ? INSTANCE_CUSTOM.rgb : COLOR.rgb;
	v_albedo = to_linear(c);
}

void fragment() {
	ALBEDO = v_albedo;
}

// Lumière enveloppante (demi-Lambert) : les faces à l'ombre gardent un modelé doux
// au lieu de tomber dans le brun foncé, comme sur les planches de la bible.
void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += d * d * ATTENUATION * LIGHT_COLOR / PI;
}
