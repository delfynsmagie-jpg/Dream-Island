shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/soft_light.gdshaderinc"
// La peinture renversée sur la place : une petite carte de cases (rouge : les Soleils, vert : les Lunes), aux bords fondus et arrondis.
uniform sampler2D cases : filter_linear, repeat_disable;
uniform vec4 soleil : source_color = vec4(1.0, 0.71, 0.18, 1.0);
uniform vec4 lune : source_color = vec4(0.48, 0.42, 0.94, 1.0);

varying vec2 au_sol;

float hasard(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float bosses(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1.0, 0.0)), f.x), mix(hasard(i + vec2(0.0, 1.0)), hasard(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	au_sol = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float n = bosses(au_sol * 2.1) * 0.65 + bosses(au_sol * 5.3 + 7.1) * 0.35;
	vec2 m = texture(cases, UV).rg + (n - 0.5) * 0.34;
	float k = max(m.r, m.g);
	float ici = smoothstep(0.40, 0.47, k);
	if (ici < 0.01) {
		discard;
	}
	vec3 col = m.r > m.g ? soleil.rgb : lune.rgb;
	float bord = 1.0 - smoothstep(0.46, 0.66, k);
	float entre = 1.0 - smoothstep(0.02, 0.10, abs(m.r - m.g));
	col *= 1.0 - 0.20 * max(bord, entre * step(0.35, min(m.r, m.g)));
	float eclat = smoothstep(0.66, 0.74, bosses(au_sol * 1.6 + 3.7)) * (1.0 - bord);
	col = mix(col, vec3(1.0), eclat * 0.20);
	ALBEDO = col;
	ALPHA = ici * 0.95;
	EMISSION = col * hemi((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12), LIGHT_IS_DIRECTIONAL);
}
