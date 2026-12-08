// Particules qui s'ajoutent à la lumière (braises, poussière dorée, lucioles). Le code est dans
// fx_particle.gdshaderinc.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;

#include "res://shaders/fx_particle.gdshaderinc"
