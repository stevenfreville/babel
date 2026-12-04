// Oiseaux : silhouettes sombres, les ailes battent puis planent par moments.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float flap = 0.25 + 0.75 * smoothstep(-0.2, 0.4, sin(TIME * 0.6 + ph));
	VERTEX.y += sin(TIME * 11.0 + ph) * abs(VERTEX.x) * 0.8 * flap;
}

void fragment() {
	ALBEDO = vec3(0.07, 0.06, 0.07);
}
