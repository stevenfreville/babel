// Le cadre de chaque parcelle libre, quand on pose un bâtiment : de fins pointillés dorés (KingdomView.show_free).
// UV.x : le nombre de tirets depuis le début du trait ; UV.y : de 0 à 1 en travers. `focus` et `reach` peuvent les effacer
// loin d'un point ; l'appli les garde tous.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;

uniform float cell = 2.5;
uniform vec3 gold : source_color = vec3(1.0, 0.94, 0.78);
uniform float strength = 0.75;
uniform vec2 focus = vec2(0.0);    // en mètres (x, z) : là où le doigt a touché
uniform float reach = 1000.0;      // en pas de 2,5 m : au-delà, plus de pointillés

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float s = fract(UV.x);
	float soft = max(fwidth(UV.x), 0.02);
	float dash = smoothstep(0.17 - soft, 0.17 + soft, s) * (1.0 - smoothstep(0.83 - soft, 0.83 + soft, s));
	float edge = 1.0 - smoothstep(0.7, 1.0, abs(UV.y * 2.0 - 1.0));
	float fade = 1.0 - smoothstep(reach * 0.55, reach, length(at - focus) / cell);
	ALBEDO = gold;
	ALPHA = dash * edge * strength * fade;
}
