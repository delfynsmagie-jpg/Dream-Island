shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Pluie, neige, feuilles et petales : une seule brassee de petits quadrilateres qui tournent en boucle
// autour de la camera. Tout le mouvement est calcule ici, le processeur n'a rien a faire.
uniform vec3 centre = vec3(0.0);
uniform vec3 boite = vec3(17.0, 11.0, 17.0);
uniform vec3 chute = vec3(1.2, -15.0, 0.4);
uniform vec2 taille = vec2(0.011, 0.42);
uniform float genre = 0.0;          // 0 pluie, 1 neige, 2 feuilles
uniform float force = 1.0;          // part des quadrilateres visibles
uniform vec4 teinte : source_color = vec4(0.80, 0.88, 1.0, 0.55);
uniform vec4 teinte_b : source_color = vec4(1.0, 1.0, 1.0, 0.9);
varying vec4 col;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 v = chute * (0.82 + 0.36 * r.w);
	vec3 p = r.xyz * boite + v * TIME;
	if (genre > 0.5) {
		p.x += sin(TIME * (0.7 + r.w) + r.z * 41.0) * 0.45;
		p.z += cos(TIME * (0.6 + r.x) + r.y * 37.0) * 0.40;
	}
	p = mod(p - centre, boite) - boite * 0.5 + centre;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 to = eye - p;
	float d = length(to);
	vec3 up = genre < 0.5 ? -normalize(v) : INV_VIEW_MATRIX[1].xyz;
	vec3 right = normalize(cross(up, to));
	vec2 s = taille * (genre < 0.5 ? 1.0 : 0.65 + 0.7 * r.y);
	if (genre > 1.5) {
		float a = TIME * (1.2 + r.x * 2.0) + r.y * 6.28;
		vec3 u2 = up * cos(a) + right * sin(a);
		right = (right * cos(a) - up * sin(a)) * (0.35 + 0.65 * abs(sin(TIME * (1.6 + r.z) + r.x * 9.0)));
		up = u2;
	}
	float on = step(r.w * 0.999 + 0.0005, force) * step(p.y, eye.y + 9.0);
	VERTEX = p + (right * VERTEX.x * s.x + up * VERTEX.y * s.y) * on;
	col = genre > 1.5 ? mix(teinte, teinte_b, step(0.5, fract(r.x * 7.0))) : mix(teinte, teinte_b, r.x * 0.5);
	col.a *= smoothstep(0.9, 2.6, d) * smoothstep(boite.x * 0.5, boite.x * 0.36, d);
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a;
	if (genre < 0.5) {
		a = (1.0 - abs(q.x)) * smoothstep(1.0, 0.3, abs(q.y));
	} else if (genre < 1.5) {
		a = smoothstep(1.0, 0.45, length(q));
	} else {
		a = smoothstep(0.05, -0.05, abs(q.x) - (1.0 - q.y * q.y) * 0.62);
	}
	ALBEDO = col.rgb;
	ALPHA = col.a * a;
}
