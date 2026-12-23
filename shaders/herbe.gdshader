shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Brins d'herbe : prennent la couleur du sol a la base, s'ecartent au passage du joueur.
global uniform vec4 wind;
global uniform vec3 player_pos;
global uniform vec4 teinte_herbe : source_color;
global uniform float neige;
uniform sampler2D zones : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec4 herbe_a : source_color = vec4(0.30, 0.56, 0.31, 1.0);
uniform vec4 herbe_b : source_color = vec4(0.50, 0.72, 0.36, 1.0);
uniform vec4 pointe : source_color = vec4(0.72, 0.88, 0.45, 1.0);
uniform float taille_ile = 160.0;
uniform float fondu = 34.0;

varying vec3 base_col;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV.y;
	float gust = sin(TIME * 1.5 + dot(o.xz, vec2(0.42, 0.33))) * 0.6 + sin(TIME * 3.1 + dot(o.xz, vec2(1.3, 0.9))) * 0.28 + 0.2;
	vec2 bend = wind.xy * gust * 0.075 * wind.z;
	vec2 away = o.xz - player_pos.xz;
	float dist = length(away);
	bend += normalize(away + 0.0001) * smoothstep(0.62, 0.08, dist) * 0.20;
	w.xz += bend * k * k;
	w.y -= smoothstep(0.62, 0.08, dist) * k * 0.10;
	// s'efface en douceur au loin
	float far = smoothstep(fondu, fondu - 8.0, distance(CAMERA_POSITION_WORLD, o));
	w.y = mix(o.y - 0.05, w.y, far);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	vec2 uv = o.xz / taille_ile + 0.5;
	float big = textureLod(detail, o.zx * 0.037 + 0.31, 0.0).a;
	float t = clamp(textureLod(zones, uv, 0.0).a * 0.62 + big * 0.55 - 0.10, 0.0, 1.0);
	base_col = mix(herbe_a.rgb, herbe_b.rgb, smoothstep(0.12, 0.88, t));
}

void fragment() {
	vec3 col = mix(base_col * 0.96, mix(base_col, pointe.rgb, 0.55), UV.y * (0.55 + UV.x * 0.45));
	col = mix(col * teinte_herbe.rgb, vec3(0.90, 0.94, 1.0), neige * (0.30 + 0.62 * UV.y));
	ALBEDO = col;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = col * amb_sky.rgb * 0.66;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, LIGHT_COLOR / PI * clamp(dot(NORMAL, LIGHT) * 0.80 + 0.20, 0.0, 1.0) * ATTENUATION, LIGHT_IS_DIRECTIONAL);
}
