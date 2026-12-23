shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Le trou lui-meme : un disque plat ou chaque point cherche, le long du regard, la paroi ou le fond de terre.
// On voit donc une vraie profondeur, de tous les cotes, sans percer le sol.
uniform float sable = 0.0;
uniform float rayon = 0.345;
uniform float creux = 0.34;

varying vec3 v_pos;
varying vec3 v_oeil;
varying vec3 v_lit;                  // point touche au fond, pour savoir si le soleil l'atteint
varying mat3 v_repere;

void vertex() {
	v_pos = VERTEX;
	v_oeil = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_repere = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
}

float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(41.3, 289.1)), dot(i + vec2(1.0, 0.0), vec2(41.3, 289.1)), dot(i + vec2(0.0, 1.0), vec2(41.3, 289.1)), dot(i + vec2(1.0), vec2(41.3, 289.1)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

float bord(vec2 p) {
	float a = atan(p.y, p.x);
	return rayon * (1.0 + 0.046 * sin(a * 3.0 + 1.0) + 0.032 * sin(a * 5.0 + 2.3) + 0.017 * sin(a * 9.0));
}

float fond(vec2 p) {
	// parois raides, fond arrondi et un peu bossele
	float q = clamp(length(p) / bord(p), 0.0, 1.0);
	float q2 = q * q;
	return -creux * (1.0 - q2 * q2) + creux * 0.09 * (bruit(p * 17.0) - 0.5) * (1.0 - q2);
}

void fragment() {
	vec3 d = normalize(v_pos - v_oeil);
	d.y = min(d.y, -0.04);
	float loin = (creux + 0.03) / -d.y;
	float pas = loin / 16.0, t = 0.0, avant = 0.0;
	vec3 p = v_pos;
	for (int i = 0; i < 16; i++) {
		avant = t;
		t += pas;
		p = v_pos + d * t;
		if (p.y < fond(p.xz)) {
			break;
		}
	}
	for (int i = 0; i < 4; i++) {
		float m = (avant + t) * 0.5;
		p = v_pos + d * m;
		if (p.y < fond(p.xz)) { t = m; } else { avant = m; }
	}
	float k = clamp(-p.y / creux, 0.0, 1.0);
	float e = 0.012;
	vec3 n = normalize(vec3(fond(p.xz - vec2(e, 0.0)) - fond(p.xz + vec2(e, 0.0)), 2.0 * e, fond(p.xz - vec2(0.0, e)) - fond(p.xz + vec2(0.0, e))));
	vec3 wn = v_repere * n;
	// terre brune et racines en haut, argile plus claire dessous, sable humide sur la plage
	vec3 terre = mix(vec3(0.40, 0.27, 0.19), vec3(0.62, 0.43, 0.30), smoothstep(0.18, 0.50, k + 0.12 * (bruit(vec2(atan(p.z, p.x) * 5.0, 3.0)) - 0.5)));
	vec3 plage = mix(vec3(0.88, 0.76, 0.56), vec3(0.64, 0.52, 0.38), smoothstep(0.10, 0.60, k));
	vec3 col = mix(terre, plage, sable);
	vec2 mur = vec2(atan(p.z, p.x) * 6.0, p.y * 22.0);
	col *= 0.78 + 0.42 * mix(bruit(p.xz * 48.0), bruit(mur * 2.0), smoothstep(0.35, 0.8, 1.0 - n.y));
	col = mix(col, col * 1.45 + 0.05, smoothstep(0.84, 0.93, bruit(mix(p.xz * 26.0, mur, 0.5) + 11.0)) * 0.7);
	float ao = mix(1.0, 0.26, smoothstep(0.0, 0.95, k));
	col *= mix(vec3(0.42, 0.34, 0.50), vec3(1.0), ao);
	v_lit = p;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * ao * 0.58;
}

void light() {
	// le soleil ne touche un point du trou que s'il passe par l'ouverture
	float jour = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 l = transpose(v_repere) * (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz;
		vec2 q = v_lit.xz + l.xz * (-v_lit.y / max(l.y, 0.05));
		jour = smoothstep(rayon + 0.02, rayon - 0.05, length(q));
	}
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION * jour, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.10), LIGHT_IS_DIRECTIONAL);
}
