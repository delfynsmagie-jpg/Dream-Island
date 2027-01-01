shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_back, blend_mix;
// Une flamme qui danse : le coeur clair, les bords orange, la pointe rouge qui se perd dans l'air. Chaque flamme a son propre rythme.
varying float haut;

void vertex() {
	haut = clamp(VERTEX.y / 0.62, 0.0, 1.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	float p = o.x * 3.1 + o.z * 2.3;
	float k = haut * haut;
	VERTEX.xz *= 1.0 + 0.15 * sin(haut * 10.0 - TIME * 8.6 + p) * (0.25 + haut);
	VERTEX.x += (sin(TIME * 5.9 + p + haut * 4.0) * 0.060 + sin(TIME * 13.1 + p * 2.0 + haut * 7.0) * 0.022) * k;
	VERTEX.z += (cos(TIME * 5.1 + p * 1.7 + haut * 3.6) * 0.050 + sin(TIME * 10.7 + p + haut * 8.0) * 0.020) * k;
}

void fragment() {
	float f = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec3 c = mix(vec3(0.97, 0.27, 0.05), vec3(1.0, 0.62, 0.11), smoothstep(0.12, 0.62, f));
	c = mix(c, vec3(1.0, 0.91, 0.52), smoothstep(0.58, 0.97, f) * (1.0 - smoothstep(0.30, 0.86, haut)));
	c = mix(c, vec3(0.96, 0.24, 0.05), smoothstep(0.62, 1.0, haut) * 0.55);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 0.34, f) * mix(0.97, 0.55, smoothstep(0.55, 1.0, haut));
}
