shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"

uniform vec4 skin_color : source_color = vec4(0.98, 0.80, 0.68, 1.0);

void fragment() {
	float ao = COLOR.a;
	vec3 warm = mix(skin_color.rgb * vec3(0.80, 0.52, 0.48), skin_color.rgb, smoothstep(0.35, 0.95, ao));
	ALBEDO = warm;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = warm * hemi(wn) * mix(0.62, 1.0, ao) * 0.62 + rim_tint.rgb * skin_color.rgb * rim * 0.22;
}

void light() {
	DIFFUSE_LIGHT += soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.42);
}
