// Decors et objets : couleur dans les sommets, occlusion dans l'alpha.
// UV2.x = zone teintable (0 aucune, 1 A, 2 B, 3 C) ; UV2.y = lumiere (fenetres, lanternes).
global uniform float night;
global uniform float neige;
uniform vec4 teinte_a : source_color = vec4(1.0);
uniform vec4 teinte_b : source_color = vec4(1.0);
uniform vec4 teinte_c : source_color = vec4(1.0);
uniform vec4 lueur : source_color = vec4(1.0, 0.80, 0.42, 1.0);
uniform float lueur_jour = 0.0;
uniform float lueur_force = 1.0;
uniform float brillance = 0.0;
#ifdef NEON
#define LUEUR(c) (mix(c, vec3(1.0), 0.22) * 1.05)      // un neon brille de sa propre couleur
#else
#define LUEUR(c) lueur.rgb
#endif
uniform float enveloppe = 0.26;
#ifdef EFFACE
#include "res://shaders/efface.gdshaderinc"
uniform float part = 0.0;
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
#endif
#ifdef TRANCHE
uniform vec3 axe = vec3(1.0, 0.0, 0.0);      // le sens de la longueur, dans le modele
uniform float de = -100.0;
uniform float fin = 100.0;
uniform vec4 chair : source_color = vec4(1.0);
varying float le_long;

void vertex() {
	le_long = dot(VERTEX, axe);
}
#endif

void fragment() {
#ifdef EFFACE
	if (!IN_SHADOW_PASS && mix(0.30, 0.70, part) > decoupe(wpos)) {
		discard;
	}
#endif
#ifdef TRANCHE
	if (le_long < de || le_long > fin) {
		discard;
	}
#endif
	float ao = COLOR.a;
	vec3 col = COLOR.rgb;
	int k = int(UV2.x + 0.5);
	if (k == 1) {
		col *= teinte_a.rgb;
	} else if (k == 2) {
		col *= teinte_b.rgb;
	} else if (k == 3) {
		col *= teinte_c.rgb;
	}
#ifdef TRANCHE
	if (!FRONT_FACING) {
		col = chair.rgb;
		ao = 1.0;
		NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	}
#endif
	col *= mix(vec3(0.60, 0.56, 0.76), vec3(1.0), smoothstep(0.15, 0.95, ao));
	float glow = UV2.y * max(night, lueur_jour);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.92, 0.95, 1.0) * mix(0.75, 1.0, ao), neige * smoothstep(0.42, 0.78, wn.y) * smoothstep(0.30, 0.85, ao) * 0.94);
	ALBEDO = col * (1.0 - glow * 0.7);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60 * (1.0 - glow) + rim_tint.rgb * col * f * 0.20 + LUEUR(col) * glow * lueur_force;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, enveloppe), LIGHT_IS_DIRECTIONAL);
	if (brillance > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * pow(clamp(dot(NORMAL, h), 0.0, 1.0), 40.0) * brillance * ATTENUATION;
	}
}
