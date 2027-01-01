// Rien ne s'ouvre pour montrer le joueur : derriere une maison, un arbre ou un objet, on est cache, et c'est tout.
// Ce fichier ne sert plus qu'a faire disparaitre un objet EN ENTIER : un arbre colle a la camera, un fantome, un meuble contre l'objectif, un batiment dans lequel elle se trouve.
float decoupe(vec3 p) {
	// seuil de disparition en larges taches douces : l'objet s'en va d'un bloc, sans se couvrir de points
	return 0.5 + 0.09 * (sin(p.x * 5.3 + p.y * 3.1) + sin(p.z * 4.7 - p.y * 4.3 + p.x * 1.7));
}
