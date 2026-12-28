#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/voir_joueur.gdshaderinc"
// Feuillage : balancement au vent, lumiere qui traverse les feuilles, teinte propre a chaque arbre.
// LOINTAIN : version legere des arbres eloignes et des ombres. Elle ne perce jamais les feuilles
// (les processeurs graphiques de telephone dessinent alors bien plus vite) : si l'arbre cache
// le joueur, il disparait d'un coup.
global uniform vec4 wind;
uniform float sway = 1.0;
uniform float translucency = 0.55;
uniform float flutter = 1.0;
// rayon de la couronne ; 0 pour les buissons, qui ne cachent jamais le joueur
uniform float couronne = 0.0;
// 0 = feuilles qui tombent, 1 = cerisier (rose au printemps, vert en ete), 2 = toujours vert
uniform float espece = 0.0;
global uniform float automne;
global uniform float ete;
global uniform float neige;
varying float wood;
varying float alea;
varying float gene;
varying vec3 wpos;

void vertex() {
	wood = UV2.x;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float ph = dot(origin.xz, vec2(0.31, 0.23));
	alea = fract(sin(dot(floor(origin.xz * 4.0), vec2(12.7, 78.2))) * 437.5);
	float h = max(VERTEX.y, 0.0);
	float gust = sin(TIME * 0.85 + ph) * 0.6 + sin(TIME * 1.9 + ph * 2.3) * 0.28 + 0.25;
	vec3 push = inverse(mat3(MODEL_MATRIX)) * vec3(wind.x, 0.0, wind.y);
	VERTEX += push * gust * h * h * 0.0065 * wind.z * sway;
	float fl = sin(TIME * (2.6 + UV.x * 1.6) + UV.x * 37.0 + VERTEX.x * 2.1 + VERTEX.z * 1.7) * UV.y;
	VERTEX += NORMAL * fl * 0.022 * wind.z * flutter;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// un arbre place entre la camera et le joueur s'efface en entier, sauf si l'on est a son pied
	// (meme calcul dans IslandWorld.tree_in_the_way, pour ses fruits)
	gene = 0.0;
	if (couronne > 0.0) {
		float taille = length(MODEL_MATRIX[1].xyz);
		vec3 c = origin + vec3(0.0, 2.45 * taille, 0.0);
		vec3 oeil = CAMERA_POSITION_WORLD;
		vec3 vers = player_pos + vec3(0.0, 0.7, 0.0) - oeil;
		float t = clamp(dot(c - oeil, vers) / max(dot(vers, vers), 0.001), 0.0, 1.0);
		float d = distance(c, oeil + vers * t);
		// un arbre tout pres de la camera remplirait l'ecran : il s'efface lui aussi d'un bloc, sans points
		float colle = smoothstep(couronne * taille + 3.15, couronne * taille + 2.80, distance(oeil, c));
		gene = max(smoothstep(couronne * taille + 0.50, couronne * taille + 0.15, d), colle) * smoothstep(2.5, 3.1, distance(origin.xz, player_pos.xz)) * 1.1;
	} else {
		// un buisson colle a la camera s'efface d'un bloc, sans se couvrir de points
		gene = smoothstep(3.4, 2.7, distance(CAMERA_POSITION_WORLD, origin + vec3(0.0, 0.4, 0.0))) * 1.1;
	}
#ifdef LOINTAIN
	if (gene > 0.5 && !IN_SHADOW_PASS) {
		VERTEX = vec3(0.0, -40.0, 0.0);
	}
#endif
}

void fragment() {
#ifndef LOINTAIN
	if (!IN_SHADOW_PASS && max(gene, see_through(wpos, CAMERA_POSITION_WORLD, couronne > 0.0 ? 1.0 : 0.45)) > 0.06 + 0.84 * fract(UV.x * 13.7 + alea * 3.1)) {      // les feuilles s'en vont une a une
		discard;
	}
#endif
	float ao = COLOR.a;
	vec3 col = COLOR.rgb;
	if (wood < 0.5 && espece < 1.5) {
		// saisons : la luminance de la feuille est gardee, sa couleur change
		float l = dot(col, vec3(0.30, 0.59, 0.11));
		float h = fract(alea + UV.x * 0.35);
		if (espece > 0.5) {
			col = mix(col, vec3(0.50, 0.96, 0.44) * l * 1.05, ete);
			col = mix(col, vec3(1.62, 0.50, 0.38) * l, automne * 0.94);
		} else {
			vec3 a = h < 0.36 ? vec3(1.95, 0.92, 0.26) : (h < 0.72 ? vec3(1.88, 1.32, 0.30) : vec3(1.80, 0.58, 0.30));
			col = mix(col, a * l * 1.15, automne * 0.90);
			col = mix(col, col * vec3(1.05, 1.0, 0.84), ete * 0.8);
		}
	}
	col *= mix(vec3(0.66, 0.66, 0.86), vec3(1.0), ao);
	vec3 n = NORMAL;
	if (!FRONT_FACING) {
		n = -n;
	}
	// normales arrondies d'origine : pas de retournement sur les faces arriere
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	col = mix(col, vec3(0.90, 0.94, 1.0) * mix(0.72, 1.0, ao), neige * smoothstep(0.10, 0.62, wn.y + (UV.x - 0.5) * 0.25) * (1.0 - wood * 0.7) * 0.92);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.45), LIGHT_IS_DIRECTIONAL);
	float back = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * back * translucency * (1.0 - wood) * mix(0.25, 1.0, ATTENUATION) * 0.55;
}
