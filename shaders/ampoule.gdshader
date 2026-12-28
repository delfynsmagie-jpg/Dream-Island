shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/voir_joueur.gdshaderinc"
// Ampoules des guirlandes. COLOR = teinte de l'exemplaire, INSTANCE_CUSTOM.x = phase, .y = 1 si elle clignote doucement,
// .z = numero du batiment ou du sapin qui la porte (0 : aucun) : elle s'efface avec lui.
uniform float fond[64];
varying float efface;
global uniform float night;
varying vec3 wpos;
varying vec3 teinte;
varying float feu;
varying float couloir;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	teinte = COLOR.rgb;
	efface = fond[clamp(int(INSTANCE_CUSTOM.z + 0.5), 0, 63)];
	float arbre = step(1.5, efface);
	efface -= 2.0 * arbre;
	couloir = arbre > 0.5 ? 1.0 : (efface < -0.5 ? 0.05 : 0.8);      // entre deux reverberes, rien ne s'ouvre autour du regard
	// jamais d'eclair : une respiration lente, chacune a son tour
	float bat = 0.5 + 0.5 * sin(TIME * 1.7 + INSTANCE_CUSTOM.x * 6.2832);
	feu = mix(1.0, 0.45 + 0.75 * bat, INSTANCE_CUSTOM.y);
}

void fragment() {
	if (max(max(smoothstep(2.6, 1.4, distance(wpos, CAMERA_POSITION_WORLD)) * 1.1, efface * 1.05), see_through(wpos, CAMERA_POSITION_WORLD, couloir)) > decoupe(wpos)) {
		discard;
	}
	float bord = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 coeur = mix(teinte, vec3(1.0, 0.97, 0.88), 0.55 * bord * bord);
	ALBEDO = mix(teinte * (0.72 + 0.22 * bord), coeur, clamp(feu * (0.35 + 0.95 * night), 0.0, 1.0));
}
