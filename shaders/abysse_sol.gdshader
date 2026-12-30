shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Le fond de la mer. Près de la surface, la lumière du soleil y dessine ses vagues ; tout en bas, ce sont des veines qui brillent.
#include "res://shaders/soft_light.gdshaderinc"
uniform sampler2D vagues : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform float jour = 1.0;                                // de nuit, il ne reste que la lune
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ao = COLOR.a;
	vec3 c = COLOR.rgb;
	float g = texture(vagues, wp.xz * 0.11).r * 0.5 + texture(vagues, wp.xz * 0.37).r * 0.5;
	c *= mix(0.86, 1.10, g) * mix(0.62, 1.0, ao);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float a = texture(vagues, wp.xz * 0.085 + vec2(TIME * 0.021, TIME * 0.013)).r;
	float b = texture(vagues, wp.xz * 0.097 + vec2(-TIME * 0.017, TIME * 0.023) + 0.37).r;
	float haut = smoothstep(-15.0, -2.0, wp.y) * smoothstep(0.2, 0.8, wn.y) * jour;
	float ride = pow(clamp(1.0 - abs(a - b) * 5.5, 0.0, 1.0), 5.0) * haut;
	float veine = UV2.y * (0.72 + 0.28 * sin(TIME * 1.1 + wp.x * 0.35 + wp.z * 0.27));
	ALBEDO = c * (1.0 - veine * 0.6);
	EMISSION = c * hemi(wn) * mix(0.60, 1.0, ao) * 0.62 + vec3(0.62, 0.95, 1.0) * ride * 0.34 + c * veine * 1.25;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.18), LIGHT_IS_DIRECTIONAL);
}
