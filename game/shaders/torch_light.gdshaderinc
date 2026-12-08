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
	float flick = 0.86 + 0.14 * sin(TIME * 7.3 + t.x * 3.1 + t.z * 1.7) * sin(TIME * 4.1 + t.z * 2.3 + t.y);
	vec3 col = t.w > 5.0 ? vec3(1.0, 0.5, 0.18) * 1.6 : vec3(1.0, 0.7, 0.36) * 1.3;
	return col * f * lam * flick;
}

vec3 torch_mat(mat4 m, vec3 p, vec3 n) {
	return torch_point(m[0], p, n) + torch_point(m[1], p, n) + torch_point(m[2], p, n) + torch_point(m[3], p, n);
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
