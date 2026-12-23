shader_type canvas_item;
render_mode unshaded;
// Filtres du mode photo : l'image du jeu est relue et recolorée.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform int mode = 0;            // 0 rien, 1 soleil, 2 menthe, 3 rêve, 4 sépia, 5 noir et blanc, 6 vieux film

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 soft(vec2 uv, vec2 p) {
	vec3 s = texture(screen_tex, uv).rgb * 0.28;
	s += texture(screen_tex, uv + vec2(p.x, 0.0)).rgb * 0.18;
	s += texture(screen_tex, uv - vec2(p.x, 0.0)).rgb * 0.18;
	s += texture(screen_tex, uv + vec2(0.0, p.y)).rgb * 0.18;
	s += texture(screen_tex, uv - vec2(0.0, p.y)).rgb * 0.18;
	return s;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	float l = luma(c);
	vec2 q = UV - 0.5;
	float edge = smoothstep(0.35, 0.80, length(q * vec2(1.0, 0.86)));
	if (mode == 1) {
		c = mix(vec3(l), c, 1.10);
		c = c * vec3(1.07, 1.005, 0.86) + vec3(0.025, 0.012, 0.0);
	} else if (mode == 2) {
		c = mix(vec3(l), c, 0.92);
		c = c * vec3(0.90, 1.03, 1.02) + vec3(0.0, 0.02, 0.035);
	} else if (mode == 3) {
		vec3 s = soft(uv, SCREEN_PIXEL_SIZE * 7.0);
		c = 1.0 - (1.0 - c) * (1.0 - s * 0.34);
		c = mix(c, vec3(luma(c)), 0.10) * vec3(1.02, 0.985, 1.04);
		c = mix(c, vec3(1.0, 0.93, 0.98), edge * 0.45);
	} else if (mode == 4) {
		c = mix(vec3(l) * vec3(1.10, 0.95, 0.74) + vec3(0.035, 0.018, 0.0), c, 0.12);
		c *= 1.0 - edge * 0.28;
	} else if (mode == 5) {
		l = smoothstep(0.03, 0.97, l);
		c = vec3(l) * (1.0 - edge * 0.22);
	} else if (mode == 6) {
		c = mix(vec3(l), c, 0.72) * vec3(1.04, 1.0, 0.90) * 0.93 + 0.045;
		float n = fract(sin(dot(floor(UV / SCREEN_PIXEL_SIZE * 0.5), vec2(12.9898, 78.233))) * 43758.5453);
		c += (n - 0.5) * 0.055;
		c *= 1.0 - edge * 0.55;
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
