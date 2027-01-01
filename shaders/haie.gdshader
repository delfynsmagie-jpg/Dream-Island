shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Les haies du labyrinthe : la couleur vient des sommets et de la saison, les feuilles d'une texture qui se repete, posee par les cotes
// du monde. UV2.x = zone : 1 le feuillage, 2 les fleurs, 3 le bois. Une seule lecture de texture : cela reste leger sur un telephone.
#include "res://shaders/soft_light.gdshaderinc"
global uniform float neige;
uniform sampler2D feuilles : repeat_enable, filter_linear_mipmap;
uniform vec4 teinte_a : source_color = vec4(0.36, 0.62, 0.33, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 0.70, 0.78, 1.0);
uniform vec4 teinte_c : source_color = vec4(0.91, 0.34, 0.42, 1.0);
varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float ao = COLOR.a;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	int k = int(UV2.x + 0.5);
	float l = 0.5;
	if (k == 1) {
		vec3 a = abs(wn);
		vec2 uv = a.y > 0.62 ? monde.xz : (a.x > a.z ? monde.zy : monde.xy);
		l = texture(feuilles, uv * 0.72).r;
		col *= teinte_a.rgb * mix(0.44, 1.42, l) * mix(vec3(0.90, 1.0, 1.06), vec3(1.10, 1.03, 0.80), l);
	} else if (k == 2) {
		col *= teinte_b.rgb;
	} else if (k == 3) {
		col *= teinte_c.rgb;
	}
	col *= mix(vec3(0.60, 0.56, 0.76), vec3(1.0), smoothstep(0.15, 0.95, ao));
	col = mix(col, vec3(0.93, 0.96, 1.0) * mix(0.80, 1.04, l), neige * smoothstep(0.34, 0.72, wn.y + (l - 0.5) * 0.5) * 0.95);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34), LIGHT_IS_DIRECTIONAL);
}
