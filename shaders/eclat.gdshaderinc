// De petites formes qui volent : une par exemplaire, toutes deplacees ici, sans rien calculer sur le telephone.
// INSTANCE_CUSTOM : depart (0 a 1), puis trois hasards.
uniform sampler2D formes : filter_linear_mipmap, repeat_disable;
uniform vec4 teinte_a : source_color = vec4(1.0, 0.88, 0.55, 1.0);
uniform vec4 teinte_b : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int mouvement = 3;                 // 0 ronde, 1 monte, 2 tombe, 3 scintille, 4 gerbe, 5 flane, 6 spirale
uniform vec2 cases = vec2(0.0, 0.0);       // une forme, ou deux en alternance
uniform vec3 place = vec3(0.5, 0.5, 0.5);  // rayon, hauteur, epaisseur
uniform float taille = 0.1;
uniform float vite = 0.4;
uniform float tourne = 0.0;                // la forme pivote sur elle-meme
uniform float halo = 0.7;
uniform float force = 1.0;
varying vec4 v_col;
varying vec2 v_uv;
varying float v_k;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float t = TIME * vite;
	float a = r.x * TAU;
	vec3 c = vec3(0.0);
	float k = 1.0;
	float s = 0.65 + 0.7 * r.z;
	if (mouvement == 0) {
		a += t * (0.8 + 0.4 * r.y) * (r.w > 0.5 ? 1.0 : 1.0);
		float R = place.x * (0.86 + 0.28 * r.y);
		c = vec3(cos(a) * R, place.y * (r.z - 0.5) + sin(t * 1.7 + r.w * TAU) * place.z * 0.25, sin(a) * R);
		k = 0.72 + 0.28 * sin(TIME * 3.0 + r.w * TAU);
	} else if (mouvement == 1 || mouvement == 2) {
		float q = fract(t * (0.7 + 0.6 * r.y) + r.x);
		float R = place.x * sqrt(r.w) * (mouvement == 1 ? 1.0 - 0.35 * q : 1.0);
		float b = r.z * TAU + q * (mouvement == 1 ? 1.6 : 0.8);
		c = vec3(cos(b) * R + sin(q * 9.0 + r.y * TAU) * place.z * 0.10, (mouvement == 1 ? q : 1.0 - q) * place.y, sin(b) * R + cos(q * 7.0 + r.w * TAU) * place.z * 0.10);
		k = smoothstep(0.0, 0.16, q) * smoothstep(1.0, 0.66, q);
		s *= mouvement == 1 ? 1.0 - 0.35 * q : 1.0;
	} else if (mouvement == 3) {
		float b = r.z * TAU;
		float h = r.y * 2.0 - 1.0;
		c = vec3(cos(b) * place.x * sqrt(1.0 - h * h * 0.6) * (0.55 + 0.45 * r.w), h * place.y * 0.5, sin(b) * place.x * sqrt(1.0 - h * h * 0.6) * (0.55 + 0.45 * r.w));
		k = pow(max(0.0, sin(t * TAU * (0.6 + 0.5 * r.w) + a)), 3.0);
		s *= 0.4 + 0.6 * k;
	} else if (mouvement == 4) {
		float q = fract(t * (0.8 + 0.4 * r.y) + r.x);
		float b = r.z * TAU;
		float R = place.x * (0.45 + 0.55 * r.w);
		c = vec3(cos(b) * R * q, place.y * (2.6 * q - 2.9 * q * q), sin(b) * R * q);
		k = smoothstep(0.0, 0.08, q) * smoothstep(1.0, 0.72, q);
	} else if (mouvement == 5) {
		float R = place.x * (0.45 + 0.55 * r.y);
		c = vec3(cos(a + t * (0.5 + 0.4 * r.z)) * R + sin(t * 1.9 + r.w * TAU) * place.z * 0.30, place.y * (r.z - 0.5) + sin(t * 1.3 + r.y * TAU) * place.z * 0.30, sin(a + t * (0.5 + 0.4 * r.z)) * R + cos(t * 1.6 + r.x * TAU) * place.z * 0.30);
		k = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TIME * (1.4 + r.w) + r.x * 40.0), 1.5);
	} else {
		float q = fract(t * 0.8 + r.x);
		float b = (r.w > 0.5 ? PI : 0.0) + q * TAU * 1.4;
		float R = place.x * (1.0 - 0.30 * q);
		c = vec3(cos(b) * R, q * place.y, sin(b) * R);
		k = smoothstep(0.0, 0.12, q) * smoothstep(1.0, 0.70, q);
	}
	float g = length(MODEL_MATRIX[0].xyz);
	float w = tourne * (TIME * (r.y > 0.5 ? 1.0 : -1.0) * (0.5 + r.w) + r.z * TAU);
	float bat = cases.x == 12.0 ? 0.35 + 0.65 * abs(sin(TIME * 9.0 + r.x * 30.0)) : 1.0;      // les papillons battent des ailes
	vec2 v = VERTEX.xy * vec2(bat, 1.0);
	v = vec2(v.x * cos(w) - v.y * sin(w), v.x * sin(w) + v.y * cos(w));
	vec4 p = MODELVIEW_MATRIX * vec4(c, 1.0);
	p.xy += v * taille * s * g;
	POSITION = PROJECTION_MATRIX * p;
	float n = r.y > 0.5 ? cases.y : cases.x;
	v_uv = (vec2(mod(n, 4.0), floor(n * 0.25)) + UV) * 0.25;
	v_col = mix(teinte_a, teinte_b, r.z);
	v_k = k * force;
}
