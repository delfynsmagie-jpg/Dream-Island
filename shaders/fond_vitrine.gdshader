shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Le fond de la vitrine de la Galerie : une nuit de velours, un halo de la couleur de la rarete, et des etoiles qui clignotent.
uniform vec4 teinte : source_color = vec4(1.0);
uniform float ratio = 1.5;
uniform float vie = 1.0;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 haut = mix(vec3(0.022, 0.018, 0.088), teinte.rgb * 0.30, 0.16);
	vec3 c = mix(haut, mix(haut, teinte.rgb, 0.30), smoothstep(0.30, 1.05, UV.y));
	vec2 d = (UV - vec2(0.5, 0.55)) * vec2(ratio, 1.0);
	c += teinte.rgb * 0.24 * exp(-dot(d, d) * 6.0);
	for (int k = 0; k < 2; k++) {
		vec2 g = UV * vec2(ratio, 1.0) * (k == 0 ? 7.0 : 12.0) + float(k) * 3.7;
		vec2 n = floor(g);
		float s = hasard(n);
		vec2 o = fract(g) - vec2(0.2 + 0.6 * hasard(n + 3.1), 0.2 + 0.6 * hasard(n + 7.7));
		float r = 0.030 + 0.035 * hasard(n + 1.7);
		c += vec3(1.0, 0.93, 0.82) * smoothstep(r, r * 0.35, length(o)) * step(0.52, s) * (0.34 + 0.26 * sin(TIME * vie * (0.8 + s * 2.0) + s * 40.0));
	}
	ALBEDO = c;
}
