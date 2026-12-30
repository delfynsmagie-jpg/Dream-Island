shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Une grande lueur toujours face a nous, avec de longs rayons qui tournent.
uniform vec4 teinte_a : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 1.0, 0.85, 1.0);
uniform float force = 1.0;

void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	vec4 p = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	p.xy += VERTEX.xy * g;
	POSITION = PROJECTION_MATRIX * p;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float raies = pow(0.5 + 0.5 * sin(a * 7.0 + TIME * 0.30), 3.0) * 0.6 + pow(0.5 + 0.5 * sin(a * 11.0 - TIME * 0.22), 4.0) * 0.5;
	float c = pow(clamp(1.0 - r, 0.0, 1.0), 2.4);
	vec3 lum = mix(teinte_a.rgb, teinte_b.rgb, c) * (c * 0.75 + raies * pow(clamp(1.0 - r, 0.0, 1.0), 1.5) * 0.35) * force;
	// la force de la lumière est aussi son opacité : sur un fond transparent (les portraits), pas de carré noir autour
	float vif = clamp(max(lum.r, max(lum.g, lum.b)), 0.0, 1.0);
	ALBEDO = lum / max(vif, 0.001);
	ALPHA = vif;
}
