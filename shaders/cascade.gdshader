shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/voir_joueur.gdshaderinc"
// Nappe d'eau qui epouse la falaise. UV = largeur et chemin parcouru en metres ; COLOR.r = hauteur (0 en haut), COLOR.a = bords.
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform vec4 lumiere : source_color = vec4(1.0);
uniform vec4 bleu : source_color = vec4(0.46, 0.80, 0.92, 1.0);
uniform vec4 clair : source_color = vec4(0.78, 0.95, 0.98, 1.0);

varying vec3 wp;

void vertex() {
	float k = smoothstep(0.1, 0.4, COLOR.r) * smoothstep(1.0, 0.85, COLOR.r);
	VERTEX.y += sin(UV.y * 4.0 - TIME * 8.0 + UV.x * 5.0) * 0.018 * k;
	VERTEX.xz += vec2(sin(UV.x * 7.0 + TIME * 3.0), cos(UV.x * 5.0 - TIME * 2.6)) * 0.010 * k;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// l'eau accelere en tombant : les dessins s'etirent vers le bas
	float y = UV.y * mix(0.34, 0.20, COLOR.r);
	float a = texture(vagues, vec2(UV.x * 0.62, y * 0.62 - TIME * 0.55)).a;
	float b = texture(vagues, vec2(UV.x * 1.25 + 0.4, y * 0.95 - TIME * 0.82)).a;
	float d = texture(vagues, vec2(UV.x * 0.30 + 0.7, y * 0.30 - TIME * 0.34)).a;
	float fils = smoothstep(0.42, 0.66, a * 0.55 + b * 0.55);
	float lames = smoothstep(0.35, 0.70, d);
	float bas = smoothstep(0.72, 1.0, COLOR.r + (b - 0.5) * 0.16);
	float haut = smoothstep(0.16, 0.02, COLOR.r);
	vec3 col = mix(bleu.rgb, clair.rgb, lames * 0.75);
	col = mix(col, vec3(1.0), clamp(fils * 0.72 + bas * 0.85, 0.0, 1.0) * (1.0 - haut * 0.7));
	float bord = smoothstep(0.06, 0.55, COLOR.a + (a - 0.5) * 0.75);
	ALBEDO = col * lumiere.rgb;
	ALPHA = bord * smoothstep(0.0, 0.42, UV.y) * mix(0.84, 1.0, max(fils, bas));
	// l'eau devient un voile leger devant le joueur, et disparait quand la camera la traverse
	ALPHA *= 1.0 - clamp(see_through(wp, CAMERA_POSITION_WORLD, 1.0), 0.0, 1.0) * 0.88;
	ALPHA *= smoothstep(0.7, 2.4, distance(wp, CAMERA_POSITION_WORLD));
}
