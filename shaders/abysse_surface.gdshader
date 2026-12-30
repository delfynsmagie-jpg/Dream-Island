shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// La surface, vue d'en bas : une nappe claire qui bouge.
uniform sampler2D vagues : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform vec4 couleur : source_color = vec4(0.70, 0.95, 1.0, 1.0);
uniform float force = 0.75;
varying vec3 wp;
varying float loin;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	loin = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float a = texture(vagues, wp.xz * 0.045 + vec2(TIME * 0.016, TIME * 0.011)).r;
	float b = texture(vagues, wp.xz * 0.053 + vec2(-TIME * 0.013, TIME * 0.017) + 0.21).r;
	float r = pow(clamp(1.0 - abs(a - b) * 4.0, 0.0, 1.0), 3.0);
	ALBEDO = couleur.rgb;
	ALPHA = clamp((0.16 + 0.70 * r) * force * smoothstep(46.0, 8.0, loin), 0.0, 1.0);
}
