shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"

uniform vec4 skin_color : source_color = vec4(0.98, 0.80, 0.68, 1.0);
// jusqu'où les manches et le pantalon couvrent, et d'où part la chaussure (0 = épaule ou hanche, 1 = poignet ou cheville)
uniform vec3 couvert = vec3(0.0, 0.0, 9.0);

void vertex() {
	// la peau cachée par les vêtements s'affine : elle ne perce plus quand un genou ou un coude se plie
	float k = 0.0;
	if (UV2.x > 0.4) {
		k = 0.55 - 0.55 * smoothstep(couvert.x - 0.16, couvert.x - 0.04, UV2.x - 1.0);
	}
	if (UV2.y > 0.4) {
		float t = UV2.y - 1.0;
		k = max(1.0 - smoothstep(couvert.y - 0.14, couvert.y - 0.03, t), smoothstep(couvert.z + 0.03, couvert.z + 0.12, t));
	}
	VERTEX -= NORMAL * 0.027 * k;
}

void fragment() {
	float ao = COLOR.a;
	vec3 warm = mix(skin_color.rgb * vec3(0.80, 0.52, 0.48), skin_color.rgb, smoothstep(0.35, 0.95, ao));
	ALBEDO = warm;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = warm * hemi(wn) * mix(0.62, 1.0, ao) * 0.62 + rim_tint.rgb * skin_color.rgb * rim * 0.22;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.42), LIGHT_IS_DIRECTIONAL);
}
