shader_type spatial;
render_mode unshaded, cull_disabled;
// Nappe d'eau qui passe la levre d'une falaise et tombe. UV = largeur et chemin parcouru en metres ;
// COLOR.r = avancee (0 en haut, 1 en bas), COLOR.g = longueur de la chute / 8, COLOR.b = 1 si elle finit dans l'eau, 0 sur l'herbe, COLOR.a = bords.
uniform sampler2D vagues : filter_linear_mipmap, repeat_enable;
uniform vec4 lumiere : source_color = vec4(1.0);
uniform vec4 bleu : source_color = vec4(0.36, 0.74, 0.90, 1.0);
uniform vec4 clair : source_color = vec4(0.72, 0.93, 0.98, 1.0);

varying vec3 wp;

void vertex() {
	float k = smoothstep(0.20, 0.45, COLOR.r) * smoothstep(1.0, 0.85, COLOR.r);
	VERTEX.y += sin(UV.y * 4.0 - TIME * 8.0 + UV.x * 5.0) * 0.018 * k;
	VERTEX.xz += vec2(sin(UV.x * 7.0 + TIME * 3.0), cos(UV.x * 5.0 - TIME * 2.6)) * 0.012 * k;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float reste = (1.0 - COLOR.r) * COLOR.g * 8.0;               // metres avant l'arrivee
	// l'eau accelere en tombant : les dessins s'etirent vers le bas
	float y = sqrt(UV.y + 0.35) * 0.62;
	float ondule = (texture(vagues, vec2(UV.x * 0.21, y * 0.24 - TIME * 0.21)).a - 0.5) * 0.10;
	float x = UV.x + ondule;
	float a = texture(vagues, vec2(x * 0.72, y * 0.46 - TIME * 0.44)).a;
	float b = texture(vagues, vec2(x * 1.55 + 0.4, y * 0.62 - TIME * 0.66)).a;
	float d = texture(vagues, vec2(x * 0.36 + 0.7, y * 0.24 - TIME * 0.27)).a;
	float n = a * 0.55 + b * 0.55;
	float w = max(fwidth(n), 0.02);
	float fils = smoothstep(0.555 - w, 0.555 + w, n);            // filets blancs, aux bords nets
	float lames = smoothstep(0.40, 0.64, d);                     // larges lames plus claires
	float ombre = smoothstep(0.42, 0.30, n);                     // creux entre deux filets
	float bas = smoothstep(0.62, 0.10, reste + (b - 0.5) * 0.75 + (a - 0.5) * 0.35);
	float crete = smoothstep(0.10, 0.0, abs(UV.y - 0.56 - (a - 0.5) * 0.22)) * 0.75;      // l'ecume se forme en basculant
	float haut = smoothstep(0.62, 0.40, UV.y);                   // avant la levre, c'est encore la riviere
	vec3 col = mix(bleu.rgb, clair.rgb, clamp(lames * 0.75 + COLOR.r * 0.25, 0.0, 1.0));
	col *= 1.0 - ombre * 0.12;
	col = mix(col, vec3(1.0), clamp(fils * 0.85 * (1.0 - haut) + bas + crete, 0.0, 1.0));
	// bords dechiquetes par les filets, jamais une ligne droite
	float bord = smoothstep(0.10, 0.34, COLOR.a + (b - 0.5) * 0.65 + (a - 0.5) * 0.35);
	ALBEDO = col * lumiere.rgb;
	ALPHA = bord * smoothstep(0.0, 0.42, UV.y) * mix(0.86, 1.0, max(fils, bas));
	// sur un sol sec, elle se perd dans la brume au lieu de s'arreter net
	ALPHA *= 1.0 - (1.0 - COLOR.b) * smoothstep(0.74, 0.97, COLOR.r + (b - 0.5) * 0.16);
	// elle disparait quand la camera la traverse
	ALPHA *= smoothstep(0.7, 2.4, distance(wp, CAMERA_POSITION_WORLD));
}
