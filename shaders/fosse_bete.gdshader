shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Les betes de la grande fosse. Le phare du sous-marin les eclaire ; dans le noir, il ne reste que leurs taches.
// nage 1 : le corps ondule de cote ; 2 : de haut en bas (la baleine) ; 3 : les ailes battent ; 4 : une cloche qui respire, des bras qui trainent ;
// 5 : les bras devant (le calmar) ; 6 : les pattes (le crabe) ; 7 : la pieuvre
#include "res://shaders/soft_light.gdshaderinc"
uniform int nage = 0;
uniform float longueur = 4.0;
uniform float ampleur = 0.2;
uniform float allure = 1.6;
uniform float graine = 0.0;
uniform float lueur = 1.0;                       // ce que ses taches donnent
uniform vec4 lisere : source_color = vec4(0.45, 0.75, 1.0, 1.0);
uniform float montre = 1.0;                      // 0 : elle s'est cachee dans le noir
uniform vec4 teinte_a : source_color = vec4(1.0);

void vertex() {
	float w = TIME * allure + graine;
	vec3 v = VERTEX;
	if (nage == 1 || nage == 2) {
		float t = clamp(0.5 - v.x / longueur, 0.0, 1.2);
		float d = sin(w - t * 4.2) * ampleur * (0.10 + t * t);
		if (nage == 1) { v.z += d; } else { v.y += d; }
	} else if (nage == 3) {
		float k = clamp(abs(v.z) / longueur, 0.0, 1.4);
		v.y += sin(w - k * 1.1 - v.x * 0.35) * ampleur * pow(k, 1.6);
	} else if (nage == 4) {
		float p = 0.5 + 0.5 * sin(w);
		float haut = clamp(v.y / 1.0 + 0.15, 0.0, 1.0);
		if (v.y > -0.15) {
			v.xz *= 1.0 + (0.5 - p) * 0.20 * (1.0 - haut * 0.75);
			v.y += p * 0.10 * haut;
		} else {
			float b = clamp(-v.y / longueur, 0.0, 1.0);
			v.x += sin(w * 0.8 + v.y * 1.7 + v.z * 1.3) * ampleur * b;
			v.z += cos(w * 0.7 + v.y * 1.5 + v.x * 1.1) * ampleur * b;
			v.xz *= 1.0 + (0.5 - p) * 0.14 * (1.0 - b);
		}
	} else if (nage == 5) {
		float b = clamp((v.x - 0.9) / longueur, 0.0, 1.0);
		v.y += sin(w - v.x * 1.1 + v.z * 1.8) * ampleur * b;
		v.z += cos(w * 0.8 - v.x * 0.9 + v.y * 2.0) * ampleur * b;
		float f = clamp((-v.x - 2.0) / 1.6, 0.0, 1.0) * clamp((abs(v.z) - 0.25) / 0.9, 0.0, 1.0);
		v.y += sin(w * 1.8 + v.x * 1.4) * 0.22 * f;
	} else if (nage == 6) {
		float b = clamp((length(v.xz) - 0.75) / longueur, 0.0, 1.0);
		float a = atan(v.z, v.x);
		v.y += max(0.0, sin(w + a * 5.0)) * ampleur * b;
		v.x += cos(w + a * 5.0) * ampleur * 0.5 * b;
		v.y += sin(w * 0.5) * 0.04 * (1.0 - b);
	} else if (nage == 7) {
		float j = clamp(-v.y / longueur, 0.0, 1.0);
		float p = 0.5 + 0.5 * sin(w);
		v.xz *= 1.0 + (0.5 - p) * 0.34 * j;
		v.y += (p - 0.5) * 0.16 * j;
		float o = clamp((abs(v.z) - 0.5) / 0.8, 0.0, 1.0) * step(0.6, v.y);
		v.y += sin(w * 2.0) * ampleur * o;
	}
	VERTEX = v;
}

void fragment() {
	if (montre < 0.99) {
		vec2 q = floor(FRAGCOORD.xy * 0.5);
		if (fract(sin(dot(q, vec2(12.9898, 78.233))) * 43758.5453) > montre) {
			discard;
		}
	}
	float ao = COLOR.a;
	vec3 c = COLOR.rgb * mix(vec3(0.62, 0.62, 0.84), vec3(1.0), smoothstep(0.15, 0.95, ao));
	int k = int(UV2.x + 0.5);
	if (k == 1) { c *= teinte_a.rgb; }
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float bat = 0.82 + 0.18 * sin(TIME * 1.7 + graine * 3.0);
	ALBEDO = c;
	EMISSION = c * hemi(wn) * mix(0.62, 1.0, ao) * 0.60 + c * UV2.y * lueur * bat * 1.05 + lisere.rgb * f * 0.24;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.26), LIGHT_IS_DIRECTIONAL);
}
