shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Le grand arc-en-ciel : UV.x le long, UV.y en travers. Sept bandes fondues, des paillettes qui glissent, des pieds qui s'estompent.
uniform float force = 0.62;
uniform float bouts = 0.10;
global uniform float night;

vec3 bande(float t) {
	vec3 c[7] = vec3[7](vec3(1.0, 0.52, 0.64), vec3(1.0, 0.70, 0.48), vec3(1.0, 0.89, 0.55), vec3(0.66, 0.94, 0.70), vec3(0.56, 0.87, 0.98), vec3(0.67, 0.72, 1.0), vec3(0.88, 0.67, 0.97));
	float k = clamp(t, 0.0, 0.9999) * 7.0 - 0.5;
	int i = int(clamp(floor(k), 0.0, 5.0));
	return mix(c[i], c[i + 1], smoothstep(0.15, 0.85, clamp(k - float(i), 0.0, 1.0)));
}

void fragment() {
	vec3 col = bande(UV.y);
	float a = smoothstep(0.0, 0.16, UV.y) * smoothstep(1.0, 0.84, UV.y) * smoothstep(0.0, bouts, UV.x) * smoothstep(1.0, 1.0 - bouts, UV.x);
	vec2 g = vec2(UV.x * 150.0 - TIME * 0.35, UV.y * 9.0);
	vec2 c = floor(g);
	float h = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
	float e = smoothstep(0.30, 0.0, length(fract(g) - 0.5)) * step(0.86, h) * (0.5 + 0.5 * sin(TIME * 2.2 + h * 40.0));
	ALBEDO = mix(col, vec3(1.0), 0.20 + e * 0.8);
	ALPHA = a * force * mix(1.0, 0.72, night) + e * a * 0.5;
}
