// Ouvre ce qui cache le joueur ou colle a la camera.
global uniform vec3 player_pos;

float decoupe(vec3 p) {
	// seuil de disparition en larges taches douces : un objet s'ouvre avec un bord net, au lieu de se couvrir de points
	return 0.5 + 0.09 * (sin(p.x * 5.3 + p.y * 3.1) + sin(p.z * 4.7 - p.y * 4.3 + p.x * 1.7));
}

// `couloir` : largeur du passage degage autour du regard (1 = normal, moins pour les petits decors)
// `masque` : 0 quand l'objet entier ne cache pas le joueur : rien ne s'ouvre pour rien
float see_through_if(vec3 wp, vec3 cam, float couloir, float masque) {
	vec3 to = player_pos + vec3(0.0, 0.62, 0.0) - cam;
	float tl = length(to);
	vec3 dir = to / max(tl, 0.001);
	vec3 f = wp - cam;
	float along = dot(f, dir);
	float perp = length(f - dir * along) / couloir;
	float hide = smoothstep(1.45, 0.75, perp) * step(along, tl - 0.75) * step(0.0, along);
	// ce qui touche la camera disparait tout a fait, le reste garde un leger voile
	return max(hide * 0.92 * masque, smoothstep(3.5, 2.3, length(f) / couloir) * 1.1);
}

float see_through(vec3 wp, vec3 cam, float couloir) {
	return see_through_if(wp, cam, couloir, 1.0);
}
