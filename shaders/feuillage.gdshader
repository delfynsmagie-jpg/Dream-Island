shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/voir_joueur.gdshaderinc"
// Feuillage : balancement au vent, lumiere qui traverse les feuilles, teinte propre a chaque arbre.
global uniform vec4 wind;
uniform float sway = 1.0;
uniform float translucency = 0.55;
uniform float flutter = 1.0;
varying float wood;
varying vec3 wpos;

void vertex() {
	wood = UV2.x;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float ph = dot(origin.xz, vec2(0.31, 0.23));
	float h = max(VERTEX.y, 0.0);
	float gust = sin(TIME * 0.85 + ph) * 0.6 + sin(TIME * 1.9 + ph * 2.3) * 0.28 + 0.25;
	vec3 push = inverse(mat3(MODEL_MATRIX)) * vec3(wind.x, 0.0, wind.y);
	VERTEX += push * gust * h * h * 0.0065 * wind.z * sway;
	float fl = sin(TIME * (2.6 + UV.x * 1.6) + UV.x * 37.0 + VERTEX.x * 2.1 + VERTEX.z * 1.7) * UV.y;
	VERTEX += NORMAL * fl * 0.022 * wind.z * flutter;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (!IN_SHADOW_PASS && see_through(wpos, CAMERA_POSITION_WORLD) > dither4(FRAGCOORD.xy)) {
		discard;
	}
	float ao = COLOR.a;
	vec3 col = COLOR.rgb * mix(vec3(0.66, 0.66, 0.86), vec3(1.0), ao);
	ALBEDO = col;
	vec3 n = NORMAL;
	if (!FRONT_FACING) {
		n = -n;
	}
	// normales arrondies d'origine : pas de retournement sur les faces arriere
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.45);
	float back = pow(clamp(dot(-VIEW, LIGHT) * 0.5 + 0.5, 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * back * translucency * (1.0 - wood) * mix(0.25, 1.0, ATTENUATION) * 0.55;
}
