// Modèles faits dans Blender (tools/blender/models.py, meshy_import.py) : la couleur et les ombres douces
// des creux viennent d'une texture cuite. Alpha de la couleur de sommet sous 0,5 : surface qui s'allume la
// nuit, comme city.gdshader (décalé pour chaque maison par INSTANCE_CUSTOM.x).
shader_type spatial;
render_mode specular_disabled;

global uniform float night;
global uniform float night_blue;   // désert : la nuit passe au bleu de lune (voir city.gdshader)
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 lamp_color : source_color = vec3(1.0, 0.64, 0.3);
uniform float lamp_energy = 1.8;

varying float v_lamp;

void vertex() {
	// Au désert (night_blue), presque toutes les fenêtres s'allument, comme sur la maquette de nuit.
	float th = fract(COLOR.a * 2.0833 + INSTANCE_CUSTOM.x) * mix(1.8, 1.05, night_blue);
	v_lamp = step(COLOR.a, 0.49) * smoothstep(th, th + 0.08, night);
}

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	float lum = dot(ALBEDO, vec3(0.3, 0.55, 0.15));
	float blue = night * night_blue;
	// La nuit, l'argile garde un peu de chaleur (la lueur des fenêtres et des torches alentour).
	// Au désert, elle passe plutôt au bleu de lune.
	EMISSION = lamp_color * lamp_energy * v_lamp + ALBEDO * vec3(1.0, 0.6, 0.35) * 0.12 * night * (1.0 - blue);
	ALBEDO = mix(ALBEDO, lum * vec3(0.88, 0.9, 0.97), blue);
}

// Même lumière enveloppante que la cité faite en code.
void light() {
	float d = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	DIFFUSE_LIGHT += d * d * ATTENUATION * LIGHT_COLOR / PI;
}
