shader_type spatial;
// Les flots de la tempête de sable (GustCards) : du sable qui roule au ras du sol, en volume. La nappe
// est le toit d'une tranche d'air au-dessus du sable ; chaque pixel suit son rayon à travers la tranche
// et y traverse les flots, des bandes larges étirées dans le sens du vent qui filent et serpentent, plus
// hautes là où le sable est dense. Le dessus des flots prend la lumière, leur cœur reste dans l'ombre,
// la pente tournée vers le soleil s'éclaire (maquette art/ui/calamites-phases/fonds/jour-4-frappe.jpg).
// Le rayon s'arrête sur ce qu'il rencontre (profondeur) : le sable enveloppe le pied des murs, sans
// ligne nette.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

const int STEPS = 6;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec2 wind = vec2(-1.0, 0.0);      // sens du vent, à plat (xz)
uniform vec2 sun = vec2(0.5, 0.5);        // vers le soleil, à plat (xz)
uniform vec2 center = vec2(0.0);          // le cœur des flots (xz)
uniform float radius = 40.0;              // au-delà, plus rien
uniform float top = 2.4;                  // la hauteur des plus gros flots (m), le toit de la tranche
uniform float amount = 0.0;               // 0 rien, 1 la tempête bat son plein
uniform float speed = 8.0;                // m/s
uniform float along = 0.007;              // échelle du motif le long du vent (1/m)
uniform float across = 0.02;              // en travers (1/m) : des bandes bien plus longues que larges
uniform float cover = 0.45;               // part du sol sous les flots
uniform float thick = 0.55;               // densité du sable dans un flot (1/m)
uniform vec4 crest : source_color = vec4(0.92, 0.74, 0.5, 1.0);
uniform vec4 trough : source_color = vec4(0.66, 0.47, 0.28, 1.0);

varying float ground;

void vertex() {
	ground = VERTEX.y;
	VERTEX.y += top;
}

float view_z(vec2 uv, float depth, mat4 inv_proj) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec2 w = normalize(wind);
	vec2 n = vec2(-w.y, w.x);
	float t = TIME;
	vec2 p0 = wp.xz - center;
	float a0 = dot(p0, w);
	float b0 = dot(p0, n);
	// Ils serpentent : le travers dérive lentement le long du vent (pris une fois, le rayon ne traverse
	// que quelques mètres).
	float warp = (texture(noise_tex, vec2(a0 * 0.009 - t * 0.05, b0 * 0.006)).b - 0.5) * 45.0;
	float fall = 1.0 - smoothstep(radius * 0.45, radius, length(p0));
	// La pente tournée vers le soleil (prise 3 m plus loin).
	vec2 q0 = vec2((a0 - t * speed) * along, (b0 + warp) * across);
	vec2 to_sun = normalize(sun) * 3.0;
	float sun_lit = texture(noise_tex, q0).r - texture(noise_tex, q0 + vec2(dot(to_sun, w) * along, dot(to_sun, n) * across)).r;
	// Le motif moyen, pris une fois lui aussi : il bossèle le dessus des flots.
	float mid = texture(noise_tex, vec2((a0 - t * speed * 1.35) * along * 1.6, (b0 + warp) * across * 1.4 + 0.61)).r;
	float bump = (mid - 0.5) * 1.0;
	// Le rayon descend jusqu'au sable, ou s'arrête sur ce qui dépasse.
	float s_ground = (cam.y - ground) / max(cam.y - wp.y, 0.001);
	float scene = view_z(SCREEN_UV, texture(depth_tex, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	float s_end = max(min(s_ground, scene / max(-VERTEX.z, 0.001)), 1.0);
	vec3 ray = wp - cam;
	float seg = length(ray) * (s_end - 1.0) / float(STEPS);
	// Les pas décalés d'un pixel à l'autre : du grain plutôt que des tranches.
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float th = mix(0.64, 0.36, cover);
	float trans = 1.0;
	vec3 col = vec3(0.0);
	// Une seule lecture par pas (le Pixel tombait sous 50 images par seconde avec deux et huit pas), et rien
	// du tout hors des flots.
	for (int i = 0; i < STEPS; i++) {
		if (trans < 0.03 || fall * amount <= 0.0) {
			break;
		}
		vec3 x = cam + ray * (1.0 + (s_end - 1.0) * (float(i) + jit) / float(STEPS));
		vec2 p = x.xz - center;
		float a = dot(p, w);
		float b = dot(p, n) + warp;
		float big = texture(noise_tex, vec2((a - t * speed) * along, b * across)).r;
		// La hauteur du flot ici : haute où le sable est dense, bosselée par le motif moyen.
		float h = top * fall * smoothstep(th - 0.1, th + 0.25, big * 0.8 + mid * 0.2) + bump;
		float inside = h - (x.y - ground);
		float al = 1.0 - exp(-smoothstep(-0.6, 0.6, inside) * thick * seg);
		// Le dessus dans la lumière, le cœur dans l'ombre.
		float lit = clamp(exp(-max(inside, 0.0) * 0.9) + sun_lit * 3.0, 0.0, 1.0);
		col += trans * al * mix(trough.rgb, crest.rgb, lit);
		trans *= 1.0 - al;
	}
	float alpha = 1.0 - trans;
	// Le grain du vent : de fines stries étirées qui filent dans les flots.
	float streak = texture(noise_tex, vec2((a0 - t * speed * 1.6) * along * 6.0, b0 * across * 9.0)).g;
	ALBEDO = col / max(alpha, 0.001) * (1.0 + (streak - 0.5) * 0.2);
	ALPHA = alpha * amount;
}
