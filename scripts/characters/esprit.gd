class_name Esprit
extends RefCounted
## Ce qui se passe dans la tête d'un villageois : cinq envies qui montent avec le temps, un caractère, des amitiés et
## quelques souvenirs. Il choisit ce qu'il fait d'après tout cela, sans jamais suivre un horaire écrit d'avance.
## Tout se calcule sur le téléphone : ni internet, ni service extérieur.

## envies, de 0 (comblée) à 1 (pressante), et ce qu'elles gagnent par heure de jeu
const ENVIES := {"energie": 0.05, "compagnie": 0.11, "jeu": 0.08, "faim": 0.09, "curiosite": 0.07}
## ce que chaque occupation apaise
const APAISE := {
	"flaner": {"curiosite": 0.2, "energie": 0.1}, "explorer": {"curiosite": 0.45}, "courir": {"jeu": 0.35}, "banc": {"energie": 0.4}, "lire": {"curiosite": 0.35, "energie": 0.2},
	"feu": {"compagnie": 0.3, "energie": 0.2}, "sieste": {"energie": 0.8}, "plage": {"energie": 0.3, "curiosite": 0.1}, "vue": {"curiosite": 0.3, "energie": 0.1}, "observer": {"curiosite": 0.5},
	"bavarder": {"compagnie": 0.55}, "blague": {"compagnie": 0.5, "jeu": 0.2}, "fleurs": {"jeu": 0.25}, "insectes": {"curiosite": 0.35, "jeu": 0.2}, "potager": {"jeu": 0.25}, "peche": {"jeu": 0.35, "energie": 0.15},
	"rocher": {"jeu": 0.25}, "cueillir": {"faim": 0.45}, "danse": {"jeu": 0.6}, "musique": {"jeu": 0.5}, "peindre": {"curiosite": 0.3, "jeu": 0.3}, "sport": {"jeu": 0.4}, "abri": {"energie": 0.2},
	"visite": {"compagnie": 0.75}, "courses": {"curiosite": 0.45, "faim": 0.1}, "cafe": {"faim": 0.8, "compagnie": 0.25}, "balade": {"jeu": 0.5, "curiosite": 0.4}, "regarder": {"compagnie": 0.4, "curiosite": 0.25},
	"aider": {"compagnie": 0.35}, "jouer": {"jeu": 0.6},
	"vitrine": {"curiosite": 0.4}, "fontaine": {"energie": 0.25, "compagnie": 0.1}, "quai": {"energie": 0.3, "curiosite": 0.15}, "photo": {"curiosite": 0.3, "jeu": 0.2}, "manger": {"faim": 0.8, "compagnie": 0.1}, "roue": {"jeu": 0.4, "curiosite": 0.2},
}
## occupations ouvertes à tous, en plus de celles que chacun préfère
const POUR_TOUS := {"visite": 2.0, "courses": 1.6, "cafe": 1.8, "balade": 2.0, "regarder": 1.5, "aider": 1.0, "jouer": 1.6, "bavarder": 1.6}
const NOMS := {
	"flaner": "se promène", "explorer": "explore l'île", "courir": "court dans tous les sens", "banc": "se repose sur un siège", "lire": "lit au calme", "feu": "se réchauffe près du feu", "sieste": "fait la sieste", "plage": "regarde la mer",
	"vue": "admire la vue", "observer": "observe le ciel", "bavarder": "bavarde", "blague": "raconte des blagues", "fleurs": "arrose les fleurs", "insectes": "cherche des insectes", "potager": "s'occupe du potager", "peche": "pêche",
	"rocher": "casse un caillou", "cueillir": "cherche des fruits", "danse": "danse", "musique": "bat la mesure", "peindre": "peint le paysage", "sport": "s'échauffe", "abri": "s'abrite", "visite": "rend visite à quelqu'un",
	"courses": "fait des courses", "cafe": "goûte au café", "balade": "se balade en roulant", "regarder": "te regarde faire", "aider": "arrose ton potager", "jouer": "joue", "promenade": "se promène à deux", "pique_nique": "pique-nique", "etoiles": "compte les étoiles",
	"vitrine": "fait du lèche-vitrines", "fontaine": "prend l'air à la fontaine", "quai": "regarde passer les bateaux", "photo": "prend la pose", "manger": "mange un morceau", "roue": "regarde tourner la Grande Roue"}
const VEHICULES := {"sport": "roller", "courir": "roller", "explorer": "velo", "danse": "skateboard", "musique": "skateboard", "blague": "skateboard", "fleurs": "velo", "lire": "trottinette", "observer": "trottinette", "peche": "velo", "cueillir": "velo", "vue": "trottinette"}
const SOUVENIRS := 8

var who := ""
var envie := {}
var recent: Array = []
var now := ""                        ## ce qu'il fait en ce moment


func _init(w := "") -> void:
	who = w
	var r := RandomNumberGenerator.new()
	r.seed = hash("envies" + w)
	for k: String in ENVIES:
		envie[k] = r.randf_range(0.25, 0.65)


func pass_time(hours: float) -> void:
	for k: String in ENVIES:
		envie[k] = clampf(float(envie[k]) + float(ENVIES[k]) * hours, 0.0, 1.0)


func did(kind: String) -> void:
	## Il commence une occupation : l'envie qui allait avec retombe.
	now = kind
	recent.append(kind)
	if recent.size() > 4:
		recent.pop_front()
	var a: Dictionary = APAISE.get(kind, {})
	for k: String in a:
		envie[k] = maxf(0.0, float(envie[k]) - float(a[k]))


func pull(kind: String, taste: float) -> float:
	## À quel point cette occupation l'attire maintenant : son goût, ses envies, et l'envie de changer.
	var a: Dictionary = APAISE.get(kind, {})
	var need := 0.0
	var sum := 0.0
	for k: String in a:
		need += float(envie[k]) * float(a[k])
		sum += float(a[k])
	var w := taste * (0.35 + 1.9 * (need / sum if sum > 0.0 else 0.4))
	return w * (0.25 if recent.has(kind) else 1.0)


static func favorite(w: String) -> String:
	var v: Dictionary = Db.habitants[w].get("vie", {"flaner": 1})
	var best := ""
	for k: String in v:
		if best == "" or int(v[k]) > int(v[best]):
			best = k
	return best


static func vehicle(w: String) -> Array:
	## Son véhicule et sa couleur, toujours les mêmes.
	var id: String = VEHICULES.get(favorite(w), "")
	if id == "":
		id = Vehicules.sold()[absi(hash("roues" + w)) % Vehicules.sold().size()]
	return [id, absi(hash("teinte" + w)) % Db.vehicules[id]["var"].size()]


# --- amitiés entre eux, et souvenirs -----------------------------------------------------------------------------

static func _pair_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func bond(a: String, b: String) -> int:
	return int(Jeu.state.get_or_add("liens", {}).get(_pair_key(a, b), 0))


static func befriend(a: String, b: String, n: int) -> void:
	var l: Dictionary = Jeu.state.get_or_add("liens", {})
	l[_pair_key(a, b)] = clampi(int(l.get(_pair_key(a, b), 0)) + n, 0, 100)


static func best_friend(w: String) -> String:
	var best := ""
	for o: String in Db.habitants:
		if o != w and Habitants.state(o) != "" and bond(w, o) >= 12 and (best == "" or bond(w, o) > bond(w, best)):
			best = o
	return best


static func bond_word(n: int) -> String:
	return "vient de rencontrer" if n < 12 else ("s'entend bien avec" if n < 40 else ("est très proche de" if n < 75 else "est inséparable de"))


static func remember(w: String, genre: String, other := "", x := "") -> void:
	if Citadins.is_one(w) and Jeu.abroad():
		if not Jeu.flag("rencontre_" + w):
			return                       # on ne retient que la vie de ceux que l'on connaît
	elif not Jeu.state.habitants.has(w):
		return
	var l: Array = _card(w).get_or_add("journal", [])
	l.append([Clock.today(), genre, other, x])
	while l.size() > SOUVENIRS:
		l.pop_front()


static func _card(w: String) -> Dictionary:
	## Où sont rangés ses souvenirs : avec les gens de l'île, ou avec ceux de la ville.
	return Ville.store().get_or_add("gens", {}).get_or_add(w, {}) if Citadins.is_one(w) and Jeu.abroad() else Jeu.state.habitants.get(w, {})


static func memories(w: String) -> Array:
	return _card(w).get("journal", [])


static func shared_memory(a: String, b: String) -> String:
	## Un moment vécu ensemble ces derniers jours.
	var l := memories(a).filter(func(m: Array) -> bool: return m[2] == b and m[1] in ["chez", "balade", "peche", "cafe", "danse"] and Clock.today() - int(m[0]) <= 7)
	return "" if l.is_empty() else String(l[randi() % l.size()][1])
