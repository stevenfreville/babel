// Fanions : ondulent dans le vent, d'autant plus loin du mât (UV.x de 0 au mât à 1 au bout).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

global uniform float night;
global uniform float night_blue;

uniform vec3 wave_axis = vec3(-0.287, 0.0, 0.958);
varying vec3 v_albedo;

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

void vertex() {
	float u = UV.x;
	float ph = VERTEX.x * 1.3 + VERTEX.z * 0.7;
	VERTEX += wave_axis * sin(TIME * 5.0 - u * 6.0 + ph) * u * 0.22;
	VERTEX.y += sin(TIME * 3.0 - u * 4.0 + ph) * u * 0.06;
	v_albedo = to_linear(COLOR.rgb);
	// De nuit au désert, l'étoffe perd sa couleur comme la cité (city.gdshader) : elle ne brille pas seule.
	float lum = dot(v_albedo, vec3(0.3, 0.55, 0.15));
	v_albedo = mix(v_albedo, lum * vec3(0.8, 0.88, 1.0), night * night_blue);
}

void fragment() {
	ALBEDO = v_albedo;
	// Une étoffe est éclairée pareil des deux côtés : on défait le retournement de la normale au dos.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
