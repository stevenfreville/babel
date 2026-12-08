// Fleuve : couleur unie, petites vagues pour les reflets du soleil et de la lune.
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;

global uniform float night;
uniform vec3 deep : source_color = vec3(0.24, 0.52, 0.6);
uniform vec3 light : source_color = vec3(0.42, 0.7, 0.7);
uniform vec3 deep_night : source_color = vec3(0.04, 0.07, 0.15);
// La nuit, l'eau renvoie le ciel : plus claire que le sable, comme sur la maquette (noir : rien).
uniform vec3 night_sheen : source_color = vec3(0.0);
// Le chemin de la lune sur l'eau (désert de l'appli) : 0 sans reflet.
uniform vec3 moon_dir = vec3(0.0, 0.2, -1.0);
uniform float moon_glint = 0.0;
uniform float moon_path_w = 0.09;   // demi-largeur du chemin de lune, en radians de cap

float hash(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float t = TIME;
	float w1 = sin(p.x * 0.8 + p.y * 0.3 + t * 1.2);
	float w2 = sin(p.y * 1.3 - p.x * 0.4 - t * 0.9);
	vec3 n_world = normalize(vec3(w1 * 0.08, 1.0, w2 * 0.08));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);
	vec3 day_col = mix(deep, light, 0.5 + 0.2 * (w1 + w2));
	ALBEDO = mix(day_col, deep_night, night);
	ROUGHNESS = 0.4;
	SPECULAR = 0.35;
	EMISSION = night_sheen * night;
	if (moon_glint > 0.0) {
		// Le chemin de la lune, comme sur la maquette de nuit : l'eau qui est sous la lune dans l'image
		// (au même cap, vu de la caméra), une nappe argentée faite de traits qui scintillent. Assez vive
		// pour le halo lumineux (glow).
		vec3 v = v_world - CAMERA_POSITION_WORLD;
		vec2 vh = normalize(v.xz);
		vec2 mh = normalize(moon_dir.xz);
		float az = abs(atan(vh.x * mh.y - vh.y * mh.x, dot(vh, mh)));
		float col = 1.0 - smoothstep(moon_path_w * 0.2, moon_path_w, az);
		// Des traits couchés : longs en travers de la vue, fins dans sa profondeur ; plus gros au loin.
		float sc = clamp(45.0 / length(v), 0.3, 1.2);
		vec2 uv = vec2(dot(p, vec2(-mh.y, mh.x)) * 0.8, dot(p, mh) * 1.7) * sc;
		float sp = noise(uv + vec2(t * 0.35, -t * 0.6)) * noise(uv * 1.7 - vec2(t * 0.5, t * 0.3));
		float spark = smoothstep(0.2, 0.6, sp);
		EMISSION += vec3(0.72, 0.82, 1.0) * col * (0.16 + spark * 0.75) * moon_glint * night;
	}
}
