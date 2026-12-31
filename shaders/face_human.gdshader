shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/face.gdshaderinc"

uniform sampler2D fard : source_color, filter_linear_mipmap, repeat_disable, hint_default_transparent;
uniform float fard_on = 0.0;          // 0 : visage nu, 1 : peint ; entre les deux, le pinceau passe de haut en bas

uniform vec4 skin_color : source_color = vec4(0.98, 0.80, 0.68, 1.0);

void fragment() {
	float ao = COLOR.a;
	// couleur de peau, plus chaude dans les creux, sur le nez et les oreilles
	vec3 skin = mix(skin_color.rgb * vec3(0.80, 0.52, 0.48), skin_color.rgb, smoothstep(0.35, 0.95, ao));
	skin = mix(skin, skin * vec3(1.02, 0.70, 0.66), COLOR.g * 0.55);
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y) * 0.44;
	if (fard_on > 0.0) {
		vec4 k = texture(fard, UV);
		float passe = smoothstep(0.0, 0.10, fard_on * 1.10 - UV.y);
		skin = mix(skin, k.rgb * mix(0.78, 1.0, smoothstep(0.35, 0.95, ao)), k.a * 0.94 * passe * smoothstep(0.0, 0.30, COLOR.r));
	}
	float aa = max(length(vec2(dFdx(p.x), dFdy(p.x))), length(vec2(dFdx(p.y), dFdy(p.y)))) * 0.75 + 0.00002;
	float glow = 0.0;
	float flat_ = 0.0;
	vec3 col = skin;
	if (COLOR.r > 0.02) {
		vec3 f = draw_face(p, skin, aa, glow, flat_);
		col = mix(skin, f, smoothstep(0.0, 0.6, COLOR.r));
	}
	ALBEDO = mix(col, col * 0.72, flat_);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * hemi(wn) * mix(0.62, 1.0, ao) * mix(0.62, 0.90, flat_) + rim_tint.rgb * skin_color.rgb * rim * 0.20 + vec3(glow * 0.35);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.42), LIGHT_IS_DIRECTIONAL);
}
