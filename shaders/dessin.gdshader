shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/voir_joueur.gdshaderinc"
#include "res://shaders/dessin.gdshaderinc"
// Un dessin du joueur tendu sur un objet : tapis, tableau, chevalet, ou drapeau que le vent soulève.
uniform sampler2D dessin : filter_linear_mipmap, repeat_enable;
uniform vec4 toile : source_color = vec4(1.0, 0.965, 0.894, 1.0);
uniform float vent = 0.0;
uniform float perce = 0.0;                             // 1 : laisse voir le joueur derrière
varying vec3 wp;

void vertex() {
	if (vent > 0.5) {
		vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float k = UV.x;
		float t = TIME * 3.2 + o.x * 0.7 + o.z * 0.9;
		float a = k * 6.5 - t + UV.y * 0.8;
		float b = k * 2.6 - t * 0.55;
		VERTEX.z += (sin(a) * 0.075 + sin(b) * 0.060) * k;
		VERTEX.y -= 0.045 * k * k + 0.015 * sin(t * 0.7) * k;
		VERTEX.x -= 0.05 * k * k;
		float dz = (cos(a) * 6.5 * 0.075 + cos(b) * 2.6 * 0.060) * k + sin(a) * 0.075 + sin(b) * 0.060;
		NORMAL = normalize(vec3(-dz, 0.0, 1.0));
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (perce > 0.5 && !IN_SHADOW_PASS && see_through(wp, CAMERA_POSITION_WORLD, 0.6) > dither4(FRAGCOORD.xy)) {
		discard;
	}
	vec4 d = dessin_net(dessin, UV, 0.0);
	vec3 col = mix(toile.rgb, d.rgb, d.a);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	EMISSION = col * hemi(wn) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34), LIGHT_IS_DIRECTIONAL);
}
