shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// Un rayon de soleil entre deux branches : une lame de lumière toute douce, qui respire. En qualité Ultra seulement.
uniform vec3 couleur : source_color = vec3(1.0, 0.88, 0.62);
uniform float force = 0.0;
uniform float graine = 0.0;
varying float loin;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	loin = distance(w, CAMERA_POSITION_WORLD);
}

void fragment() {
	float t = min(abs(UV.x - 0.5) * 2.0, 1.0);
	float bande = 0.62 + 0.38 * sin(UV.x * 17.0 + graine * 7.0 + TIME * 0.21) * sin(UV.x * 9.0 - graine * 3.0 - TIME * 0.13);
	float a = pow(1.0 - t, 1.5) * smoothstep(0.0, 0.22, UV.y) * smoothstep(1.0, 0.45, UV.y);
	a *= bande * (0.80 + 0.20 * sin(TIME * 0.6 + graine * 5.0));
	a *= smoothstep(2.5, 6.5, loin) * smoothstep(44.0, 26.0, loin);
	ALBEDO = couleur * a * force;
	ALPHA = 1.0;
}
