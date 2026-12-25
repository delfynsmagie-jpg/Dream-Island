shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Fresque du vestibule, peinte à même la roche. L'image donne le trait (rouge), l'or (vert) et l'aplat (bleu).
// Elle est faite de trois morceaux : ceux que l'on n'a pas encore retrouvés ne laissent qu'une trace effacée.
uniform sampler2D image : filter_linear_mipmap, repeat_disable;
uniform sampler2D roche : filter_linear_mipmap, repeat_enable;
uniform vec4 pierre : source_color = vec4(0.80, 0.72, 0.68, 1.0);
uniform vec4 creux : source_color = vec4(0.46, 0.38, 0.46, 1.0);
uniform vec4 trait_a : source_color = vec4(0.36, 0.17, 0.20, 1.0);
uniform vec4 aplat : source_color = vec4(0.31, 0.50, 0.66, 1.0);
uniform vec4 dorure : source_color = vec4(1.0, 0.78, 0.36, 1.0);
uniform float morceau_0 = 0.0;
uniform float morceau_1 = 0.0;
uniform float morceau_2 = 0.0;
varying vec3 wn;

float bruit(vec2 p) {
	return sin(p.x * 3.1 + sin(p.y * 2.3) * 1.7) * sin(p.y * 2.7 + sin(p.x * 1.9) * 1.5);
}

void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 r = texture(roche, UV * vec2(1.9, 1.0) + 0.13);
	// l'enduit s'est écaillé tout autour : un ovale irrégulier, jamais un cadre
	vec2 q = (UV - 0.5) * 2.0;
	float ovale = pow(pow(abs(q.x), 4.0) + pow(abs(q.y), 4.0), 0.25);
	float ecaille = 0.955 - ovale + 0.040 * bruit(UV * vec2(9.0, 5.0)) + 0.022 * bruit(UV * vec2(27.0, 15.0) + 3.0) + 0.030 * (r.r - 0.5);
	if (ecaille < 0.0) {
		discard;
	}
	vec4 p = texture(image, UV);
	// les bords d'un morceau suivent une cassure, pas une ligne droite
	float casse = (r.r - 0.5) * 0.07 + sin(UV.y * 17.0) * 0.008;
	float a = smoothstep(-0.004, 0.004, UV.x - 0.3385 + casse);
	float b = smoothstep(-0.004, 0.004, UV.x - 0.6640 + casse);
	float la = mix(mix(morceau_0, morceau_1, a), morceau_2, b);
	float fente = 1.0 - smoothstep(0.0, 0.006, min(abs(UV.x - 0.3385 + casse), abs(UV.x - 0.6640 + casse)));
	vec3 col = mix(creux.rgb, pierre.rgb, smoothstep(0.18, 0.80, r.r)) * (1.0 - 0.35 * r.g);
	// la couleur a pénétré la pierre : elle s'use là où le grain est fort
	float use = 0.62 + 0.38 * smoothstep(0.20, 0.62, r.r);
	float voir = mix(0.30, 1.0, la);
	col = mix(col, aplat.rgb * (0.72 + 0.5 * r.r), clamp(p.b, 0.0, 1.0) * 0.80 * use * voir);
	col = mix(col, trait_a.rgb, clamp(p.r, 0.0, 1.0) * use * voir);
	col = mix(col, dorure.rgb * (0.80 + 0.35 * r.r), clamp(p.g, 0.0, 1.0) * use * voir);
	col = mix(col, creux.rgb * 0.5, fente * 0.75 * (1.0 - morceau_0 * morceau_1 * morceau_2));
	col *= mix(0.62, 1.0, smoothstep(0.0, 0.035, ecaille));
	ALBEDO = col;
	float vie = 0.72 + 0.28 * sin(TIME * 1.1 + UV.x * 6.0);
	float tout = morceau_0 * morceau_1 * morceau_2;
	EMISSION = col * hemi(wn) * 0.72 + dorure.rgb * clamp(p.g, 0.0, 1.0) * la * (0.20 + 0.55 * tout) * vie;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12), LIGHT_IS_DIRECTIONAL);
}
