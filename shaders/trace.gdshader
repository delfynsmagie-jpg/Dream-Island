shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Ce qui pousse sous les pas : INSTANCE_CUSTOM.x dit quand (en secondes, modulo 512), .y le hasard.
uniform float duree = 2.6;
uniform vec4 teinte_a : source_color = vec4(1.0, 0.6, 0.8, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 0.9, 0.5, 1.0);
uniform float heure = 0.0;
varying float v_r;

void vertex() {
	float t = heure - INSTANCE_CUSTOM.x;
	t = t < -256.0 ? t + 512.0 : t;
	float q = clamp(t / duree, 0.0, 1.0);
	float s = t < 0.0 ? 0.0 : (1.0 - pow(1.0 - min(q * 5.0, 1.0), 3.0)) * (1.0 + 0.25 * sin(min(q * 5.0, 1.0) * PI)) * smoothstep(1.0, 0.72, q);
	VERTEX *= s;
	v_r = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float p = step(0.9, UV2.x);
	c = mix(c, c * mix(teinte_a.rgb, teinte_b.rgb, v_r), p);
	ALBEDO = c;
	EMISSION = c * 0.42;
	ROUGHNESS = 1.0;
}
