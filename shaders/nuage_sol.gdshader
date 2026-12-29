shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Sol du Monde des Nuages : coton blanc, pres d'aurore, chemins de nacre et d'or.
uniform sampler2D zones : filter_linear, repeat_disable, hint_default_black;       // R = coton nu, G = chemin, B = pente, A = teinte
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D matiere : filter_linear_mipmap, repeat_enable;                   // R = boules, G = paves, B = numero, A = grain
uniform sampler2D taches : filter_linear, repeat_disable, hint_default_white;
uniform float taches_force = 0.0;
uniform float eveil = 0.0;                                                          // 0 a 1 : les soleils reveilles rechauffent tout
uniform vec4 blanc : source_color = vec4(1.0, 0.975, 0.965, 1.0);
uniform vec4 rose : source_color = vec4(1.0, 0.845, 0.905, 1.0);
uniform vec4 lilas : source_color = vec4(0.835, 0.795, 1.0, 1.0);
uniform vec4 pre_a : source_color = vec4(0.62, 0.885, 0.815, 1.0);
uniform vec4 pre_b : source_color = vec4(0.80, 0.965, 0.83, 1.0);
uniform vec4 nacre : source_color = vec4(1.0, 0.935, 0.86, 1.0);
uniform vec4 joint : source_color = vec4(0.93, 0.735, 0.62, 1.0);
uniform vec4 or_ : source_color = vec4(1.0, 0.80, 0.36, 1.0);
global uniform float night;
global uniform float neige;
global uniform float automne;
global uniform float ete;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec4 z = texture(zones, UV);
	vec4 m = texture(matiere, wp.xz * 0.135);
	float big = texture(detail, wp.zx * 0.037 + 0.31).a;
	float fine = texture(detail, wp.xz * 0.105).a;
	float edge = (fine - 0.5) * 0.15 + (m.a - 0.5) * 0.07;
	float raide = 1.0 - clamp(wn.y, 0.0, 1.0);

	// coton : de grandes nappes roses et lilas, des boules moelleuses eclairees de cote
	vec2 e = vec2(0.012, 0.0);
	float hx = texture(matiere, wp.xz * 0.135 + e.xy).r - m.r;
	float hz = texture(matiere, wp.xz * 0.135 + e.yx).r - m.r;
	vec3 coton = mix(blanc.rgb, rose.rgb, smoothstep(0.42, 0.78, big));
	coton = mix(coton, lilas.rgb, smoothstep(0.46, 0.20, big) * 0.70);
	coton *= 0.955 + m.r * 0.085;
	coton = mix(coton, lilas.rgb * 0.94, clamp((hx + hz) * 2.6, 0.0, 0.42));
	coton = mix(coton, lilas.rgb * 0.92, smoothstep(0.10, 0.70, raide) * 0.72);
	vec3 col = coton;

	// pre d'aurore : une couche d'herbe douce posee sur le coton
	float sf = z.r + edge * 0.60;
	float sw = max(fwidth(sf), 0.004);
	float pre = smoothstep(0.5 + sw, 0.5 - sw, sf) * smoothstep(0.62, 0.40, raide);
	vec3 herbe = mix(pre_a.rgb, pre_b.rgb, smoothstep(0.15, 0.85, z.a * 0.62 + big * 0.50));
	// la vraie saison passe aussi au-dessus des nuages : pre plus vert l'ete, dore l'automne, poudre de blanc l'hiver
	float ton = smoothstep(0.15, 0.85, z.a * 0.62 + big * 0.50);
	herbe = mix(herbe, mix(vec3(0.60, 0.88, 0.60), vec3(0.86, 0.97, 0.66), ton), ete * 0.75);
	herbe = mix(herbe, mix(vec3(1.0, 0.74, 0.50), vec3(1.0, 0.88, 0.58), ton), automne * 0.85);
	herbe = mix(herbe, mix(vec3(0.84, 0.90, 1.0), vec3(0.97, 0.985, 1.0), ton), clamp(neige * 1.15, 0.0, 1.0) * smoothstep(0.10, 0.42, big * 0.6 + m.a * 0.4) * 0.92);
	herbe *= 0.94 + (m.a - 0.5) * 0.30 + m.r * 0.06;
	herbe = mix(herbe, vec3(1.0, 0.93, 0.80), 0.10 * eveil);
	col = mix(col, lilas.rgb * 0.90, smoothstep(0.565, 0.505, sf) * (1.0 - pre) * 0.60);
	col = mix(col, herbe * mix(1.12, 1.0, smoothstep(0.495, 0.455, sf)), pre);

	// chemin : des paves de nacre, un joint dore, une etoile de temps en temps
	float pf = z.g + edge * 0.40;
	float pw = max(fwidth(pf), 0.004);
	float path = smoothstep(0.5 - pw, 0.5 + pw, pf);
	float brille = 0.0;
	if (pf > 0.40) {
		vec4 q = texture(matiere, wp.xz * 0.255 + 0.17);
		float etoile = step(0.90, q.b);
		vec3 dalle = mix(nacre.rgb, mix(rose.rgb, lilas.rgb, fract(q.b * 7.0)), 0.16 + 0.42 * fract(q.b * 13.0));
		dalle = mix(dalle, or_.rgb, etoile * 0.80);
		vec3 pcol = mix(joint.rgb, dalle, smoothstep(0.10, 0.62, q.g)) * (0.97 + (m.a - 0.5) * 0.16);
		pcol = mix(pcol, or_.rgb * 0.98, smoothstep(0.575, 0.530, pf) * 0.85);
		col = mix(col, lilas.rgb * 0.82, smoothstep(0.425, 0.495, pf) * (1.0 - path) * 0.55);
		col = mix(col, pcol, path);
		brille = path * (etoile * smoothstep(0.2, 0.7, q.g) + smoothstep(0.575, 0.530, pf) * 0.5);
	}

	// poussiere d'etoiles : quelques points qui scintillent
	vec2 g = wp.xz * 1.9;
	vec2 c = floor(g);
	float h = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 o = vec2(fract(h * 17.3), fract(h * 91.7)) * 0.7 + 0.15;
	float sc = smoothstep(0.075, 0.0, length(fract(g) - o)) * step(0.80, h) * pow(0.5 + 0.5 * sin(TIME * 1.6 + h * 60.0), 3.0) * (1.0 - path);

	if (taches_force > 0.0) {
		float t = texture(taches, (wp.xz + 80.0) / 160.0).r;
		col *= mix(vec3(1.0), mix(vec3(0.62, 0.55, 0.86), vec3(1.0), t), taches_force * (1.0 - night * 0.35));
	}
	// sous la surface : le bleu profond d'entre les nuages
	col = mix(col, vec3(0.72, 0.68, 0.98), smoothstep(0.45, -1.1, wp.y) * 0.85);
	float ao = COLOR.a;
	col *= mix(vec3(0.78, 0.72, 0.95), vec3(1.0), ao);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.80, 1.0, ao) * 0.68 + vec3(1.0, 0.93, 0.70) * sc * mix(0.55, 0.9, night) + or_.rgb * brille * (0.10 + night * 0.65);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.14), LIGHT_IS_DIRECTIONAL);
}
