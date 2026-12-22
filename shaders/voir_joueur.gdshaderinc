// Rend transparent (par tramage) ce qui cache le joueur ou colle a la camera.
global uniform vec3 player_pos;

float dither4(vec2 fc) {
	int x = int(mod(fc.x, 4.0));
	int y = int(mod(fc.y, 4.0));
	int i = x + y * 4;
	float m[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };
	return (m[i] + 0.5) / 16.0;
}

float see_through(vec3 wp, vec3 cam) {
	vec3 to = player_pos + vec3(0.0, 0.62, 0.0) - cam;
	float tl = length(to);
	vec3 dir = to / max(tl, 0.001);
	vec3 f = wp - cam;
	float along = dot(f, dir);
	float perp = length(f - dir * along);
	float hide = smoothstep(1.45, 0.75, perp) * step(along, tl - 0.75) * step(0.0, along);
	// ce qui touche la camera disparait tout a fait, le reste garde un leger voile
	return max(hide * 0.92, smoothstep(3.5, 2.3, length(f)) * 1.1);
}
