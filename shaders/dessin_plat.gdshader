shader_type canvas_item;
#include "res://shaders/dessin.gdshaderinc"
// Un dessin du joueur dans une fenêtre. « repete » : combien de fois il se répète en large (1 : une seule).
uniform sampler2D dessin : filter_linear_mipmap, repeat_enable;
uniform vec4 toile : source_color = vec4(1.0, 0.965, 0.894, 1.0);
uniform float repete = 1.0;
uniform float rond = 0.06;                             // coins arrondis

void fragment() {
	vec4 d = dessin_net(dessin, UV * repete, step(1.5, repete));
	vec3 col = mix(toile.rgb, d.rgb, d.a);
	vec2 q = abs(UV - 0.5) - (0.5 - rond);
	float bord = length(max(q, vec2(0.0))) - rond;
	COLOR = vec4(col, toile.a * (1.0 - smoothstep(-0.006, 0.002, bord)));
}
