shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// Rayon de lumière entre deux prismes : une lame douce qui ondule. UV.x en travers, UV.y le long.
uniform vec4 couleur : source_color = vec4(0.75, 0.90, 1.0, 1.0);
uniform float force = 1.0;
uniform float longueur = 1.0;

void fragment() {
	float t = min(abs(UV.x - 0.5) * 2.0, 1.0);
	float coeur = 1.0 - smoothstep(0.0, 0.28, t);
	float halo = pow(1.0 - t, 2.2);
	float vie = 0.86 + 0.14 * sin(TIME * 3.0 - UV.y * longueur * 5.0);
	float grain = 0.75 + 0.25 * sin(UV.y * longueur * 9.0 - TIME * 1.7 + t * 4.0);
	ALBEDO = couleur.rgb * (coeur * 0.85 + halo * 0.45 * grain) * vie * force;
	ALPHA = 1.0;
}
