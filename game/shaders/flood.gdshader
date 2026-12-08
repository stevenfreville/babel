// La crue d'une calamité (strike.gd) : une nappe de boue qui sort du lit du fleuve et s'étale sur les
// cases, de part et d'autre, jusqu'à `level` mètres de la ligne du fleuve, avec un bord d'écume
// bosselé. Un grand carré plat posé juste au-dessus du sable : les dunes, plus hautes, la bordent seules.
// La ligne du fleuve est celle de KingdomMap.river_offset.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

global uniform float night;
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

varying vec2 v_xz;

void vertex() {
	v_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 q = v_xz - p0;
	float u = dot(q, rdir);
	float off = abs(dot(q, rn) - ra * sin(u * rf + rph) + rb * u * u);
	float n = texture(noise_tex, v_xz * 0.03 + vec2(TIME * 0.015, -TIME * 0.02)).r;
	float n2 = texture(noise_tex, v_xz * 0.12 + rdir * TIME * 0.08).r;
	float edge = level + (n - 0.5) * 3.5;
	float wet = 1.0 - smoothstep(edge - 0.4, edge + 0.25, off);
	float foam = smoothstep(edge - 1.6, edge - 0.15, off) * wet;
	vec3 mud = mix(vec3(0.42, 0.31, 0.21), vec3(0.27, 0.23, 0.2), night);
	vec3 mud_light = mix(vec3(0.6, 0.48, 0.34), vec3(0.46, 0.42, 0.38), night);
	// Une eau chargée, presque unie : de longues traînées plus claires qui filent, sans taches.
	vec3 col = mix(mud, mud_light, smoothstep(0.45, 0.85, n2) * 0.5);
	col = mix(col, mix(vec3(0.86, 0.79, 0.67), vec3(0.72, 0.7, 0.68), night), foam * 0.8);
	float far = 1.0 - smoothstep(reach * 0.7, reach, length(v_xz));
	ALBEDO = col;
	ALPHA = wet * mix(0.84, 0.95, foam) * alpha * far;
}
