shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Une chute de lumiere : ce qui deborde des ilots tombe en rubans d'or et se perd dans les nuages. UV.y : 0 en haut, 1 en bas.
uniform vec4 teinte : source_color = vec4(1.0, 0.86, 0.62, 1.0);
uniform float force = 0.75;
global uniform float night;

float brin(float x, float y, float n) {
	return smoothstep(0.55, 1.0, sin(x * n + sin(y * 5.0 - TIME * 2.0 + n) * 0.7) * 0.5 + 0.5);
}

void fragment() {
	float y = clamp(UV.y, 0.0, 1.0);
	float a = 0.30 + 0.45 * brin(UV.x * 6.2832, y, 5.0) + 0.35 * brin(UV.x * 6.2832, y * 1.3, 9.0);
	float coule = 0.72 + 0.28 * sin(y * 22.0 - TIME * 5.0 + UV.x * 9.0);
	a *= coule * smoothstep(0.0, 0.06, y) * pow(1.0 - y, 1.35) * force * mix(0.75, 1.0, night);
	ALBEDO = mix(vec3(1.0, 0.97, 0.88), teinte.rgb, y) * a;
}
