shader_type spatial;
// Une petite cape : un motif, un ourlet doux, et le bout qui flotte.
render_mode cull_disabled, diffuse_toon, specular_disabled;
uniform sampler2D motif : source_color, filter_linear_mipmap, repeat_disable;

void vertex() {
	float libre = UV.y * UV.y;
	float t = TIME * 3.2;
	VERTEX.y += sin(t + UV.y * 5.0 + UV.x * 2.0) * 0.006 * libre;
	VERTEX.x += sin(t * 0.8 + UV.y * 4.0) * 0.004 * libre;
}

void fragment() {
	vec3 c = texture(motif, UV).rgb;
	if (!FRONT_FACING) {
		c *= 0.72;
		NORMAL = -NORMAL;
	}
	ALBEDO = c;
	EMISSION = c * 0.16;
	ROUGHNESS = 1.0;
}
