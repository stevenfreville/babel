// Oiseaux : silhouettes sombres, les ailes battent puis planent par moments.
// Posé (INSTANCE_CUSTOM.y à 1), l'oiseau replie ses ailes le long du corps et ne bat plus.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float perched = INSTANCE_CUSTOM.y;
	float flap = 0.25 + 0.75 * smoothstep(-0.2, 0.4, sin(TIME * 0.6 + ph));
	VERTEX.y += sin(TIME * 11.0 + ph) * abs(VERTEX.x) * 0.8 * flap * (1.0 - perched);
	float wing = step(0.06, abs(VERTEX.x)) * perched;
	VERTEX.x = mix(VERTEX.x, sign(VERTEX.x) * 0.07, wing);
	VERTEX.z += wing * 0.1;
}

void fragment() {
	ALBEDO = vec3(0.07, 0.06, 0.07);
}
