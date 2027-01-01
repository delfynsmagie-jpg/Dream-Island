shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
// Les blocs de basalte au bord de la lave : sombres, et rougis par en bas, du cote de la coulee, comme devant un feu.
// Un lot (MultiMesh) : INSTANCE_CUSTOM = hauteur de la lave, puis direction vers elle. COLOR.a : occlusion.
#include "res://shaders/soft_light.gdshaderinc"
global uniform float night;
uniform vec4 teinte : source_color = vec4(0.62, 0.55, 0.60, 1.0);
uniform vec4 braise : source_color = vec4(1.0, 0.36, 0.08, 1.0);
varying float niveau;
varying vec2 vers;
varying vec3 ou;

void vertex() {
	ou = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	niveau = INSTANCE_CUSTOM.x;
	vers = INSTANCE_CUSTOM.yz;
}

void fragment() {
	float ao = COLOR.a;
	vec3 col = COLOR.rgb * teinte.rgb * mix(vec3(0.60, 0.56, 0.72), vec3(1.0), smoothstep(0.15, 0.95, ao));
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float h = ou.y - niveau;
	float chaud = (1.0 - smoothstep(-0.05, 0.40, h)) * clamp(dot(wn.xz, vers) * 0.66 + 0.26 - wn.y * 0.30, 0.0, 1.0);
	chaud *= 0.90 + 0.10 * sin(TIME * 2.3 + ou.x * 1.7 + ou.z);
	float pied = (1.0 - smoothstep(-0.03, 0.08, abs(h))) * smoothstep(-0.1, 0.4, dot(wn.xz, vers));      // le ras de la lave, chauffe au rouge
	ALBEDO = col;
	EMISSION = col * hemi(wn) * mix(0.60, 1.0, ao) * 0.60 + braise.rgb * (chaud * mix(0.34, 0.62, night) + pied * 0.45);
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.18), LIGHT_IS_DIRECTIONAL);
}
