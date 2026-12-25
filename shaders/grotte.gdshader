shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Roche de la grotte : pierre projetée sous trois angles, mousse au sol, et des veines qui luisent doucement.
// COLOR.r = mousse, COLOR.g = paroi (0 au sol), COLOR.b = noir du dehors, COLOR.a = creux.
uniform sampler2D roche : filter_linear_mipmap, repeat_enable;
uniform vec4 pierre_a : source_color = vec4(0.62, 0.56, 0.72, 1.0);
uniform vec4 pierre_b : source_color = vec4(0.38, 0.33, 0.52, 1.0);
uniform vec4 joint : source_color = vec4(0.20, 0.17, 0.32, 1.0);
uniform vec4 terre : source_color = vec4(0.55, 0.47, 0.55, 1.0);
uniform vec4 mousse : source_color = vec4(0.36, 0.62, 0.56, 1.0);
uniform vec4 veine : source_color = vec4(0.45, 0.85, 1.0, 1.0);
uniform vec4 dehors : source_color = vec4(0.055, 0.043, 0.105, 1.0);
uniform float veines = 0.6;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float bosse(vec2 p) {
	return sin(p.x * 1.7 + sin(p.y * 1.1) * 1.3) * sin(p.y * 1.9 + sin(p.x * 0.8) * 1.6);
}

void fragment() {
	float ao = COLOR.a;
	float mur = COLOR.g;
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec4 t = texture(roche, wp.zy * vec2(0.36, -0.36)) * w.x + texture(roche, wp.xz * 0.30) * w.y + texture(roche, wp.xy * vec2(0.36, -0.36)) * w.z;
	vec3 pierre = mix(pierre_b.rgb, pierre_a.rgb, smoothstep(0.22, 0.82, t.r));
	pierre = mix(pierre, joint.rgb, t.g * 0.72);
	// au sol : la meme pierre, usee et couverte de poussiere
	float g = bosse(wp.xz) * 0.5 + 0.5;
	vec3 sol = mix(terre.rgb * 0.86, terre.rgb * 1.06, g) * (0.86 + 0.24 * t.r);
	sol = mix(sol, joint.rgb, t.g * 0.13);
	vec3 col = mix(sol, pierre, mur);
	float vert = clamp(COLOR.r * (0.62 + 0.7 * t.b), 0.0, 1.0);
	col = mix(col, mousse.rgb * (0.78 + 0.40 * t.r), vert * 0.85);
	col *= mix(vec3(0.42, 0.38, 0.62), vec3(1.0), smoothstep(0.25, 0.98, ao));
	float dedans = 1.0 - COLOR.b;
	float brille = smoothstep(0.62, 0.95, t.g) * smoothstep(0.25, 0.75, bosse(wp.xz * 0.55 + wp.yy * 0.4 + 3.0)) * mur * veines;
	brille *= 0.75 + 0.25 * sin(TIME * 0.9 + wp.x * 0.7 + wp.z * 0.5);
	ALBEDO = col * dedans;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = (col * hemi(wn) * mix(0.45, 1.0, ao) * 0.62 + rim_tint.rgb * col * f * 0.22 + veine.rgb * brille) * dedans + dehors.rgb * COLOR.b;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12), LIGHT_IS_DIRECTIONAL);
}
