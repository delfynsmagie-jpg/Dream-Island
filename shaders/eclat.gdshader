shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/eclat.gdshaderinc"

void fragment() {
	vec4 f = texture(formes, v_uv);
	ALBEDO = (v_col.rgb * f.r + vec3(f.g * 0.55) + v_col.rgb * f.b * halo * 0.75) * v_k;
}
