shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/face.gdshaderinc"
// Tete d'un habitant : pelage peint projete de face, traits dessines par formules.
uniform sampler2D fur_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 back_color : source_color = vec4(0.94, 0.58, 0.35, 1.0);
uniform float face_size = 0.62;
uniform float fuzz = 0.40;

void fragment() {
	float ao = COLOR.a;
	float front = UV2.x;
	vec3 fur = mix(back_color.rgb, texture(fur_tex, UV).rgb, front);
	fur *= mix(vec3(0.62, 0.50, 0.62), vec3(1.0), smoothstep(0.30, 0.95, ao));
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * face_size;
	float aa = max(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))) * 0.75 + 0.00002;
	float glow = 0.0;
	float flat_ = 0.0;
	vec3 col = fur;
	if (front > 0.5) {
		col = draw_face(p, fur, aa, glow, flat_);
	}
	ALBEDO = mix(col, col * 0.72, flat_);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = col * hemi(wn) * mix(0.58, 1.0, ao) * mix(0.62, 0.90, flat_) + (fur * 0.9 + rim_tint.rgb * 0.16) * pow(f, 2.4) * fuzz * (1.0 - flat_) + vec3(glow * 0.35);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.40), LIGHT_IS_DIRECTIONAL);
}
