shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "res://shaders/soft_light.gdshaderinc"

uniform vec4 hair_color : source_color = vec4(0.36, 0.22, 0.18, 1.0);
uniform vec4 tip_color : source_color = vec4(0.62, 0.40, 0.30, 1.0);
uniform float gloss = 0.55;
// Quand un chapeau est porte, les cheveux au-dessus de ce plan (espace tete) sont caches.
uniform vec4 hat_plane = vec4(0.0, 1.0, 0.0, 10.0);

varying vec3 hp;

void vertex() {
	hp = VERTEX;
}

void fragment() {
	if (dot(hp, hat_plane.xyz) > hat_plane.w) {
		discard;
	}
	float ao = COLOR.a;
	vec3 col = mix(hair_color.rgb, tip_color.rgb, smoothstep(0.55, 0.0, COLOR.r) * 0.85);
	col *= mix(vec3(0.46, 0.42, 0.56), vec3(1.0), smoothstep(0.25, 0.98, ao));
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = col * hemi(wn) * mix(0.5, 1.0, ao) * 0.66 + (col + rim_tint.rgb * 0.18) * pow(f, 3.0) * 0.30;
}

void light() {
	DIFFUSE_LIGHT += soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34);
	// reflet doux et large, un peu colore
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 18.0) * smoothstep(0.0, 0.2, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * s * gloss * ATTENUATION;
}
