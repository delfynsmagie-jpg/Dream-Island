shader_type spatial;
render_mode unshaded, shadows_disabled;
// Un écran qui brille tout seul (le grand panneau de la ville). Son image n'a pas de version réduite : vue de loin, les lettres
// scintilleraient. On prend donc la moyenne de neuf points répartis dans le pixel.
uniform sampler2D image : filter_linear, repeat_disable;
uniform float eclat = 1.0;

void fragment() {
	vec2 a = dFdx(UV) * 0.33;
	vec2 b = dFdy(UV) * 0.33;
	vec3 c = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			c += texture(image, UV + a * float(i) + b * float(j)).rgb;
		}
	}
	ALBEDO = c * (eclat / 9.0);
}
