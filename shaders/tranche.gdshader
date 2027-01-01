shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
// Une tranche d'un aliment sur la planche a decouper : le meme modele, dont on ne garde que ce qui est entre « de » et « fin » le long de sa
// longueur. L'interieur, que l'on voit une fois coupe, a la couleur de la chair (voir Decoupe).
#define TRANCHE
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/objet.gdshaderinc"
