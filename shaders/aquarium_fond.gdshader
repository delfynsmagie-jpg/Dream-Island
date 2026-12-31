shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Le fond du grand bassin : l'eau claire en haut, profonde en bas, des récifs dans le lointain et des rayons qui descendent.
uniform sampler2D vagues : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform float plancher = 0.0;
uniform float plafond = 4.6;
uniform vec3 clair : source_color = vec3(0.56, 0.90, 0.96);
uniform vec3 eau : source_color = vec3(0.17, 0.55, 0.84);
uniform vec3 profond : source_color = vec3(0.07, 0.24, 0.55);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float recif(float x, float g) {
	return 0.5 + 0.5 * sin(x * 0.9 + g) * sin(x * 0.37 + g * 2.0) + 0.18 * sin(x * 2.7 + g * 1.3) + 0.08 * sin(x * 6.1 + g);
}

void fragment() {
	float h = clamp((wp.y - plancher) / (plafond - plancher), 0.0, 1.0);
	float x = wp.x + wp.z * 0.8;
	vec3 c = mix(profond, eau, smoothstep(0.0, 0.62, h));
	c = mix(c, clair, smoothstep(0.55, 1.05, h));
	// deux lignes de récifs, de plus en plus pâles
	float loin = 0.16 + 0.24 * recif(x * 0.8, 1.7);
	float pres = 0.08 + 0.21 * recif(x * 1.15, 4.1);
	c = mix(c, mix(eau, profond, 0.42), (1.0 - smoothstep(loin - 0.02, loin + 0.02, h)) * 0.55);
	c = mix(c, mix(eau, profond, 0.78), (1.0 - smoothstep(pres - 0.015, pres + 0.015, h)) * 0.70);
	// les rayons
	float r = x * 0.55 - h * 1.1;
	float k = pow(max(0.0, 0.5 + 0.5 * sin(r * 3.1 + sin(TIME * 0.21) * 1.6) * sin(r * 1.27 - TIME * 0.17)), 3.0);
	c += vec3(0.55, 0.85, 0.92) * k * smoothstep(0.05, 1.0, h) * 0.34;
	// les vagues, tout en haut
	float a = texture(vagues, vec2(x * 0.10, wp.y * 0.22) + vec2(TIME * 0.019, TIME * 0.012)).r;
	float b = texture(vagues, vec2(x * 0.11, wp.y * 0.25) + vec2(-TIME * 0.015, TIME * 0.020) + 0.37).r;
	c += vec3(0.75, 0.97, 1.0) * pow(clamp(1.0 - abs(a - b) * 4.6, 0.0, 1.0), 4.0) * smoothstep(0.62, 1.0, h) * 0.45;
	ALBEDO = c;
}
