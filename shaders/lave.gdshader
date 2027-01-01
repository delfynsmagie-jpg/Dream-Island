shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
// La lave : des plaques de croute ridees qui derivent, se fendent et fondent, et la roche en feu qui passe dessous.
// Ruban (nappe = 0) : UV.x traverse la coulee, UV.y la suit en metres ; COLOR.a s'efface vers la mer, COLOR.g dit ou elle tombe.
// Nappe (nappe = 1) : un lac, vu de dessus ; le dessin part de la position.
// Deux images decalees dans le temps se relaient : chacune glisse un moment, s'efface, puis repart. Le milieu coule plus vite que les bords
// sans que le dessin ne s'etire jamais.
#include "res://shaders/soft_light.gdshaderinc"
uniform sampler2D croute : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform float demi = 1.95;          // demi-largeur, en metres
uniform float vitesse = 0.20;       // au milieu, en metres par seconde
uniform float taille = 4.4;         // ce que couvre une image, en metres
uniform float nappe = 0.0;
uniform float chaleur = 0.0;        // un peu plus (ou moins) de feu partout
global uniform float night;
varying vec3 ou;

const float CYCLE = 11.0;

vec3 feu(float t) {
	vec3 c = mix(vec3(0.36, 0.02, 0.01), vec3(0.94, 0.16, 0.02), smoothstep(0.05, 0.40, t));
	c = mix(c, vec3(1.0, 0.47, 0.05), smoothstep(0.35, 0.68, t));
	return mix(c, vec3(1.0, 0.90, 0.46), smoothstep(0.66, 1.05, t));
}

void vertex() {
	ou = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float chute = COLOR.g;
	vec2 q = vec2(x * demi, UV.y) / taille;
	vec2 pas = vec2(0.0, -1.0) * mix(1.0, 0.30, x * x) * (1.0 + 2.6 * chute);
	float coeur = 1.0 - smoothstep(0.08, 0.86, abs(x + 0.24 * sin(UV.y * 0.42 + TIME * 0.05)));
	// de loin en loin, des passages ou tout a fondu, et d'autres ou la croute tient bon ; ils descendent lentement
	float gros = texture(croute, q * vec2(0.30, 0.20) - vec2(0.0, TIME * vitesse * 0.11 / taille)).b;
	if (nappe > 0.5) {
		x = 0.0;
		chute = 0.0;
		q = ou.xz / taille;
		pas = vec2(sin(ou.z * 0.085 + 1.3), cos(ou.x * 0.075));
		gros = texture(croute, q * 0.19 + vec2(TIME * 0.0016, -TIME * 0.0011)).b;
		coeur = smoothstep(0.34, 0.74, gros);
	}
	pas *= vitesse * CYCLE / taille;
	float f0 = fract(TIME / CYCLE);
	float f1 = fract(TIME / CYCLE + 0.5);
	float w = smoothstep(0.28, 0.72, abs(f0 * 2.0 - 1.0));
	vec2 q0 = q + pas * (f0 - 0.5);
	vec2 q1 = q + pas * (f1 - 0.5) + vec2(0.37, 0.61);
	vec4 p = mix(texture(croute, q0), texture(croute, q1), w);
	vec3 r = mix(texture(relief, q0).rgb, texture(relief, q1).rgb, w);
	// ou il fait chaud, les fissures s'ouvrent et les plaques deviennent des radeaux ; au bord, la croute se referme
	float rive = smoothstep(0.66, 0.99, abs(x) + (p.b - 0.5) * 0.26);
	float chaud = clamp(0.24 + chaleur + 0.52 * coeur + 0.34 * (p.b - 0.5) + 0.95 * (gros - 0.5) * (0.35 + 0.65 * coeur) + 0.34 * chute - 0.30 * rive, 0.0, 1.0);
	float ouvert = mix(0.05, 0.86, chaud * chaud);
	float e = p.r + (p.g - 0.5) * 0.30 * step(0.02, p.r);
	float braise = (1.0 - smoothstep(ouvert * 0.42, ouvert + 0.035, e)) * smoothstep(0.0, 0.55, COLOR.a);
	// des filaments plus clairs, etires dans le sens du courant
	float fil = texture(croute, vec2(q.x * 1.7, q.y * 0.42) - vec2(0.0, TIME * vitesse * (1.0 + chute) * 0.52 / taille)).a;
	// la ou elle tombe, ces filaments prennent le dessus : des coulees claires et sombres, cote a cote
	float raie = texture(croute, vec2(q.x * 2.9, q.y * 0.16 - TIME * vitesse * 0.9 / taille)).b;
	float t = braise * (0.50 + 0.52 * chaud) + braise * (fil - 0.52) * 0.34 - (1.0 - smoothstep(0.0, 0.30, braise)) * 0.2 + chute * (raie - 0.56) * 1.15;
	float pouls = 1.0 + 0.055 * sin(TIME * 1.3 + q.y * 3.0 + p.g * 6.0);
	// la croute : basalte bleu-brun, plus clair sur les rides, rougi tout pres des fissures
	float mur = smoothstep(ouvert, ouvert + 0.24, e);
	vec3 roche = mix(vec3(0.130, 0.098, 0.116), vec3(0.300, 0.246, 0.262), p.g * 0.75 + r.b * 0.25) * mix(0.50, 1.10, mur) * (0.80 + 0.35 * r.b);
	vec3 rouge = vec3(0.80, 0.11, 0.02) * (1.0 - smoothstep(0.0, 0.30, e - ouvert)) * mix(0.34, 0.62, night);
	float froid = 1.0 - braise;
	NORMAL_MAP = vec3(r.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.35 * froid;
	ALBEDO = roche * froid;
	EMISSION = feu(t) * braise * pouls * mix(1.0, 1.12, night) + (roche * hemi(vec3(0.0, 1.0, 0.0)) * 0.60 + rouge * pouls) * froid;
	ALPHA = smoothstep(0.0, 0.28, COLOR.a);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.10), LIGHT_IS_DIRECTIONAL);
	// un eclat doux sur les rides : cette roche est un peu vitreuse
	vec3 m = normalize(LIGHT + VIEW);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * pow(clamp(dot(NORMAL, m), 0.0, 1.0), 26.0) * 0.55 * ATTENUATION * step(0.02, ALBEDO.r);
}
