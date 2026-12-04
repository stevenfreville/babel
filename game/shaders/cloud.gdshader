// Nuages : blancs et doux, l'ombre propre reste légère pour garder un aspect cotonneux.
// Chaque boule gonfle et monte doucement à son propre rythme : la couleur des sommets
// porte son centre (r), sa taille (g) et son rythme (b).
// Un nuage s'efface quand il passe tout près de la caméra, ou quand il atteint le bord du ciel.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, depth_draw_always;

global uniform float night;
uniform vec3 color : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 night_color : source_color = vec3(0.32, 0.36, 0.52);
uniform float sky_r = 95.0;
uniform float fade_w = 22.0;

varying float v_fade;

void vertex() {
	vec3 center = vec3((COLOR.r - 0.5) * 30.0, 0.1, 0.0);
	float radius = COLOR.g * 6.0;
	float ph = COLOR.b * 6.2832;
	float breath = sin(TIME * 0.4 + ph) * 0.5 + 0.5;
	VERTEX += normalize(VERTEX - center + vec3(0.0, 0.0, 1e-4)) * radius * 0.1 * breath;
	VERTEX.y += sin(TIME * 0.27 + ph * 1.7) * radius * 0.06;
	vec3 world = NODE_POSITION_WORLD;
	v_fade = smoothstep(14.0, 30.0, length(CAMERA_POSITION_WORLD - world));
	v_fade *= 1.0 - smoothstep(sky_r - fade_w, sky_r, length(world.xz));
}

void fragment() {
	vec3 c = mix(color, night_color, night);
	ALBEDO = c;
	EMISSION = c * 0.35 * (1.0 - night * 0.7);
	ALPHA = v_fade;
}
