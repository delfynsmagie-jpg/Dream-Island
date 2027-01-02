shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Sol de l'ile : herbe, sable, chemins et roche, avec des bords nets a toute distance.
uniform sampler2D zones : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D chemins : filter_linear, repeat_disable, hint_default_black;   // R = trace, G = numero de style
uniform sampler2DArray motifs : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform float peint = 0.0;
uniform sampler2D retouches : filter_linear, repeat_disable, hint_default_black;  // falaises et rivieres du joueur : R = remodele, G = sable, B = sans chemin d'origine
uniform float retouche = 0.0;
uniform float taille_ile = 160.0;            // cote du terrain, en metres ; deux points par metre
uniform sampler2D taches : filter_linear, repeat_disable, hint_default_white;     // ombres douces au pied des choses, sans ombres portees
uniform float taches_force = 0.0;
uniform vec4 parti_a = vec4(0.0);            // deux batiments qui s'effacent devant la camera (voir Degage) : centre et demi-cotes…
uniform vec3 parti_a_k = vec3(1.0, 0.0, 0.0);      // … cosinus, sinus, et combien il est parti
uniform vec4 parti_b = vec4(0.0);
uniform vec3 parti_b_k = vec3(1.0, 0.0, 0.0);
uniform sampler2D roche : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;    // R = clair, G = creux, B = mousse, A = relief
uniform vec4 herbe_a : source_color = vec4(0.30, 0.56, 0.31, 1.0);
uniform vec4 herbe_b : source_color = vec4(0.50, 0.72, 0.36, 1.0);
uniform vec4 sable_a : source_color = vec4(0.88, 0.78, 0.60, 1.0);
uniform vec4 sable_b : source_color = vec4(0.73, 0.61, 0.46, 1.0);
uniform vec4 terre : source_color = vec4(0.80, 0.65, 0.47, 1.0);
uniform vec4 roche_a : source_color = vec4(0.40, 0.36, 0.48, 1.0);
uniform vec4 roche_b : source_color = vec4(0.88, 0.81, 0.82, 1.0);
global uniform float night;
global uniform vec4 teinte_herbe : source_color;
global uniform float neige;

varying vec3 wp;
varying vec3 wn;
// sol remodele (scripts/world/relief.gd) : COLOR.r = 0 sur une paroi ; UV2 = eau toute proche au sol, metres sous la levre et au-dessus du pied sur une paroi

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

float sans_lui(vec2 p, vec4 ou, vec3 k) {
	// la tache au pied d'un batiment s'en va avec lui : sans lui, elle ferait un cadre noir dans l'herbe
	vec2 q = p - ou.xy;
	q = abs(vec2(q.x * k.x - q.y * k.y, q.x * k.y + q.y * k.x)) - ou.zw;
	return k.z * (1.0 - smoothstep(0.15, 0.85, max(q.x, q.y)));
}

void fragment() {
	vec4 z = texture(zones, UV);
	float raide = 0.28;                 // part de la pente dans l'apparition de la roche
	float mur = 0.0;                    // 1 sur une falaise du joueur
	if (retouche > 0.5) {
		mur = step(COLOR.r, 0.5);
		vec3 m = texture(retouches, ((wp.xz + taille_ile * 0.5) * 2.0 + 0.5) / (taille_ile * 2.0 + 1.0)).rgb;
		m = mix(m, vec3(1.0, 0.0, 1.0), mur);
		z.r = mix(z.r, UV2.x * 2.4 * (1.0 - mur) * smoothstep(0.50, 0.70, wn.y), m.r);      // pas de sable sur une pente raide : la roche y vient
		z.g = mix(z.g, 0.0, m.b);
		z.b = mix(z.b, 0.26, m.r);
		raide = mix(raide, 1.25, m.r);
	}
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
	if (peint > 0.5 && mur < 0.5) {
		vec2 g = (wp.xz + taille_ile * 0.5) * 2.0 + 0.5;
		vec2 e = vec2(0.5, -0.5);
		float tr = (texture(chemins, (g + e.xx) / (taille_ile * 2.0 + 1.0)).r + texture(chemins, (g + e.xy) / (taille_ile * 2.0 + 1.0)).r + texture(chemins, (g + e.yx) / (taille_ile * 2.0 + 1.0)).r + texture(chemins, (g + e.yy) / (taille_ile * 2.0 + 1.0)).r) * 0.25 + edge * 0.45;
		float tw = max(fwidth(tr), 0.006);
		float sur = smoothstep(0.42 - tw, 0.42 + tw, tr);
		if (tr > 0.25) {
			int st = int(texelFetch(chemins, ivec2(g), 0).g * 255.0 / 8.0 + 0.5) - 1;
			vec3 pose = st == 15 ? herbe : texture(motifs, vec3(wp.xz * 0.5, float(max(st, 0)))).rgb * (0.94 + (big - 0.5) * 0.30);
			float bord = smoothstep(0.42, 0.52, tr);
			if (st != 15) {
				col = mix(col, herbe_a.rgb * 0.80, smoothstep(0.30, 0.41, tr) * (1.0 - sur) * 0.65);
				pose *= mix(0.82, 1.0, bord);
			}
			col = mix(col, pose, sur);
			trace = max(trace, st != 15 ? (st >= 8 ? sur * 1.6 : sur) : 0.0);      // en ville, les rues sont deneigees
		}
	}

	// roche des falaises : pierres empilees, projetees de face, avec une frange d'herbe qui deborde en haut
	float steep = 1.0 - clamp(wn.y, 0.0, 1.0);
	float rf = z.b + (steep - 0.30) * raide;
	if (mur > 0.5) {
		rf = 0.38 + min(UV2.x * 0.85, UV2.y * 1.5);      // l'herbe deborde de la levre et remonte un peu au pied
	}
	float rock = 0.0;
	float lisiere = 0.0;                // bande d'herbe au bord des falaises : trop en pente pour la neige, le givre la couvre
	if (rf > 0.30) {
		// quatre directions de projection (tous les 45 degres) : la pierre n'est ni etiree ni vue en double dans les courbes.
		// Un dessin pour les faces droites, un pour les biais : chacun ne change d'axe que la ou il est invisible, sans couture.
		float tour = mod(atan(wn.x, wn.z) * 1.2732395 + 8.0, 4.0);   // en huitiemes de tour, 0 : face vers z, 2 : face vers x
		vec2 droit = tour < 1.0 || tour >= 3.0 ? vec2(wp.x, -wp.y) : vec2(wp.z + 2.3, -wp.y);
		vec2 biais = tour < 2.0 ? vec2((wp.x - wp.z) * 0.7071 + 4.1, -wp.y) : vec2((wp.x + wp.z) * 0.7071 + 6.7, -wp.y);
		float kx = smoothstep(0.44, 0.56, 1.0 - abs(mod(tour, 2.0) - 1.0));
		vec4 rk = mix(texture(roche, droit * 0.205), texture(roche, biais * 0.205), kx);
		float frange = mix(texture(detail, droit * vec2(0.34, -0.03)).a, texture(detail, biais * vec2(0.34, -0.03)).a, kx);
		float seuil = 0.5 + (frange - 0.5) * mix(0.20, 0.26, mur) + (rk.a - 0.55) * 0.10;
		float rw = max(fwidth(rf), 0.012);
		rock = smoothstep(seuil - rw, seuil + rw, rf);
		vec3 rcol = mix(roche_a.rgb, roche_b.rgb, clamp(rk.r + (big - 0.5) * 0.22, 0.0, 1.0));
		rcol *= 1.0 - rk.g * 0.50;
		vec3 mousse = mix(herbe_a.rgb, herbe_b.rgb, 0.25 + rk.r * 0.5) * teinte_herbe.rgb;
		mousse = mix(mousse, vec3(0.86, 0.91, 1.0), neige * 0.85);      // en hiver, le givre prend la place de la mousse
		rcol = mix(rcol, mousse * (0.72 + rk.r * 0.4), rk.b * smoothstep(0.35, 0.65, big) * 0.80 * (1.0 - neige * 0.72));
		// pied et sommet : l'herbe mord sur la pierre, l'ombre se pose dessous
		float bord = smoothstep(seuil + 0.13, seuil, rf);
		rcol *= 1.0 - bord * 0.30;
		col = mix(col, herbe_a.rgb * teinte_herbe.rgb * 0.92, smoothstep(seuil - 0.10, seuil, rf) * (1.0 - rock) * 0.55);
		col = mix(col, rcol, rock);
		lisiere = smoothstep(seuil - 0.20, seuil - 0.04, rf) * (1.0 - rock);
	}

	// neige : epaisse sur l'herbe, legere sur les chemins et le sable, absente pres de l'eau
	if (neige > 0.01) {
		float tient = neige * mix(1.0, 0.46, trace) * mix(1.0, 0.62, sand) * smoothstep(0.55, 0.92, wn.y) * smoothstep(0.10, 0.45, wp.y);
		float n = fine * 0.55 + big * 0.35 + d1.a * 0.20;
		float m = max(smoothstep(1.02 - tient, 1.16 - tient, n + 0.28) * smoothstep(0.02, 0.18, tient), lisiere * neige * 0.92);      // rien sur les parois
		// de larges nappes bleutees et un grain fin : en plein soleil, la neige garde du relief au lieu d'etre toute blanche
		float nappe = clamp(0.62 + (big - 0.5) * 1.5 + (d1.r - 0.5) * 0.5 + (fine - 0.5) * 0.35, 0.0, 1.0);
		col = mix(col, mix(vec3(0.70, 0.78, 0.94), vec3(0.89, 0.93, 1.0), nappe), m);
	}

	if (taches_force > 0.0) {
		float t = texture(taches, wp.xz / taille_ile + 0.5).r;
		if (parti_a_k.z > 0.0) {
			t = mix(t, 1.0, max(sans_lui(wp.xz, parti_a, parti_a_k), sans_lui(wp.xz, parti_b, parti_b_k)));
		}
		col *= mix(vec3(1.0), mix(vec3(0.24, 0.30, 0.50), vec3(1.0), t), taches_force * (1.0 - night * 0.35));
	}

	// fond marin
	col = mix(col, vec3(0.24, 0.62, 0.66), smoothstep(-0.10, -2.2, wp.y) * 0.80);

	float ao = COLOR.a;
	col *= mix(vec3(0.62, 0.60, 0.80), vec3(1.0), ao);
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.70, 1.0, ao) * 0.66;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.12), LIGHT_IS_DIRECTIONAL);
}
