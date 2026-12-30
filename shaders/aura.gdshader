shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Un voile de lumiere qui monte autour de quelqu'un. UV.x fait le tour, UV.y monte.
uniform vec4 teinte_a : source_color = vec4(1.0, 0.82, 0.40, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 1.0;
uniform float vite = 0.35;
uniform float flamme = 0.0;                // 1 : de vraies langues de feu

void fragment() {
	float h = UV.y;
	float n = texture(bruit, vec2(UV.x * 2.0 + TIME * 0.02, h * 0.55 - TIME * vite)).r;
	float m = texture(bruit, vec2(UV.x * 5.0 - TIME * 0.03, h * 0.9 - TIME * vite * 1.7)).r;
	float d = mix(n, m, 0.45);
	float raies = 0.55 + 0.45 * sin(UV.x * TAU * 14.0 + n * 5.0);
	float haut = mix(0.62 + 0.30 * n, 0.30 + 0.85 * d, flamme);
	float a = smoothstep(haut, haut * 0.25, h) * mix(0.35 + 0.65 * d * raies, smoothstep(0.30, 0.62, d + (0.35 - h * 0.45)), flamme) * smoothstep(0.0, 0.05, h);
	float bord = pow(abs(dot(NORMAL, VIEW)), 0.7);
	vec3 lum = mix(teinte_b.rgb, teinte_a.rgb, clamp(h * 1.6 + (1.0 - d) * 0.4, 0.0, 1.0)) * a * force * mix(1.0, bord, 0.65);
	// la force de la lumière est aussi son opacité : sur un fond transparent (les portraits), pas de carré noir autour
	float vif = clamp(max(lum.r, max(lum.g, lum.b)), 0.0, 1.0);
	ALBEDO = lum / max(vif, 0.001);
	ALPHA = vif;
}
