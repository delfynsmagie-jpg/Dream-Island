// Rend transparent (par tramage) ce qui cache le joueur ou colle a la camera.
global uniform vec3 player_pos;

float dither4(vec2 fc) {
	// trame de Bayer 4x4 calculee sans tableau : bien plus leger sur telephone
	vec2 a = floor(mod(fc, 4.0));
	vec2 b = floor(a * 0.5);
	return fract(b.x * 0.5 + b.y * b.y * 0.75) * 0.25 + fract(a.x * 0.5 + a.y * a.y * 0.75) + 0.03125;
}

// `couloir` : largeur du passage degage autour du regard (1 = normal, moins pour les petits decors)
float see_through(vec3 wp, vec3 cam, float couloir) {
	vec3 to = player_pos + vec3(0.0, 0.62, 0.0) - cam;
	float tl = length(to);
	vec3 dir = to / max(tl, 0.001);
	vec3 f = wp - cam;
	float along = dot(f, dir);
	float perp = length(f - dir * along) / couloir;
	float hide = smoothstep(1.45, 0.75, perp) * step(along, tl - 0.75) * step(0.0, along);
	// ce qui touche la camera disparait tout a fait, le reste garde un leger voile
	return max(hide * 0.92, smoothstep(3.5, 2.3, length(f) / couloir) * 1.1);
}
