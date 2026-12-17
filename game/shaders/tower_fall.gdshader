// L'eau des jardins suspendus (scripts/kingdom/plants.gd) : des filets pâles qui descendent le long de la tour, et leur
// mousse. Opaque et sans éclairage, deux sinus par pixel : rien de cher pour un téléphone.
// COLOR.r : mousse ; COLOR.g : le filet, pour les décaler entre eux ; UV.y : les mètres depuis le haut de la chute.
shader_type spatial;
render_mode unshaded, cull_disabled;

global uniform float night;
uniform vec3 light : source_color = vec3(0.83, 0.85, 0.84);
uniform vec3 deep : source_color = vec3(0.6, 0.67, 0.7);
uniform vec3 night_tint = vec3(0.2, 0.27, 0.48);

void fragment() {
	float run = UV.y * 2.6 - TIME * 3.4 + COLOR.g * 9.0;
	float streak = sin(run + sin(UV.x * 5.0 + COLOR.g * 7.0) * 1.6) * 0.5 + 0.5;
	float edge = abs(UV.x - 0.5) * 2.0;
	vec3 c = mix(deep, light, clamp(streak * 0.75 + (1.0 - edge) * 0.35, 0.0, 1.0));
	c = mix(c, vec3(0.8, 0.84, 0.83), step(0.5, COLOR.r));
	ALBEDO = c * mix(vec3(1.0), night_tint, night);
}
