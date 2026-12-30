shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// Mille petits points qui flottent dans l'eau, toujours autour du regard : une boîte qui se referme sur elle-même.
uniform float boite = 22.0;
uniform vec4 couleur : source_color = vec4(0.75, 0.95, 1.0, 1.0);
uniform float force = 0.5;
varying float vu;

void vertex() {
	vec3 graine = COLOR.rgb;
	vec3 derive = vec3(sin(TIME * 0.21 + graine.y * 20.0) * 0.6, -TIME * (0.10 + graine.x * 0.14), cos(TIME * 0.17 + graine.z * 20.0) * 0.6);
	vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - INV_VIEW_MATRIX[2].xyz * boite * 0.42;
	vec3 p = mod(graine * boite + derive - eye, boite) - boite * 0.5;
	vu = smoothstep(boite * 0.5, boite * 0.32, max(abs(p.x), max(abs(p.y), abs(p.z))));
	vec4 v = VIEW_MATRIX * vec4(eye + p, 1.0);
	vu *= smoothstep(0.8, 2.4, -v.z);
	v.xy += (UV - 0.5) * (0.026 + 0.040 * COLOR.a);
	VERTEX = v.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = couleur.rgb;
	ALPHA = clamp(smoothstep(1.0, 0.1, d) * vu * force, 0.0, 1.0);
}
