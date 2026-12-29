shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Coton des nuages : blanc sur le dessus, rose sur les flancs, lilas dessous ; il respire doucement et s'eclaire par le bord.
// COLOR.rgb = teinte propre, COLOR.a = creux.
uniform vec4 haut : source_color = vec4(1.0, 0.985, 0.965, 1.0);
uniform vec4 cote : source_color = vec4(1.0, 0.850, 0.905, 1.0);
uniform vec4 bas : source_color = vec4(0.745, 0.690, 0.965, 1.0);
uniform vec4 lisere : source_color = vec4(1.0, 0.90, 0.72, 1.0);
uniform float souffle = 0.035;
uniform float force = 1.0;
uniform float saison = 0.0;            // 1 : ce coton suit la saison (les cotonniers)
global uniform float night;
global uniform float neige;
global uniform float automne;
global uniform float ete;
varying vec3 wn;

void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = o.x * 0.7 + o.z * 1.3;
	VERTEX += NORMAL * sin(TIME * 0.8 + ph + VERTEX.x * 1.4 + VERTEX.z) * souffle;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float h = wn.y * 0.5 + 0.5;
	vec3 col = mix(bas.rgb, cote.rgb, smoothstep(0.08, 0.52, h));
	col = mix(col, haut.rgb, smoothstep(0.46, 0.86, h)) * COLOR.rgb;
	if (saison > 0.5) {
		float vif = clamp((max(COLOR.r, COLOR.b) - COLOR.g) * 4.0, 0.0, 1.0);          // seulement ce qui est rose
		col = mix(col, vec3(1.0, 0.76, 0.46) * (0.62 + 0.42 * h), automne * 0.72 * vif);
		col = mix(col, vec3(1.0, 0.66, 0.74) * (0.66 + 0.40 * h), ete * 0.35 * vif);
		col = mix(col, vec3(0.95, 0.975, 1.0), neige * smoothstep(0.50, 0.80, h) * 0.85);
	}
	float ao = COLOR.a;
	col *= mix(vec3(0.80, 0.70, 0.93), vec3(1.0), ao);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bord = pow(1.0 - ndv, 2.6) * (0.35 + 0.65 * h);
	col *= mix(vec3(1.0), vec3(0.90, 0.86, 1.0), night);          // la nuit, le coton prend un peu du bleu du ciel
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.80, 1.0, ao) * 0.70 * force + lisere.rgb * bord * mix(0.30, 0.16, night);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, 0.55) : ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.55), LIGHT_IS_DIRECTIONAL);
}
