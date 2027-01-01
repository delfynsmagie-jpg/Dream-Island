shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, depth_draw_never, cull_back;
// Le sol autour d'une piece ou d'un terrain : herbe, paves, planches, sable, eau... Il s'efface doucement dans le fond, au loin.
// Un seul dessin par lieu, tout calcule a partir de la position : aucune image a charger, aucun raccord.
#include "res://shaders/soft_light.gdshaderinc"
global uniform float night;
uniform int motif = 0;              // 0 herbe, 1 paves, 2 planches, 3 sable, 4 eau, 5 terre, 6 asphalte, 7 neige, 8 lave, 9 nuage, 10 dalles, 11 etoiles, 12 balles
uniform vec4 teinte_a : source_color = vec4(0.56, 0.80, 0.48, 1.0);
uniform vec4 teinte_b : source_color = vec4(0.48, 0.73, 0.42, 1.0);
uniform vec4 teinte_c : source_color = vec4(0.92, 0.86, 0.74, 1.0);
uniform vec4 piece = vec4(2.75, 2.53, 1.95, 0.0);      // demi-axes et bord avant de la piece ; w = 1 : un terrain rectangulaire
uniform vec4 bande : source_color = vec4(0.80, 0.62, 0.42, 1.0);      // une bordure tout contre la piece : quai de bois, allee...
uniform float large = 0.0;          // sa largeur (0 : aucune) ; elle est en planches, ou en piste d'athletisme
uniform float piste = 0.0;          // 1 : couloirs de course et lignes blanches
uniform vec4 gazon : source_color = vec4(0.62, 0.84, 0.50, 1.0);      // plus loin que cette distance, le sol devient une pelouse
uniform float des = 0.0;
uniform float pres = 7.0;           // ou le sol commence a s'effacer, et ou il a fini
uniform float loin = 13.0;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
varying vec2 p;

float h(vec2 v) {
	return fract(sin(dot(v, vec2(41.3, 289.1))) * 45758.5453);
}

float boite(vec2 v, vec2 b, float r) {
	vec2 q = abs(v) - b + r;
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

float net(float d) {
	float w = max(fwidth(d), 0.004);
	return smoothstep(w, -w, d);
}

vec3 planches(vec2 v, vec3 a, vec3 b) {
	float k = v.x / 0.40;
	float i = floor(k);
	float j = (v.y + h(vec2(i, 3.0)) * 2.4) / 2.4;
	vec3 c = mix(a, b, h(vec2(i, floor(j))));
	float fente = min(abs(fract(k) - 0.5) - 0.5, 0.0) + 0.045;
	float bout = min(abs(fract(j) - 0.5) - 0.5, 0.0) + 0.008;
	c *= 0.95 + 0.10 * texture(bruit, vec2(v.x * 0.9, v.y * 0.06)).r;
	return c * (1.0 - 0.45 * max(smoothstep(0.0, 0.03, fente), smoothstep(0.0, 0.006, bout)));
}

float etoile(vec2 v, float r) {
	float a = atan(v.x, v.y);
	float k = cos(a * 5.0) * 0.5 + 0.5;
	return length(v) - r * mix(0.52, 1.0, k * k);
}

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float t = texture(bruit, p * 0.045).r;
	float u = texture(bruit, p * 0.23 + 0.31).r;
	vec3 col = teinte_a.rgb;
	float eclat = 0.0;
	// distance a la piece : une ellipse coupee devant, ou un rectangle
	float el = (length(p / piece.xy) - 1.0) * min(piece.x, piece.y);
	el = piece.w > 0.5 ? boite(p - vec2(0.0, (piece.z - piece.y) * 0.5), vec2(piece.x, (piece.z + piece.y) * 0.5), 0.3) : max(el, p.y - piece.z);
	if (motif == 1) {
		vec2 g = p * vec2(2.0, 2.3);
		g.x += 0.5 * step(0.5, fract(floor(g.y) * 0.5));
		vec2 id = floor(g);
		float r = h(id);
		float d = boite(fract(g) - 0.5, vec2(0.44, 0.43), 0.18);
		col = mix(teinte_c.rgb, mix(teinte_a.rgb, teinte_b.rgb, r) * (0.96 + 0.08 * u), net(d));
		col *= 1.0 - 0.10 * smoothstep(-0.10, 0.0, d);
	} else if (motif == 2) {
		col = planches(p, teinte_a.rgb, teinte_b.rgb);
	} else if (motif == 3) {
		col = mix(teinte_a.rgb, teinte_b.rgb, smoothstep(0.30, 0.70, t));
		col *= 0.985 + 0.03 * sin((p.y + t * 2.6 + p.x * 0.25) * 8.5);
	} else if (motif == 4) {
		vec2 v1 = p * 0.11 + vec2(TIME * 0.010, TIME * 0.006);
		vec2 v2 = p * 0.13 - vec2(TIME * 0.007, TIME * 0.011);
		float n = abs(texture(bruit, v1).r - texture(bruit, v2).r);
		col = mix(teinte_a.rgb, teinte_b.rgb, smoothstep(large, large + 5.0, el));
		col = mix(col, teinte_c.rgb, (1.0 - smoothstep(0.0, 0.055, n)) * 0.55);
		float bord = el - large - 0.10 - 0.10 * sin(TIME * 0.8 + p.x * 2.0) - (u - 0.5) * 0.35;
		col = mix(col, vec3(1.0), (1.0 - smoothstep(0.0, 0.12, abs(bord))) * 0.75);
	} else if (motif == 5) {
		float rang = 0.5 + 0.5 * sin(p.y * 7.4 + (u - 0.5) * 1.1);
		vec3 terre = mix(teinte_a.rgb, teinte_b.rgb, smoothstep(0.25, 0.75, rang)) * (0.92 + 0.16 * u);
		// les planches du potager : trois carres de chaque cote, l'herbe entre eux
		vec2 q = vec2(mod(abs(p.x) - piece.x - 0.55, 3.0) - 1.25, mod(p.y + 0.2, 2.6) - 1.3);
		float carre = boite(q, vec2(1.18, 1.0), 0.16) + (u - 0.5) * 0.06;
		float ici = step(piece.x + 0.5, abs(p.x));
		col = mix(teinte_c.rgb * (0.94 + 0.12 * t), terre, net(carre) * ici);
	} else if (motif == 6) {
		col = mix(teinte_a.rgb, teinte_b.rgb, u * 0.6 + 0.4 * h(floor(p * 34.0)));
		float ligne = abs(el - 1.35) - 0.05;
		float tiret = step(0.42, fract(atan(p.x, p.y) * 5.2));
		col = mix(col, teinte_c.rgb, net(ligne) * tiret);
	} else if (motif == 7) {
		col = mix(teinte_b.rgb, teinte_a.rgb, smoothstep(0.30, 0.66, t));
		vec2 id = floor(p * 9.0);
		float s = h(id);
		eclat = step(0.975, s) * (0.5 + 0.5 * sin(TIME * (1.0 + s * 2.0) + s * 90.0)) * (1.0 - smoothstep(0.10, 0.22, length(fract(p * 9.0) - 0.5))) * 0.8;
	} else if (motif == 8) {
		float c1 = abs(texture(bruit, p * 0.085 + 0.11).r - 0.5);
		float c2 = abs(texture(bruit, p * 0.16 - 0.27).r - 0.5);
		float fissure = min(c1, c2 * 1.4);
		col = mix(teinte_a.rgb, teinte_b.rgb, u) * (0.85 + 0.3 * t);
		float feu = 1.0 - smoothstep(0.012, 0.040, fissure);
		col = mix(col, teinte_c.rgb, feu);
		eclat = feu * (0.55 + 0.25 * sin(TIME * 1.3 + t * 9.0));
	} else if (motif == 9) {
		float n = smoothstep(0.28, 0.72, t * 0.65 + u * 0.35);
		col = mix(teinte_b.rgb, teinte_a.rgb, n);
	} else if (motif == 10) {
		vec2 g = p / 1.15;
		vec2 id = floor(g);
		float d = boite(fract(g) - 0.5, vec2(0.488), 0.03);
		float veine = 1.0 - smoothstep(0.0, 0.05, abs(texture(bruit, p * 0.10 + h(id) * 3.0).r - 0.5));
		vec3 pierre = mix(teinte_a.rgb, teinte_b.rgb, step(0.5, fract((id.x + id.y) * 0.5)));
		col = mix(teinte_c.rgb, mix(pierre, pierre * 0.90, veine * 0.6), net(d));
	} else if (motif == 11) {
		vec2 g = vec2(p.x + p.y, p.x - p.y) * 0.92;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		f = vec2(f.x + f.y, f.x - f.y) * 0.7071;
		float d = boite(fract(g) - 0.5, vec2(0.485), 0.02);
		float pair = step(0.5, fract((id.x + id.y) * 0.5));
		vec3 sol = teinte_a.rgb * (0.97 + 0.06 * u);
		sol = mix(sol, mix(teinte_b.rgb, teinte_c.rgb, pair), net(etoile(f, mix(0.17, 0.22, pair))));
		col = mix(mix(teinte_a.rgb, teinte_b.rgb, 0.45), sol, net(d));
	} else if (motif == 12) {
		// une piscine de balles : trois couches de ronds de couleur
		col = teinte_c.rgb * 0.55;
		for (int k = 0; k < 3; k++) {
			vec2 g = p * 1.55 + vec2(float(k) * 0.37, float(k) * 0.61);
			g.x += 0.5 * step(0.5, fract(floor(g.y) * 0.5));
			vec2 id = floor(g);
			float r = h(id + float(k) * 7.3);
			vec2 f = fract(g) - 0.5 + (vec2(h(id + 1.7), h(id + 4.9)) - 0.5) * 0.22;
			float d = length(f) - 0.40;
			vec3 c = r < 0.25 ? teinte_a.rgb : (r < 0.5 ? teinte_b.rgb : (r < 0.75 ? teinte_c.rgb : gazon.rgb));
			c *= 0.80 + 0.34 * clamp(dot(f, vec2(-0.5, -0.8)) + 0.5, 0.0, 1.0);
			col = mix(col, c, net(d) * step(0.28 * float(k), h(id * 1.3 + float(k)) + 0.0001));
		}
	} else {
		col = mix(teinte_a.rgb, teinte_b.rgb, smoothstep(0.34, 0.66, t)) * (0.95 + 0.10 * u);
		// quelques touches de fleurs et de trefle, tres legeres
		col = mix(col, teinte_c.rgb, step(0.985, h(floor(p * 7.0))) * (1.0 - smoothstep(0.16, 0.30, length(fract(p * 7.0) - 0.5))) * 0.8);
	}
	if (des > 0.0) {
		float bord = el - des;
		vec3 pre = mix(gazon.rgb, gazon.rgb * vec3(0.86, 0.90, 0.84), smoothstep(0.34, 0.66, t)) * (0.95 + 0.10 * u);
		col = mix(col, pre, net(-bord));
		col = mix(col, vec3(0.97, 0.94, 0.90), net(abs(bord) - 0.09));      // une bordure claire entre les deux
	}
	if (large > 0.0) {
		vec3 bois = planches(p, bande.rgb, bande.rgb * 0.90);
		if (piste > 0.5) {
			bois = bande.rgb * (0.95 + 0.09 * u + 0.03 * h(floor(p * 40.0)));
			float couloir = abs(fract(el / (large / 3.0) + 0.5) - 0.5) * (large / 3.0) - 0.035;
			bois = mix(bois, vec3(0.98, 0.95, 0.92), net(couloir));
		}
		float dedans = net(el - large);
		col = mix(col, bois, dedans);
		eclat *= 1.0 - dedans;
		col *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.22, el - large)) * (1.0 - dedans);      // l'ombre du quai sur l'eau
	}
	// la piece pose son ombre douce sur le sol
	col *= mix(0.60, 1.0, smoothstep(-0.1, 0.85, el));
	float fin = 1.0 - smoothstep(pres, loin, length(p * vec2(0.92, 1.0)) + (t - 0.5) * 3.0);
	ALPHA = fin;
	ALBEDO = col * (1.0 - eclat * 0.7);
	vec3 wn = vec3(0.0, 1.0, 0.0);
	EMISSION = col * hemi(wn) * 0.60 + teinte_c.rgb * eclat * mix(1.0, 1.25, night);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.05), LIGHT_IS_DIRECTIONAL);
}
