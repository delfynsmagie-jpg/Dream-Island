shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Plaque d'élan : des chevrons lumineux qui filent vers l'avant. UV.x en travers (0 à 1), UV.y le long (0 à 1).
uniform vec4 couleur : source_color = vec4(0.43, 0.93, 1.0, 1.0);
uniform float eveil = 0.0;                               // on vient de passer dessus

void fragment() {
	float t = fract(UV.y * 2.6 - TIME * 1.9 + abs(UV.x - 0.5) * 1.5);
	float f = fwidth(UV.y) * 2.6;
	float v = smoothstep(0.0, 0.10 + f, t) * smoothstep(0.52 + f, 0.42, t);
	float bord = smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x) * smoothstep(0.0, 0.06, UV.y) * smoothstep(1.0, 0.94, UV.y);
	float cadre = 1.0 - smoothstep(0.030, 0.045, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y) * 1.4));
	ALBEDO = mix(couleur.rgb, vec3(1.0), 0.35 * v + 0.55 * eveil);
	ALPHA = bord * (0.20 + 0.72 * v) + cadre * 0.75;
}
