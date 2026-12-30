shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never, blend_mix, ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Une flaque d'huile : sombre, aux bords ronds, avec des reflets d'arc-en-ciel qui glissent. UV de 0 à 1.

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = atan(q.y, q.x);
	float r = length(q) / (0.80 + 0.07 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0 + 2.1));
	float f = fwidth(r);
	float dedans = smoothstep(1.0 + f, 1.0 - f, r);
	float t = r * 2.4 + 0.25 * sin(a * 2.0 + TIME * 0.35) + dot(NORMAL, VIEW) * 1.6;
	vec3 arc = 0.55 + 0.45 * cos(6.2832 * (vec3(t) + vec3(0.0, 0.33, 0.67)));
	float anneau = smoothstep(0.30, 0.75, r) * smoothstep(1.0, 0.86, r);
	vec3 c = mix(vec3(0.075, 0.070, 0.115), arc, anneau * 0.42);
	c += vec3(0.55, 0.60, 0.75) * smoothstep(0.24, 0.10, length(q - vec2(-0.28, 0.30))) * 0.55;
	ALBEDO = c;
	EMISSION = c * 0.55;
	ALPHA = dedans * 0.90;
}
