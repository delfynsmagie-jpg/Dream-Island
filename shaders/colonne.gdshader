shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add, fog_disabled;
// Le puits de lumière de minuit : des rideaux qui montent. UV.x autour, UV.y de bas en haut.
uniform vec4 couleur : source_color = vec4(0.62, 0.86, 1.0, 1.0);
uniform float force = 1.0;

void fragment() {
	float a = UV.x * TAU;
	float r1 = 0.5 + 0.5 * sin(a * 7.0 + TIME * 0.8 + sin(UV.y * 5.0 - TIME) * 0.6);
	float r2 = 0.5 + 0.5 * sin(a * 13.0 - TIME * 1.3);
	float m = 0.5 + 0.5 * sin(UV.y * 60.0 - TIME * 6.0 + a * 2.0);
	float bas = smoothstep(0.0, 0.015, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.15);
	float face_ = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 0.6);
	ALBEDO = couleur.rgb * (0.20 + 0.34 * r1 + 0.16 * r2 + 0.14 * m) * bas * (0.55 + 0.75 * face_) * force;
	ALPHA = 1.0;
}
