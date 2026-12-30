shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// Une boule de verre : presque rien au milieu, un bord clair, un reflet.
uniform vec4 teinte_a : source_color = vec4(0.85, 0.94, 1.0, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0);

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 l = normalize(vec3(-0.45, 0.65, 0.62));
	float s = smoothstep(0.955, 0.985, dot(NORMAL, l)) + 0.5 * smoothstep(0.985, 0.995, dot(NORMAL, normalize(vec3(0.40, -0.45, 0.80))));
	ALBEDO = mix(teinte_a.rgb, vec3(1.0), clamp(s + f * 0.35, 0.0, 1.0));
	ALPHA = clamp(0.07 + f * 0.62 + s * 0.85, 0.0, 0.92);
}
