shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Terre du potager. Chaque exemplaire dit s'il est arrose (INSTANCE_CUSTOM.x) ; COLOR.a = creux du sillon.
global uniform float neige;

varying float v_wet;
varying float v_dark;              // terre noire, plus riche
varying vec3 v_pos;

void vertex() {
	v_wet = INSTANCE_CUSTOM.x;
	v_dark = INSTANCE_CUSTOM.y;
	v_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grain(vec2 p) {
	return fract(sin(dot(floor(p), vec2(41.3, 289.1))) * 43758.5);
}

void fragment() {
	vec3 dry = vec3(0.66, 0.47, 0.33);
	vec3 wet = vec3(0.40, 0.27, 0.21);
	vec3 col = mix(dry, wet, v_wet) * mix(0.66, 1.0, COLOR.a);
	col = mix(col, col * vec3(0.46, 0.44, 0.52), v_dark);
	col *= 0.93 + 0.12 * grain(v_pos.xz * 22.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.92, 0.95, 1.0), neige * 0.55 * smoothstep(0.5, 1.0, COLOR.a) * (1.0 - v_wet * 0.6));
	ALBEDO = col;
	EMISSION = col * hemi(wn) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.26), LIGHT_IS_DIRECTIONAL);
}
