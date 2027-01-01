shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Une bulle de lave : une peau epaisse, rouge sombre, qui s'etire ; plus elle gonfle, plus le feu transparait. Luisante comme un sirop.
uniform sampler2D croute : filter_linear_mipmap, repeat_enable;
uniform float age = 0.0;               // 0 : elle nait, 1 : elle eclate

varying vec3 monde;

void vertex() {
	monde = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(monde);
	float bord = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float peau = texture(croute, UV * vec2(0.55, 0.30)).a - 0.5;
	// le pied baigne dans le feu, la calotte refroidit ; puis elle s'amincit et s'eclaire
	float chaud = clamp(0.30 + 0.62 * age + 0.45 * (1.0 - clamp(n.y * 1.5, 0.0, 1.0)) - 0.55 * peau * (1.0 - age * 0.6) + 0.22 * bord, 0.0, 1.0);
	vec3 c = mix(vec3(0.30, 0.07, 0.05), vec3(0.93, 0.25, 0.03), smoothstep(0.10, 0.62, chaud));
	c = mix(c, vec3(1.0, 0.72, 0.20), smoothstep(0.62, 1.0, chaud));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float eclat = pow(max(dot(n, normalize(v + vec3(0.35, 0.85, 0.25))), 0.0), 46.0);
	ALBEDO = c + vec3(1.0, 0.72, 0.42) * eclat * 0.55;
}
