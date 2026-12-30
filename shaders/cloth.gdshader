shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/dessin.gdshaderinc"

uniform vec4 color_a : source_color = vec4(0.55, 0.65, 0.95, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec4 color_c : source_color = vec4(1.0, 0.98, 0.93, 1.0);
uniform vec4 color_d : source_color = vec4(0.35, 0.55, 0.30, 1.0);
uniform vec4 pattern_color : source_color = vec4(1.0, 0.9, 0.55, 1.0);
uniform sampler2D pattern : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform float pattern_scale = 8.0;
uniform float pattern_on = 0.0;
uniform float velvet = 0.30;
uniform sampler2D dessin : filter_linear_mipmap, repeat_enable;
uniform float dessin_on = 0.0;                         // 1 : un dessin du joueur sur la poitrine ; 2 : partout

uniform float rentre = 0.0;                            // un pantalon porte avec des bottes : plus bas que cette hauteur, il s'amincit dedans

void vertex() {
	if (rentre > 0.0) {
		VERTEX -= NORMAL * 0.014 * smoothstep(rentre + 0.012, rentre - 0.004, UV.y);
	}
}

void fragment() {
	float ao = COLOR.a;
	vec3 base = color_a.rgb;
	if (pattern_on > 0.5) {
		base = mix(base, pattern_color.rgb, texture(pattern, UV * pattern_scale).r);
	}
	if (dessin_on > 0.5) {
		vec2 q = dessin_on < 1.5 ? vec2(UV.x / 0.128 + 0.5, (0.522 - UV.y) / 0.128) : vec2(UV.x, -UV.y) / 0.118;
		vec4 d = dessin_net(dessin, q, step(1.5, dessin_on));
		vec2 loin = abs(q - 0.5);
		base = mix(base, d.rgb, d.a * (dessin_on < 1.5 ? step(max(loin.x, loin.y), 0.5) : 1.0));
	}
	// masques peints dans les sommets : lisere, detail clair, detail fonce
	vec3 col = mix(base, color_b.rgb, step(0.5, COLOR.r));
	col = mix(col, color_c.rgb, step(0.5, COLOR.g));
	col = mix(col, color_d.rgb, step(0.5, COLOR.b));
	col *= mix(vec3(0.70, 0.64, 0.80), vec3(1.0), smoothstep(0.30, 0.95, ao));
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = col * hemi(wn) * mix(0.55, 1.0, ao) * 0.62 + (col * 0.6 + rim_tint.rgb * 0.25) * pow(f, 2.6) * velvet;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34), LIGHT_IS_DIRECTIONAL);
}
