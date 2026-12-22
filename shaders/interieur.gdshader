shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
#include "res://shaders/soft_light.gdshaderinc"
// Murs et plancher de la maison : motifs calcules (papier peint etoile, lambris, lames de bois).
uniform bool plancher = false;
uniform vec4 couleur_a : source_color = vec4(0.98, 0.93, 0.86, 1.0);
uniform vec4 couleur_b : source_color = vec4(0.95, 0.86, 0.80, 1.0);
uniform vec4 motif : source_color = vec4(1.0, 0.86, 0.60, 1.0);
uniform vec4 bois_a : source_color = vec4(0.84, 0.62, 0.44, 1.0);
uniform vec4 bois_b : source_color = vec4(0.73, 0.50, 0.34, 1.0);

varying vec2 uvm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float etoile(vec2 p, float r) {
	// etoile a cinq branches arrondie : distance signee approchee
	float a = atan(p.x, p.y);
	float k = cos(a * 5.0) * 0.5 + 0.5;
	return length(p) - r * mix(0.52, 1.0, k * k);
}

void vertex() {
	uvm = UV;
}

void fragment() {
	vec3 col;
	float px = length(fwidth(uvm));
	if (plancher) {
		float lame = 0.34;
		float x = uvm.x / lame;
		float id = floor(x);
		float dec = hash(vec2(id, 3.0)) * 1.7;
		float z = (uvm.y + dec) / 1.5;
		float bout = floor(z);
		float t = hash(vec2(id, bout));
		col = mix(bois_a.rgb, bois_b.rgb, t * 0.55 + 0.10);
		float veine = sin((uvm.x * 34.0 + sin(uvm.y * 3.0 + t * 9.0) * 1.4) + t * 20.0);
		col *= 1.0 + veine * 0.022;
		float jx = min(fract(x), 1.0 - fract(x)) * lame;
		float jz = min(fract(z), 1.0 - fract(z)) * 1.5;
		float joint = min(jx, jz);
		col *= mix(0.72, 1.0, smoothstep(0.002, 0.010 + px, joint));
		col *= 1.0 + 0.06 * smoothstep(0.05, 0.012, joint);
	} else {
		if (uvm.y < 0.43) {
			// lambris clair
			float x = uvm.x / 0.23;
			float j = min(fract(x), 1.0 - fract(x)) * 0.23;
			col = mix(bois_a.rgb, vec3(1.0, 0.95, 0.88), 0.62) * (0.96 + 0.05 * hash(vec2(floor(x), 1.0)));
			col *= mix(0.80, 1.0, smoothstep(0.002, 0.010 + px, j));
		} else {
			float r = fract(uvm.x / 0.62);
			col = mix(couleur_a.rgb, couleur_b.rgb, smoothstep(0.48, 0.48 + px * 2.0, r) * (1.0 - smoothstep(0.98 - px * 2.0, 0.98, r)));
			vec2 g = vec2(uvm.x / 0.31, uvm.y / 0.36);
			float rang = floor(g.y);
			g.x += mod(rang, 2.0) * 0.5;
			vec2 c = (fract(g) - 0.5) * vec2(0.31, 0.36);
			float s = etoile(c, 0.030 + 0.012 * hash(floor(g)));
			col = mix(col, motif.rgb, (1.0 - smoothstep(-px, px, s)) * 0.75);
		}
		// assombrit doucement vers le plafond et le sol
		col *= mix(0.84, 1.0, smoothstep(0.0, 0.22, uvm.y)) * mix(1.0, 0.86, smoothstep(1.9, 2.7, uvm.y));
	}
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	EMISSION = col * hemi(wn) * 0.60;
}

void light() {
	DIFFUSE_LIGHT += soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.30);
}
