// Meubles et objets poses, dessines par lots. Chaque exemplaire porte ses couleurs sous forme de
// numeros de palette : x, y, z = tissu, structure, accent ; w = couleur de la lumiere (-1 eteinte,
// partie decimale 0,5 = allumee meme le jour).
global uniform float night;
global uniform float neige;
uniform vec4 palette[320] : source_color;     // la même taille que Poses.TINTS
uniform float enveloppe = 0.26;

varying vec3 v_lueur;
varying float v_glow;
#ifdef TRAVERSANT
#include "res://shaders/voir_joueur.gdshaderinc"
uniform float passage = 0.0;        // 1 = grand meuble : il s'ouvre aussi quand il cache le joueur
varying vec3 wpos;
#endif

void vertex() {
#ifdef TRAVERSANT
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
	int k = int(UV2.x + 0.5);
	float n = k == 1 ? INSTANCE_CUSTOM.x : (k == 2 ? INSTANCE_CUSTOM.y : INSTANCE_CUSTOM.z);
	if (k > 0) {
		COLOR.rgb *= palette[clamp(int(n + 0.5), 0, 319)].rgb;
	}
	float w = INSTANCE_CUSTOM.w;
	v_glow = 0.0;
	v_lueur = vec3(0.0);
	if (w > -0.5 && UV2.y > 0.0) {
		v_glow = UV2.y * max(night, fract(w + 0.01) > 0.3 ? 0.85 : 0.0);
		v_lueur = palette[clamp(int(floor(w + 0.01)), 0, 319)].rgb;
	}
}

void fragment() {
#ifdef TRAVERSANT
	// ce qui colle a la camera s'efface, quel que soit le meuble
	float voile = smoothstep(2.0, 1.25, distance(wpos, CAMERA_POSITION_WORLD)) * 1.1;
	if (passage > 0.5) {
		voile = max(voile, see_through(wpos, CAMERA_POSITION_WORLD, 0.62));
	}
	if (!IN_SHADOW_PASS && voile > dither4(FRAGCOORD.xy)) {
		discard;
	}
#endif
	float ao = COLOR.a;
	vec3 col = COLOR.rgb * mix(vec3(0.60, 0.56, 0.76), vec3(1.0), smoothstep(0.15, 0.95, ao));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.92, 0.95, 1.0) * mix(0.75, 1.0, ao), neige * smoothstep(0.55, 0.85, wn.y) * smoothstep(0.35, 0.9, ao) * 0.82);
	ALBEDO = col * (1.0 - v_glow * 0.7);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60 * (1.0 - v_glow) + rim_tint.rgb * col * f * 0.20 + v_lueur * v_glow;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, enveloppe), LIGHT_IS_DIRECTIONAL);
}
