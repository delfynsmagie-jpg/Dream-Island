shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
#include "res://shaders/dessin.gdshaderinc"
// Murs et sols des pieces : papiers peints et revetements calcules, donc nets a toute distance.
uniform bool plancher = false;
uniform int genre = 0;
uniform float lambris = 0.43;           // hauteur du bas de mur en bois (0 = aucun)
uniform vec4 couleur_a : source_color = vec4(0.98, 0.93, 0.86, 1.0);
uniform vec4 couleur_b : source_color = vec4(0.95, 0.86, 0.80, 1.0);
uniform vec4 motif : source_color = vec4(1.0, 0.86, 0.60, 1.0);
uniform vec4 bois_a : source_color = vec4(0.84, 0.62, 0.44, 1.0);
uniform vec4 bois_b : source_color = vec4(0.73, 0.50, 0.34, 1.0);

uniform sampler2D dessin : filter_linear_mipmap, repeat_enable;
uniform float dessin_on = 0.0;          // 1 : un dessin du joueur se repete sur le mur

varying vec2 uvm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float etoile(vec2 p, float r) {
	// etoile a cinq branches arrondie : distance signee approchee
	float a = atan(p.x, p.y);
	float k = cos(a * 5.0) * 0.5 + 0.5;
	return length(p) - r * mix(0.52, 1.0, k * k);
}

float fleur(vec2 p, float r) {
	float a = atan(p.x, p.y);
	return length(p) - r * (0.72 + 0.28 * cos(a * 5.0));
}

vec2 quinconce(vec2 u, vec2 pas, out vec2 id) {
	// centre de la case la plus proche dans une grille decalee une rangee sur deux
	vec2 g = u / pas;
	float rang = floor(g.y);
	g.x += mod(rang, 2.0) * 0.5;
	id = floor(g);
	return (fract(g) - 0.5) * pas;
}

vec3 mur(vec2 u, float px) {
	vec3 a = couleur_a.rgb;
	vec3 b = couleur_b.rgb;
	vec3 m = motif.rgb;
	vec2 id;
	vec2 c;
	if (genre == 0) {                      // rayures douces et etoiles
		float r = fract(u.x / 0.62);
		vec3 col = mix(a, b, smoothstep(0.48, 0.48 + px * 2.0, r) * (1.0 - smoothstep(0.98 - px * 2.0, 0.98, r)));
		c = quinconce(u, vec2(0.31, 0.36), id);
		return mix(col, m, (1.0 - smoothstep(-px, px, etoile(c, 0.030 + 0.012 * hash(id)))) * 0.75);
	}
	if (genre == 1) {                      // uni, frise en haut
		return mix(a, m, smoothstep(2.18 - px, 2.18 + px, u.y) * (1.0 - smoothstep(2.30 - px, 2.30 + px, u.y)));
	}
	if (genre == 2) {                      // larges rayures
		float r = abs(fract(u.x / 0.46) - 0.5) * 0.46;
		float t = abs(fract(u.x / 0.23) - 0.5) * 0.23;
		return mix(mix(a, b, smoothstep(0.115 - px, 0.115 + px, r)), m, (1.0 - smoothstep(0.004, 0.004 + px, t)) * 0.5);
	}
	if (genre == 3) {                      // pois
		c = quinconce(u, vec2(0.26, 0.24), id);
		float r = 0.052 + 0.018 * step(0.6, hash(id));
		return mix(a, mix(m, b, step(0.5, hash(id + 3.0))), 1.0 - smoothstep(r - px, r + px, length(c)));
	}
	if (genre == 4) {                      // fleurs et feuilles
		c = quinconce(u, vec2(0.40, 0.38), id);
		vec3 col = mix(a, b, 0.25 + 0.25 * sin(u.x * 3.0 + u.y * 2.0));
		for (int k = 0; k < 2; k++) {
			float s = k == 0 ? 1.0 : -1.0;
			vec2 q = c - vec2(0.085 * s, -0.055);
			q = mat2(vec2(0.8, 0.6 * s), vec2(-0.6 * s, 0.8)) * q;
			col = mix(col, vec3(0.50, 0.70, 0.50), (1.0 - smoothstep(-px, px, length(q * vec2(1.0, 2.6)) - 0.050)) * 0.75);
		}
		col = mix(col, m, 1.0 - smoothstep(-px, px, fleur(c, 0.072)));
		return mix(col, vec3(1.0, 0.90, 0.55), 1.0 - smoothstep(0.020 - px, 0.020 + px, length(c)));
	}
	if (genre == 5) {                      // vagues en ecailles
		vec2 p = vec2(0.30, 0.15);
		vec3 col = a;
		float rang = floor(u.y / p.y);
		for (int k = 1; k >= 0; k--) {
			float rg = rang - float(k);
			vec2 q = vec2((fract(u.x / p.x + mod(rg, 2.0) * 0.5) - 0.5) * p.x, u.y - rg * p.y);
			float d = length(q);
			if (d < 0.158) {
				float an = abs(fract(d / 0.052) - 0.5) * 0.052;
				col = mix(m, mix(a, b, clamp(d / 0.158, 0.0, 1.0)), smoothstep(0.006, 0.006 + px, 0.026 - an));
			}
		}
		return col;
	}
	if (genre == 6) {                      // losanges
		vec2 g = vec2(u.x + u.y * 0.7, u.x - u.y * 0.7) / 0.34;
		vec2 f = abs(fract(g) - 0.5);
		float d = min(0.5 - f.x, 0.5 - f.y) * 0.34;
		vec3 col = mix(a, b, mod(floor(g.x) + floor(g.y), 2.0));
		return mix(m, col, smoothstep(0.006, 0.008 + px, d));
	}
	if (genre == 7) {                      // briques peintes
		vec2 g = vec2(u.x / 0.30, u.y / 0.115);
		g.x += mod(floor(g.y), 2.0) * 0.5;
		vec2 f = abs(fract(g) - 0.5);
		float d = min((0.5 - f.x) * 0.30, (0.5 - f.y) * 0.115);
		vec3 col = mix(a, b, hash(floor(g))) * (0.97 + 0.05 * hash(floor(g) + 7.0));
		return mix(m, col, smoothstep(0.004, 0.009 + px, d));
	}
	if (genre == 8) {                      // lattes de bois
		float x = u.x / 0.21;
		float j = min(fract(x), 1.0 - fract(x)) * 0.21;
		vec3 col = mix(a, b, hash(vec2(floor(x), 2.0)));
		col *= 1.0 + 0.025 * sin(u.x * 60.0 + sin(u.y * 2.6 + hash(vec2(floor(x), 5.0)) * 9.0) * 2.0);
		return col * mix(0.74, 1.0, smoothstep(0.002, 0.010 + px, j));
	}
	if (genre == 9) {                      // ciel et nuages
		vec3 col = mix(b, a, smoothstep(0.3, 2.5, u.y));
		c = quinconce(u + vec2(0.0, 0.13), vec2(1.15, 0.62), id);
		float n = min(length((c - vec2(-0.13, -0.02)) * vec2(1.0, 1.25)) - 0.10, min(length(c * vec2(1.0, 1.1)) - 0.13, length((c - vec2(0.15, -0.03)) * vec2(1.0, 1.25)) - 0.09));
		n = max(n, -(c.y + 0.085));
		return mix(col, m, (1.0 - smoothstep(-0.01, 0.01 + px, n)) * 0.92);
	}
	if (genre == 10) {                     // grandes feuilles
		c = quinconce(u, vec2(0.52, 0.46), id);
		float an = hash(id) * 2.4 - 1.2;
		c = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * c;
		float d = length(vec2(c.x * 2.7, c.y)) - 0.20;
		vec3 col = mix(a, b, 0.5 + 0.5 * sin(u.y * 2.0));
		vec3 fe = mix(m, m * 0.80, step(0.0, c.x)) * (1.0 - 0.10 * step(0.7, fract((c.y + abs(c.x) * 1.4) * 16.0)));
		return mix(col, fe, 1.0 - smoothstep(-px, px, d));
	}
	// carreaux de faience
	vec2 f = abs(fract(u / 0.20) - 0.5) * 0.20;
	vec2 t = floor(u / 0.20);
	vec3 col = mix(a, b, step(0.5, mod(t.x + t.y, 2.0)));
	col = mix(col, m, (1.0 - smoothstep(-px, px, etoile((fract(u / 0.20) - 0.5) * 0.20, 0.038))) * step(0.72, hash(t)));
	return mix(vec3(0.97, 0.96, 0.95) * 0.90, col, smoothstep(0.002, 0.005 + px, 0.10 - max(f.x, f.y)));
}

vec3 sol(vec2 u, float px) {
	vec3 a = bois_a.rgb;
	vec3 b = bois_b.rgb;
	if (genre == 0) {                      // lames de parquet
		float lame = 0.34;
		float x = u.x / lame;
		float id = floor(x);
		float z = (u.y + hash(vec2(id, 3.0)) * 1.7) / 1.5;
		float t = hash(vec2(id, floor(z)));
		vec3 col = mix(a, b, t * 0.55 + 0.10) * (1.0 + sin((u.x * 34.0 + sin(u.y * 3.0 + t * 9.0) * 1.4) + t * 20.0) * 0.022);
		float joint = min(min(fract(x), 1.0 - fract(x)) * lame, min(fract(z), 1.0 - fract(z)) * 1.5);
		col *= mix(0.72, 1.0, smoothstep(0.002, 0.010 + px, joint));
		return col * (1.0 + 0.06 * smoothstep(0.05, 0.012, joint));
	}
	if (genre == 1 || genre == 2) {        // damier, carrelage
		float p = genre == 1 ? 0.50 : 0.36;
		vec2 t = floor(u / p);
		vec2 f = abs(fract(u / p) - 0.5) * p;
		float d = p * 0.5 - max(f.x, f.y);
		vec3 col = genre == 1 ? mix(a, b, step(0.5, mod(t.x + t.y, 2.0))) : mix(a, b, hash(t) * 0.35);
		return mix(genre == 1 ? col * 0.90 : b, col * (0.98 + 0.03 * hash(t + 2.0)), smoothstep(0.003, 0.008 + px, d));
	}
	if (genre == 3) {                      // chevrons
		float w = 0.46;
		float s = floor(u.x / w);
		float k = fract(u.x / w);
		float y = u.y + (mod(s, 2.0) < 0.5 ? k : 1.0 - k) * w;
		float r = y / 0.15;
		float j = min(fract(r), 1.0 - fract(r)) * 0.15 * 0.7;
		j = min(j, min(k, 1.0 - k) * w);
		return mix(a, b, hash(vec2(s, floor(r)))) * mix(0.74, 1.0, smoothstep(0.002, 0.008 + px, j));
	}
	if (genre == 4) {                      // dalles de pierre inegales
		vec2 g = u / 0.62;
		g.x += mod(floor(g.y), 2.0) * 0.37;
		vec2 t = floor(g);
		vec2 f = fract(g);
		float cut = 0.36 + 0.28 * hash(t);
		float d = min(min(f.y, 1.0 - f.y), f.x < cut ? min(f.x, cut - f.x) : min(f.x - cut, 1.0 - f.x)) * 0.62;
		vec3 col = mix(a, b, hash(t + step(cut, f.x) * 5.0) * 0.8);
		return mix(b * 0.72, col, smoothstep(0.006, 0.016 + px, d));
	}
	if (genre == 5) {                      // moquette etoilee
		vec2 id;
		vec2 c = quinconce(u, vec2(0.62, 0.52), id);
		vec3 col = a * (0.97 + 0.06 * hash(floor(u * 90.0)));
		return mix(col, b, (1.0 - smoothstep(-px, px, etoile(c, 0.075))) * 0.85);
	}
	if (genre == 6) {                      // tatamis
		vec2 g = u / vec2(1.30, 0.65);
		vec2 t = floor(g);
		vec2 f = fract(g);
		float d = min(min(f.y, 1.0 - f.y) * 0.65, min(f.x, 1.0 - f.x) * 1.30);
		vec3 col = a * (0.96 + 0.05 * sin(u.y * 260.0) * (1.0 - smoothstep(0.002, 0.012, px)) + 0.03 * hash(t));
		return mix(b, col, smoothstep(0.022, 0.026 + px, min(f.y, 1.0 - f.y) * 0.65)) * mix(0.80, 1.0, smoothstep(0.002, 0.008 + px, d));
	}
	// tomettes hexagonales
	vec2 s = vec2(1.0, 1.7320508) * 0.26;
	vec2 g1 = mod(u, s) - s * 0.5;
	vec2 g2 = mod(u - s * 0.5, s) - s * 0.5;
	vec2 g = dot(g1, g1) < dot(g2, g2) ? g1 : g2;
	vec2 id = u - g;
	vec2 q = abs(g);
	float d = 0.13 - max(q.x, dot(q, vec2(0.5, 0.8660254)));
	return mix(b * 0.80, mix(a, b, hash(floor(id * 40.0 + 0.5)) * 0.55), smoothstep(0.002, 0.007 + px, d));
}

void vertex() {
	uvm = UV;
}

void fragment() {
	vec3 col;
	float px = length(fwidth(uvm));
	if (plancher) {
		col = sol(uvm, px);
	} else {
		if (uvm.y < lambris) {
			float x = uvm.x / 0.23;
			float j = min(fract(x), 1.0 - fract(x)) * 0.23;
			col = mix(bois_a.rgb, vec3(1.0, 0.95, 0.88), 0.62) * (0.96 + 0.05 * hash(vec2(floor(x), 1.0)));
			col *= mix(0.80, 1.0, smoothstep(0.002, 0.010 + px, j));
		} else {
			if (dessin_on > 0.5) {
				vec4 d = dessin_net(dessin, vec2(uvm.x, -uvm.y) / 0.46, 1.0);
				col = mix(couleur_a.rgb, d.rgb, d.a);
			} else {
				col = mur(uvm, px);
			}
		}
		// assombrit doucement vers le plafond et le sol
		col *= mix(0.84, 1.0, smoothstep(0.0, 0.22, uvm.y)) * mix(1.0, 0.86, smoothstep(1.9, 2.7, uvm.y));
	}
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = col * hemi(wn) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.30), LIGHT_IS_DIRECTIONAL);
}
