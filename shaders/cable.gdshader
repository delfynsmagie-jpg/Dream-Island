shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/voir_joueur.gdshaderinc"
// Cables des guirlandes. UV.x = numero du batiment ou du sapin qui les porte (0 : aucun).
global uniform float night;
uniform vec4 teinte : source_color = vec4(0.18, 0.42, 0.30, 1.0);
uniform float fond[64];
varying vec3 wpos;
varying float efface;
varying float couloir;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	efface = fond[clamp(int(UV.x + 0.5), 0, 63)];
	float arbre = step(1.5, efface);
	efface -= 2.0 * arbre;
	couloir = arbre > 0.5 ? 1.0 : (efface < -0.5 ? 0.05 : 0.7);
}

void fragment() {
	if (max(max(smoothstep(2.6, 1.4, distance(wpos, CAMERA_POSITION_WORLD)) * 1.1, efface * 1.05), see_through(wpos, CAMERA_POSITION_WORLD, couloir)) > decoupe(wpos)) {
		discard;
	}
	ALBEDO = teinte.rgb * mix(1.0, 0.45, night);
}
