shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Cristaux et champignons de lune : ils brillent de leur propre couleur.
// COLOR.rgb = couleur, COLOR.a = creux, UV.x = facette de cristal, UV2.y = force de la lueur.
uniform vec4 teinte_a : source_color = vec4(1.0);      // couleur du pied ou du bas
uniform vec4 teinte_b : source_color = vec4(1.0);      // couleur du haut
uniform float degrade = 0.0;                           // 1 : les deux teintes se fondent le long de la hauteur
uniform float hauteur = 0.5;
uniform float force = 1.0;
uniform float plein = 0.0;                              // lueur minimale, pour un modèle qui n'en porte pas
uniform float pouls = 0.12;
uniform float phase = 0.0;
varying float vy;
varying vec3 centre;

void vertex() {
	vy = VERTEX.y;
	centre = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	vec3 col = COLOR.rgb;
	if (degrade > 0.5) {
		col *= mix(teinte_a.rgb, teinte_b.rgb, clamp(vy / hauteur, 0.0, 1.0));
	} else {
		col *= teinte_a.rgb;
	}
	float ao = COLOR.a;
	float facette = UV.x;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float bord = pow(1.0 - ndv, 2.4);
	float bat = 1.0 + pouls * sin(TIME * 1.3 + centre.x * 1.7 + centre.z * 2.3 + phase);
	float glow = max(UV2.y, plein) * force * bat;
	// un cristal garde un coeur plus profond et des aretes claires ; un champignon luit de partout
	vec3 dedans = mix(col, col * col * 1.15, facette * ndv * 0.55);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float eclat = facette * smoothstep(0.80, 0.98, sin(dot(wn, vec3(7.0, 5.0, 9.0)) + dot(VIEW, vec3(3.0, 4.0, 2.0)) * 3.0));
	ALBEDO = dedans * mix(0.75, 1.0, ao);
	EMISSION = dedans * hemi(wn) * mix(0.4, 1.0, ao) * 0.55 + dedans * glow * 1.25 + mix(col, vec3(1.0), 0.45) * (bord * (0.10 + 0.45 * facette) + eclat * 0.22) * (0.35 + glow);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.30), LIGHT_IS_DIRECTIONAL);
}
