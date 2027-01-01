shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// La lumiere que la lave jette sur ses rives : un ruban pose sur le sol, qui tremble comme un feu. COLOR.a : sa force, du bord vers le large.
global uniform float night;
uniform vec4 teinte : source_color = vec4(1.0, 0.36, 0.10, 1.0);

void fragment() {
	float v = 0.84 + 0.10 * sin(TIME * 2.1 + UV.y * 0.8) + 0.06 * sin(TIME * 5.3 + UV.y * 2.3);
	ALBEDO = teinte.rgb * COLOR.a * COLOR.a * mix(0.30, 0.72, night) * v;
}
