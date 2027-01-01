shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Fond derriere la piece : halo doux et etoiles qui scintillent (espace ecran). Chaque lieu a ses couleurs (voir Alentours).
global uniform float night;
uniform vec4 centre_jour : source_color = vec4(0.78, 0.76, 0.95, 1.0);
uniform vec4 bord_jour : source_color = vec4(0.47, 0.45, 0.74, 1.0);
uniform vec4 centre_nuit : source_color = vec4(0.27, 0.24, 0.46, 1.0);
uniform vec4 bord_nuit : source_color = vec4(0.11, 0.09, 0.22, 1.0);
uniform float etoiles_jour = 1.0;      // 0 : le ciel de ce lieu n'a d'etoiles que la nuit

float h(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453);
}

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	p.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	float d = smoothstep(0.05, 1.05, length(p));
	vec3 col = mix(mix(centre_jour.rgb, bord_jour.rgb, d), mix(centre_nuit.rgb, bord_nuit.rgb, d), night);
	vec2 g = p * 9.0;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float r = h(id);
	if (r > 0.62) {
		vec2 c = f - (vec2(h(id + 3.1), h(id + 7.7)) - 0.5) * 0.6;
		float a = atan(c.x, c.y);
		float k = cos(a * 5.0) * 0.5 + 0.5;
		float s = length(c) - (0.030 + 0.050 * h(id + 1.3)) * mix(0.5, 1.0, k * k);
		float tw = 0.55 + 0.45 * sin(TIME * (0.6 + r) + r * 40.0);
		col = mix(col, vec3(1.0, 0.95, 0.80), (1.0 - smoothstep(-0.012, 0.012, s)) * tw * mix(0.40 * etoiles_jour, 0.75, night));
	}
	ALBEDO = col;
}
