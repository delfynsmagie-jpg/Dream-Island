shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Le ruban de la piste. UV.x : de -1 à 1 en travers ; UV.y : mètres depuis le départ.
uniform float longueur = 175.0;
uniform float demi = 3.6;                                // demi-largeur, en mètres
uniform vec4 fonce : source_color = vec4(0.678, 0.623, 0.848, 1.0);
uniform vec4 clair : source_color = vec4(0.713, 0.655, 0.878, 1.0);
uniform vec4 pointille : source_color = vec4(0.906, 0.876, 0.982, 1.0);
uniform vec4 bord : source_color = vec4(1.0, 0.955, 0.810, 1.0);
uniform float paillettes = 1.0;                          // les rollers brillent
uniform float grain = 0.0;                               // le goudron et la terre ont du grain
uniform float terre = 0.0;                               // des ornières dans la terre battue

float trait(float x, float c, float w) {
	float f = fwidth(x) * 0.9;
	return smoothstep(w + f, w - f, abs(x - c));
}

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x;
	float y = UV.y;
	float k = demi / 3.6;                                  // les traits gardent la même épaisseur sur une piste plus large
	float n = floor(longueur / 6.0 + 0.5) * 2.0;           // un nombre entier de bandes : pas de couture au départ
	float b = fract(y / longueur * n * 0.5);
	float fb = fwidth(y / longueur * n * 0.5);
	float bande = smoothstep(0.5 - fb, 0.5 + fb, b) * (1.0 - smoothstep(1.0 - fb, 1.0, b));
	vec3 c = mix(fonce.rgb, clair.rgb, bande);
	float loin = smoothstep(34.0, 12.0, length(VERTEX));
	if (grain > 0.0) {
		float g1 = bruit(vec2(x * demi, y) * 1.3) - 0.5;
		float g2 = bruit(vec2(x * demi, y) * 9.0) - 0.5;
		c *= 1.0 + g1 * 0.16 + g2 * 0.14 * loin;
	}
	if (terre > 0.0) {
		// deux ornières plus sombres, que les roues ont creusées, et des bords plus clairs
		float ecart = (abs(x + 0.10 * sin(y * 0.11)) - 0.34) / 0.10;
		float o = exp(-ecart * ecart);
		c *= 1.0 - 0.17 * o;
		c = mix(c, bord.rgb, smoothstep(0.80, 1.0, abs(x)) * 0.35);
	}
	// couloirs en pointillés, lignes de bord
	float p = step(0.5, fract(y / longueur * floor(longueur / 3.0)));
	c = mix(c, pointille.rgb, (trait(x, -0.333, 0.010 / k) + trait(x, 0.333, 0.010 / k)) * p * 0.85 * (1.0 - terre));
	c = mix(c, bord.rgb, trait(abs(x), 0.945, 0.014 / k) * (1.0 - 0.6 * terre));
	// le damier du départ
	float d = min(y, longueur - y);
	float dam = step(d, 0.9);
	float cx = step(0.5, fract(x * floor(6.0 * k + 0.5))) + step(0.5, fract((y + 9.0) / 0.9 + 0.0));
	c = mix(c, mix(vec3(0.17, 0.15, 0.28), vec3(0.99, 0.97, 0.94), mod(cx, 2.0)), dam);
	// paillettes : elles s'allument l'une après l'autre
	float eclat = 0.0;
	if (paillettes > 0.0) {
		vec2 q = vec2(x * demi, y) * 3.2;
		vec2 g = floor(q);
		float r = h21(g);
		float pt = smoothstep(0.16, 0.02, length(fract(q) - 0.5 - 0.3 * (vec2(r, h21(g + 7.0)) - 0.5)));
		eclat = step(0.80, r) * pt * pow(0.5 + 0.5 * sin(TIME * (1.5 + r * 2.0) + r * 40.0), 6.0) * smoothstep(26.0, 8.0, length(VERTEX));
	}
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = c;
	EMISSION = c * hemi(wn) * 0.60 + rim_tint.rgb * f * 0.34 * (1.0 - 0.7 * grain) + vec3(1.0, 0.93, 0.80) * eclat * 0.9 * paillettes;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12), LIGHT_IS_DIRECTIONAL);
}
