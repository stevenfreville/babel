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
	if (clock >= 0.0) {
		age = (clock - seed * spread_delay) / lifetime;
	} else {
		float k = TIME / lifetime + seed;
		age = fract(k);
		cyc = floor(k);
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
	bool alive = age >= 0.0 && age <= 1.0;
	float s = alive ? size * UV2.x * mix(scale_from, scale_to, clamp(age, 0.0, 1.0)) : 0.0;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
	vec2 c = (UV - 0.5) * vec2(1.0, -1.0) * s;
	if (stretch > 0.0) {
		// La vitesse du moment, vue de la caméra : le quad se couche dans sa direction et s'allonge.
		vec3 now = vel * exp(-damping * t) + gravity * t;
		vec2 sv = (VIEW_MATRIX * vec4(now, 0.0)).xy;
		float l = length(sv);
		vec2 along = l > 1e-4 ? sv / l : vec2(0.0, 1.0);
		c = vec2(-along.y, along.x) * c.x + along * c.y * (1.0 + l * stretch / max(s, 1e-3));
	}
	VERTEX = vec3(c, 0.0);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	v_color = texture(ramp, vec2(clamp(age, 0.0, 1.0), 0.5)) * tint;
}

void fragment() {
	// Le même dégradé que l'ancienne texture : 1 au centre, 0,45 à mi-rayon, 0 au bord.
	float d = length(UV - 0.5) * 2.0;
	float a = d < 0.5 ? mix(1.0, 0.45, d * 2.0) : mix(0.45, 0.0, clamp(d * 2.0 - 1.0, 0.0, 1.0));
	ALBEDO = v_color.rgb;
	ALPHA = v_color.a * a;
}
