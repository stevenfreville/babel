shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform float press = 1.0;
uniform float wet = 0.0;
uniform float dim = 1.0;
uniform float seed = 0.0;
uniform float use_vertex = 0.0;
uniform vec3 clay : source_color = vec3(0.6, 0.38, 0.26);
varying vec3 lp;
varying vec3 ln;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float grain(vec3 p) { return noise(p * 1.7) * 0.6 + noise(p * 6.0) * 0.4; }
float depth_at(vec2 uv) { return (1.0 - texture(relief, uv).r) * press; }
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 p = lp + seed;
	float g = grain(p);
	vec3 c = mix(clay, COLOR.rgb, use_vertex);
	c *= 0.88 + 0.24 * g;
	float pit = smoothstep(0.80, 0.86, noise(p * 7.0));
	c *= 1.0 - 0.14 * pit;
	vec3 n = normalize(ln);
	float e = 0.05;
	vec3 bump = vec3(grain(p + vec3(e,0,0)) - g, grain(p + vec3(0,e,0)) - g, grain(p + vec3(0,0,e)) - g) / e;
	n = normalize(n - bump * 0.05);
	if (use_vertex < 0.5 && ln.z > 0.6) {
		vec2 uv = vec2(lp.x / 3.0 + 0.5, 0.5 - lp.y / 1.32);
		vec2 q = vec2(1.0 / 900.0, 1.0 / 396.0) * 2.0;
		float d = depth_at(uv);
		float dx = depth_at(uv + vec2(q.x, 0.0)) - depth_at(uv - vec2(q.x, 0.0));
		float dy = depth_at(uv + vec2(0.0, q.y)) - depth_at(uv - vec2(0.0, q.y));
		n = normalize(n + vec3(dx, -dy, 0.0) * 2.6);
		c *= 1.0 - 0.55 * d;
	}
	ALBEDO = c * dim * (1.0 - 0.12 * wet);
	ROUGHNESS = mix(0.92, 0.55, wet);
	SPECULAR = 0.25;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(n, 0.0)).xyz);
}
