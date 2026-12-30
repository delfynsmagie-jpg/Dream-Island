shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Les etoffes de la Galerie : le meme tissu que d'habitude, mais il s'y passe quelque chose.
// magie : 1 galaxie, 2 flammes, 3 cristal, 4 nacre, 5 aurore.
#include "res://shaders/soft_light.gdshaderinc"

uniform vec4 color_a : source_color = vec4(0.55, 0.65, 0.95, 1.0);
uniform vec4 color_b : source_color = vec4(1.0, 0.95, 0.85, 1.0);
uniform vec4 color_c : source_color = vec4(1.0, 0.98, 0.93, 1.0);
uniform vec4 color_d : source_color = vec4(0.35, 0.55, 0.30, 1.0);
uniform vec4 magie_a : source_color = vec4(0.55, 0.30, 0.95, 1.0);
uniform vec4 magie_b : source_color = vec4(0.25, 0.75, 1.0, 1.0);
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform int magie = 1;
uniform float battement = 0.0;             // les ailes : angle en radians
uniform float bat_vite = 3.0;
uniform float bat_axe = 0.0;               // de combien l'attache est loin du milieu du dos
uniform float force = 1.0;
varying vec3 v_obj;

void vertex() {
	if (battement > 0.0 && abs(VERTEX.x) > bat_axe) {
		float s = sign(VERTEX.x);
		float q = abs(VERTEX.x) - bat_axe;
		float a = battement * sin(TIME * bat_vite) * smoothstep(0.0, 0.06, q);
		float z = VERTEX.z + 0.12;
		VERTEX.x = s * (bat_axe + q * cos(a) + z * 0.0);
		VERTEX.z += -q * sin(a);
	}
	v_obj = VERTEX;
}

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float etoiles(vec2 p, float seuil) {
	vec2 c = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hasard(c);
	vec2 o = (vec2(hasard(c + 7.1), hasard(c + 3.7)) - 0.5) * 0.6;
	float d = length(f - o);
	return step(seuil, h) * smoothstep(0.16, 0.0, d) * (0.45 + 0.55 * sin(TIME * (1.5 + h * 3.0) + h * 60.0));
}

vec2 facette(vec2 p) {
	// un dallage irregulier : .x le numero de la facette, .y la distance a son arete
	vec2 c = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float h = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + vec2(hasard(c + g), hasard(c + g + 17.3)) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				h = hasard(c + g + 4.4);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(h, sqrt(d2) - sqrt(d1));
}

void fragment() {
	float ao = COLOR.a;
	float r = step(0.5, COLOR.r);
	float g = step(0.5, COLOR.g);
	float b = step(0.5, COLOR.b);
	float tissu = (1.0 - r) * (1.0 - g) * (1.0 - b);
	vec3 col = mix(mix(mix(color_a.rgb, color_b.rgb, r), color_c.rgb, g), color_d.rgb, b);
	vec3 brille = vec3(0.0);
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec2 p = v_obj.xy + v_obj.zx * vec2(0.55, 0.0);
	if (magie == 1) {
		vec2 q = p * 2.6 + VIEW.xy * 0.22;
		float n = texture(bruit, q * 0.55 + vec2(TIME * 0.012, -TIME * 0.008)).r;
		float m = texture(bruit, q * 1.10 - vec2(TIME * 0.016, 0.0) + n * 0.25).r;
		vec3 neb = color_a.rgb * 0.55 + magie_a.rgb * smoothstep(0.35, 0.85, n) * 0.95 + magie_b.rgb * smoothstep(0.45, 0.9, m) * 0.70;
		float e = etoiles(p * 34.0 + VIEW.xy * 2.0, 0.72) + etoiles(p * 19.0 + VIEW.xy * 1.1 + 5.0, 0.80) * 1.3;
		col = mix(col, neb, tissu);
		brille = tissu * (neb * 0.50 + vec3(e)) + (r * color_b.rgb + g * color_c.rgb) * 0.28;
	} else if (magie == 2) {
		float n = texture(bruit, vec2(p.x * 1.6 + v_obj.z * 0.8, p.y * 1.1 - TIME * 0.28)).r;
		float m = texture(bruit, vec2(p.x * 3.4 - TIME * 0.04, p.y * 2.2 - TIME * 0.55)).r;
		float bas = clamp((0.40 - v_obj.y) * 1.1, -0.24, 0.13);                  // la braise en haut, la flamme en bas
		float k = clamp(n * 0.75 + m * 0.55 - 0.40 + bas, 0.0, 1.0);
		vec3 feu = mix(color_a.rgb, magie_a.rgb, smoothstep(0.12, 0.45, k));
		feu = mix(feu, magie_b.rgb, smoothstep(0.42, 0.78, k));
		col = mix(col, feu, tissu + r * 0.30);
		brille = (tissu + r * 0.6) * feu * (0.16 + 0.44 * smoothstep(0.2, 0.7, k)) + g * color_c.rgb * 0.45;
	} else if (magie == 3) {
		vec2 q = facette((v_obj.xy + v_obj.zx * vec2(0.7, 0.35)) * 15.0);
		float h = q.x;
		float s = pow(max(0.0, sin(h * 60.0 + TIME * 0.9 + dot(VIEW, vec3(7.0, 5.0, 4.0)))), 18.0);
		float arete = smoothstep(0.075, 0.0, q.y);
		vec3 glace = mix(color_a.rgb * (0.80 + 0.36 * h), magie_a.rgb, f * 0.45 + h * 0.22);
		col = mix(col, glace, tissu);
		brille = (tissu + r * 0.35) * (magie_b.rgb * (pow(f, 1.6) * 0.60 + 0.08) + vec3(s) * 0.42 + vec3(arete) * 0.20) + g * magie_b.rgb * 0.35;
	} else if (magie == 4) {
		vec3 arc = 0.5 + 0.5 * cos(TAU * (f * 1.1 + p.y * 1.4 + TIME * 0.05) + vec3(0.0, 2.1, 4.2));
		col = mix(col, mix(col, arc, 0.42), tissu);
		brille = tissu * arc * pow(f, 1.3) * 0.55;
	} else {
		float n = texture(bruit, vec2(p.x * 1.2 + TIME * 0.03, p.y * 0.5)).r;
		float k = 0.5 + 0.5 * sin(p.x * 16.0 + n * 9.0 + TIME * 0.8);
		vec3 au = mix(magie_a.rgb, magie_b.rgb, k);
		col = mix(col, mix(color_a.rgb, au, 0.65), tissu);
		brille = tissu * au * (0.25 + 0.55 * k) + (r + g) * col * 0.25;
	}
	col *= mix(vec3(0.72, 0.66, 0.82), vec3(1.0), smoothstep(0.30, 0.95, ao));
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = col * hemi(wn) * mix(0.55, 1.0, ao) * 0.55 + (col * 0.6 + rim_tint.rgb * 0.25) * pow(f, 2.6) * 0.30 + brille * force;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34), LIGHT_IS_DIRECTIONAL);
}
