shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Le noir autour des salles : quelques éclats de cristal très loin, qui s'allument et s'éteignent.
uniform vec4 noir : source_color = vec4(0.055, 0.043, 0.105, 1.0);
uniform vec4 eclat : source_color = vec4(0.62, 0.80, 1.0, 1.0);

float h(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	p.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 g = p * 13.0;
	vec2 id = floor(g);
	float r = h(id);
	vec3 col = noir.rgb;
	if (r > 0.80) {
		vec2 c = fract(g) - 0.5 - (vec2(h(id + 3.1), h(id + 7.7)) - 0.5) * 0.7;
		float s = 0.012 + 0.018 * h(id + 1.3);
		float d = abs(c.x) + abs(c.y);
		float vie = max(0.0, sin(TIME * (0.35 + r * 0.6) + r * 60.0));
		col = mix(col, eclat.rgb, (1.0 - smoothstep(s * 0.4, s, d)) * vie * vie * 0.55);
	}
	ALBEDO = col;
}
