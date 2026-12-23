shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "res://shaders/soft_light.gdshaderinc"

uniform vec4 hair_color : source_color = vec4(0.36, 0.22, 0.18, 1.0);
uniform vec4 tip_color : source_color = vec4(0.62, 0.40, 0.30, 1.0);
uniform float gloss = 0.55;
// Quand un chapeau est porte, les cheveux au-dessus de ce plan (espace tete) sont caches.
uniform vec4 hat_plane = vec4(0.0, 1.0, 0.0, 10.0);

varying vec3 hp;

void vertex() {
	if (hat_plane.w < 5.0) {
		// juste sous le bord du chapeau, les cheveux se tassent : ils ne traversent plus le tissu
		float s = dot(VERTEX, hat_plane.xyz) - hat_plane.w;
		float y = (VERTEX.y - 0.220) / 0.206;
		float k = sqrt(max(1.0 - y * y, 0.02));                  // tour de tête à cette hauteur
		vec2 q = VERTEX.xz - vec2(0.0, 0.004);
		float r = length(q / (vec2(0.224, 0.206) * k + 0.0125));
		float t = smoothstep(-0.075, -0.016, s);
		if (r > 1.0) {
			VERTEX.xz = mix(q, q / r, t) + vec2(0.0, 0.004);
		}
	}
	hp = VERTEX;
}

void fragment() {
	if (dot(hp, hat_plane.xyz) > hat_plane.w) {
		discard;
	}
	float ao = COLOR.a;
	vec3 col = mix(hair_color.rgb, tip_color.rgb, smoothstep(0.55, 0.0, COLOR.r) * 0.85);
	col *= mix(vec3(0.46, 0.42, 0.56), vec3(1.0), smoothstep(0.25, 0.98, ao));
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = col * hemi(wn) * mix(0.5, 1.0, ao) * 0.66 + (col + rim_tint.rgb * 0.18) * pow(f, 3.0) * 0.30;
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34), LIGHT_IS_DIRECTIONAL);
	// reflet doux et large, un peu colore
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 18.0) * smoothstep(0.0, 0.2, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * s * gloss * ATTENUATION;
}
