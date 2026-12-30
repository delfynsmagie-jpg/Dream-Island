shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Un rayon de soleil dans l'eau : il s'efface vers le bas, sur les bords, et quand on arrive tout contre lui.
uniform vec4 couleur : source_color = vec4(0.62, 0.92, 1.0, 1.0);
uniform float force = 0.20;
varying float loin;

void vertex() {
	loin = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	float bas = smoothstep(1.0, 0.25, UV.y) * smoothstep(0.0, 0.08, UV.y);
	float vie = 0.72 + 0.28 * sin(TIME * 0.7 + MODEL_MATRIX[3].x * 1.7 + UV.x * 12.566);
	ALBEDO = couleur.rgb;
	ALPHA = clamp(force * bord * bas * vie * smoothstep(1.5, 5.0, loin) * smoothstep(48.0, 24.0, loin), 0.0, 1.0);
}
