shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Halo doux autour des ampoules, la nuit seulement. Toujours tourne vers la camera.
global uniform float night;
global uniform vec3 player_pos;
uniform sampler2D tache : source_color, filter_linear, repeat_disable;
uniform float force = 0.62;
uniform float fond[64];
varying float feu;
varying vec3 teinte;

void vertex() {
	float bat = 0.5 + 0.5 * sin(TIME * 1.7 + INSTANCE_CUSTOM.x * 6.2832);
	float parti = fond[clamp(int(INSTANCE_CUSTOM.z + 0.5), 0, 63)];
	parti = clamp(parti - 2.0 * step(1.5, parti), 0.0, 1.0);      // 2 et plus : accroche a un sapin
	feu = mix(1.0, 0.35 + 0.75 * bat, INSTANCE_CUSTOM.y) * smoothstep(0.25, 0.9, night) * force * (1.0 - parti) * smoothstep(1.6, 3.2, distance((MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz, CAMERA_POSITION_WORLD));
	teinte = COLOR.rgb;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	if (feu < 0.01) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float a = texture(tache, UV).a * feu;
	ALBEDO = teinte * a;
	ALPHA = a;
}
