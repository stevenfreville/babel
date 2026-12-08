// La trace d'une calamité au sol, autour d'une ruine (RuinMarks) : un carré plat posé sur le sable.
// COLOR.r : la calamité (fire, sand, quake, flood, au quart près), COLOR.g : une graine par ruine.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform float night;
uniform sampler2D noise_tex : filter_linear, repeat_enable;

varying float v_kind;
varying float v_seed;

void vertex() {
	v_kind = COLOR.r * 4.0;
	v_seed = COLOR.g;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = texture(noise_tex, UV * 0.7 + v_seed * 7.3).r;
	float n2 = texture(noise_tex, UV * 1.9 - v_seed * 3.1).r;
	vec3 col;
	float a;
	if (v_kind < 1.0) {
		// Pluie de feu : de la suie, plus noire au centre, aux bords rongés.
		float soot = 1.0 - smoothstep(0.3, 0.95, r + (n - 0.5) * 0.7);
		col = mix(vec3(0.16, 0.13, 0.11), vec3(0.025, 0.025, 0.03), night) * mix(0.75, 1.15, n2);
		a = soot * mix(0.7, 0.92, soot);
	} else if (v_kind < 2.0) {
		// Tempête de sable : un éventail de sable pâle, frais, autour de la dune amassée.
		float fan = 1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 0.5);
		col = mix(vec3(0.93, 0.82, 0.64), vec3(0.32, 0.33, 0.4), night) * mix(0.95, 1.05, n2);
		a = fan * 0.6;
	} else if (v_kind < 3.0) {
		// Séisme : le sol fendu, des fissures sombres en lignes brisées qui s'éloignent de la ruine.
		float c1 = abs(n - 0.5);
		float c2 = abs(n2 - 0.5) * 1.5;
		float crack = 1.0 - smoothstep(0.0, 0.03, min(c1, c2));
		float open = 1.0 - smoothstep(0.0, 0.012, c1);
		col = mix(vec3(0.3, 0.21, 0.14), vec3(0.03, 0.025, 0.03), night) * mix(1.0, 0.55, open);
		a = crack * (1.0 - smoothstep(0.45, 1.0, r)) * 0.85;
	} else {
		// Crue : une traînée de boue, et une flaque où se reflète le ciel.
		float stain = 1.0 - smoothstep(0.4, 1.0, r + (n - 0.5) * 0.55);
		// La flaque : un bord net et lisse, de l'eau trouble qui renvoie un peu de ciel, un liseré sombre.
		float dp = length((p - vec2(0.3, 0.25)) * vec2(1.0, 1.35)) + (n - 0.5) * 0.12;
		float pud = 1.0 - smoothstep(0.27, 0.29, dp);
		float rim = smoothstep(0.2, 0.28, dp) * pud;
		vec3 mud = mix(vec3(0.46, 0.34, 0.23), vec3(0.07, 0.065, 0.07), night);
		vec3 water = mix(vec3(0.42, 0.4, 0.37), vec3(0.09, 0.12, 0.2), night);
		vec3 sky = mix(vec3(0.62, 0.66, 0.7), vec3(0.16, 0.22, 0.36), night);
		water = mix(water, sky, smoothstep(0.1, -0.25, p.y - 0.25) * 0.45);
		col = mix(mud * mix(0.9, 1.1, n2), mix(water, mud * 0.6, rim * 0.6), pud);
		a = max(stain * 0.6, pud * 0.92);
	}
	ALBEDO = col;
	ALPHA = a;
}
