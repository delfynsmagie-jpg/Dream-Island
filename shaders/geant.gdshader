shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled, blend_mix;
// Un géant qui nage juste sous la surface : on le voit à travers l'eau, plus bleu là où il est plus profond. La nuit, ses taches brillent.
// Dessiné après la mer (render_priority), qui n'écrit pas sa profondeur : le bateau et les îlots, eux, passent bien devant.
global uniform float night;
uniform float force : hint_range(0.0, 1.0) = 0.0;      // 0 : au fond, on ne le voit pas ; 1 : juste sous la surface
uniform float longueur = 9.0;
uniform float ondule = 0.4;             // balancement de la queue, en mètres
uniform float ondes = 4.4;              // combien d'ondes le long du corps
uniform float battement = 0.0;          // les deux nageoires du poisson-lune, qui saluent
uniform float allure = 1.2;
uniform float graine = 0.0;
uniform vec3 eau : source_color = vec3(0.10, 0.44, 0.74);
uniform vec3 lueur : source_color = vec3(0.72, 0.95, 1.0);
varying float brille;
varying vec3 au_monde;
varying vec3 vers;

void vertex() {
	float t = clamp(0.5 - VERTEX.x / longueur, 0.0, 1.0);          // 0 : le nez ; 1 : le bout de la queue
	float a = sin(TIME * allure + graine - t * ondes);
	float c = cos(TIME * allure + graine - t * ondes);
	VERTEX.z += a * ondule * (0.12 + t * t);
	NORMAL.x += c * ondule * t * 0.5;
	float loin = clamp((abs(VERTEX.z) - 1.3) / 1.8, 0.0, 1.0);
	VERTEX.y += battement * loin * loin * sin(TIME * 0.9 + graine + (VERTEX.z > 0.0 ? 0.0 : 0.5));
	brille = UV2.y;
	au_monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vers = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float jour = 1.0 - night;
	float l = 0.52 + 0.48 * clamp(dot(normalize(vers), normalize(vec3(0.35, 0.86, 0.36))), 0.0, 1.0);
	vec3 c = COLOR.rgb * l * mix(0.75, 1.0, COLOR.a);
	// les vagues font danser la lumière sur son dos
	vec2 q = au_monde.xz * 1.15;
	float d = sin(q.x * 1.9 + TIME * 1.1 + sin(q.y * 1.3 + TIME * 0.7) * 1.4) * sin(q.y * 2.1 - TIME * 0.9 + sin(q.x * 1.1 - TIME * 0.5) * 1.6);
	c += vec3(0.75, 0.95, 1.0) * smoothstep(0.55, 1.0, abs(d)) * 0.16 * jour * step(0.0, vers.y);
	float fond = clamp(0.24 - au_monde.y * 0.42, 0.0, 0.72);          // plus c'est profond, plus c'est bleu
	fond = au_monde.y > 0.02 ? 0.0 : fond;                            // l'aileron, lui, est dehors
	c = mix(c, eau, fond) * mix(1.0, 0.42, night);
	c = mix(c, c * vec3(0.72, 0.84, 1.18), night);
	c += lueur * brille * (0.05 + night * 0.95);
	ALBEDO = c;
	ALPHA = force * mix(0.97, 0.80, fond);
}
