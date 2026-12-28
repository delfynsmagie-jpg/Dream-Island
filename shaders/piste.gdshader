shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Le ruban de la piste. UV.x : de -1 à 1 en travers ; UV.y : mètres depuis le départ.
uniform float longueur = 175.0;

float trait(float x, float c, float w) {
	float f = fwidth(x) * 0.9;
	return smoothstep(w + f, w - f, abs(x - c));
}

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float n = floor(longueur / 6.0 + 0.5) * 2.0;           // un nombre entier de bandes : pas de couture au départ
	float b = fract(y / longueur * n * 0.5);
	float fb = fwidth(y / longueur * n * 0.5);
	float bande = smoothstep(0.5 - fb, 0.5 + fb, b) * (1.0 - smoothstep(1.0 - fb, 1.0, b));
	vec3 c = mix(vec3(0.415, 0.345, 0.690), vec3(0.465, 0.385, 0.745), bande);
	// couloirs en pointillés, lignes de bord
	float p = step(0.5, fract(y / longueur * floor(longueur / 3.0)));
	c = mix(c, vec3(0.80, 0.74, 0.96), (trait(x, -0.333, 0.010) + trait(x, 0.333, 0.010)) * p * 0.85);
	c = mix(c, vec3(1.0, 0.90, 0.62), trait(abs(x), 0.945, 0.014));
	// le damier du départ
	float d = min(y, longueur - y);
	float dam = step(d, 0.9);
	float cx = step(0.5, fract(x * 6.0)) + step(0.5, fract((y + 9.0) / 0.9 + 0.0));
	c = mix(c, mix(vec3(0.17, 0.15, 0.28), vec3(0.99, 0.97, 0.94), mod(cx, 2.0)), dam);
	// paillettes : elles s'allument l'une après l'autre
	vec2 q = vec2(x * 3.6, y) * 3.2;
	vec2 g = floor(q);
	float r = h21(g);
	float pt = smoothstep(0.16, 0.02, length(fract(q) - 0.5 - 0.3 * (vec2(r, h21(g + 7.0)) - 0.5)));
	float eclat = step(0.80, r) * pt * pow(0.5 + 0.5 * sin(TIME * (1.5 + r * 2.0) + r * 40.0), 6.0) * smoothstep(26.0, 8.0, length(VERTEX));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = c;
	EMISSION = c * hemi(wn) * 0.60 + rim_tint.rgb * f * 0.34 + vec3(1.0, 0.93, 0.80) * eclat * 0.9;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12), LIGHT_IS_DIRECTIONAL);
}
