// Ciel pastel : pêche à l'horizon, lavande, puis bleu pâle en haut. La nuit, bleu nuit,
// des étoiles fines et la lune (la lumière principale devient la lune la nuit, voir DayCycle).
shader_type sky;

global uniform float night;
uniform vec3 horizon : source_color = vec3(0.98, 0.83, 0.72);
uniform vec3 middle : source_color = vec3(0.86, 0.79, 0.9);
uniform vec3 zenith : source_color = vec3(0.7, 0.78, 0.93);
uniform vec3 horizon_night : source_color = vec3(0.24, 0.3, 0.55);
uniform vec3 zenith_night : source_color = vec3(0.06, 0.09, 0.24);
// La lune : une direction fixe, bas sur l'horizon, face à la vue d'accueil.
uniform vec3 moon_dir = vec3(-0.78, 0.24, -0.58);
uniform vec3 below : source_color = vec3(0.97, 0.86, 0.82);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	float h = EYEDIR.y;
	vec3 day = mix(horizon, middle, smoothstep(0.0, 0.25, h));
	day = mix(day, zenith, smoothstep(0.2, 0.7, h));
	// La nuit, l'horizon est celui que donne DayCycle : le même bleu que le lointain des nuages.
	vec3 nite = mix(horizon, zenith_night, smoothstep(-0.05, 0.6, h));
	vec3 c = mix(day, nite, night);
	// Sous l'horizon : la couleur de la mer de nuages au loin.
	c = mix(c, below, smoothstep(0.0, -0.08, h));
	// Étoiles : des points fins, plus nombreux en haut.
	vec3 cell = floor(EYEDIR * 900.0);
	float star = step(0.9993, hash(cell)) * smoothstep(0.04, 0.3, h) * (0.4 + 0.6 * hash(cell + 7.0));
	c += vec3(star) * night * 0.7;
	// La lune en croissant : un disque, moins un disque décalé, et un halo bleuté.
	vec3 md = normalize(moon_dir);
	float d = dot(EYEDIR, md);
	vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	float cut = dot(EYEDIR, normalize(md + side * 0.022 + vec3(0.0, 0.012, 0.0)));
	float moon = smoothstep(0.99935, 0.9996, d) * (1.0 - smoothstep(0.99935, 0.9996, cut));
	float halo = pow(max(d, 0.0), 600.0) * 0.3;
	c += (vec3(0.95, 0.97, 1.0) * moon * 0.95 + vec3(0.55, 0.65, 1.0) * halo) * night;
	// Le soleil, très doux, le jour.
	if (LIGHT0_ENABLED) {
		c += vec3(1.0, 0.9, 0.75) * pow(max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0), 60.0) * 0.4 * (1.0 - night);
	}
	COLOR = c;
}
