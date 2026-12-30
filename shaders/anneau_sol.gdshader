shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Le cercle de lumiere sous les pieds : deux anneaux, une etoile qui tourne.
uniform vec4 teinte_a : source_color = vec4(1.0, 0.82, 0.40, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float force = 1.0;
uniform float branches = 5.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float e = 0.0;
	e += smoothstep(0.050, 0.0, abs(r - 0.86)) * 0.9;
	e += smoothstep(0.022, 0.0, abs(r - 0.74)) * 0.6;
	float w = a + TIME * 0.35;
	float s = 0.30 + 0.20 * cos(w * branches);
	e += smoothstep(0.035, 0.0, abs(r - s)) * 0.55;
	e += smoothstep(0.03, 0.0, abs(fract(w * branches / TAU + 0.5) - 0.5) * r) * smoothstep(0.62, 0.70, r) * smoothstep(0.86, 0.80, r) * 0.8;
	float doux = pow(clamp(1.0 - r, 0.0, 1.0), 1.4) * 0.45;
	vec3 lum = mix(teinte_a.rgb, teinte_b.rgb, smoothstep(0.5, 0.9, r)) * (e * (0.8 + 0.2 * sin(TIME * 2.2)) + doux) * force * smoothstep(1.0, 0.94, r);
	// la force de la lumière est aussi son opacité : sur un fond transparent (les portraits), pas de carré noir autour
	float vif = clamp(max(lum.r, max(lum.g, lum.b)), 0.0, 1.0);
	ALBEDO = lum / max(vif, 0.001);
	ALPHA = vif;
}
