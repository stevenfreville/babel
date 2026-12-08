// La lumière chaude des torches et des fours sur les murs et le sol, la nuit, comme sur la maquette :
// le bleu de la lune partout, des taches orangées autour de chaque flamme. Pas de vraies lumières
// (chacune coûte une passe de plus sur le Pixel) : Glows remplit ces globales, et city.gdshader et
// clay.gdshader ajoutent la lumière reçue à leur émission, multipliée par la couleur de jour.
// Jusqu'à 20 points, 4 par matrice, une colonne par point : position dans le monde (xyz) et portée en
// mètres (w ; 0 : rien). Au-delà de 5 m de portée, c'est un four : plus orangé, plus fort.
global uniform mat4 torch_0;
global uniform mat4 torch_1;
global uniform mat4 torch_2;
global uniform mat4 torch_3;
global uniform mat4 torch_4;
global uniform float wind;   // la calamité approche : les flammes vacillent plus (Front)
// Les murs touchés par la pluie de feu (Strike, Glows.set_burns) : jusqu'à 8 points, position (xyz) et
// rayon (w ; 0 : rien), qui grandit quand le feu prend. Autour, la suie et des fissures qui rougeoient.
global uniform mat4 burn_0;
global uniform mat4 burn_1;

vec3 torch_point(vec4 t, vec3 p, vec3 n) {
	if (t.w <= 0.0) {
		return vec3(0.0);
	}
	vec3 d = t.xyz - p;
	float dist = length(d);
	if (dist >= t.w) {
		return vec3(0.0);
	}
	float f = 1.0 - dist / t.w;
	f *= f;
	// Lambert enveloppant : une face de biais reçoit encore un peu, une face tournée à l'opposé rien.
	float lam = clamp(dot(n, d / max(dist, 0.001)) * 0.7 + 0.3, 0.0, 1.0);
	// Une flamme vacille : chaque point à son rythme.
	float amp = 0.14 + 0.3 * wind;
	float flick = 1.0 - amp + amp * sin(TIME * (7.3 + 5.0 * wind) + t.x * 3.1 + t.z * 1.7) * sin(TIME * 4.1 + t.z * 2.3 + t.y);
	vec3 col = t.w > 5.0 ? vec3(1.0, 0.5, 0.18) * 1.6 : vec3(1.0, 0.7, 0.36) * 1.3;
	return col * f * lam * flick;
}

vec3 torch_mat(mat4 m, vec3 p, vec3 n) {
	return torch_point(m[0], p, n) + torch_point(m[1], p, n) + torch_point(m[2], p, n) + torch_point(m[3], p, n);
}

float burn_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float burn_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(burn_hash(i), burn_hash(i + vec3(1, 0, 0)), f.x), mix(burn_hash(i + vec3(0, 1, 0)), burn_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(burn_hash(i + vec3(0, 0, 1)), burn_hash(i + vec3(1, 0, 1)), f.x), mix(burn_hash(i + vec3(0, 1, 1)), burn_hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

float burn_reach(vec4 b, vec3 p) {
	return b.w > 0.0 ? clamp(1.0 - length(p - b.xyz) / b.w, 0.0, 1.0) : 0.0;
}

// En `p` (monde) : la lueur des fissures (rgb, à ajouter à l'émission) et la suie (a, part de l'albédo
// à retirer). Rien au ras du sol : seuls les murs et les toits brûlent.
vec4 burn_at(vec3 p) {
	if (burn_0[0].w <= 0.0) {
		return vec4(0.0);
	}
	float f = 0.0;
	for (int i = 0; i < 4; i++) {
		f = max(f, max(burn_reach(burn_0[i], p), burn_reach(burn_1[i], p)));
	}
	f *= smoothstep(0.15, 0.4, p.y);
	if (f <= 0.0) {
		return vec4(0.0);
	}
	// Des crêtes fines d'un bruit étiré en hauteur, sur une partie des murs : les fissures.
	// Comme la maquette : une fente sombre et large, rougeoyante en son milieu.
	float ridge = abs(burn_noise(p * vec3(2.2, 1.1, 2.2)) - 0.5);
	float mask = smoothstep(0.3, 0.5, burn_noise(p * 0.9 + 3.0)) * smoothstep(0.05, 0.5, f);
	float rim = (1.0 - smoothstep(0.01, 0.05, ridge)) * mask;
	float core = (1.0 - smoothstep(0.0, 0.02, ridge)) * mask;
	float flick = 0.8 + 0.2 * sin(TIME * 6.0 + p.x * 2.0 + p.z) * sin(TIME * 3.7 + p.y * 3.0);
	vec3 glow = vec3(1.0, 0.36, 0.08) * core * 3.0 * flick;
	return vec4(glow, max(smoothstep(0.0, 0.8, f) * 0.4, rim * 0.85));
}

// La lumière chaude reçue en `p` (monde), de normale `n` (monde), à multiplier par l'albédo de jour.
vec3 torch_light(vec3 p, vec3 n, float k) {
	if (k <= 0.01) {
		return vec3(0.0);
	}
	vec3 l = torch_mat(torch_0, p, n) + torch_mat(torch_1, p, n) + torch_mat(torch_2, p, n)
		+ torch_mat(torch_3, p, n) + torch_mat(torch_4, p, n);
	return l * smoothstep(0.2, 0.8, k);
}
