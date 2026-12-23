shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Pelage doux : teinte principale, zones claires (UV.y > 0, couleur dans les sommets) et zones sombres (UV.x > 0).
uniform vec4 fur_main : source_color = vec4(0.94, 0.58, 0.35, 1.0);
uniform vec4 fur_dark : source_color = vec4(0.42, 0.25, 0.32, 1.0);
uniform float fuzz = 0.42;

void fragment() {
	float ao = COLOR.a;
	vec3 col = mix(fur_main.rgb, COLOR.rgb, mask_edge(UV.y));
	col = mix(col, fur_dark.rgb, mask_edge(UV.x));
	col *= mix(vec3(0.62, 0.50, 0.62), vec3(1.0), smoothstep(0.30, 0.95, ao));
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = col * hemi(wn) * mix(0.58, 1.0, ao) * 0.62 + (col * 0.9 + rim_tint.rgb * 0.16) * pow(f, 2.4) * fuzz;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.40), LIGHT_IS_DIRECTIONAL);
}
