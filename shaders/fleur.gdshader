shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Fleurs : petales teintes par exemplaire (INSTANCE_CUSTOM), tige verte commune.
global uniform vec4 wind;
global uniform vec3 player_pos;
varying vec3 petal;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	petal = INSTANCE_CUSTOM.rgb;
	float k = UV.y;
	float gust = sin(TIME * 1.4 + dot(o.xz, vec2(0.52, 0.41))) * 0.6 + sin(TIME * 2.7 + dot(o.xz, vec2(1.7, 1.1))) * 0.3;
	vec2 away = o.xz - player_pos.xz;
	vec2 bend = wind.xy * gust * 0.07 * wind.z + normalize(away + 0.0001) * smoothstep(0.55, 0.10, length(away)) * 0.14;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(bend.x, 0.0, bend.y)) * k * k;
}

void fragment() {
	vec3 col = mix(COLOR.rgb, COLOR.rgb * petal, step(0.5, UV2.x));
	ALBEDO = col * mix(0.72, 1.0, COLOR.a);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = col * hemi(mix(wn, vec3(0.0, 1.0, 0.0), 0.5)) * 0.64;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.65), LIGHT_IS_DIRECTIONAL);
}
