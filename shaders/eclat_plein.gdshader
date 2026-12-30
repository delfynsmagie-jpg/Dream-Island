shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/eclat.gdshaderinc"

void fragment() {
	vec4 f = texture(formes, v_uv);
	ALBEDO = mix(v_col.rgb, vec3(1.0), f.g * 0.75 + (1.0 - f.r) * 0.15);
	ALPHA = clamp(f.r + f.b * halo * 0.35, 0.0, 1.0) * v_k;
}
