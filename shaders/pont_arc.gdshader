shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// La passerelle arc-en-ciel : on marche dessus. COLOR.rgb = bande, UV.x = metres le long, UV.y en travers.
global uniform float night;
varying vec3 wn;

void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

void fragment() {
	vec2 g = vec2(UV.x * 1.6 - TIME * 0.25, UV.y * 7.0);
	float h = fract(sin(dot(floor(g), vec2(12.9898, 78.233))) * 43758.5453);
	float e = smoothstep(0.26, 0.0, length(fract(g) - 0.5)) * step(0.80, h) * (0.5 + 0.5 * sin(TIME * 2.4 + h * 40.0));
	float vague = 0.5 + 0.5 * sin(UV.x * 0.9 - TIME * 1.3);
	vec3 col = mix(COLOR.rgb, vec3(1.0), 0.10 + 0.16 * vague + e * 0.7);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * 0.60 + col * (0.10 + 0.22 * night + e * 0.5);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.35), LIGHT_IS_DIRECTIONAL);
}
