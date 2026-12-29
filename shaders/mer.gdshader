shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;
// Mer : degrade selon la profondeur, ecume qui vient lecher le sable, reflet du ciel.
global uniform float night;
global uniform float finesse;            // 0 : économique, 1 : normal, 2 : ultra
uniform sampler2D carte : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform float taille_ile = 160.0;
uniform vec4 clair : source_color = vec4(0.56, 0.93, 0.87, 1.0);
uniform vec4 moyen : source_color = vec4(0.20, 0.72, 0.84, 1.0);
uniform vec4 profond : source_color = vec4(0.13, 0.50, 0.80, 1.0);
uniform vec4 ciel_h : source_color = vec4(0.80, 0.92, 1.0, 1.0);
uniform vec4 ciel_z : source_color = vec4(0.42, 0.68, 0.96, 1.0);
uniform vec4 soleil : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec3 soleil_dir = vec3(0.3, 0.7, 0.3);
uniform vec4 lumiere : source_color = vec4(1.0);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(wp.x * 0.22 + TIME * 0.9) * 0.5 + sin(wp.z * 0.27 - TIME * 0.75) * 0.5;
	VERTEX.y += w * 0.045;
}

void fragment() {
	vec2 uv = wp.xz / taille_ile + 0.5;
	vec2 bord = abs(uv - 0.5);
	vec3 m = mix(texture(carte, uv).rgb, vec3(1.0), smoothstep(0.462, 0.499, max(bord.x, bord.y)));     // le large commence sans ligne visible
	float depth = m.r * 3.0;
	float shore = m.g * 8.0;
	float far = m.b;
	vec4 v1 = texture(vagues, wp.xz * 0.055 + vec2(TIME * 0.012, TIME * 0.008));
	vec4 v2 = texture(vagues, wp.zx * 0.115 + vec2(-TIME * 0.016, TIME * 0.011));
	vec2 slope = (v1.rg + v2.rg - 1.0);
	if (finesse > 1.5) {
		// de petites rides courent sur les grandes vagues
		vec4 v3 = texture(vagues, wp.xz * 0.34 + vec2(TIME * 0.031, -TIME * 0.022));
		slope += (v3.rg - 0.5) * 0.42;
	}

	vec3 water = mix(clair.rgb, moyen.rgb, smoothstep(0.05, 1.25, depth + slope.x * 0.25));
	water = mix(water, profond.rgb, smoothstep(0.20, 0.95, far + slope.y * 0.10));
	// caustiques pres du bord
	if (finesse > 0.5) {
		float ca = texture(vagues, wp.xz * 0.21 + slope * 0.10 + TIME * 0.010).b * texture(vagues, wp.zx * 0.17 - slope * 0.08 - TIME * 0.008).b;
		water += vec3(0.75, 0.95, 0.85) * ca * smoothstep(finesse > 1.5 ? 2.8 : 1.9, 0.10, depth) * (finesse > 1.5 ? 0.80 : 0.55) * (1.0 - night * 0.8);
	}

	// ecume : une ligne fixe au bord et deux vagues qui avancent
	float n = v2.a * 0.7 + v1.a * 0.5;
	float t = TIME * 0.115;
	float foam = smoothstep(0.34 + n * 0.30, 0.16 + n * 0.22, shore);
	for (int i = 0; i < 2; i++) {
		float ph = fract(t + float(i) * 0.5);
		float at = mix(3.6, 0.15, ph);
		float wdt = mix(0.10, 0.26, ph);
		float line = smoothstep(wdt, wdt * 0.45, abs(shore - at + (n - 0.6) * 0.95));
		foam = max(foam, line * smoothstep(0.0, 0.25, ph) * smoothstep(1.0, 0.82, ph) * smoothstep(0.30, 0.55, n + 0.12));
	}

	vec3 nrm = normalize(vec3(-slope.x * 0.34, 1.0, -slope.y * 0.34));
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = pow(1.0 - clamp(dot(nrm, vdir), 0.0, 1.0), 3.2);
	vec3 r = reflect(-vdir, nrm);
	vec3 sky = mix(ciel_h.rgb, ciel_z.rgb, smoothstep(0.0, 0.75, r.y));
	vec3 col = mix(water * lumiere.rgb, sky, clamp(fres * 0.82 + 0.05, 0.0, 0.88));
	// eclat du soleil ou de la lune, decoupe en paillettes
	vec3 h = normalize(soleil_dir + vdir);
	float sp = pow(clamp(dot(nrm, h), 0.0, 1.0), 260.0);
	float gl = smoothstep(0.62, 0.86, v1.a * v2.a * 1.9) * pow(clamp(dot(normalize(vec3(slope.x * 0.9, 1.0, slope.y * 0.9)), h), 0.0, 1.0), 42.0);
	col += soleil.rgb * (sp * 0.75 + gl * (finesse > 1.5 ? 1.05 : 0.55));
	if (finesse > 1.5) {
		// la crête des vagues laisse passer un peu de lumière, et le ciel s'y reflète par nappes
		float crete = smoothstep(0.55, 0.95, v1.a * 0.6 + v2.a * 0.6);
		col += mix(clair.rgb, soleil.rgb, 0.35) * crete * (1.0 - night) * 0.10;
		col = mix(col, sky, smoothstep(0.30, 0.0, abs(slope.x + slope.y)) * fres * 0.35);
	}
	col = mix(col, lumiere.rgb * vec3(1.0, 1.0, 0.99), foam * 0.92);
	ALBEDO = col;
	float a = mix(0.42, 1.0, smoothstep(0.02, 0.75, depth));
	ALPHA = clamp(max(a, foam) * smoothstep(0.0, 0.035, depth + foam * 0.03), 0.0, 1.0);
}
