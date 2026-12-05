// Ville et tour : couleurs de sommets en sRGB, éclairage mat.
// Alpha sous 0,5 : surface qui s'allume la nuit. L'alpha donne l'ordre d'allumage,
// décalé pour chaque maison par INSTANCE_CUSTOM.x (0 hors MultiMesh).
shader_type spatial;
render_mode specular_disabled;

global uniform float night;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.64, 0.3);
uniform float lamp_energy = 1.8;

varying vec3 v_albedo;
varying float v_lamp;

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	float th = fract(COLOR.a * 2.0833 + INSTANCE_CUSTOM.x) * 1.8;
	v_lamp = step(COLOR.a, 0.49) * smoothstep(th, th + 0.08, night);
	v_albedo = to_linear(COLOR.rgb);
}

void fragment() {
	ALBEDO = v_albedo;
	EMISSION = lamp_color * lamp_energy * v_lamp;
}

// Lumière enveloppante (demi-Lambert) : les faces à l'ombre gardent un modelé doux
// au lieu de tomber dans le brun foncé, comme sur les planches de la bible.
void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += d * d * ATTENUATION * LIGHT_COLOR / PI;
}
