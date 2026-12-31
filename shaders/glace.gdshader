shader_type spatial;
render_mode unshaded, cull_back;
// Un lac gele : opaque, un peu de ciel dedans, des felures blanches, et de la neige soufflee sur ses bords. UV.x : 0 au milieu, 1 au bord.
global uniform float night;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform vec4 ciel_h : source_color = vec4(0.86, 0.94, 1.0, 1.0);
uniform vec4 ciel_z : source_color = vec4(0.45, 0.68, 0.94, 1.0);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float a = texture(bruit, p * 0.045).r, b = texture(bruit, p * 0.13 + 0.31).r, c = texture(bruit, p * 0.022 + 0.7).r;
	// les felures : la ou deux bruits se croisent
	float f1 = smoothstep(0.022, 0.004, abs(a - 0.5 + (b - 0.5) * 0.18));
	float f2 = smoothstep(0.016, 0.003, abs(c - 0.52 + (a - 0.5) * 0.22)) * 0.8;
	vec3 fond = mix(vec3(0.20, 0.47, 0.68), vec3(0.42, 0.70, 0.86), smoothstep(0.30, 0.75, b * 0.6 + c * 0.4));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float fr = pow(1.0 - clamp(v.y, 0.0, 1.0), 2.4);
	vec3 col = mix(fond, mix(ciel_z.rgb, ciel_h.rgb, fr), 0.22 + 0.55 * fr);
	col = mix(col, vec3(0.90, 0.97, 1.0), max(f1, f2) * 0.62);
	// une grande lueur qui glisse quand on tourne la camera
	float l = smoothstep(0.55, 0.95, texture(bruit, p * 0.018 + v.xz * 0.35).r);
	col += vec3(0.10, 0.12, 0.14) * l;
	float bord = smoothstep(0.80, 0.97, UV.x + (b - 0.5) * 0.30);
	col = mix(col, vec3(0.88, 0.93, 1.0), max(bord, smoothstep(0.66, 0.80, a) * 0.55));
	ALBEDO = col * mix(1.0, 0.34, night);
}
