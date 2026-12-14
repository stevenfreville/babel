// Particules animées par la carte graphique (voir Fx) : un maillage fixe, un quad par particule,
// jamais remis à jour depuis le processeur. Sur le Pixel (PowerVR, ANGLE), les CPUParticles3D, dont
// le tampon change à chaque image, étaient dessinées en grosses boules.
// Chaque quad : ses 4 sommets au point de départ de la particule (VERTEX), UV pour le coin,
// UV2.x pour sa taille, CUSTOM0.xyz pour sa vitesse de départ, CUSTOM0.w pour sa graine (sa phase).

uniform float lifetime = 1.0;
uniform vec3 gravity = vec3(0.0);
uniform float damping = 0.0;
uniform float size = 1.0;              // côté du quad
uniform float scale_from = 1.0;        // taille au début de la vie
uniform float scale_to = 1.0;          // taille à la fin
uniform sampler2D ramp : filter_linear, repeat_disable, hint_default_white;   // couleur selon l'âge
uniform vec4 tint : source_color = vec4(1.0);
uniform float clock = -1.0;            // >= 0 : bouffée unique, secondes depuis le départ
uniform float spread_delay = 0.0;      // bouffée : retard maximal d'une particule
uniform float turn = 0.0;              // à chaque cycle, le cap tourne au hasard de ±turn/2
uniform bool turn_spawn = false;       // le point de départ tourne aussi (autour de l'émetteur)
uniform float stretch = 0.0;           // > 0 : le quad s'allonge le long de sa vitesse à l'écran, de
                                       // `stretch` mètres par m/s (pluie, traînées des boules de feu)
uniform int shape = 0;                 // 0 : un rond flou ; 1 : un trait net, la tête sur la particule et la
                                       // queue derrière elle, longue de `stretch` (étincelles des fêtes) ;
                                       // 2 : un éclat en étoile à quatre branches, qui enfle puis se referme
uniform float twinkle = 0.0;           // > 0 : vers la fin de sa vie, elle scintille au lieu de seulement pâlir
uniform float loop_for = 0.0;          // bouffée : > 0, chaque particule repart pendant tant de secondes
                                       // (une fontaine d'étincelles)

varying vec4 v_color;

float fx_hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void vertex() {
	float seed = CUSTOM0.w;
	vec3 vel = CUSTOM0.xyz;
	vec3 spawn = VERTEX;
	float age;
	float cyc = 0.0;
	bool alive = true;
	if (clock < 0.0) {
		float k = TIME / lifetime + seed;
		age = fract(k);
		cyc = floor(k);
	} else if (loop_for > 0.0) {
		// Une fontaine : la particule part à son tour, puis repart tant que la fontaine dure.
		float k = clock / lifetime - seed;
		age = fract(k);
		cyc = floor(k);
		alive = k >= 0.0 && (cyc + seed) * lifetime < loop_for;
	} else {
		age = (clock - seed * spread_delay) / lifetime;
		alive = age >= 0.0 && age <= 1.0;
	}
	// Un autre cap à chaque cycle : la particule ne refait pas le même chemin.
	float a = (fx_hash(cyc + seed * 91.7) - 0.5) * turn;
	mat2 rot = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vel.xz = rot * vel.xz;
	if (turn_spawn) {
		spawn.xz = rot * spawn.xz;
	}
	float t = clamp(age, 0.0, 1.0) * lifetime;
	float drag = damping > 0.0 ? (1.0 - exp(-damping * t)) / damping : t;
	vec3 local = spawn + vel * drag + 0.5 * gravity * t * t;
	vec3 world = (MODEL_MATRIX * vec4(local, 1.0)).xyz;
	float s = alive ? size * UV2.x * mix(scale_from, scale_to, clamp(age, 0.0, 1.0)) : 0.0;
	if (shape == 2) {
		s *= sin(clamp(age, 0.0, 1.0) * 3.1416);
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
	vec2 c = (UV - 0.5) * vec2(1.0, -1.0) * s;
	if (shape == 1 || stretch > 0.0) {
		// La vitesse du moment, vue de la caméra : le quad se couche dans sa direction et s'allonge.
		vec3 now = vel * exp(-damping * t) + gravity * t;
		vec2 sv = (VIEW_MATRIX * vec4(now, 0.0)).xy;
		float l = length(sv);
		vec2 along = l > 1e-4 ? sv / l : vec2(0.0, 1.0);
		if (shape == 1) {
			// Le trait : large de `s`, il part de la particule et traîne derrière elle.
			c = vec2(-along.y, along.x) * (UV.x - 0.5) * s + along * (UV.y - 1.0) * (alive ? s * 1.4 + l * stretch : 0.0);
		} else {
			c = vec2(-along.y, along.x) * c.x + along * c.y * (1.0 + l * stretch / max(s, 1e-3));
		}
	}
	VERTEX = vec3(c, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	v_color = texture(ramp, vec2(clamp(age, 0.0, 1.0), 0.5)) * tint;
	if (twinkle > 0.0) {
		v_color.a *= mix(1.0, step(0.4, fract(t * 13.0 + seed * 7.0)), twinkle * smoothstep(0.55, 0.75, age));
	}
}

void fragment() {
	float a;
	if (shape == 1) {
		// Un trait : net sur ses bords, plein à la tête (UV.y = 1), effacé vers la queue.
		a = (1.0 - smoothstep(0.45, 1.0, abs(UV.x - 0.5) * 2.0)) * UV.y * UV.y;
	} else if (shape == 2) {
		// Une étoile à quatre branches, aux bords nets.
		vec2 p = abs(UV - 0.5) * 2.0;
		a = 1.0 - smoothstep(0.86, 1.0, sqrt(p.x) + sqrt(p.y));
	} else {
		// Le même dégradé que l'ancienne texture : 1 au centre, 0,45 à mi-rayon, 0 au bord.
		float d = length(UV - 0.5) * 2.0;
		a = d < 0.5 ? mix(1.0, 0.45, d * 2.0) : mix(0.45, 0.0, clamp(d * 2.0 - 1.0, 0.0, 1.0));
	}
	ALBEDO = v_color.rgb;
	ALPHA = v_color.a * a;
}
