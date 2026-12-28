shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/voir_joueur.gdshaderinc"
// Decorations de fete, dessinees par lots. INSTANCE_CUSTOM.rgb = couleur de la zone 1, .a = numero du duo (zones 2 et 3)
// + 16 x numero du batiment ou du sapin qui la porte (0 : aucun) : elle s'efface avec lui.
// UV2.x = zone, UV2.y = lumiere (toujours un peu allumee, beaucoup la nuit).
global uniform float night;
global uniform float neige;
uniform vec4 duo[12] : source_color;
uniform vec4 lueur : source_color = vec4(1.0, 0.80, 0.42, 1.0);
uniform float lueur_jour = 0.45;
uniform float passage = 0.0;        // 1 : une grande decoration s'ouvre quand elle cache le joueur
uniform float voile = 0.0;          // 0 : pleine ; 1 : invisible (les fantomes vont et viennent)
uniform float fond[64];
varying vec3 wpos;
varying float parti;
varying float arbre;                // 1 : sur un sapin, dont les feuilles s'ouvrent autour du regard

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	int n = int(INSTANCE_CUSTOM.a + 0.5);
	parti = fond[clamp(n / 16, 0, 63)];
	arbre = step(1.5, parti);
	parti = max(parti - 2.0 * arbre, 0.0);
	int k = int(UV2.x + 0.5);
	if (k == 1) {
		COLOR.rgb *= INSTANCE_CUSTOM.rgb;
	} else if (k > 1) {
		COLOR.rgb *= duo[clamp((n % 16) * 2 + k - 2, 0, 11)].rgb;
	}
}

void fragment() {
	float efface = max(smoothstep(2.0, 1.25, distance(wpos, CAMERA_POSITION_WORLD)) * 1.1, max(voile, parti) * 1.05);
	if (passage > 0.5 || arbre > 0.5) {
		efface = max(efface, see_through(wpos, CAMERA_POSITION_WORLD, arbre > 0.5 ? 1.0 : 0.8));
	}
	if (!IN_SHADOW_PASS && efface > decoupe(wpos)) {
		discard;
	}
	float ao = COLOR.a;
	vec3 col = COLOR.rgb * mix(vec3(0.60, 0.56, 0.76), vec3(1.0), smoothstep(0.15, 0.95, ao));
	float glow = UV2.y * max(night, lueur_jour);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.92, 0.95, 1.0) * mix(0.75, 1.0, ao), neige * smoothstep(0.62, 0.90, wn.y) * smoothstep(0.35, 0.9, ao) * 0.70);
	ALBEDO = col * (1.0 - glow * 0.7);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60 * (1.0 - glow) + rim_tint.rgb * col * f * 0.20 + mix(lueur.rgb, col, 0.45) * glow;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.26), LIGHT_IS_DIRECTIONAL);
}
