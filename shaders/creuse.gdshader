shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Terre sortie du sol : motte a creuser, bord du trou, petit tas. Grumeaux et cailloux dessines dans le modele et ici.
global uniform float neige;
global uniform vec4 teinte_herbe : source_color;
uniform float sable = 0.0;           // 1 = on creuse sur la plage

varying vec3 v_pos;
varying float v_brin;
varying float v_bord;

void vertex() {
	v_pos = VERTEX;
	v_brin = UV2.x;
	v_bord = UV2.y;
}

float bruit(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(41.3, 289.1)), dot(i + vec2(1.0, 0.0), vec2(41.3, 289.1)), dot(i + vec2(0.0, 1.0), vec2(41.3, 289.1)), dot(i + vec2(1.0), vec2(41.3, 289.1)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	float ao = COLOR.a;
	vec3 col = COLOR.rgb;
	if (v_brin < 0.5) {
		// au bord, la terre s'eparpille dans l'herbe
		float grain = 0.62 * bruit(v_pos.xz * 15.0 + 3.0) + 0.38 * bruit(v_pos.xz * 47.0);
		if (v_bord > 0.18 + grain * 1.05) {
			discard;
		}
		float g = bruit(v_pos.xz * 60.0 + v_pos.y * 40.0);
		float l = dot(col, vec3(0.30, 0.59, 0.11));
		col = mix(col, vec3(1.98, 1.66, 1.22) * l, sable);
		col *= 0.80 + 0.36 * g;
		col = mix(col, col * 1.5 + 0.06, smoothstep(0.86, 0.95, bruit(v_pos.xz * 34.0 + 7.0)) * 0.6);     // petits cailloux
	} else {
		if (sable > 0.5) {
			discard;          // pas d'herbe sur la plage
		}
		col *= teinte_herbe.rgb;
	}
	col *= mix(vec3(0.50, 0.44, 0.56), vec3(1.0), smoothstep(0.10, 0.95, ao));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	col = mix(col, vec3(0.90, 0.94, 1.0), neige * smoothstep(0.7, 0.95, wn.y) * mix(0.10 + 0.55 * smoothstep(0.25, 1.0, v_bord), 0.45, v_brin));
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.55, 1.0, ao) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.22), LIGHT_IS_DIRECTIONAL);
}
