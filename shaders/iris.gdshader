shader_type canvas_item;
// Fondu en iris : une etoile s'ouvre ou se referme sur l'ecran. La signature des transitions du jeu.
uniform float ouverture = 0.0;
uniform vec2 centre = vec2(0.5, 0.5);
uniform float aspect = 2.2;
uniform vec4 nuit : source_color = vec4(0.137, 0.118, 0.255, 1.0);
uniform vec4 lisere : source_color = vec4(1.0, 0.85, 0.55, 1.0);

void fragment() {
	vec2 p = (UV - centre) * vec2(aspect, 1.0);
	float tour = (1.0 - ouverture) * 0.9;
	p = mat2(vec2(cos(tour), sin(tour)), vec2(-sin(tour), cos(tour))) * p;
	float a = atan(p.x, -p.y);
	float k = cos(a * 5.0) * 0.5 + 0.5;
	float r = ouverture * ouverture * 3.4;
	float d = length(p) - r * mix(0.60, 1.0, k * k);
	float dehors = smoothstep(-0.004, 0.004, d);
	float bord = smoothstep(0.034, 0.028, d) * step(0.002, ouverture) * step(ouverture, 0.995);
	vec3 col = mix(nuit.rgb, lisere.rgb, bord);
	COLOR = vec4(col, dehors);
}
