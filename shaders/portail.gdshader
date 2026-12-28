shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// La nappe de lumière d'un portail : elle tourne sur elle-même et scintille. UV.x de -1 à 1, UV.y de 0 (sol) à 1 (haut).
uniform vec4 teinte_a : source_color = vec4(0.62, 0.45, 1.0, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 0.56, 0.78, 1.0);
uniform vec4 teinte_c : source_color = vec4(0.52, 0.92, 1.0, 1.0);
uniform float ouvert = 1.0;                              // fermé : la nappe n'est plus qu'un reflet

void fragment() {
	vec2 p = vec2(UV.x, (UV.y - 0.5) * 2.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float s = 0.5 + 0.5 * sin(a * 3.0 + r * 7.0 - TIME * 1.7);
	float s2 = 0.5 + 0.5 * sin(a * 5.0 - r * 11.0 + TIME * 1.1);
	vec3 c = mix(teinte_a.rgb, teinte_b.rgb, s);
	c = mix(c, teinte_c.rgb, s2 * 0.5 * smoothstep(1.2, 0.2, r));
	float eclat = pow(s * s2, 3.0);
	float coeur = smoothstep(0.9, 0.0, r);
	ALBEDO = c + vec3(1.0) * (eclat * 0.45 + coeur * 0.25);
	ALPHA = mix(0.16, 0.62 + 0.25 * eclat + 0.13 * coeur, ouvert);
}
