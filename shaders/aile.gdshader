shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Ailes d'insectes : elles battent autour du corps (UV2.x = cote, UV2.y = lueur la nuit).
global uniform float night;
uniform float vitesse = 9.0;
uniform float ampleur = 1.0;
uniform float repos = 0.25;         // angle moyen, en radians

void vertex() {
	float ph = dot(MODEL_MATRIX[3].xz, vec2(3.1, 2.3));
	float a = (repos + sin(TIME * vitesse + ph) * 0.85 * ampleur) * UV2.x;
	float c = cos(a);
	float s = sin(a);
	VERTEX.xy = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c);
	NORMAL.xy = vec2(NORMAL.x * c - NORMAL.y * s, NORMAL.x * s + NORMAL.y * c);
}

void fragment() {
	vec3 col = COLOR.rgb;
	ALBEDO = col;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = col * hemi(wn) * 0.72 + col * UV2.y * (0.15 + night * 0.8);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.6), LIGHT_IS_DIRECTIONAL);
}
