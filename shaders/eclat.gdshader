shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/eclat.gdshaderinc"

void fragment() {
	vec4 f = texture(formes, v_uv);
	vec3 lum = (v_col.rgb * f.r + vec3(f.g * 0.55) + v_col.rgb * f.b * halo * 0.75) * v_k;
	// la force de la lumière est aussi son opacité : sur un fond transparent (les portraits), pas de carré noir autour
	float vif = clamp(max(lum.r, max(lum.g, lum.b)), 0.0, 1.0);
	ALBEDO = lum / max(vif, 0.001);
	ALPHA = vif;
}
