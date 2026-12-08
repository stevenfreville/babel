// Halos de nuit (Glows) : la flamme des torches et la bouche des fours, des disques additifs tournés
// vers la caméra, qui vacillent un peu ; et des flaques de lumière chaude posées au sol.
// Un seul maillage : les 4 sommets d'un halo sont à son centre, UV donne le coin, UV2.x la taille,
// UV2.y la graine (négative : flaque au sol), COLOR la teinte (alpha : force).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;

global uniform float night;
global uniform float wind;   // la calamité approche : les flammes vacillent plus (Front)

varying vec4 v_col;
varying float v_flick;
varying float v_flat;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seed = abs(UV2.y);
	float size = UV2.x;
	v_flat = UV2.y < 0.0 ? 1.0 : 0.0;
	float amp = 0.14 + 0.3 * wind;
	v_flick = 1.0 - amp + amp * sin(TIME * (7.3 + 5.0 * wind) + seed * 31.0) * sin(TIME * 3.1 + seed * 13.0);
	v_col = COLOR;
	vec2 c = (UV - 0.5) * size;
	if (v_flat > 0.5) {
		MODELVIEW_MATRIX = VIEW_MATRIX;
		VERTEX = world + vec3(c.x, 0.03, c.y);
	} else {
		// Un peu vers la caméra : le halo d'une torche contre un mur n'est pas coupé par le mur.
		world += normalize(CAMERA_POSITION_WORLD - world) * size * 0.35;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(world, 1.0));
		VERTEX = vec3(c.x, -c.y, 0.0);
	}
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float d = min(length(UV - 0.5) * 2.0, 1.0);
	float core = exp(-d * d * 20.0);
	float halo = exp(-d * d * 4.0) * (1.0 - d);
	float a = v_flat > 0.5 ? halo * 0.7 : core * 1.3 + halo * 0.45;
	a *= smoothstep(0.35, 0.9, night) * mix(v_flick, 1.0, v_flat * 0.6) * v_col.a;
	ALBEDO = v_col.rgb * a;
}
