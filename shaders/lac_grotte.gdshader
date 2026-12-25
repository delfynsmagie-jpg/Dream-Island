shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, blend_mix;
#include "res://shaders/soft_light.gdshaderinc"
// L'eau de la grotte : un miroir sombre où dansent des reflets. « chute » : la même, mais qui tombe (UV.y vers le bas).
uniform vec4 profond : source_color = vec4(0.05, 0.16, 0.34, 1.0);
uniform vec4 clair : source_color = vec4(0.30, 0.78, 0.95, 1.0);
uniform vec4 ecume : source_color = vec4(0.86, 0.97, 1.0, 1.0);
uniform float chute = 0.0;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float vague(vec2 p) {
	return sin(p.x * 2.3 + TIME * 0.7 + sin(p.y * 1.7 - TIME * 0.4) * 1.4) * sin(p.y * 2.9 - TIME * 0.6 + sin(p.x * 1.3 + TIME * 0.3) * 1.7);
}

void fragment() {
	if (chute > 0.5) {
		float x = UV.x * 9.0;
		float fil = sin(x * 2.1 + sin(x * 0.9) * 2.0) * 0.5 + 0.5;
		float t = fract(UV.y * 1.6 - TIME * (0.85 + 0.25 * fil) + fil * 0.7);
		float filet = smoothstep(0.35, 0.95, fil * 0.55 + t * 0.6);
		float bas = smoothstep(0.75, 1.05, UV.y);
		vec3 c = mix(clair.rgb * 0.75, ecume.rgb, clamp(filet + bas * 0.6, 0.0, 1.0));
		float bord = smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x);
		ALBEDO = vec3(0.0);
		EMISSION = c * 0.72;
		ALPHA = bord * (0.50 + 0.42 * filet);
	} else {
		float v = vague(wp.xz * 1.3);
		float w = vague(wp.zx * 2.1 + 4.0);
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float ligne = smoothstep(0.86, 0.99, 1.0 - abs(v + w * 0.5) * 0.9);
		// les cristaux de la voûte s'y reflètent comme des étoiles
		vec2 g = wp.xz * vec2(1.5, 1.2);
		vec2 c0 = floor(g);
		vec2 h = fract(sin(vec2(dot(c0, vec2(12.71, 31.17)), dot(c0, vec2(26.95, 18.33)))) * 437.585);
		vec2 d = fract(g) - 0.30 - h * 0.40 + vec2(v * 0.05, w * 0.08);
		float astre = smoothstep(0.085, 0.0, length(d * vec2(1.0, 0.42))) * step(0.52, h.x) * (0.55 + 0.45 * sin(TIME * (0.8 + h.y * 1.8) + h.x * 40.0));
		vec3 c = mix(profond.rgb, clair.rgb, 0.16 + 0.34 * f + 0.10 * v);
		ALBEDO = c * 0.35;
		EMISSION = c * 0.55 + clair.rgb * ligne * 0.13 + mix(clair.rgb, ecume.rgb, h.y) * astre * 0.95;
		ALPHA = 0.86;
	}
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * 0.35;
}
