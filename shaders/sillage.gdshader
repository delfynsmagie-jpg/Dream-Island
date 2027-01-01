shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Le sillage du petit bateau : deux moustaches d'ecume qui s'ouvrent, et le bouillon de l'helice au milieu.
// UV.y : 0 loin derriere, 1 sous la coque. La nuit, le plancton l'allume.
global uniform float night;
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform float force = 0.0;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float loin = clamp(1.0 - UV.y, 0.0, 1.0);      // au ras du bord, le lissage deborde un peu : une puissance d'un nombre negatif fait des points blancs
	float x = abs(UV.x - 0.5) * 2.0;
	float n = texture(vagues, wp.xz * 0.23 + vec2(0.0, TIME * 0.05)).a;
	float n2 = texture(vagues, wp.zx * 0.51 - vec2(TIME * 0.07, 0.0)).b;
	float bras = 0.13 + 0.80 * pow(loin, 0.82);
	float epais = 0.050 + 0.13 * loin;
	float bord = smoothstep(epais, epais * 0.25, abs(x - bras + (n - 0.5) * 0.20)) * smoothstep(0.24, 0.62, n + 0.16);
	float milieu = smoothstep(0.20 + 0.20 * loin, 0.02, x) * smoothstep(0.30, 0.72, n2 + 0.42 * (1.0 - loin)) * (1.0 - smoothstep(0.35, 0.80, loin));
	float a = (bord * 0.80 + milieu * 0.72) * pow(1.0 - loin, 0.9) * smoothstep(0.0, 0.10, loin + 0.04);
	a *= smoothstep(0.05, 0.75, force);
	ALBEDO = mix(vec3(1.0), vec3(0.42, 0.95, 0.92), night * 0.85);
	ALPHA = clamp(a * mix(1.0, 0.80, night), 0.0, 0.92);
}
