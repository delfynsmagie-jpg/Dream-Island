shader_type spatial;
render_mode unshaded, shadows_disabled;
// Tout ce qui vit dans un bassin du musée : le corps ondule, les algues se balancent, la lumière des vagues court sur les dos,
// et plus c'est loin de la vitre, plus c'est bleu.
uniform sampler2D vagues : repeat_enable, filter_linear_mipmap, hint_default_black;
uniform vec4 teinte_a : source_color = vec4(1.0);
uniform vec4 teinte_b : source_color = vec4(1.0);
uniform vec4 teinte_c : source_color = vec4(1.0);
uniform float longueur = 1.0;            // du nez à la queue, dans le repère du modèle
uniform float milieu = 0.0;
uniform float demi = 0.2;                // demi-largeur du corps
uniform float ondule = 0.0;              // balancement de la queue
uniform float ondes = 3.4;               // combien d'ondes le long du corps
uniform float ailes = 0.0;               // les raies battent des ailes
uniform float souffle = 0.0;             // les méduses se gonflent
uniform float allure = 5.0;
uniform float graine = 0.0;
uniform float souplesse = 0.0;           // les plantes : de plus en plus fort vers le haut
uniform float devant = 0.0;              // la vitre
uniform float derriere = -6.4;           // le fond du bassin
uniform float voile = 0.62;
uniform float plancher = 0.0;
uniform float plafond = 4.6;
uniform vec3 eau_haut : source_color = vec3(0.42, 0.80, 0.94);
uniform vec3 eau_bas : source_color = vec3(0.10, 0.36, 0.70);
varying vec3 wp;
varying vec3 wn;

void vertex() {
	if (ondule > 0.0) {
		float t = clamp(0.5 - (VERTEX.x - milieu) / longueur, 0.0, 1.0);          // 0 : le nez ; 1 : le bout de la queue
		float a = TIME * allure + graine - t * ondes;
		float k = ondule * (0.10 + t * t);
		VERTEX.z += sin(a) * k;
		NORMAL.x += cos(a) * k * ondes / longueur * 0.8;
	}
	if (ailes > 0.0) {
		float w = clamp(abs(VERTEX.z) / demi, 0.0, 1.0);
		VERTEX.y += ailes * w * w * sin(TIME * allure + graine - w * 1.2);
	}
	if (souffle > 0.0) {
		float s = sin(TIME * allure + graine);
		VERTEX.xz *= 1.0 + s * souffle;
		VERTEX.y *= 1.0 - s * souffle * 0.7;
	}
	if (souplesse > 0.0) {
		vec3 w = MODEL_MATRIX[3].xyz;
		float k = VERTEX.y * VERTEX.y * souplesse;
		float a = TIME * 0.75 + w.x * 0.9 + w.z * 0.6 + VERTEX.y * 0.55;
		VERTEX.x += sin(a) * k;
		VERTEX.z += cos(a * 0.8 + 1.3) * k * 0.55;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	int z = int(UV2.x + 0.5);
	if (z == 1) {
		c *= teinte_a.rgb;
	} else if (z == 2) {
		c *= teinte_b.rgb;
	} else if (z == 3) {
		c *= teinte_c.rgb;
	}
	vec3 pure = c;
	vec3 n = normalize(wn);
	float haut = smoothstep(-0.75, 0.95, n.y + n.z * 0.30);
	c *= mix(vec3(0.42, 0.52, 0.80), vec3(1.08, 1.10, 1.06), haut) * mix(0.58, 1.0, COLOR.a);
	float a = texture(vagues, wp.xz * 0.150 + vec2(TIME * 0.021, TIME * 0.013)).r;
	float b = texture(vagues, wp.xz * 0.171 + vec2(-TIME * 0.017, TIME * 0.023) + 0.37).r;
	float ride = pow(clamp(1.0 - abs(a - b) * 5.0, 0.0, 1.0), 4.0) * smoothstep(-0.15, 0.75, n.y);
	c += vec3(0.62, 0.95, 1.0) * ride * 0.30;
	float bord = pow(clamp(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.6);
	c += vec3(0.40, 0.78, 1.0) * bord * 0.22;
	float loin = smoothstep(devant - 0.6, derriere, wp.z) * voile;
	c = mix(c, mix(eau_bas, eau_haut, clamp((wp.y - plancher) / (plafond - plancher), 0.0, 1.0)), loin);
	c += pure * UV2.y * 0.55;
	ALBEDO = c;
}
