shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Le ruban arc-en-ciel : UV.x d'un bord a l'autre, UV.y de la personne (0) au bout du ruban (1).
uniform float force = 1.0;

void fragment() {
	float x = UV.x;
	vec3 c = mix(vec3(1.0, 0.36, 0.42), vec3(1.0, 0.68, 0.30), smoothstep(0.08, 0.24, x));
	c = mix(c, vec3(1.0, 0.90, 0.36), smoothstep(0.24, 0.40, x));
	c = mix(c, vec3(0.42, 0.86, 0.50), smoothstep(0.40, 0.56, x));
	c = mix(c, vec3(0.32, 0.72, 1.0), smoothstep(0.56, 0.74, x));
	c = mix(c, vec3(0.70, 0.48, 1.0), smoothstep(0.74, 0.92, x));
	float onde = 0.86 + 0.14 * sin(UV.y * 22.0 - TIME * 5.0);
	float bord = smoothstep(0.0, 0.10, x) * smoothstep(1.0, 0.90, x);
	ALBEDO = c * (0.92 + 0.22 * onde);
	ALPHA = bord * pow(clamp(1.0 - UV.y, 0.0, 1.0), 0.8) * smoothstep(0.0, 0.05, UV.y) * 0.85 * force * onde;
}
