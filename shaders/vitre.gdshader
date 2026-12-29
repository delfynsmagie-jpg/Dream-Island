shader_type spatial;
// La vitre d'un bassin, ou sa surface : à peine bleue, traversée de rayons qui bougent lentement.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 teinte : source_color = vec3(0.45, 0.80, 1.0);
uniform float opaque = 0.10;
uniform float rayons = 0.16;
uniform float rond = 0.0;            // 1 : surface d'une vasque, vue de dessus

void fragment() {
	float t = TIME;
	float k;
	if (rond > 0.5) {
		vec2 p = (UV - 0.5) * 11.0;
		k = pow(max(0.0, 0.5 + 0.5 * sin(p.x * 1.7 + sin(p.y * 1.3 + t * 0.9) * 1.6 + t * 0.6)) * max(0.0, 0.5 + 0.5 * sin(p.y * 1.9 + sin(p.x * 1.1 - t * 0.7) * 1.5)), 5.0) * 1.8;
		float d = length(UV - 0.5);
		if (d > 0.5) {
			discard;
		}
	} else {
		float x = UV.x * 26.0 + (1.0 - UV.y) * 3.0;
		k = pow(max(0.0, 0.5 + 0.5 * sin(x + sin(t * 0.23) * 2.0) * sin(x * 0.37 - t * 0.19)), 4.0) * smoothstep(1.0, 0.1, UV.y);
	}
	ALBEDO = mix(teinte, vec3(0.92, 0.99, 1.0), clamp(k, 0.0, 1.0));
	ALPHA = clamp(opaque + rayons * k, 0.0, 0.8);
}
