shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// Un cercle posé au sol : il prévient qu'une ombre arrive ou qu'un coup va tomber. UV de 0 à 1.
uniform vec4 couleur : source_color = vec4(1.0, 0.45, 0.55, 1.0);
uniform float avance = 0.0;                              // le disque se remplit du centre vers le bord

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float f = fwidth(r);
	float bord = smoothstep(1.0, 1.0 - f * 1.5, r) * smoothstep(0.90 - f, 0.92, r);
	float plein = smoothstep(avance + f, avance - f, r) * step(0.001, avance);
	ALBEDO = couleur.rgb;
	ALPHA = clamp(bord * 0.95 + plein * 0.34 + (1.0 - smoothstep(0.9, 1.0, r)) * 0.10, 0.0, 1.0) * couleur.a;
}
