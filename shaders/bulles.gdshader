shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
// Une colonne de bulles : chacune monte en zigzag, grossit, et disparaît en haut. INSTANCE_CUSTOM : départ, balancement, taille.
uniform float haut = 8.0;
uniform float grosseur = 0.30;
uniform vec4 couleur : source_color = vec4(0.82, 0.97, 1.0, 1.0);
varying float vie;

void vertex() {
	float t = fract(INSTANCE_CUSTOM.x + TIME * (0.16 + 0.05 * INSTANCE_CUSTOM.y));
	float r = grosseur * INSTANCE_CUSTOM.z * (0.45 + 0.75 * t);
	VERTEX = VERTEX * r + vec3(sin(t * 17.0 + INSTANCE_CUSTOM.y * 20.0) * 0.16 * (0.4 + t), t * haut, cos(t * 14.0 + INSTANCE_CUSTOM.y * 31.0) * 0.16 * (0.4 + t));
	vie = smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.80, 1.0, t));
}

void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float eclat = smoothstep(0.82, 0.95, dot(normalize(NORMAL), normalize(vec3(-0.45, 0.70, 0.55))));
	ALBEDO = couleur.rgb;
	ALPHA = clamp((0.10 + pow(f, 2.2) * 0.75 + eclat * 0.9) * vie, 0.0, 1.0);
}
