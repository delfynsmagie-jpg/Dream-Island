shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/efface.gdshaderinc"
// Cables des guirlandes. UV.x = numero du sapin qui les porte (0 : aucun).
global uniform float night;
uniform vec4 teinte : source_color = vec4(0.18, 0.42, 0.30, 1.0);
uniform float fond[128];
varying vec3 wpos;
varying float efface;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	efface = fond[clamp(int(UV.x + 0.5), 0, 127)];
}

void fragment() {
	if (max(smoothstep(1.3, 0.7, distance(wpos, CAMERA_POSITION_WORLD)) * 1.1, efface * 1.05) > decoupe(wpos)) {
		discard;
	}
	ALBEDO = teinte.rgb * mix(1.0, 0.45, night);
}
