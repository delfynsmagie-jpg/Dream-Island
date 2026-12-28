shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back, shadows_disabled;
// Marches de brume : on les devine de loin a leurs etincelles ; elles se dessinent quand on approche.
global uniform vec3 player_pos;
uniform float force = 0.0;
varying vec3 wpos;
varying vec3 wn;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float pres = smoothstep(4.2, 1.0, distance(wpos.xz, player_pos.xz));
	float h = wn.y * 0.5 + 0.5;
	vec2 g = wpos.xz * 5.0;
	float r = fract(sin(dot(floor(g), vec2(12.9898, 78.233))) * 43758.5453);
	float e = smoothstep(0.30, 0.0, length(fract(g) - 0.5)) * step(0.86, r) * pow(0.5 + 0.5 * sin(TIME * 2.2 + r * 60.0), 3.0);
	ALBEDO = mix(vec3(0.72, 0.66, 1.0), vec3(1.0, 0.97, 1.0), h);
	ALPHA = force * clamp(0.05 + 0.80 * pres + e * 0.8, 0.0, 0.92);
}
