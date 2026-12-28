shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Comme objet.gdshader, mais ce qui brille (UV2.y) garde sa couleur : néons, étoiles, lampions des lieux à part.
#define NEON
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/objet.gdshaderinc"
