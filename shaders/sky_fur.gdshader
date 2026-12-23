shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Le « morceau de ciel » d'un habitant : degrade le long de la queue et etoiles qui scintillent.
global uniform float night;
uniform vec4 sky_a : source_color = vec4(0.94, 0.58, 0.35, 1.0);
uniform vec4 sky_b : source_color = vec4(0.99, 0.62, 0.55, 1.0);
uniform vec4 sky_c : source_color = vec4(0.90, 0.56, 0.78, 1.0);
uniform vec4 sky_d : source_color = vec4(0.52, 0.48, 0.90, 1.0);
uniform vec4 star_color : source_color = vec4(1.0, 0.95, 0.74, 1.0);
uniform float fuzz = 0.40;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	float ao = COLOR.a;
	float t = UV.y;
	vec3 col = mix(sky_a.rgb, sky_b.rgb, smoothstep(0.12, 0.42, t));
	col = mix(col, sky_c.rgb, smoothstep(0.38, 0.66, t));
	col = mix(col, sky_d.rgb, smoothstep(0.62, 0.92, t));
	// semis d'etoiles, de plus en plus dense vers la pointe
	vec2 g = vec2(UV.x * 9.0, t * 13.0);
	vec2 id = floor(g);
	vec2 f2 = fract(g) - 0.5;
	id.x = mod(id.x, 9.0);
	float h = hash(id + 3.7);
	vec2 off = vec2(hash(id + 11.0), hash(id + 23.0)) * 0.5 - 0.25;
	vec2 q = abs(f2 - off) * vec2(1.0, 1.15);
	float r = 0.12 + 0.12 * hash(id + 5.0);
	float st = pow(q.x / r + 0.0001, 0.62) + pow(q.y / r + 0.0001, 0.62) - 1.0;
	float on = step(h, smoothstep(0.35, 0.95, t) * 0.62);
	float tw = 0.70 + 0.30 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
	float star = smoothstep(0.22, -0.22, st) * on;
	col *= mix(vec3(0.66, 0.54, 0.74), vec3(1.0), smoothstep(0.30, 0.95, ao));
	col = mix(col, star_color.rgb, star * 0.92);
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = col * hemi(wn) * mix(0.58, 1.0, ao) * 0.66 + (col * 0.95 + rim_tint.rgb * 0.12) * pow(f, 2.2) * fuzz
		+ star_color.rgb * star * tw * (0.25 + night * 1.1) + col * night * smoothstep(0.3, 0.9, t) * 0.22;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.44), LIGHT_IS_DIRECTIONAL);
}
