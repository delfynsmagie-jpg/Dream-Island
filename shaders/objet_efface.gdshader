shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// La matiere des batiments et des objets, le temps qu'ils s'en aillent de devant la camera, ou qu'ils reviennent (voir Degage).
#define EFFACE
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/objet.gdshaderinc"
