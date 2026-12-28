shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Meuble colle a la camera : la meme matiere, qui sait effacer un exemplaire en entier. Seul le lot concerne la porte
// (Lots.clear_view), car percer coute cher aux telephones.
#define TRAVERSANT
#include "res://shaders/objet_lot.gdshaderinc"
