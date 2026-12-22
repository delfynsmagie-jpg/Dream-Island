shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Sol de l'ile : herbe, sable, chemins et roche, avec des bords nets a toute distance.
uniform sampler2D zones : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D chemins : filter_linear, repeat_disable, hint_default_black;   // R = trace, G = numero de style
uniform sampler2DArray motifs : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float peint = 0.0;
uniform vec4 herbe_a : source_color = vec4(0.30, 0.56, 0.31, 1.0);
uniform vec4 herbe_b : source_color = vec4(0.50, 0.72, 0.36, 1.0);
uniform vec4 sable_a : source_color = vec4(0.88, 0.78, 0.60, 1.0);
uniform vec4 sable_b : source_color = vec4(0.73, 0.61, 0.46, 1.0);
uniform vec4 terre : source_color = vec4(0.80, 0.65, 0.47, 1.0);
uniform vec4 roche_a : source_color = vec4(0.47, 0.43, 0.55, 1.0);
uniform vec4 roche_b : source_color = vec4(0.70, 0.65, 0.70, 1.0);
global uniform float night;
global uniform vec4 teinte_herbe : source_color;
global uniform float neige;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec4 z = texture(zones, UV);
	vec4 d1 = texture(detail, wp.xz * 0.27);
	float big = texture(detail, wp.zx * 0.037 + 0.31).a;
	float fine = texture(detail, wp.xz * 0.105).a;
	float edge = (fine - 0.5) * 0.17 + (d1.a - 0.5) * 0.07;

	// herbe
	float t = clamp(z.a * 0.62 + big * 0.55 - 0.10, 0.0, 1.0);
	vec3 col = mix(herbe_a.rgb, herbe_b.rgb, smoothstep(0.12, 0.88, t));
	col *= 1.0 + (d1.r - 0.5) * 0.34;
	col *= teinte_herbe.rgb;

	vec3 herbe = col;
	float trace = 0.0;                  // la neige tient moins sur les chemins

	// chemin de terre, borde d'un lisere d'herbe plus sombre
	float pf = z.g + edge * 0.55;
	float pw = max(fwidth(pf), 0.004);
	float path = smoothstep(0.5 - pw, 0.5 + pw, pf);
	col = mix(col, herbe_a.rgb * 0.86, smoothstep(0.415, 0.49, pf) * (1.0 - path) * 0.75);
	vec3 pcol = terre.rgb * (0.90 + (d1.b - 0.5) * 0.52) * mix(0.90, 1.05, smoothstep(0.50, 0.64, pf));
	col = mix(col, pcol, path);
	trace = path;

	// sable
	float sf = z.r + edge * 0.60;
	float sw = max(fwidth(sf), 0.004);
	float sand = smoothstep(0.5 - sw, 0.5 + sw, sf);
	col = mix(col, herbe_b.rgb * 1.02, smoothstep(0.43, 0.49, sf) * (1.0 - sand) * (1.0 - path) * 0.55);
	float wet = smoothstep(0.30 + (fine - 0.5) * 0.12, 0.05, wp.y);
	vec3 scol = mix(sable_a.rgb, sable_b.rgb, wet * 0.85) * (1.0 + (d1.g - 0.5) * mix(0.24, 0.12, wet));
	scol = mix(scol, sable_b.rgb * 0.93, smoothstep(0.56, 0.50, sf) * 0.30);
	col = mix(col, scol, sand * (1.0 - path * smoothstep(0.50, 0.95, wp.y + (d1.a - 0.5) * 0.5)));

	// chemins peints par le joueur
	if (peint > 0.5) {
		vec2 g = (wp.xz + 80.0) * 2.0 + 0.5;
		vec2 e = vec2(0.5, -0.5);
		float tr = (texture(chemins, (g + e.xx) / 321.0).r + texture(chemins, (g + e.xy) / 321.0).r + texture(chemins, (g + e.yx) / 321.0).r + texture(chemins, (g + e.yy) / 321.0).r) * 0.25 + edge * 0.45;
		float tw = max(fwidth(tr), 0.006);
		float sur = smoothstep(0.42 - tw, 0.42 + tw, tr);
		if (tr > 0.25) {
			int st = int(texelFetch(chemins, ivec2(g), 0).g * 255.0 / 8.0 + 0.5) - 1;
			vec3 pose = st >= 8 ? herbe : texture(motifs, vec3(wp.xz * 0.5, float(max(st, 0)))).rgb * (0.94 + (big - 0.5) * 0.30);
			float bord = smoothstep(0.42, 0.52, tr);
			if (st < 8) {
				col = mix(col, herbe_a.rgb * 0.80, smoothstep(0.30, 0.41, tr) * (1.0 - sur) * 0.65);
				pose *= mix(0.82, 1.0, bord);
			}
			col = mix(col, pose, sur);
			trace = max(trace, st < 8 ? sur : 0.0);
		}
	}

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

	// neige : epaisse sur l'herbe, legere sur les chemins et le sable, absente pres de l'eau
	if (neige > 0.01) {
		float tient = neige * mix(1.0, 0.46, trace) * mix(1.0, 0.62, sand) * smoothstep(0.55, 0.92, wn.y) * smoothstep(0.10, 0.45, wp.y);
		float n = fine * 0.55 + big * 0.35 + d1.a * 0.20;
		float m = smoothstep(1.02 - tient, 1.16 - tient, n + 0.28);
		col = mix(col, vec3(0.90, 0.94, 1.0) * (0.95 + (d1.r - 0.5) * 0.12), m);
	}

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
