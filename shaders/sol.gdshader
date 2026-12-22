shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Sol de l'ile : herbe, sable, chemins et roche, avec des bords nets a toute distance.
uniform sampler2D zones : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform vec4 herbe_a : source_color = vec4(0.30, 0.56, 0.31, 1.0);
uniform vec4 herbe_b : source_color = vec4(0.50, 0.72, 0.36, 1.0);
uniform vec4 sable_a : source_color = vec4(0.88, 0.78, 0.60, 1.0);
uniform vec4 sable_b : source_color = vec4(0.73, 0.61, 0.46, 1.0);
uniform vec4 terre : source_color = vec4(0.80, 0.65, 0.47, 1.0);
uniform vec4 roche_a : source_color = vec4(0.47, 0.43, 0.55, 1.0);
uniform vec4 roche_b : source_color = vec4(0.70, 0.65, 0.70, 1.0);
global uniform float night;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	// passe de reflet : on ne garde que ce qui depasse de l'eau
	if (CAMERA_POSITION_WORLD.y < 0.0 && wp.y < 0.0) {
		discard;
	}
	vec4 z = texture(zones, UV);
	vec4 d1 = texture(detail, wp.xz * 0.27);
	float big = texture(detail, wp.zx * 0.037 + 0.31).a;
	float fine = texture(detail, wp.xz * 0.105).a;
	float edge = (fine - 0.5) * 0.17 + (d1.a - 0.5) * 0.07;

	// herbe
	float t = clamp(z.a * 0.62 + big * 0.55 - 0.10, 0.0, 1.0);
	vec3 col = mix(herbe_a.rgb, herbe_b.rgb, smoothstep(0.12, 0.88, t));
	col *= 1.0 + (d1.r - 0.5) * 0.34;

	// chemin de terre, borde d'un lisere d'herbe plus sombre
	float pf = z.g + edge * 0.55;
	float pw = max(fwidth(pf), 0.004);
	float path = smoothstep(0.5 - pw, 0.5 + pw, pf);
	col = mix(col, herbe_a.rgb * 0.86, smoothstep(0.415, 0.49, pf) * (1.0 - path) * 0.75);
	vec3 pcol = terre.rgb * (0.90 + (d1.b - 0.5) * 0.52) * mix(0.90, 1.05, smoothstep(0.50, 0.64, pf));
	col = mix(col, pcol, path);

	// sable
	float sf = z.r + edge * 0.60;
	float sw = max(fwidth(sf), 0.004);
	float sand = smoothstep(0.5 - sw, 0.5 + sw, sf);
	col = mix(col, herbe_b.rgb * 1.02, smoothstep(0.43, 0.49, sf) * (1.0 - sand) * (1.0 - path) * 0.55);
	float wet = smoothstep(0.30 + (fine - 0.5) * 0.12, 0.05, wp.y);
	vec3 scol = mix(sable_a.rgb, sable_b.rgb, wet * 0.85) * (1.0 + (d1.g - 0.5) * mix(0.24, 0.12, wet));
	scol = mix(scol, sable_b.rgb * 0.93, smoothstep(0.56, 0.50, sf) * 0.30);
	col = mix(col, scol, sand * (1.0 - path * smoothstep(0.50, 0.95, wp.y + (d1.a - 0.5) * 0.5)));

	// roche des falaises : strates douces
	float steep = 1.0 - clamp(wn.y, 0.0, 1.0);
	float rf = z.b + (fine - 0.5) * 0.16 + (steep - 0.30) * 0.28;
	float rw = max(fwidth(rf), 0.01);
	float rock = smoothstep(0.5 - rw, 0.5 + rw, rf);
	// blocs taches a la main : le long de la falaise (u) et en hauteur (y)
	float along = wp.x * 0.92 + wp.z * 0.38;
	float rowf = wp.y * 0.78 + (fine - 0.5) * 0.9;
	float row = floor(rowf);
	float u = along * 0.42 + row * 0.37 + (big - 0.5) * 2.6;
	vec2 cell = vec2(abs(fract(u) - 0.5) * 2.0, abs(fract(rowf) - 0.5) * 2.0);
	float seam = max(smoothstep(0.80, 0.98, cell.x) * 0.8, smoothstep(0.84, 0.99, cell.y));
	float id = fract(sin(floor(u) * 12.7 + row * 78.2) * 437.5);
	vec3 rcol = mix(roche_a.rgb, roche_b.rgb, 0.18 + id * 0.45 + (fine - 0.5) * 0.55 + (1.0 - cell.y) * 0.12);
	rcol = mix(rcol, roche_a.rgb * 0.66, seam * 0.62);
	rcol = mix(rcol, herbe_a.rgb * 0.92, smoothstep(0.58, 0.72, d1.a * 0.5 + big * 0.5) * smoothstep(0.2, 0.9, cell.y) * 0.45);
	rcol = mix(rcol, herbe_a.rgb, smoothstep(0.60, 0.50, rf) * 0.35);
	col = mix(col, rcol, rock);

	// fond marin
	col = mix(col, vec3(0.24, 0.62, 0.66), smoothstep(-0.10, -2.2, wp.y) * 0.80);

	float ao = COLOR.a;
	col *= mix(vec3(0.62, 0.60, 0.80), vec3(1.0), ao);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.70, 1.0, ao) * 0.66;
}

void light() {
	DIFFUSE_LIGHT += soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12);
}
