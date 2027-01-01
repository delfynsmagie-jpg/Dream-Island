shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Le faisceau du vieux phare. UV.y : 0 a la lampe, 1 tout au bout.
global uniform float night;
uniform vec4 teinte : source_color = vec4(1.0, 0.93, 0.70, 1.0);
uniform float force = 0.0;

void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float a = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.5) * smoothstep(0.0, 0.03, UV.y) * bord * force * smoothstep(0.25, 0.75, night) * 0.42;
	ALBEDO = teinte.rgb * a;
}
