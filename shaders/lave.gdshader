shader_type spatial;
render_mode unshaded, cull_disabled;
// La lave du volcan : une croute sombre qui derive lentement, et le feu qui passe entre ses plaques.
// UV.x traverse la coulee (0 et 1 aux bords), UV.y la suit, en metres. COLOR.a s'efface la ou elle rejoint la mer.
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;

void fragment() {
	float t = TIME * 0.055;
	vec2 p = vec2(UV.x * 3.0, UV.y);
	float a = texture(vagues, p * vec2(0.21, 0.12) - vec2(0.0, t)).a;
	float b = texture(vagues, p * vec2(0.43, 0.27) - vec2(t * 0.18, t * 1.7) + 0.37).a;
	float n = a * 0.60 + b * 0.46;
	float d = min(UV.x, 1.0 - UV.x) + (b - 0.5) * 0.14;
	float bord = 1.0 - smoothstep(0.02, 0.20, d);
	float k = n + bord * 0.30;
	float croute = smoothstep(0.58, 0.70, k) * 0.94;
	vec3 feu = mix(vec3(0.93, 0.16, 0.02), vec3(1.0, 0.72, 0.16), smoothstep(0.60, 0.30, n));
	vec3 col = mix(feu, vec3(0.070, 0.026, 0.034), croute);
	col += vec3(0.95, 0.24, 0.03) * smoothstep(0.53, 0.59, k) * (1.0 - smoothstep(0.60, 0.70, k)) * 0.55;
	ALBEDO = col * (1.0 + 0.08 * sin(TIME * 1.3 + UV.y * 0.6));
	ALPHA = COLOR.a;
}
