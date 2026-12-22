shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Ombre d'un poisson sous la surface : un fuseau et une queue qui ondule.
uniform float force = 1.0;
uniform float vitesse = 6.0;
uniform float graine = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, 2.0);          // x : de la queue (-1) au nez (+1)
	float w = sin(TIME * vitesse + graine - p.x * 3.0) * 0.16 * smoothstep(0.7, -1.0, p.x);
	p.y -= w;
	float body = length(vec2((p.x - 0.22) / 0.72, p.y / 0.42));
	float a = smoothstep(1.0, 0.72, body);
	float t = (-0.40 - p.x) / 0.52;                 // queue en eventail
	a = max(a, step(0.0, t) * step(t, 1.0) * smoothstep(0.10 + 0.40 * t, 0.02 + 0.34 * t, abs(p.y)));
	ALBEDO = vec3(0.10, 0.20, 0.36);
	ALPHA = a * 0.42 * force;
}
