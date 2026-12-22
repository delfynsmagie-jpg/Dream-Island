shader_type spatial;
render_mode unshaded, cull_back;
// Riviere, bassin et source : le courant suit UV.y ; COLOR.a vaut 0 sur les bords, COLOR.r fond les raccords.
global uniform float night;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform sampler2D reflet : source_color, filter_linear, repeat_disable, hint_default_transparent;
uniform float reflet_on = 0.0;
uniform float courant = 0.55;
uniform vec4 clair : source_color = vec4(0.62, 0.93, 0.90, 1.0);
uniform vec4 fond : source_color = vec4(0.22, 0.66, 0.80, 1.0);
uniform vec4 ciel_h : source_color = vec4(0.80, 0.92, 1.0, 1.0);
uniform vec4 ciel_z : source_color = vec4(0.42, 0.68, 0.96, 1.0);
uniform vec4 soleil : source_color = vec4(1.0, 0.95, 0.80, 1.0);
uniform vec3 soleil_dir = vec3(0.3, 0.7, 0.3);
uniform vec4 lumiere : source_color = vec4(1.0);
uniform vec3 chute = vec3(0.0, -99.0, 0.0);  // pied de la cascade : ronds d'ecume

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 f = vec2(UV.x, UV.y - TIME * courant);
	vec4 v1 = texture(vagues, f * vec2(0.20, 0.11));
	vec4 v2 = texture(vagues, f * vec2(0.37, 0.21) + vec2(0.3, TIME * 0.02));
	vec2 slope = v1.rg + v2.rg - 1.0;
	float edge = COLOR.a;
	vec3 water = mix(clair.rgb, fond.rgb, smoothstep(0.25, 1.0, edge + slope.x * 0.15));
	water += vec3(0.8, 0.95, 0.9) * v2.b * v1.b * 0.40 * (1.0 - night * 0.8);
	vec3 nrm = normalize(vec3(-slope.x * 0.36, 1.0, -slope.y * 0.36));
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wp);
	float fres = pow(1.0 - clamp(dot(nrm, vdir), 0.0, 1.0), 3.0);
	vec3 r = reflect(-vdir, nrm);
	vec3 sky = mix(ciel_h.rgb, ciel_z.rgb, smoothstep(0.0, 0.75, r.y));
	vec3 col = mix(water * lumiere.rgb, sky, clamp(fres * 0.80 + 0.06, 0.0, 0.85));
	// traits d'ecume entraines par le courant, cernes au bord
	float streak = smoothstep(0.66, 0.80, texture(vagues, f * vec2(0.42, 0.055)).a) * smoothstep(0.05, 0.6, courant) * 0.45;
	float rim = smoothstep(0.24 + v2.a * 0.16, 0.10 + v2.a * 0.10, edge) * step(0.02, edge);
	float fall = 0.0;
	float dist = distance(wp.xz, chute.xz);
	if (chute.y > -90.0) {
		float rings = sin(dist * 5.0 - TIME * 4.2 + v1.a * 4.0) * 0.5 + 0.5;
		fall = smoothstep(3.6, 0.5, dist) * smoothstep(0.45, 0.80, rings + v2.a * 0.4 - 0.1) + smoothstep(1.55, 0.7, dist + v2.a * 0.5);
	}
	float foam = clamp(max(max(streak, rim * 0.65), fall), 0.0, 1.0);
	vec3 h = normalize(soleil_dir + vdir);
	col += soleil.rgb * (pow(clamp(dot(nrm, h), 0.0, 1.0), 220.0) * 0.7 + smoothstep(0.62, 0.86, v1.a * v2.a * 1.9) * pow(clamp(dot(nrm, h), 0.0, 1.0), 30.0) * 0.4);
	col = mix(col, lumiere.rgb, foam * 0.88);
	ALBEDO = col;
	ALPHA = clamp(mix(0.62, 0.93, edge) + foam, 0.0, 1.0) * COLOR.r;
}
