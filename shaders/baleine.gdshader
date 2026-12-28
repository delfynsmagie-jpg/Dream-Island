shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// La baleine du ciel et son petit : une peau de nuit claire, un lisere d'aurore, et une queue qui ondule.
// COLOR.rgb = teinte, COLOR.a = creux ; UV2.y = lumiere propre (etoiles, yeux du petit, jardin du dos).
uniform float longueur = 16.0;       // du museau a la queue, en metres
uniform float ampleur = 0.9;
uniform float allure = 1.0;
uniform float rit = 0.0;             // le petit fait des bonds de joie
global uniform float night;
varying vec3 wn;

void vertex() {
	float k = clamp((0.30 * longueur - VERTEX.z) / longueur, 0.0, 1.0);
	float o = sin(TIME * allure * (1.0 + rit) - k * 3.2);
	VERTEX.y += o * ampleur * k * k;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.0, o * 0.35 * k));
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float ao = COLOR.a;
	float glow = UV2.y;
	vec3 col = COLOR.rgb * mix(vec3(0.66, 0.62, 0.86), vec3(1.0), ao);
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bord = pow(1.0 - ndv, 2.4);
	vec3 aurore = mix(vec3(1.0, 0.72, 0.86), vec3(0.62, 0.95, 1.0), wn.y * 0.5 + 0.5);
	ALBEDO = col * (1.0 - glow * 0.7);
	EMISSION = col * hemi(wn) * mix(0.75, 1.0, ao) * 0.62 * (1.0 - glow) + aurore * bord * mix(0.22, 0.42, night) + COLOR.rgb * glow * mix(0.7, 1.5, night) + col * night * 0.16;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, LIGHT_IS_DIRECTIONAL ? mix(1.0, ATTENUATION, 0.5) : ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.42), LIGHT_IS_DIRECTIONAL);
}
