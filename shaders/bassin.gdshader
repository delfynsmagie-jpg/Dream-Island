shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;
// L'eau d'une piscine : claire, transparente, avec un filet de lumiere qui danse et un lisere au bord. UV : 0 a 1 d'un bord a l'autre.
global uniform float night;
uniform vec4 clair : source_color = vec4(0.62, 0.93, 0.98, 1.0);
uniform vec4 fond : source_color = vec4(0.25, 0.70, 0.92, 1.0);
uniform vec2 taille = vec2(6.2, 4.2);
uniform vec4 lumiere : source_color = vec4(1.0);
uniform vec3 onde = vec3(0.0, 0.0, -1.0);   // un grand plouf : ou (en metres, depuis le coin), et depuis combien de secondes
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float maille(vec2 p, float t) {
	// des cellules qui se deforment : le filet de soleil au fond de l'eau
	float m = 0.0;
	for (int i = 0; i < 3; i++) {
		p = p * 1.35 + vec2(sin(p.y * 1.7 + t * 0.9), cos(p.x * 1.5 - t * 0.7)) * 0.45;
		m += abs(sin(p.x) * cos(p.y));
	}
	return m / 3.0;
}

void fragment() {
	vec2 p = UV * taille;
	float t = TIME;
	float a = maille(p * 1.9, t), b = maille(p.yx * 2.3 + 4.0, -t * 0.8);
	float filet = smoothstep(0.20, 0.05, abs(a - b));
	vec2 bord = min(UV, 1.0 - UV) * taille;
	float rive = min(bord.x, bord.y);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = pow(1.0 - clamp(v.y, 0.0, 1.0), 3.0);
	vec3 col = mix(fond.rgb, clair.rgb, 0.45 + 0.35 * a) + vec3(0.75, 0.95, 0.90) * filet * 0.34 * (1.0 - night * 0.6);
	col = mix(col, vec3(0.93, 0.99, 1.0), smoothstep(0.09 + 0.03 * sin(p.x * 5.0 + p.y * 4.0 + t * 1.6), 0.02, rive) * 0.8);
	float w = 0.0;
	if (onde.z >= 0.0) {
		float d = length(p - onde.xy) - onde.z * 1.9;
		w = smoothstep(0.30, 0.0, abs(d)) * exp(-onde.z * 1.3) + smoothstep(0.22, 0.0, abs(d + 0.55)) * exp(-onde.z * 1.5) * 0.7;
		col = mix(col, vec3(1.0), clamp(w, 0.0, 1.0) * 0.75);
	}
	ALBEDO = col * lumiere.rgb * mix(1.0, 0.62, night);
	ALPHA = clamp(0.52 + 0.30 * fres + filet * 0.10 + w * 0.4, 0.0, 0.95);
}
