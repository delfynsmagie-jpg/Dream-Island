shader_type canvas_item;
// Une image aux coins ronds.
uniform vec2 taille = vec2(436.0, 286.0);
uniform float rayon = 28.0;

void fragment() {
	vec2 p = abs(UV * taille - taille * 0.5) - (taille * 0.5 - rayon);
	float d = length(max(p, vec2(0.0))) + min(max(p.x, p.y), 0.0) - rayon;
	COLOR = texture(TEXTURE, UV);
	COLOR.a *= clamp(0.5 - d, 0.0, 1.0);
}
