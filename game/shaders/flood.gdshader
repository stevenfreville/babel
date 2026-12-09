// La crue d'une calamité (strike.gd) : une nappe de boue qui sort du lit du fleuve et s'étale sur les
// cases, de part et d'autre, jusqu'à `level` mètres de la ligne du fleuve, avec un bord d'écume
// bosselé. Un grand carré plat posé juste au-dessus du sable : les dunes, plus hautes, la bordent seules.
// La ligne du fleuve est celle de KingdomMap.river_offset.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform float night;
// Les torches et les fours (Glows) se reflètent dans l'eau : une traînée qui vient vers la caméra.
global uniform mat4 torch_0;
global uniform mat4 torch_1;
global uniform mat4 torch_2;
global uniform mat4 torch_3;
global uniform mat4 torch_4;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec2 p0 = vec2(0.0);
uniform vec2 rdir = vec2(0.0, 1.0);
uniform vec2 rn = vec2(-1.0, 0.0);
uniform float ra = 0.0;
uniform float rf = 0.0;
uniform float rph = 0.0;
uniform float rb = 0.0;
uniform float level = 0.0;
uniform float alpha = 1.0;
uniform float reach = 52.0;   // au-delà, la nappe s'efface (le bord du carré)
/** Les fenêtres allumées des maisons (xyz : pied de la maison, w : 1 si allumée) : leur reflet chaud. */
uniform vec4 lamps[12];

varying vec2 v_xz;
varying float v_y;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_xz = w.xz;
	v_y = w.y;
}

// Le reflet d'un point de lumière `t` (xyz, w portée) sur l'eau en `p` : une colonne qui part du pied de
// la lumière vers la caméra, plus longue quand la lumière est haute, cassée par les rides.
vec3 glint(vec4 t, vec2 p, vec2 to_cam, float ripple) {
	if (t.w <= 0.0) {
		return vec3(0.0);
	}
	vec2 d = p - t.xz;
	float along = dot(d, to_cam);
	float across = abs(d.x * to_cam.y - d.y * to_cam.x);
	float len = 2.0 + max(t.y - v_y, 0.0) * 2.5;
	if (along < -0.5 || along > len || across > 1.2) {
		return vec3(0.0);
	}
	float w = 0.18 + along * 0.06;
	float k = exp(-across * across / (w * w)) * (1.0 - smoothstep(len * 0.4, len, along)) * smoothstep(-0.5, 0.3, along);
	k *= 0.45 + 0.55 * smoothstep(0.35, 0.75, ripple);
	vec3 col = t.w > 5.0 ? vec3(1.0, 0.5, 0.18) : vec3(1.0, 0.72, 0.4);
	return col * k;
}

vec3 glints(mat4 m, vec2 p, vec2 to_cam, float ripple) {
	return glint(m[0], p, to_cam, ripple) + glint(m[1], p, to_cam, ripple) + glint(m[2], p, to_cam, ripple) + glint(m[3], p, to_cam, ripple);
}

void fragment() {
	vec2 q = v_xz - p0;
	float u = dot(q, rdir);
	float off = abs(dot(q, rn) - ra * sin(u * rf + rph) + rb * u * u);
	float n = texture(noise_tex, v_xz * 0.03 + vec2(TIME * 0.015, -TIME * 0.02)).r;
	// Des rides étirées le long du courant : des traînées, pas des taches.
	float n2 = texture(noise_tex, vec2(u * 0.03 - TIME * 0.08, dot(q, rn) * 0.12)).r;
	float edge = level + (n - 0.5) * 3.5;
	float wet = 1.0 - smoothstep(edge - 0.4, edge + 0.25, off);
	float foam = smoothstep(edge - 1.6, edge - 0.15, off) * wet;
	// La nuit, une eau gris-bleu qui luit (maquette nuit-x-crue) ; le jour, une eau chargée de boue.
	vec3 mud = mix(vec3(0.42, 0.31, 0.21), vec3(0.2, 0.21, 0.26), night);
	vec3 mud_light = mix(vec3(0.6, 0.48, 0.34), vec3(0.42, 0.45, 0.54), night);
	// De longues traînées plus claires qui filent (le ciel qui s'y reflète), sans taches.
	vec3 col = mix(mud, mud_light, smoothstep(0.4, 0.9, n2) * 0.45);
	vec3 cam = CAMERA_POSITION_WORLD;
	vec2 to_cam = normalize(cam.xz - v_xz);
	// Le reflet des feux, fort la nuit, à peine le jour.
	vec3 g = glints(torch_0, v_xz, to_cam, n2) + glints(torch_1, v_xz, to_cam, n2) + glints(torch_2, v_xz, to_cam, n2)
			+ glints(torch_3, v_xz, to_cam, n2) + glints(torch_4, v_xz, to_cam, n2);
	for (int i = 0; i < 12; i++) {
		g += glint(vec4(lamps[i].xyz + vec3(0.0, 1.6, 0.0), lamps[i].w * 3.0), v_xz, to_cam, n2) * 0.8;
	}
	col += g * mix(0.15, 1.1, night) * (1.0 - foam);
	col = mix(col, mix(vec3(0.86, 0.79, 0.67), vec3(0.72, 0.7, 0.68), night), foam * 0.8);
	float far = 1.0 - smoothstep(reach * 0.7, reach, length(v_xz));
	ALBEDO = col;
	ALPHA = wet * mix(0.84, 0.95, foam) * alpha * far;
}
