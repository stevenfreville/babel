// Le grain de l'argile (Steven, 9 décembre : « un peu de texture sur les bâtiments, la tour »).
// Posé en coordonnées monde par-dessus la couleur de chaque modèle : grain d'enduit, grandes taches
// à peine plus chaudes ou plus grises, traînées verticales sur les murs, petits trous, et le pied des
// murs sali par le sable. Le grain fin vient de textures/clay_grain.png (tools/clay_grain_texture.py),
// avec ses mipmaps : au loin, il se fond tout seul, sans scintiller.
// clay_grain règle la force (0 : rien, l'argile lisse d'avant ; mot de debug grain=…).
global uniform float clay_grain;
global uniform sampler2D clay_grain_tex;

const float CG_TILE = 1.6;   // un carreau de la texture, en mètres

float cg_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float cg_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(cg_hash(i), cg_hash(i + vec3(1, 0, 0)), f.x), mix(cg_hash(i + vec3(0, 1, 0)), cg_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(cg_hash(i + vec3(0, 0, 1)), cg_hash(i + vec3(1, 0, 1)), f.x), mix(cg_hash(i + vec3(0, 1, 1)), cg_hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

// p : la position dans le monde (prise avant la secousse du séisme, sinon le grain glisse) ;
// n : la normale dans le monde. Rend ce qui multiplie l'albédo.
vec3 clay_grain_k(vec3 p, vec3 n) {
	if (clay_grain <= 0.0) {
		return vec3(1.0);
	}
	// Trois projections fondues selon la normale ; sur les murs, v descend avec la hauteur.
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 t = texture(clay_grain_tex, vec2(p.z, -p.y) / CG_TILE).rgb * w.x
			+ texture(clay_grain_tex, p.xz / CG_TILE + 0.37).rgb * w.y
			+ texture(clay_grain_tex, vec2(p.x, -p.y) / CG_TILE + 0.61).rgb * w.z - 0.5;
	float wall = 1.0 - w.y;
	// Grandes taches de 1 à 3 m : un peu plus chaudes ou plus grises.
	float m = cg_noise(p * 0.5) * 0.6 + cg_noise(p * 1.3 + 5.0) * 0.4 - 0.5;
	float lum = t.r * 0.2 + t.g * 0.1 * wall + t.b * 0.5 + m * 0.2;
	vec3 k = vec3(1.0 + lum * clay_grain);
	k *= mix(vec3(1.0), m > 0.0 ? vec3(1.03, 1.0, 0.95) : vec3(0.98, 0.985, 1.0), min(abs(m) * 3.0, 1.0) * clay_grain);
	// Le pied des murs, sali par le sable sur 50 à 80 cm, au bord irrégulier.
	float top = 0.5 + 0.3 * cg_noise(p * vec3(1.7, 0.0, 1.7) + 11.0);
	float foot = (1.0 - smoothstep(0.0, top, p.y)) * smoothstep(-0.6, -0.15, p.y) * wall;
	k *= mix(vec3(1.0), vec3(0.86, 0.82, 0.8), foot * min(clay_grain, 1.5));
	return k;
}
