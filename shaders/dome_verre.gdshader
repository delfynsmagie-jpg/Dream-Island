shader_type spatial;
// La bulle de verre du sous-marin : presque rien au milieu, un bord clair, un reflet qui glisse.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 teinte : source_color = vec3(0.80, 0.95, 1.0);

void fragment() {
	float d = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float bord = pow(1.0 - d, 2.6);
	vec3 n = normalize(NORMAL);
	float r1 = smoothstep(0.90, 0.99, dot(n, normalize(vec3(-0.45, 0.72, 0.55))));
	float r2 = smoothstep(0.975, 0.995, dot(n, normalize(vec3(0.55, 0.50, 0.66))));
	ALBEDO = mix(teinte, vec3(1.0), max(r1, r2));
	ALPHA = clamp(0.05 + bord * 0.62 + r1 * 0.40 + r2 * 0.30, 0.0, 0.85);
}
