shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Meubles qui genent la vue : la meme matiere, percee la ou il faut. Seuls les lots concernes la portent (Lots.clear_view),
// car percer coute cher aux telephones.
#define TRAVERSANT
#include "res://shaders/objet_lot.gdshaderinc"
