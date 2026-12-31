shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// La surface d'une vasque, vue de dessus : claire comme un étang au soleil, avec des filets de lumière et un bord qui brille.
uniform sampler2D vagues : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform vec3 teinte : source_color = vec3(0.36, 0.78, 0.88);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	if (d > 1.0) {
		discard;
	}
	float a = texture(vagues, wp.xz * 0.175 + vec2(TIME * 0.016, TIME * 0.011)).r;
	float b = texture(vagues, wp.xz * 0.198 + vec2(-TIME * 0.013, TIME * 0.017) + 0.21).r;
	float r = pow(clamp(1.0 - abs(a - b) * 5.2, 0.0, 1.0), 4.0);
	float bord = smoothstep(0.93, 0.985, d);
	ALBEDO = mix(teinte, vec3(0.94, 1.0, 1.0), clamp(r * 0.85 + bord * 0.7, 0.0, 1.0));
	ALPHA = clamp(0.20 + r * 0.42 + bord * 0.45, 0.0, 0.85);
}
