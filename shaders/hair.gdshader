shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_back;
#include "res://shaders/soft_light.gdshaderinc"
// Cheveux en meches (tools/art/coiffures.py). UV.x : d'un bord a l'autre de la meche ; UV.y : de la racine a la pointe.
// COLOR.r : 1 a la racine, 0 a la pointe ; COLOR.g : nuance de la meche ; COLOR.b : 1 sur une meche, 0 sur le crane.

uniform vec4 hair_color : source_color = vec4(0.36, 0.22, 0.18, 1.0);
uniform vec4 tip_color : source_color = vec4(0.62, 0.40, 0.30, 1.0);
uniform float gloss = 0.55;
uniform float eclat = 0.0;                  // une coiffure de lumiere (la Galerie des Merveilles) : pointes qui luisent, etincelles qui courent
// Quand un chapeau est porte, les cheveux au-dessus de ce plan (espace tete) sont caches.
uniform vec4 hat_plane = vec4(0.0, 1.0, 0.0, 10.0);
// Sous un casque de verre, la coiffure se tasse pour tenir dans la boule : centre (espace tete) et rayon.
uniform vec4 bocal = vec4(0.0);

varying vec3 hp;

void vertex() {
	if (hat_plane.w < 5.0) {
		// juste sous le bord du chapeau, les cheveux se tassent : ils ne traversent plus le tissu
		float s = dot(VERTEX, hat_plane.xyz) - hat_plane.w;
		float y = (VERTEX.y - 0.220) / 0.206;
		float k = sqrt(max(1.0 - y * y, 0.02));                  // tour de tete a cette hauteur
		vec2 q = VERTEX.xz - vec2(0.0, 0.004);
		float r = length(q / (vec2(0.224, 0.206) * k + 0.0125));
		float t = smoothstep(-0.075, -0.016, s);
		if (r > 1.0) {
			VERTEX.xz = mix(q, q / r, t) + vec2(0.0, 0.004);
		}
	}
	if (bocal.w > 0.0) {
		vec3 v = VERTEX - bocal.xyz;
		float d = length(v);
		float dedans = bocal.w * 0.80;
		float marge = bocal.w * 0.155;
		if (d > dedans) {
			VERTEX = bocal.xyz + v / d * (dedans + marge * (1.0 - exp(-(d - dedans) / marge)));
		}
	}
	hp = VERTEX;
}

void fragment() {
	if (dot(hp, hat_plane.xyz) > hat_plane.w) {
		discard;
	}
	float ao = COLOR.a;
	float brin = COLOR.b;
	// des stries fines, plus serrees au milieu de la meche, qui s'effacent de loin
	float x = UV.x * 2.0 - 1.0;
	float net = clamp(1.0 - fwidth(UV.x) * 9.0, 0.0, 1.0) * brin;
	float stries = sin(x * 15.0 + COLOR.g * 20.0) * 0.5 + sin(x * 31.0 + COLOR.g * 47.0 + UV.y * 2.0) * 0.5;
	float bord = smoothstep(0.62, 1.0, abs(x)) * brin;
	vec3 col = mix(hair_color.rgb, tip_color.rgb, smoothstep(0.62, 0.0, COLOR.r) * 0.80);
	col *= 1.0 + (COLOR.g - 0.5) * 0.20 * brin;                  // chaque meche a sa nuance
	col *= 1.0 + stries * 0.085 * net;
	col *= 1.0 - bord * 0.20;                                    // le creux entre deux meches
	col *= mix(vec3(0.34, 0.31, 0.42), vec3(1.0), smoothstep(0.10, 0.95, ao));
	// un anneau de lumiere sur l'arrondi de la tete
	float ecart = (hp.y - 0.345 - stries * 0.006 * net - (COLOR.g - 0.5) * 0.020) / 0.030;
	float anneau = exp(-ecart * ecart) * smoothstep(0.35, 0.9, ao) * brin;
	ALBEDO = col;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float f = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 ciel = hemi(wn);
	EMISSION = col * ciel * mix(0.42, 1.0, ao) * 0.66 + (col + rim_tint.rgb * 0.18) * pow(f, 3.0) * 0.26 * smoothstep(0.2, 0.8, ao)
		+ mix(col, vec3(1.0, 0.97, 0.90), 0.45) * anneau * ciel * 0.26;
	if (eclat > 0.0) {
		float bout = smoothstep(0.75, 0.0, COLOR.r) * brin;
		float file = fract(UV.y * 1.2 - TIME * 0.35 + COLOR.g * 7.0);
		float etincelle = smoothstep(0.10, 0.0, abs(file - 0.5)) * smoothstep(0.55, 0.0, abs(x)) * step(0.35, COLOR.g);
		EMISSION += eclat * (tip_color.rgb * (0.10 + 0.55 * bout) + vec3(1.0, 0.98, 0.92) * etincelle * 0.55);
	}
}

void light() {
	DIFFUSE_LIGHT += epaule(ALBEDO, soft_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_IS_DIRECTIONAL, LIGHT_COLOR, 0.34), LIGHT_IS_DIRECTIONAL);
	// reflet doux et large, un peu colore
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(clamp(dot(NORMAL, h), 0.0, 1.0), 18.0) * smoothstep(0.0, 0.2, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * s * gloss * ATTENUATION;
}
