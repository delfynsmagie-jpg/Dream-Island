shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Plantes du fond de la mer : comme neon.gdshader, mais le courant les balance, de plus en plus fort vers le haut.
#define NEON
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/objet.gdshaderinc"
uniform float souplesse = 0.05;
uniform float ecart = 1.0;                               // 0 : reste toujours droite
global uniform vec3 player_pos;

void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	// Les algues s'écartent : celles qui se trouvent entre le regard et le nageur, ou tout contre la caméra, se couchent sur le fond.
	vec3 oeil = INV_VIEW_MATRIX[3].xyz;
	vec2 vers = player_pos.xz - oeil.xz;
	float long = max(length(vers), 0.01);
	vec2 dir = vers / long;
	vec2 q = w.xz - oeil.xz;
	float av = dot(q, dir);
	float cote = abs(dot(q, vec2(-dir.y, dir.x)));
	float entre = smoothstep(-2.6, -0.6, av) * (1.0 - smoothstep(long - 1.6, long - 0.4, av)) * (1.0 - smoothstep(1.0, 2.5, cote));
	float couche = 1.0 - entre * ecart * 0.88;
	VERTEX.y *= couche;
	VERTEX.xz *= mix(0.55, 1.0, couche);
	float k = VERTEX.y * VERTEX.y * souplesse;
	float a = TIME * 0.9 + w.x * 0.7 + w.z * 0.5 + VERTEX.y * 0.55;
	VERTEX.x += sin(a) * k * 0.55;
	VERTEX.z += cos(a * 0.8 + 1.3) * k * 0.40;
}
