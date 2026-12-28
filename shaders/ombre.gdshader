shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Peau des ombres de minuit : sombre et douce, avec un liseré lumineux et des volutes qui glissent. COLOR.a = creux.
uniform vec4 lisere : source_color = vec4(0.72, 0.52, 1.0, 1.0);
uniform float touche = 0.0;                              // elle vient d'être touchée : elle s'éclaire
uniform float efface = 0.0;                              // elle apparaît ou disparaît en volutes

float h31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

varying vec3 lp;

void vertex() {
	lp = VERTEX;
	float w = sin(TIME * 3.0 + VERTEX.y * 7.0 + MODEL_MATRIX[3].x) * 0.012;
	VERTEX.x += w * smoothstep(0.1, 0.8, VERTEX.y);
}

void fragment() {
	if (efface > 0.001 && h31(floor(lp * 26.0)) < efface) {
		discard;
	}
	float ao = COLOR.a;
	vec3 c = COLOR.rgb * mix(vec3(0.62, 0.55, 0.80), vec3(1.0), ao);
	float v = 0.5 + 0.5 * sin(lp.x * 9.0 + sin(lp.y * 7.0 - TIME * 1.6) * 1.7 + lp.z * 6.0);
	c = mix(c, c * 1.35 + vec3(0.03, 0.0, 0.07), v * 0.35);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	ALBEDO = mix(c, vec3(1.0, 0.96, 0.86), touche * 0.7);
	EMISSION = c * hemi(wn) * 0.55 + lisere.rgb * f * 0.85 + vec3(1.0, 0.95, 0.80) * touche * 0.55 + vec3(0.9, 0.6, 1.0) * efface * 0.4;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.35), LIGHT_IS_DIRECTIONAL);
}
