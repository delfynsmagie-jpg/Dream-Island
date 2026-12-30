shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// Une grosse bulle bien visible : un cœur clair, un bord brillant, un reflet.
uniform vec4 couleur : source_color = vec4(0.70, 0.95, 1.0, 1.0);

void vertex() {
	VERTEX *= 1.0 + 0.05 * sin(TIME * 9.0 + VERTEX.y * 14.0);
}

void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float r = smoothstep(0.80, 0.94, dot(normalize(NORMAL), normalize(vec3(-0.45, 0.65, 0.60))));
	ALBEDO = mix(couleur.rgb, vec3(1.0), r);
	ALPHA = clamp(0.34 + pow(f, 1.8) * 0.66 + r, 0.0, 1.0);
}
