// Eclairage doux commun a tout le jeu : lumiere enveloppante, ombres colorees, lisere de lumiere.
global uniform vec4 amb_sky : source_color;
global uniform vec4 amb_ground : source_color;
global uniform vec4 rim_tint : source_color;
global uniform float plein_soleil;

vec3 hemi(vec3 world_n) {
	return mix(amb_ground.rgb, amb_sky.rgb, world_n.y * 0.5 + 0.5);
}

// Diffuse enveloppante : le passage ombre/lumiere reste tendre, comme sur un jouet mat.
float wrap_diffuse(float ndl, float w) {
	float d = clamp((ndl + w) / (1.0 + w), 0.0, 1.0);
	return mix(d, d * d * (3.0 - 2.0 * d), 0.6);
}

vec3 soft_diffuse(vec3 n, vec3 l, float att, bool directional, vec3 col, float w) {
	float ndl = dot(n, l);
	float d = wrap_diffuse(ndl, w);
	// Sur les formes rondes, la carte d'ombre dessine un peigne a la limite du jour : on ne l'ecoute que face au soleil.
	// Le sol, lui, est plat (w faible) : il garde ses ombres meme quand le soleil est bas.
	float rond = step(0.2, w);
	float sh = directional ? mix(1.0, att, smoothstep(mix(-0.30, 0.15, rond), mix(0.12, 0.55, rond), ndl)) : att;
	return col * (d * sh / PI);
}

// Épaule douce : en plein soleil, le sable et les objets clairs gardent leur couleur et leur relief au lieu de virer au blanc.
// Quand le soleil fait des ombres, le moteur mobile additionne sa lumière par-dessus l'image déjà posée par EMISSION, en valeurs
// d'écran ; sans ombres, il additionne avant la conversion, et l'image serait plus sombre. On calcule donc le total voulu
// (« r », en valeurs d'écran, tassé au-dessus de 0,72), puis la lumière qui y mène dans les deux cas : « Ombres : non » donne
// la même image, les ombres en moins. Une racine carrée suffit pour passer aux valeurs d'écran.
vec3 epaule(vec3 albedo, vec3 direct, bool directional) {
	if (!directional) {
		// une lampe ou un feu tout proche : meme idee, plus simple
		vec3 eclat = albedo * direct;
		return direct / (1.0 + 0.55 * max(eclat.r, max(eclat.g, eclat.b)));
	}
	vec3 base = sqrt(albedo) * amb_sky.rgb * 0.675;
	vec3 c = base + sqrt(albedo * direct);
	float m = max(c.r, max(c.g, c.b));
	vec3 r = c;
	if (m > 0.72) {
		// un blanc reste blanc (chaque teinte se tasse seule), une couleur garde sa nuance (les trois se tassent ensemble)
		float couleur = smoothstep(0.05, 0.24, (m - min(c.r, min(c.g, c.b))) / m);
		vec3 pc = mix(c, 0.72 + 0.24 * (1.0 - exp((0.72 - c) / 0.24)), step(0.72, c));
		vec3 sc = c * (0.72 + 0.24 * (1.0 - exp((0.72 - m) / 0.24))) / m;
		r = mix(pc, sc, 0.10 + 0.70 * couleur);
	} else if (plein_soleil > 0.5) {
		return direct;
	}
	vec3 sous = max(albedo, vec3(0.002));
	if (plein_soleil > 0.5) {
		vec3 plus = max(r - base, vec3(0.0));
		return plus * plus / sous;
	}
	return max(r * r - base * base, vec3(0.0)) / sous;
}

// Le moteur mobile attend des couleurs sRGB dans ALBEDO : aucune conversion ici.
// Bord net et lisse pour un masque continu (0 = limite).
float mask_edge(float v) {
	float w = max(fwidth(v), 0.0001);
	return smoothstep(-w, w, v);
}
