// Dessins du joueur, seize cases sur seize. De près, les cases voisines de même couleur se fondent : bords nets, coins
// adoucis. De loin, une image ordinaire, pour que rien ne scintille. Couleurs telles quelles (sRVB) ; alpha 0 : case vide.
float dessin_pareil(vec4 a, vec4 b) {
	return abs(a.a - b.a) < 0.5 && (a.a < 0.5 || dot(abs(a.rgb - b.rgb), vec3(1.0)) < 0.012) ? 1.0 : 0.0;
}

ivec2 dessin_case(ivec2 i, float repete) {
	return repete > 0.5 ? ivec2(i.x & 15, i.y & 15) : clamp(i, ivec2(0), ivec2(15));
}

vec4 dessin_net(sampler2D t, vec2 uv, float repete) {
	vec2 p = uv * 16.0 - 0.5;
	vec2 b = floor(p);
	vec2 f = p - b;
	ivec2 i = ivec2(b);
	vec4 c00 = texelFetch(t, dessin_case(i, repete), 0);
	vec4 c10 = texelFetch(t, dessin_case(i + ivec2(1, 0), repete), 0);
	vec4 c01 = texelFetch(t, dessin_case(i + ivec2(0, 1), repete), 0);
	vec4 c11 = texelFetch(t, dessin_case(i + ivec2(1, 1), repete), 0);
	vec4 w = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);
	float ab = dessin_pareil(c00, c10);
	float ac = dessin_pareil(c00, c01);
	float ad = dessin_pareil(c00, c11);
	float bc = dessin_pareil(c10, c01);
	float bd = dessin_pareil(c10, c11);
	float cd = dessin_pareil(c01, c11);
	vec4 s = vec4(w.x + w.y * ab + w.z * ac + w.w * ad, w.y + w.x * ab + w.z * bc + w.w * bd, w.z + w.x * ac + w.y * bc + w.w * cd, w.w + w.x * ad + w.y * bd + w.z * cd);
	// la couleur la plus présente, puis la suivante : entre les deux, un bord lissé
	vec4 c1 = c00;
	float s1 = s.x;
	vec4 c2 = c10;
	float s2 = -1.0;
	if (s.y > s1 + 1e-5) { c2 = c1; s2 = s1; c1 = c10; s1 = s.y; } else if (ab < 0.5) { c2 = c10; s2 = s.y; }
	if (s.z > s1 + 1e-5) { c2 = c1; s2 = s1; c1 = c01; s1 = s.z; } else if (dessin_pareil(c1, c01) < 0.5 && s.z > s2) { c2 = c01; s2 = s.z; }
	if (s.w > s1 + 1e-5) { c2 = c1; s2 = s1; c1 = c11; s1 = s.w; } else if (dessin_pareil(c1, c11) < 0.5 && s.w > s2) { c2 = c11; s2 = s.w; }
	float px = max(length(dFdx(p)), length(dFdy(p)));
	vec4 net = c1;
	if (s2 >= 0.0) {
		net = mix(vec4(mix(c1.rgb, c2.rgb, 0.5 * step(0.5, c2.a) * step(0.5, c1.a)), mix(c1.a, c2.a, 0.5)), c1, clamp((s1 - s2) / max(px * 2.0, 0.02), 0.0, 1.0));
		net.rgb = c1.a < 0.5 ? c2.rgb : net.rgb;
	}
	vec4 loin = texture(t, uv);
	return mix(net, loin, clamp(px * 1.6 - 0.7, 0.0, 1.0));
}
