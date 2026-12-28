shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;
// La mer de nuages : de gros moutons qui defilent sans se presser, eclaires de cote, et l'horizon qui les avale.
global uniform float night;
uniform sampler2D carte : filter_linear, repeat_disable, hint_default_white;       // la meme que la mer : R = profondeur, G = distance au bord
uniform sampler2D matiere : filter_linear_mipmap, repeat_enable;
uniform vec4 ciel_h : source_color = vec4(1.0, 0.88, 0.86, 1.0);
uniform vec4 ciel_z : source_color = vec4(0.62, 0.70, 1.0, 1.0);
uniform vec4 soleil : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec3 soleil_dir = vec3(0.3, 0.7, 0.3);
uniform vec4 lumiere : source_color = vec4(1.0);
varying vec3 wp;

float boules(vec2 p) {
	float a = texture(matiere, p * 0.0215 + vec2(TIME * 0.0011, TIME * 0.0006)).r;
	float b = texture(matiere, p.yx * 0.0570 + vec2(-TIME * 0.0016, TIME * 0.0012)).r;
	return a * 0.68 + b * 0.32;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loin = smoothstep(30.0, 78.0, max(abs(wp.x), abs(wp.z)));
	VERTEX.y += (sin(wp.x * 0.11 + TIME * 0.22) + sin(wp.z * 0.13 - TIME * 0.18)) * 0.16 * (1.0 + loin * 2.0) - 0.10;
}

void fragment() {
	float h = boules(wp.xz);
	float e = 0.55;
	vec2 g = vec2(boules(wp.xz + vec2(e, 0.0)) - h, boules(wp.xz + vec2(0.0, e)) - h) * 5.2;
	vec3 n = normalize(vec3(-g.x, 0.62, -g.y));
	float jour = clamp(dot(n, normalize(vec3(soleil_dir.x, max(soleil_dir.y, 0.35), soleil_dir.z))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 creux = vec3(0.665, 0.645, 0.965);
	vec3 mi = vec3(1.0, 0.835, 0.895);
	vec3 clair = vec3(1.0, 0.985, 0.970);
	float t = jour * 0.62 + h * 0.52;
	vec3 col = mix(creux, mi, smoothstep(0.24, 0.62, t));
	col = mix(col, clair, smoothstep(0.58, 0.92, t));
	vec2 uv = wp.xz / 160.0 + 0.5;
	float pres = texture(carte, uv).g * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	col = mix(col, clair, smoothstep(0.5, 0.0, pres) * 0.45);
	// la nuit : un bleu profond, des crêtes nacrées, et quelques étoiles qui s'y sont prises
	vec3 nuit = mix(vec3(0.165, 0.145, 0.420), vec3(0.355, 0.300, 0.690), smoothstep(0.26, 0.68, t));
	nuit = mix(nuit, vec3(0.690, 0.670, 0.990), smoothstep(0.60, 0.98, t));
	nuit = mix(nuit, vec3(0.700, 0.680, 1.000), smoothstep(0.5, 0.0, pres) * 0.45);
	vec2 q = wp.xz * 0.62 + vec2(TIME * 0.010, 0.0);
	vec2 c = floor(q);
	float hasard = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
	vec2 o = vec2(fract(hasard * 17.3), fract(hasard * 53.9)) * 0.6 + 0.2;
	float eclat = smoothstep(0.075, 0.0, length(fract(q) - o)) * step(0.80, hasard) * (0.55 + 0.45 * sin(TIME * (1.0 + hasard * 2.0) + hasard * 40.0));
	nuit += vec3(1.0, 0.95, 0.80) * eclat * 0.75;
	col = mix(col * lumiere.rgb, nuit, night);
	float d = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	col = mix(col, ciel_h.rgb, smoothstep(45.0, 190.0, d) * 0.92);
	ALBEDO = col;
}
