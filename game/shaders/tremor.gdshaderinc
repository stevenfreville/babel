// Les bâtiments qui tremblent sous une calamité (Strike, par Glows.set_tremors) : quatre points de choc
// (xyz, w : amplitude en mètres, à 3 m de haut) font vibrer d'un côté à l'autre ce qui est à moins de 5 m,
// et `tremor_sway` fait osciller toute la cité au séisme, lentement. Le pied ne bouge pas, le haut le plus.

global uniform mat4 tremor_0;
global uniform float tremor_sway;

/** `o` : le pied du bâtiment, dans le monde. Les maisons fondues en un maillage l'ont dans UV2 (clay.gdshaderinc). */
vec3 tremor_at(vec3 v, vec3 o, float time) {
	if (tremor_sway <= 0.0 && tremor_0[0].w <= 0.0 && tremor_0[1].w <= 0.0) {
		return v;
	}
	float ph = o.x * 1.3 + o.z * 0.7;
	float hit = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 p = tremor_0[i];
		hit += p.w * (1.0 - smoothstep(2.5, 5.0, distance(o.xz, p.xz)));
	}
	float h = max(v.y, 0.0) / 3.0;
	// Le choc vibre vite et sec, le séisme roule lentement.
	v.x += (sin(time * 38.0 + ph) * hit + sin(time * 4.1 + ph) * tremor_sway) * h;
	v.z += (cos(time * 33.0 + ph) * hit + cos(time * 3.3 + ph * 1.7) * tremor_sway * 0.6) * h;
	return v;
}

vec3 tremor(vec3 v, mat4 model, float time) {
	return tremor_at(v, (model * vec4(0.0, 0.0, 0.0, 1.0)).xyz, time);
}
