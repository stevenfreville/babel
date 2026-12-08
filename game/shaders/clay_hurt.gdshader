// Un bâtiment abîmé par une calamité : clay.gdshaderinc avec la suie, les fissures, les fenêtres éteintes
// et, au plus abîmé, un morceau de toit arraché (Models.hurt).
// À part de clay.gdshader : un discard empêcherait le test de profondeur anticipé sur toute la cité.
// Faces arrière dessinées : par le trou du toit, on voit l'intérieur des murs.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

#define HURT
#include "res://shaders/clay.gdshaderinc"
