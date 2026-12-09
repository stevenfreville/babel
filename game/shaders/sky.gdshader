// Ciel pastel : pêche à l'horizon, lavande, puis bleu pâle en haut. La nuit, bleu nuit,
// des étoiles fines et la lune (la lumière principale devient la lune la nuit, voir DayCycle).
// Désert de l'appli : DayCycle règle les couleurs, une lune plus grosse, et quelques nuages de coton
// peints dans le ciel (`clouds`), posés autour de la vue d'accueil (`view_yaw`).
shader_type sky;

global uniform float night;
uniform vec3 horizon : source_color = vec3(0.98, 0.83, 0.72);
uniform vec3 middle : source_color = vec3(0.86, 0.79, 0.9);
uniform vec3 zenith : source_color = vec3(0.7, 0.78, 0.93);
uniform vec3 horizon_night : source_color = vec3(0.24, 0.3, 0.55);
uniform vec3 zenith_night : source_color = vec3(0.06, 0.09, 0.24);
// La lune : une direction fixe, bas sur l'horizon, face à la vue d'accueil.
uniform vec3 moon_dir = vec3(-0.78, 0.24, -0.58);
uniform float moon_r = 0.0361;        // rayon de la lune, en radians
uniform float moon_halo = 0.3;
uniform float moon_halo_pow = 600.0;
// Décalage du disque qui creuse le croissant (droite, haut), en rayons de lune : plus court, plus fin.
uniform vec2 moon_cut = vec2(0.52, 0.28);
uniform float moon_bright = 0.95;     // au-dessus de 1, la lune déborde en halo lumineux (glow)
// Part des cellules du ciel qui ont une étoile.
uniform float star_density = 0.006;
uniform vec3 below : source_color = vec3(0.97, 0.86, 0.82);
// Les étoiles naissent à cette hauteur (EYEDIR.y) et sont toutes là à `star_hi`.
uniform float star_lo = 0.04;
uniform float star_hi = 0.3;
// Les dégradés montent jusqu'à ces hauteurs (EYEDIR.y).
uniform float middle_at = 0.25;
uniform float zenith_at = 0.7;
// Nuages peints : 0 aucun, 1 bien visibles.
uniform float clouds = 0.0;
uniform float view_yaw = 0.0;
// Le jour, le ciel s'éclaire et se dore du côté du soleil, à gauche de la vue d'accueil. 0 : pas.
uniform float sun_side = 0.0;
uniform vec3 sun_glow : source_color = vec3(1.0, 0.86, 0.64);
uniform vec3 cloud_top : source_color = vec3(1.0, 0.98, 0.95);
uniform vec3 cloud_low : source_color = vec3(0.93, 0.85, 0.8);
uniform vec3 cloud_night : source_color = vec3(0.17, 0.21, 0.36);

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float puff(vec2 uv, vec2 c, vec2 r) {
	return 1.0 - smoothstep(0.72, 1.0, length((uv - c) / r));
}

// Un nuage de coton : quatre boules, le dessous aplati. Renvoie (opacité, clarté de haut en bas).
vec2 cloud(vec2 uv, vec2 c, float s) {
	float v = puff(uv, c + vec2(-1.15, -0.05) * s, vec2(0.85, 0.55) * s);
	v = max(v, puff(uv, c + vec2(-0.25, 0.3) * s, vec2(1.0, 0.85) * s));
	v = max(v, puff(uv, c + vec2(0.75, 0.15) * s, vec2(0.95, 0.7) * s));
	v = max(v, puff(uv, c + vec2(1.6, -0.05) * s, vec2(0.7, 0.48) * s));
	v *= smoothstep(c.y - 0.42 * s, c.y - 0.22 * s, uv.y);
	float lit = smoothstep(c.y - 0.35 * s, c.y + 0.7 * s, uv.y);
	return vec2(v, lit);
}

void sky() {
	float h = EYEDIR.y;
	vec3 day = mix(horizon, middle, smoothstep(0.0, middle_at, h));
	day = mix(day, zenith, smoothstep(middle_at * 0.8, zenith_at, h));
	if (sun_side > 0.0) {
		// Un halo très large, centré hors de l'image, en bas à gauche.
		vec3 to_sun = normalize(vec3(-sin(view_yaw + 0.62), 0.16, -cos(view_yaw + 0.62)));
		day = mix(day, sun_glow, smoothstep(0.62, 1.0, dot(EYEDIR, to_sun)) * 0.75 * sun_side);
	}
	// La nuit, l'horizon est celui que donne DayCycle : le même bleu que le lointain des nuages.
	vec3 nite = mix(horizon, zenith_night, smoothstep(-0.05, zenith_at * 0.85, h));
	vec3 c = mix(day, nite, night);
	// Sous l'horizon : la couleur de la mer de nuages au loin.
	c = mix(c, below, smoothstep(0.0, -0.08, h));
	// Taille d'un pixel, en radians : les étoiles et le bord de la lune restent nets à toute résolution.
	float px = max(length(fwidth(EYEDIR)), 0.0002);
	vec3 md = normalize(moon_dir);
	// Étoiles : de petits points ronds et nets, d'éclats variés, plus nombreux en haut. Une étoile par
	// cellule au plus, près du centre de sa cellule (elle n'en déborde pas). Pas sur la lune ni dans
	// la mer de nuages du reflet du ciel.
	if (!AT_CUBEMAP_PASS && night > 0.0) {
		vec3 cell = floor(EYEDIR * 200.0);
		if (hash(cell) > 1.0 - star_density) {
			vec3 jit = vec3(hash(cell + 3.1), hash(cell + 5.7), hash(cell + 9.2)) - 0.5;
			vec3 sd = normalize(cell + 0.5 + jit * 0.3);
			float big = pow(hash(cell + 7.0), 3.0);
			float size = mix(0.00035, 0.0009, big);
			float sig = max(size, px * 0.6);
			float a = length(EYEDIR - sd) / sig;
			float glow = exp(-a * a) * (size * size) / (sig * sig);
			float bright = mix(0.45, 1.5, big) * smoothstep(star_lo, star_hi, h);
			bright *= smoothstep(moon_r * 1.3, moon_r * 2.2, length(EYEDIR - md));
			c += vec3(0.85, 0.9, 1.0) * glow * bright * night;
		}
	}
	// Nuages : en angles autour de la vue d'accueil (x vers la droite de l'image, y la hauteur).
	if (clouds > 0.0) {
		float az = atan(EYEDIR.x, EYEDIR.z);
		vec2 uv = vec2(-mod(az - (view_yaw + PI) + PI, TAU) + PI, asin(clamp(h, -1.0, 1.0)));
		// Comme la maquette de jour : un à gauche, un gros à droite, un petit au milieu ; d'autres ailleurs.
		vec2 k = cloud(uv, vec2(-0.21, 0.12), 0.024);
		vec2 k2 = cloud(uv, vec2(0.19, 0.135), 0.045);
		vec2 k3 = cloud(uv, vec2(-0.075, 0.085), 0.017);
		vec2 k4 = cloud(uv, vec2(1.1, 0.15), 0.05);
		vec2 k5 = cloud(uv, vec2(-1.3, 0.17), 0.04);
		vec2 k6 = cloud(uv, vec2(2.4, 0.13), 0.05);
		float a = max(max(max(k.x, k2.x), max(k3.x, k4.x)), max(k5.x, k6.x));
		float lit = k.x > 0.0 ? k.y : (k2.x > 0.0 ? k2.y : (k3.x > 0.0 ? k3.y : (k4.x > 0.0 ? k4.y : (k5.x > 0.0 ? k5.y : k6.y))));
		vec3 cc = mix(mix(cloud_low, cloud_top, lit), cloud_night * (0.8 + 0.4 * lit), night);
		// La nuit, aucun nuage ne passe devant la lune (la maquette la montre dégagée).
		float clear = mix(1.0, smoothstep(moon_r * 1.6, moon_r * 4.0, length(EYEDIR - normalize(moon_dir))), night);
		c = mix(c, cc, a * clouds * mix(1.0, 0.55, night) * clear);
	}
	// La lune en croissant fin, comme la maquette de nuit : un disque, moins un disque à peine plus
	// grand décalé vers le haut à droite. Bord net (un pixel), blanc bleuté plus vif sur le bord éclairé,
	// la partie sombre à peine visible, et un halo bleuté. Assez claire pour le halo lumineux (glow).
	float d = dot(EYEDIR, md);
	float dm = length(EYEDIR - md);
	vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
	vec3 up = normalize(cross(side, md));
	vec3 cd = normalize(md + (side * moon_cut.x + up * moon_cut.y) * moon_r);
	float dc = length(EYEDIR - cd);
	float aa = px * 0.75;
	float disc = 1.0 - smoothstep(moon_r - aa, moon_r + aa, dm);
	float moon = disc * smoothstep(moon_r * 1.03 - aa, moon_r * 1.03 + aa, dc);
	// Plus clair près du bord extérieur, quelques taches douces (les mers).
	float rim = smoothstep(moon_r * 0.55, moon_r, dm);
	vec2 q = vec2(dot(EYEDIR - md, side), dot(EYEDIR - md, up)) / moon_r;
	float maria = sin(q.x * 5.1 + 1.3) * sin(q.y * 4.3 - 0.7) * 0.5 + 0.5;
	vec3 lit = mix(vec3(0.66, 0.85, 1.0), vec3(0.95, 1.0, 1.0), rim) * mix(0.88, 1.0, maria) * moon_bright;
	float halo = pow(max(d, 0.0), moon_halo_pow) * moon_halo;
	c += (lit * moon + vec3(0.42, 0.72, 1.0) * (halo + disc * (1.0 - moon) * 0.05)) * night;
	// Le soleil, très doux, le jour.
	if (LIGHT0_ENABLED) {
		c += vec3(1.0, 0.9, 0.75) * pow(max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0), 60.0) * 0.4 * (1.0 - night);
	}
	COLOR = c;
}
