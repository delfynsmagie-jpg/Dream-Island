shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Ciel peint : degrade, soleil et lune doux, nuages ronds, etoiles et voile d'aube.
uniform sampler2D nuages : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec4 zenith : source_color = vec4(0.36, 0.62, 0.95, 1.0);
uniform vec4 horizon : source_color = vec4(0.80, 0.92, 1.0, 1.0);
uniform vec4 lueur : source_color = vec4(1.0, 0.86, 0.68, 1.0);
uniform vec4 nuage_clair : source_color = vec4(1.0);
uniform vec4 nuage_ombre : source_color = vec4(0.78, 0.84, 0.96, 1.0);
uniform vec3 soleil_dir = vec3(0.3, 0.6, 0.4);
uniform vec3 lune_dir = vec3(-0.3, 0.6, -0.4);
uniform float etoiles = 0.0;
uniform float couverture = 0.5;
uniform float voile = 0.0;          // brouillard : le ciel disparait
uniform float eclair = 0.0;

varying vec3 wdir;

void vertex() {
	wdir = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec3 d = normalize(wdir);
	float up = max(d.y, 0.0);
	vec3 col = mix(horizon.rgb, zenith.rgb, smoothstep(0.0, 0.62, pow(up, 0.72)));
	float sd = dot(d, soleil_dir);
	// halo chaud autour du soleil et le long de l'horizon
	float halo = pow(clamp(sd * 0.5 + 0.5, 0.0, 1.0), 9.0);
	col = mix(col, lueur.rgb, halo * lueur.a * (1.0 - up * 0.55));
	if (etoiles > 0.01 && d.y > 0.0) {
		vec2 suv = d.xz / (d.y + 0.35);
		float s = texture(nuages, suv * 0.62).b;
		float tw = 0.72 + 0.28 * sin(TIME * 2.0 + dot(floor(suv * 60.0), vec2(12.9, 78.2)));
		col += vec3(1.0, 0.97, 0.88) * s * tw * etoiles * smoothstep(0.02, 0.25, d.y);
	}
	// soleil et lune
	col = mix(col, vec3(1.0, 0.97, 0.86), smoothstep(0.99915, 0.99950, sd));
	float md = dot(d, lune_dir);
	vec3 side = normalize(cross(lune_dir, vec3(0.0, 1.0, 0.0)));
	float bite = dot(d, normalize(lune_dir + side * 0.017 + vec3(0.0, 0.008, 0.0)));
	float moon = smoothstep(0.99930, 0.99955, md) * (1.0 - smoothstep(0.99945, 0.99965, bite));
	col += vec3(0.75, 0.80, 1.0) * pow(clamp(md, 0.0, 1.0), 240.0) * 0.30 * etoiles;
	col = mix(col, vec3(1.0, 0.98, 0.88), moon * clamp(etoiles * 1.6, 0.0, 1.0));
	// nuages : bande au-dessus de l'horizon. Le dessin fait exactement cinq fois le tour du ciel, sans couture ;
	// la ou l'angle saute de -pi a pi, on mesure sa variation a partir de l'angle oppose, qui, lui, ne saute pas
	float tour = atan(d.x, d.z) * (5.0 / TAU);
	float envers = atan(-d.x, -d.z) * (5.0 / TAU);
	vec2 cuv = vec2(tour, 0.60 / (max(d.y, 0.0) + 0.42));
	vec2 suit = abs(tour) > 1.25 ? vec2(dFdx(envers), dFdy(envers)) : vec2(dFdx(tour), dFdy(tour));
	vec2 gx = vec2(suit.x, dFdx(cuv.y));
	vec2 gy = vec2(suit.y, dFdy(cuv.y));
	if (d.y > 0.015) {
		cuv.x += TIME * 0.0022;
		vec4 c = textureGrad(nuages, cuv, gx, gy);
		float dens = c.r + (c.g - 0.5) * 0.30;
		float cover = smoothstep(0.62 - couverture * 0.42, 0.74 - couverture * 0.36, dens) * smoothstep(0.015, 0.10, d.y) * smoothstep(0.70, 0.44, d.y);   // plus haut, ils couleraient comme des gouttes
		float lit = textureGrad(nuages, cuv + vec2(soleil_dir.x * 0.020, 0.022), gx, gy).r;
		vec3 cc = mix(nuage_ombre.rgb, nuage_clair.rgb, smoothstep(-0.05, 0.42, dens - lit + 0.22));
		cc = mix(cc, lueur.rgb, halo * lueur.a * 0.55);
		col = mix(col, cc, cover * 0.94);
	}
	col = mix(col, horizon.rgb, voile * smoothstep(1.0, 0.15, d.y));
	col += vec3(0.42, 0.44, 0.60) * eclair;
	// sous l'horizon : brume de mer
	col = mix(col, horizon.rgb, smoothstep(0.02, -0.02, d.y));
	ALBEDO = col + (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
}
