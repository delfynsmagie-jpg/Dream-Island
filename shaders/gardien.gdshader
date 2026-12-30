shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Peau des gardiens du temple : leurs vraies couleurs, un liseré d'eau, et les mêmes réponses que les ombres (« touche », « efface »).
uniform vec4 teinte_a : source_color = vec4(1.0);
uniform vec4 teinte_b : source_color = vec4(1.0);
uniform vec4 lisere : source_color = vec4(0.62, 0.95, 1.0, 1.0);
uniform float touche = 0.0;
uniform float efface = 0.0;
varying vec3 lp;

float h31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	if (efface > 0.001 && h31(floor(lp * 22.0)) < efface) {
		discard;
	}
	float ao = COLOR.a;
	vec3 c = COLOR.rgb;
	int k = int(UV2.x + 0.5);
	if (k == 1) {
		c *= teinte_a.rgb;
	} else if (k == 2) {
		c *= teinte_b.rgb;
	}
	c *= mix(vec3(0.62, 0.62, 0.82), vec3(1.0), smoothstep(0.15, 0.95, ao));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = mix(c, vec3(1.0, 0.97, 0.90), touche * 0.7);
	EMISSION = c * hemi(wn) * mix(0.60, 1.0, ao) * 0.62 + c * UV2.y * 0.85 + lisere.rgb * f * 0.30 + vec3(1.0, 0.96, 0.84) * touche * 0.55 + vec3(0.6, 0.9, 1.0) * efface * 0.45;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.30), LIGHT_IS_DIRECTIONAL);
}
