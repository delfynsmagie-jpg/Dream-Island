shader_type canvas_item;
// La fresque du vestibule, vue de près dans une fenêtre : mêmes couleurs que sur la paroi. Un morceau que l'on n'a pas
// encore retrouvé ne laisse qu'une trace effacée.
uniform sampler2D image : filter_linear_mipmap, repeat_disable;
uniform sampler2D roche : filter_linear_mipmap, repeat_enable;
uniform vec4 pierre : source_color = vec4(0.83, 0.76, 0.72, 1.0);
uniform vec4 creux : source_color = vec4(0.52, 0.43, 0.50, 1.0);
uniform vec4 trait_a : source_color = vec4(0.36, 0.17, 0.20, 1.0);
uniform vec4 aplat : source_color = vec4(0.31, 0.50, 0.66, 1.0);
uniform vec4 dorure : source_color = vec4(1.0, 0.78, 0.36, 1.0);
uniform float morceau_0 = 0.0;
uniform float morceau_1 = 0.0;
uniform float morceau_2 = 0.0;

void fragment() {
	vec4 r = texture(roche, UV * vec2(1.9, 1.0) + 0.13);
	vec4 p = texture(image, UV);
	float casse = (r.r - 0.5) * 0.07 + sin(UV.y * 17.0) * 0.008;
	float a = smoothstep(-0.003, 0.003, UV.x - 0.3385 + casse);
	float b = smoothstep(-0.003, 0.003, UV.x - 0.6640 + casse);
	float la = mix(mix(morceau_0, morceau_1, a), morceau_2, b);
	float tout = morceau_0 * morceau_1 * morceau_2;
	float fente = 1.0 - smoothstep(0.0, 0.005, min(abs(UV.x - 0.3385 + casse), abs(UV.x - 0.6640 + casse)));
	vec3 col = mix(creux.rgb, pierre.rgb, smoothstep(0.18, 0.80, r.r)) * (1.0 - 0.30 * r.g);
	float use = 0.70 + 0.30 * smoothstep(0.20, 0.62, r.r);
	float voir = mix(0.17, 1.0, la);
	col = mix(col, aplat.rgb * (0.72 + 0.5 * r.r), clamp(p.b, 0.0, 1.0) * 0.80 * use * voir);
	col = mix(col, trait_a.rgb, clamp(p.r, 0.0, 1.0) * use * voir);
	float vie = 0.90 + 0.10 * sin(TIME * 1.2 + UV.x * 6.0);
	col = mix(col, dorure.rgb * (0.82 + 0.35 * r.r) * mix(1.0, vie * 1.12, tout), clamp(p.g, 0.0, 1.0) * use * voir);
	col = mix(col * mix(0.78, 1.0, la), creux.rgb * 0.45, fente * 0.8 * (1.0 - tout));
	// coins arrondis, bords usés
	vec2 q = abs(UV - 0.5) * 2.0;
	float bord = 1.0 - pow(pow(q.x, 9.0) + pow(q.y, 6.0), 0.14) + 0.030 * (r.r - 0.5);
	COLOR = vec4(col * mix(0.70, 1.0, smoothstep(0.0, 0.05, bord)), smoothstep(0.0, 0.008, bord));
}
