shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform vec4 lumiere : source_color = vec4(1.0);
uniform vec4 bleu : source_color = vec4(0.52, 0.84, 0.93, 1.0);

void vertex() {
	VERTEX += NORMAL * (sin(UV.y * 3.0 - TIME * 7.0 + UV.x * 4.0) * 0.022 * smoothstep(0.2, 1.2, UV.y));
}

void fragment() {
	float a = texture(vagues, vec2(UV.x * 0.55, UV.y * 0.10 - TIME * 0.62)).a;
	float b = texture(vagues, vec2(UV.x * 1.10 + 0.4, UV.y * 0.16 - TIME * 0.95)).a;
	float s = smoothstep(0.38, 0.62, a * 0.55 + b * 0.55);
	float base = smoothstep(3.0, 4.6, UV.y);
	vec3 col = mix(bleu.rgb, vec3(1.0), clamp(s * 0.85 + base * 0.7 + smoothstep(0.55, 0.0, COLOR.a) * 0.5, 0.0, 1.0));
	ALBEDO = col * lumiere.rgb;
	ALPHA = clamp(smoothstep(0.0, 0.35, COLOR.a + s * 0.25) * mix(0.80, 1.0, s) * smoothstep(0.0, 0.25, UV.y + 0.05), 0.0, 1.0);
}
