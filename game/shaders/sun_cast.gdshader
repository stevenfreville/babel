// Un double qui fait de l'ombre (SunMap) : il écrit sa distance au soleil dans le rouge (gros pas) et le vert
// (pas fin), assez pour un demi-centimètre. La cité ne le voit jamais.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, ambient_light_disabled;

uniform float clip_y = 100000.0;   // les murs d'un chantier s'arrêtent là (repère du modèle)
const float SPAN = 260.0;         // SunMap.DEPTH

varying float v_y;
varying float v_d;

void vertex() {
	v_y = VERTEX.y;
	v_d = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	if (v_y > clip_y) {
		discard;
	}
	float d = clamp(v_d / SPAN, 0.0, 0.9999) * 255.0;
	float hi = floor(d);
	// L'image de SunMap n'a ni courbe de tons ni conversion en sRGB : ce qu'on écrit est ce qu'on relira.
	ALBEDO = vec3(hi / 255.0, d - hi, 0.0);
}
