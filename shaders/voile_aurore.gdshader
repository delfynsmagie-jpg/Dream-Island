shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Rideaux d'aurore au-dessus des nuages, la nuit surtout. UV.x le long du rideau, UV.y : 0 en bas, 1 en haut.
uniform vec4 bas : source_color = vec4(0.42, 1.0, 0.82, 1.0);
uniform vec4 haut : source_color = vec4(0.86, 0.48, 1.0, 1.0);
uniform float phase = 0.0;
global uniform float night;

void vertex() {
	float t = TIME * 0.22 + phase;
	VERTEX.x += sin(UV.x * 9.0 + t * 1.7) * 2.4 + sin(UV.x * 21.0 - t * 2.3) * 0.8;
	VERTEX.z += cos(UV.x * 7.0 - t * 1.3) * 3.0;
}

void fragment() {
	float t = TIME * 0.10 + phase;
	float plis = 0.55 + 0.45 * sin(UV.x * 46.0 + sin(UV.x * 13.0 + t * 3.0) * 2.4 + t * 4.0);
	float souffle = 0.60 + 0.40 * sin(UV.x * 6.0 - t * 5.0);
	float a = plis * souffle * smoothstep(0.0, 0.10, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.5) * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.88, UV.x);
	ALBEDO = mix(bas.rgb, haut.rgb, smoothstep(0.05, 0.75, UV.y)) * a * mix(0.05, 0.62, night);
}
