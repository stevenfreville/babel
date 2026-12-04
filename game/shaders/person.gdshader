// Habitants : la robe (alpha 1) prend la couleur propre à chaque habitant (INSTANCE_CUSTOM).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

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
