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
	float sh = directional ? mix(1.0, att, smoothstep(-0.30, 0.12, ndl)) : att;
	return col * (d * sh / PI);
}

// Épaule douce : en plein soleil, le sable et les objets clairs gardent leur couleur et leur relief au lieu de virer au blanc.
// Quand le soleil fait des ombres, le moteur mobile additionne sa lumière par-dessus l'image déjà posée par EMISSION (en valeurs
// d'écran). On estime ce total, on tasse ce qui dépasse 0,72, et on en déduit la lumière à ajouter. Une racine carrée suffit pour
// passer aux valeurs d'écran. Sans ombres (« plein_soleil » à 0), le moteur additionne avant la conversion : rien ne brûle.
vec3 epaule(vec3 albedo, vec3 direct, bool directional) {
	if (!directional || plein_soleil < 0.5) {
		return direct;
	}
	vec3 base = sqrt(albedo) * amb_sky.rgb * 0.675;
	vec3 c = base + sqrt(albedo * direct);
	float m = max(c.r, max(c.g, c.b));
	if (m <= 0.72) {
		return direct;
	}
	// un blanc reste blanc (chaque teinte se tasse seule), une couleur garde sa nuance (les trois se tassent ensemble)
	float couleur = smoothstep(0.05, 0.24, (m - min(c.r, min(c.g, c.b))) / m);
	vec3 pc = mix(c, 0.72 + 0.24 * (1.0 - exp((0.72 - c) / 0.24)), step(0.72, c));
	vec3 sc = c * (0.72 + 0.24 * (1.0 - exp((0.72 - m) / 0.24))) / m;
	vec3 plus = max(mix(pc, sc, 0.10 + 0.70 * couleur) - base, vec3(0.0));
	return plus * plus / max(albedo, vec3(0.002));
}

// Le moteur mobile attend des couleurs sRGB dans ALBEDO : aucune conversion ici.
// Bord net et lisse pour un masque continu (0 = limite).
float mask_edge(float v) {
	float w = max(fwidth(v), 0.0001);
	return smoothstep(-w, w, v);
}
