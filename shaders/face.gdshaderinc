// Visage dessine par formules : net a toutes les tailles, animable (paupieres, regard, bouche, sourcils).
// Coordonnees p en metres : x vers la gauche du personnage, y depuis la base de la tete.
uniform vec4 iris_color : source_color = vec4(0.36, 0.52, 0.78, 1.0);
uniform vec4 lash_color : source_color = vec4(0.20, 0.12, 0.16, 1.0);
uniform vec4 brow_color : source_color = vec4(0.30, 0.18, 0.16, 1.0);
uniform vec4 mouth_color : source_color = vec4(0.55, 0.22, 0.24, 1.0);
uniform vec4 blush_color : source_color = vec4(0.98, 0.45, 0.42, 1.0);
uniform float blush_amount = 0.45;
uniform int blush_style = 0;       // 0 doux, 1 rond, 2 taches de rousseur, 3 etoile
uniform vec2 eye_pos = vec2(0.090, 0.196);
uniform vec2 eye_size = vec2(0.0335, 0.0440);
uniform vec2 eye_shape = vec2(2.2, 0.52);  // courbure du contour
uniform float eye_tilt = 0.0;
uniform float eye_white = 1.0;
uniform float iris_scale = 1.0;
uniform float lash_width = 0.0062;
uniform int lash_style = 0;
uniform vec2 lids = vec2(1.0, 1.0);  // ouverture haute et basse ; (-0.5, 0.6) = ferme, (0.5, -0.42) = rieur
uniform float lid_slant = 0.0;       // > 0 triste, < 0 fache
uniform vec2 look = vec2(0.0);
uniform vec4 brow = vec4(0.026, 0.0048, 0.0085, 0.0);  // demi-largeur, epaisseur, courbure, pente
uniform vec2 brow_pos = vec2(0.088, 0.262);
uniform vec3 mouth_pos = vec3(0.0, 0.098, 0.024);      // x, y, demi-largeur
uniform float smile = 0.7;
uniform float mouth_open = 0.0;
uniform int mouth_style = 0;         // 0 sourire, 1 chat, 2 petite dent, 3 levres

float eye_profile(float x, float k) {
	float ax = min(abs(x), 1.0);
	return k * pow(max(1.0 - pow(ax, eye_shape.x), 0.0), eye_shape.y);
}

// Distance signee au-dessus de l'arc y = profil(x) * hk.
float arc_dist(vec2 m, float w, float hk) {
	float ex = m.x / w;
	float y = eye_profile(ex, hk);
	float e = 0.04;
	float sl = (eye_profile(ex + e, hk) - eye_profile(ex - e, hk)) / (2.0 * e * w);
	return (m.y - y) / sqrt(1.0 + sl * sl);
}

float seg_dist(vec2 p, vec2 a, vec2 b, float ra, float rb) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t) - mix(ra, rb, t);
}

float cov(float d, float aa) {
	return smoothstep(aa, -aa, d);
}

// Renvoie la couleur finale ; `glow` = reflets lumineux des yeux, `flatten` = zones peu ombrees.
vec3 draw_face(vec2 p, vec3 base, float aa, out float glow, out float flatten) {
	glow = 0.0;
	flatten = 0.0;
	vec3 col = base;
	float s = p.x < 0.0 ? -1.0 : 1.0;

	// --- joues
	vec2 bq = vec2(abs(p.x) - 0.134, p.y - 0.132);
	float soft = exp(-dot(bq / vec2(0.036, 0.024), bq / vec2(0.036, 0.024)));
	if (blush_style == 1) {
		soft = cov(length(bq / vec2(1.25, 1.0)) - 0.0185, aa * 1.5) * 0.85;
	}
	col = mix(col, col * blush_color.rgb * 1.12 + blush_color.rgb * 0.06, soft * blush_amount);
	if (blush_style == 2) {
		float fr = 1.0;
		fr = min(fr, length(bq - vec2(-0.030, 0.008)) - 0.0030);
		fr = min(fr, length(bq - vec2(-0.012, 0.014)) - 0.0034);
		fr = min(fr, length(bq - vec2(-0.018, -0.004)) - 0.0028);
		fr = min(fr, length(bq - vec2(0.004, 0.004)) - 0.0033);
		fr = min(fr, length(bq - vec2(-0.044, 0.016)) - 0.0026);
		col = mix(col, base * vec3(0.72, 0.52, 0.42), cov(fr, aa) * 0.75);
	} else if (blush_style == 3 && s > 0.0) {
		vec2 st = abs(bq - vec2(-0.004, 0.0)) / 0.017;
		float ast = pow(st.x + 0.0001, 0.62) + pow(st.y + 0.0001, 0.62) - 1.0;
		col = mix(col, vec3(1.0, 0.80, 0.38), cov(ast * 0.010, aa));
	}

	// --- yeux
	vec2 q = vec2(p.x - s * eye_pos.x, p.y - eye_pos.y);
	vec2 m = vec2(q.x * s, q.y);
	m.y -= eye_tilt * m.x;
	float near_eye = step(abs(m.x), eye_size.x * 1.9) * step(abs(m.y), eye_size.y * 1.9);
	if (near_eye > 0.5) {
		vec2 mu = vec2(m.x, m.y + lid_slant * m.x * 0.55 * step(0.0, lids.x));
		float dU = arc_dist(mu, eye_size.x, eye_size.y * lids.x);
		float dL = -arc_dist(m, eye_size.x, -eye_size.y * lids.y);
		float side = (abs(m.x) - eye_size.x);
		float inside = cov(max(max(dU, dL), side), aa);
		// globe
		vec3 eye = mix(vec3(0.96, 0.94, 0.98), vec3(0.70, 0.66, 0.82), smoothstep(-0.018, 0.0, dU) * 0.8);
		eye = mix(mix(iris_color.rgb * 0.3, vec3(0.06, 0.03, 0.06), 0.5), eye, eye_white);
		// iris
		vec2 c = vec2(look.x * eye_size.x * 0.30, look.y * eye_size.y * 0.22 - eye_size.y * 0.04);
		vec2 r = eye_size * vec2(0.80, 0.88) * iris_scale;
		vec2 iq = (q - c) / r;
		float id = length(iq);
		float iaa = aa / r.y;
		float t = iq.y * 0.5 + 0.5;
		vec3 ir = mix(iris_color.rgb * 1.30 + 0.05, iris_color.rgb * 0.30, smoothstep(0.12, 0.92, t));
		ir = mix(ir, iris_color.rgb * 0.16, smoothstep(0.80, 0.98, id));
		ir = mix(ir, vec3(0.045, 0.025, 0.055), smoothstep(0.52 + iaa, 0.46 - iaa, length(iq * vec2(1.05, 1.0))));
		// croissant clair en bas de l'iris
		ir += iris_color.rgb * 0.55 * smoothstep(0.55, 0.0, length((iq - vec2(0.0, -0.62)) / vec2(0.75, 0.42)));
		eye = mix(eye, ir, smoothstep(1.0 + iaa, 1.0 - iaa, id));
		// reflets : une petite etoile (signature) et un point
		vec2 h1 = (q - vec2(-0.30 * eye_size.x, 0.36 * eye_size.y)) / (eye_size.x * 0.40);
		float star = pow(abs(h1.x) + 0.0001, 0.70) + pow(abs(h1.y) + 0.0001, 0.70) - 1.0;
		float hl = max(smoothstep(0.10, -0.10, star), smoothstep(0.52, 0.40, length(h1)));
		vec2 h2 = (q - vec2(0.34 * eye_size.x, -0.42 * eye_size.y)) / (eye_size.x * 0.20);
		hl = max(hl, smoothstep(1.05, 0.80, length(h2)) * 0.80);
		eye = mix(eye, vec3(1.0), hl);
		col = mix(col, eye, inside);
		glow = hl * inside;
		flatten = inside;
		// trait des cils
		float ex = clamp(m.x / eye_size.x, -1.15, 1.15);
		float th = lash_width * (0.62 + 0.38 * smoothstep(-0.9, 0.9, ex)) * smoothstep(1.16, 0.86, abs(ex));
		float lash = cov(max(abs(dU - th * 0.30) - th * 0.70, side - lash_width * 0.55), aa);
		// trait fin sous l'oeil
		float low = cov(max(abs(dL) - 0.0013, abs(m.x) - eye_size.x * 0.72), aa) * 0.35 * step(0.3, lids.y);
		if (lash_style > 0) {
			float yo = eye_profile(0.90, eye_size.y * lids.x) - lid_slant * eye_size.x * 0.55;
			vec2 o = vec2(eye_size.x * 0.90, yo);
			float f = seg_dist(m, o, o + vec2(0.0125, 0.0070 + 0.004 * lids.x), 0.0030, 0.0008);
			if (lash_style > 1) {
				float yo2 = eye_profile(0.66, eye_size.y * lids.x) - lid_slant * eye_size.x * 0.40;
				vec2 o2 = vec2(eye_size.x * 0.66, yo2);
				f = min(f, seg_dist(m, o2, o2 + vec2(0.0095, 0.0120 * max(lids.x, 0.35)), 0.0028, 0.0008));
			}
			if (lash_style > 2) {
				vec2 o3 = vec2(eye_size.x * 0.36, eye_profile(0.36, eye_size.y * lids.x));
				f = min(f, seg_dist(m, o3, o3 + vec2(0.0055, 0.0125 * max(lids.x, 0.35)), 0.0026, 0.0008));
			}
			lash = max(lash, cov(f, aa));
		}
		col = mix(col, lash_color.rgb, max(lash, low));
	}

	// --- sourcils
	vec2 b = vec2(abs(p.x) - brow_pos.x, p.y - brow_pos.y);
	float bx = b.x / brow.x;
	if (abs(bx) < 1.3) {
		float cx = clamp(bx, -1.0, 1.0);
		vec2 on = vec2(cx * brow.x, brow.z * (0.5 - cx * cx) + brow.w * cx * brow.x);
		float th = brow.y * mix(1.0, 0.45, smoothstep(-0.2, 1.0, cx));
		col = mix(col, brow_color.rgb, cov(length(b - on) - th, aa) * 0.92);
	}

	// --- bouche
	vec2 mq = p - mouth_pos.xy;
	float mw = mouth_pos.z * mix(1.0, 0.86, mouth_open);
	float mx = mq.x / mw;
	if (abs(mx) < 1.35 && abs(mq.y) < 0.06) {
		float cx = clamp(mx, -1.0, 1.0);
		float u = mouth_style == 1 ? abs(cx) * 2.0 - 1.0 : cx;
		float k = (mouth_style == 1 ? 0.0052 : 0.0115) * smile;
		float yc = k * (u * u - 0.45);
		float d = length(vec2((mx - cx) * mw, mq.y - yc)) - 0.0026;
		if (mouth_open > 0.02) {
			float top = 0.0045 * smile * (cx * cx) + 0.004;
			float bot = top - (0.006 + 0.030 * mouth_open) * sqrt(max(1.0 - cx * cx, 0.0));
			float din = max(max(mq.y - top, bot - mq.y), abs(mq.x) - mw);
			float hole = cov(din, aa);
			vec3 inner = mouth_color.rgb * 0.42;
			float tongue = length((mq - vec2(0.0, bot + 0.0015)) / vec2(mw * 0.62, 0.0125)) - 1.0;
			vec2 tq = mq - vec2(0.0, top - (0.006 + 0.030 * mouth_open));
			tongue = length(tq / vec2(mw * 0.66, 0.0060 + 0.012 * mouth_open)) - 1.0;
			inner = mix(inner, vec3(0.88, 0.36, 0.38), smoothstep(0.12, -0.12, tongue));
			inner = mix(inner, vec3(0.98, 0.95, 0.94), cov(max(mq.y - top, top - 0.0055 - mq.y), aa) * step(0.35, mouth_open) * step(0.0, smile));
			col = mix(col, inner, hole);
			col = mix(col, mouth_color.rgb * 0.75, cov(abs(din) - 0.0016, aa));
		} else {
			col = mix(col, mouth_color.rgb * 0.85, cov(d, aa));
			if (mouth_style == 2) {
				vec2 tq = mq - vec2(mw * 0.45, k * (0.2 - 0.45) - 0.0010);
				float tooth = max(abs(tq.x) - 0.0034 * clamp(1.0 + tq.y / 0.0075, 0.0, 1.0), abs(tq.y + 0.0035) - 0.0036);
				col = mix(col, vec3(1.0, 0.98, 0.96), cov(tooth, aa));
			} else if (mouth_style == 3) {
				vec2 lq = mq - vec2(0.0, k * (cx * cx - 0.45) - 0.0052);
				float lip = length(lq / vec2(mw * 0.62, 0.0050)) - 1.0;
				col = mix(col, mix(base, mouth_color.rgb * 1.35, 0.65), smoothstep(0.25, -0.15, lip) * 0.8);
				col = mix(col, mouth_color.rgb * 0.85, cov(d, aa));
			}
		}
	}
	return col;
}
