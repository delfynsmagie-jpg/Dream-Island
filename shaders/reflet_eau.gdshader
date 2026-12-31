shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// La lumière du bassin qui danse sur le carrelage, devant la vitre.
uniform sampler2D vagues : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform vec4 couleur : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform float force = 0.55;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(vagues, wp.xz * 0.120 + vec2(TIME * 0.018, TIME * 0.012)).r;
	float b = texture(vagues, wp.xz * 0.137 + vec2(-TIME * 0.014, TIME * 0.019) + 0.21).r;
	float r = pow(clamp(1.0 - abs(a - b) * 4.4, 0.0, 1.0), 3.0);
	ALBEDO = couleur.rgb;
	ALPHA = clamp((0.10 + r * 0.80) * force * smoothstep(1.0, 0.0, UV.y) * smoothstep(0.0, 0.10, UV.x) * smoothstep(1.0, 0.90, UV.x), 0.0, 1.0);
}
