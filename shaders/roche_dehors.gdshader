shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/voir_joueur.gdshaderinc"
// Rocher de l'entrée de la grotte, en plein air : même pierre que les falaises, neige l'hiver, et il laisse voir le joueur.
// COLOR.r = mousse, COLOR.g = paroi, COLOR.b = fond du passage, COLOR.a = creux.
global uniform float neige;
uniform sampler2D roche : filter_linear_mipmap, repeat_enable;
uniform vec4 pierre_a : source_color = vec4(0.79, 0.75, 0.84, 1.0);
uniform vec4 pierre_b : source_color = vec4(0.52, 0.47, 0.62, 1.0);
uniform vec4 joint : source_color = vec4(0.33, 0.28, 0.44, 1.0);
uniform vec4 mousse : source_color = vec4(0.47, 0.70, 0.36, 1.0);
uniform vec4 fond : source_color = vec4(0.075, 0.055, 0.14, 1.0);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (!IN_SHADOW_PASS && see_through(wp, CAMERA_POSITION_WORLD, 0.8) > dither4(FRAGCOORD.xy)) {
		discard;
	}
	float ao = COLOR.a;
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec4 t = texture(roche, wp.zy * vec2(0.34, -0.34)) * w.x + texture(roche, wp.xz * 0.30) * w.y + texture(roche, wp.xy * vec2(0.34, -0.34)) * w.z;
	vec3 col = mix(pierre_b.rgb, pierre_a.rgb, smoothstep(0.20, 0.80, t.r));
	col = mix(col, joint.rgb, t.g * 0.66);
	col = mix(col, mousse.rgb * (0.80 + 0.35 * t.r), clamp(COLOR.r * (0.55 + 0.8 * t.b), 0.0, 1.0) * 0.9);
	col *= mix(vec3(0.60, 0.56, 0.76), vec3(1.0), smoothstep(0.15, 0.95, ao));
	col = mix(col, vec3(0.92, 0.95, 1.0) * mix(0.75, 1.0, ao), neige * smoothstep(0.42, 0.78, wn.y) * smoothstep(0.30, 0.85, ao) * 0.94);
	col = mix(col, fond.rgb, COLOR.b);
	ALBEDO = col;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60 + rim_tint.rgb * col * f * 0.18;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.26), LIGHT_IS_DIRECTIONAL);
}
