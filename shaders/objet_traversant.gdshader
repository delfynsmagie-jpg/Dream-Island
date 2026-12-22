shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Grands decors (maison) : laissent voir le joueur quand il passe derriere.
#define TRAVERSANT
#include "res://shaders/objet.gdshaderinc"
