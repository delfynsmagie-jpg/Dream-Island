// Eclairage doux commun a tout le jeu : lumiere enveloppante, ombres colorees, lisere de lumiere.
global uniform vec4 amb_sky : source_color;
global uniform vec4 amb_ground : source_color;
global uniform vec4 rim_tint : source_color;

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

// Le moteur mobile attend des couleurs sRGB dans ALBEDO : aucune conversion ici.
// Bord net et lisse pour un masque continu (0 = limite).
float mask_edge(float v) {
	float w = max(fwidth(v), 0.0001);
	return smoothstep(-w, w, v);
}
