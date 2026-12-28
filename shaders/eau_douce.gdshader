shader_type spatial;
render_mode unshaded, cull_back;
// Rivieres et bassins : le courant de chaque point entraine deux dessins qui se relaient, sans raccord ni etirement.
// COLOR.rg = courant, COLOR.b = profondeur (0 au bord), COLOR.a = ecume au pied des chutes ; UV2.x fond l'embouchure dans la mer.
global uniform float night;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform vec4 clair : source_color = vec4(0.60, 0.92, 0.90, 1.0);
uniform vec4 fond : source_color = vec4(0.20, 0.62, 0.79, 1.0);
uniform vec4 ciel_h : source_color = vec4(0.80, 0.92, 1.0, 1.0);
uniform vec4 ciel_z : source_color = vec4(0.42, 0.68, 0.96, 1.0);
uniform vec4 soleil : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec3 soleil_dir = vec3(0.3, 0.7, 0.3);
uniform vec4 lumiere : source_color = vec4(1.0);

varying vec3 wp;

void vertex() {
	NORMAL = vec3(0.0, 1.0, 0.0);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec4 porte(vec2 p, vec2 c, float k, float ph) {
	// dessin emporte par le courant pendant un temps, relaye par un second decale d'une demi-periode
	float a = fract(ph), b = fract(ph + 0.5);
	return mix(texture(vagues, (p - c * a * 2.4) * k), texture(vagues, (p - c * b * 2.4) * k + 0.43), abs(a * 2.0 - 1.0));
}

void fragment() {
	vec2 c = COLOR.rg * 2.0 - 1.0;
	float speed = length(c);
	float ph = TIME * 0.42 + texture(vagues, wp.xz * 0.031).a * 0.6;
	vec2 calm = vec2(TIME * 0.045, -TIME * 0.032);
	vec4 v1 = porte(wp.xz + calm, c, 0.19, ph);
	vec4 v2 = porte(wp.zx * vec2(1.0, -1.0) - calm * 1.4 + 3.7, vec2(c.y, -c.x), 0.33, ph + 0.27);
	vec2 slope = (v1.rg + v2.rg - 1.0) * mix(0.55, 1.0, smoothstep(0.0, 0.5, speed));
	float edge = COLOR.b;
	vec3 water = mix(clair.rgb, fond.rgb, smoothstep(0.15, 1.0, edge + slope.x * 0.15));
	water += vec3(0.8, 0.95, 0.9) * v2.b * v1.b * 0.42 * (1.0 - night * 0.8);
	vec3 nrm = normalize(vec3(-slope.x * 0.36, 1.0, -slope.y * 0.36));
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = pow(1.0 - clamp(dot(nrm, vdir), 0.0, 1.0), 3.0);
	vec3 r = reflect(-vdir, nrm);
	vec3 sky = mix(ciel_h.rgb, ciel_z.rgb, smoothstep(0.0, 0.75, r.y));
	vec3 col = mix(water * lumiere.rgb, sky, clamp(fres * 0.72 + 0.05, 0.0, 0.80));
	// ecume : fils portes par le courant, lisere au bord, bouillons sous les chutes
	float fil = smoothstep(0.68, 0.84, porte(wp.xz * vec2(1.0, 1.0), c * 1.25, 0.23, ph + 0.13).a) * smoothstep(0.25, 0.8, speed) * 0.42;
	float rim = smoothstep(0.17 + v2.a * 0.16, 0.05 + v2.a * 0.10, edge) * 0.55;
	float bouillon = 0.0;
	if (UV2.y < 2.4) {
		// au pied d'une chute : un bouillon blanc aux bords decoupes, des anneaux qui s'ouvrent et des bulles qui derivent
		float d = UV2.y;
		vec2 fuite = wp.xz * 0.62 + vec2(TIME * 0.10, -TIME * 0.13);
		float g1 = texture(vagues, fuite).a, g2 = texture(vagues, wp.zx * 0.95 - vec2(TIME * 0.16, TIME * 0.09)).a;
		float coeur = smoothstep(0.50, 0.38, d + (g1 - 0.5) * 0.85 + (g2 - 0.5) * 0.55);
		float onde = sin(d * 7.0 - TIME * 4.6 + (g1 - 0.5) * 7.0);
		float anneau = smoothstep(0.62, 0.80, onde) * smoothstep(1.9, 0.5, d + (g2 - 0.5) * 0.9);
		float bulles = smoothstep(0.62, 0.70, g1 * 0.5 + g2 * 0.62) * smoothstep(2.2, 0.7, d);
		bouillon = max(coeur, max(anneau * 0.72, bulles * 0.85));
	}
	float foam = clamp(max(max(fil, rim), bouillon), 0.0, 1.0);
	vec3 h = normalize(soleil_dir + vdir);
	col += soleil.rgb * (pow(clamp(dot(nrm, h), 0.0, 1.0), 220.0) * 0.7 + smoothstep(0.62, 0.86, v1.a * v2.a * 1.9) * pow(clamp(dot(nrm, h), 0.0, 1.0), 30.0) * 0.4);
	col = mix(col, lumiere.rgb, foam * 0.88);
	ALBEDO = col;
	ALPHA = clamp(mix(0.58, 0.93, smoothstep(0.0, 0.7, edge)) + foam * 0.5, 0.0, 1.0) * UV2.x;
}
