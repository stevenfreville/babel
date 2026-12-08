// Un bâtiment abîmé par une calamité : de larges taches de suie et de poussière posées par-dessus son modèle
// (material_overlay), floues comme le reste de la cité. Le motif suit la position dans le monde : deux
// bâtiments abîmés n'ont pas les mêmes taches.
shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled;

uniform vec4 soot : source_color = vec4(0.24, 0.18, 0.14, 1.0);
/** opacité des taches au plus fort */
uniform float amount = 0.6;
/** taille des taches : plus petit, plus grandes */
uniform float scale = 1.7;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void fragment() {
	float n = noise(wpos * scale) * 0.7 + noise(wpos * scale * 2.6) * 0.3;
	ALBEDO = soot.rgb;
	ALPHA = smoothstep(0.42, 0.66, n) * amount;
}
