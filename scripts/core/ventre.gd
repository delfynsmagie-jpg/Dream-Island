class_name Ventre
extends RefCounted
## Faim et soif : deux jauges qui descendent doucement en jouant, et que l'on remplit en mangeant et en buvant.
## Vides, elles fatiguent : on marche moins vite, c'est tout. On ne perd rien, on ne tombe jamais malade.

const PLEIN := 100.0
const FAIM := 45.0                   ## minutes de jeu pour vider la jauge, sans se presser
const SOIF := 34.0
const BAS := 25.0                    ## en dessous, une petite alerte
const GORGEE := 40.0                 ## une gorgée d'eau fraîche, toujours gratuite
const NUIT := 18.0                   ## une nuit de sommeil creuse un peu
const LENT := 0.70                   ## allure de quelqu'un qui a le ventre vide

## ce que chaque chose apporte : [faim, soif]
const APPORTS := {
	"pomme": [14, 8], "poire": [14, 10], "orange": [10, 18], "peche": [12, 12], "citron": [4, 16], "cerise": [8, 6], "fraise": [8, 8], "noix_coco": [10, 34],
	"tomate": [8, 10], "carotte": [12, 4], "mais": [14, 2], "salade": [8, 8], "radis": [6, 6], "petit_pois": [10, 2], "haricot": [10, 2], "concombre": [6, 16],
	"chou": [10, 6], "betterave": [12, 4], "poireau": [10, 4], "poivron": [8, 8], "aubergine": [10, 4], "pasteque": [14, 34],
	"pain": [38, 0], "confiture": [18, 0], "compote": [22, 12], "crepes": [40, 0], "pop_corn": [20, -4], "chips": [20, -4], "glace": [16, 16], "madeleines": [30, 0],
	"flan": [32, 6], "omelette": [46, 0], "quiche": [52, 0], "gratin": [56, 4], "pizza": [60, 0], "ratatouille": [48, 10], "chou_farci": [58, 4], "tarte_pomme": [44, 4],
	"tarte_fraise": [44, 6], "gateau_carotte": [46, 0], "gateau_etoile": [60, 0], "pain_epices": [40, 0], "salade_composee": [40, 14], "poisson_grille": [50, 0],
	"brochette": [46, 0], "brochette_lune": [56, 4], "risotto_lune": [62, 8], "soupe_courge": [38, 34], "soupe_algues": [34, 34], "veloute_poireau": [36, 34], "veloute_lune": [42, 40],
	"jus_orange": [6, 50], "limonade": [4, 55], "jus_pasteque": [6, 60], "chocolat_chaud": [16, 38], "the_fleurs": [2, 50], "tisane_miel": [6, 50], "sirop_lune": [6, 70],
}


static func on() -> bool:
	## Coupées dans les réglages, sur une île créative ou en visite de l'île terminée : tout reste plein.
	return Settings.get_v("faim") and not Jeu.creative() and not Jeu.state.get("vitrine", false)


static func faim() -> float:
	return float(Jeu.state.ventre.faim) if on() else PLEIN


static func soif() -> float:
	return float(Jeu.state.ventre.soif) if on() else PLEIN


static func empty() -> bool:
	return faim() <= 0.5 or soif() <= 0.5


static func gives(id: String) -> Array:
	## [faim, soif] ; un plat inconnu nourrit quand même.
	if APPORTS.has(id):
		return APPORTS[id]
	var it: Dictionary = Db.items.get(id, {})
	return [30, 4] if it.get("type", "") == "plat" else ([8, 6] if it.get("mangeable", false) else [0, 0])


static func is_food(id: String) -> bool:
	var it: Dictionary = Db.items.get(id, {})
	return it.get("mangeable", false) or it.get("type", "") == "plat"


static func take(id: String) -> Array:
	## Mange ou boit quelque chose ; rend ce que les jauges ont vraiment gagné.
	var g := gives(id)
	return _add(float(g[0]), float(g[1]))


static func drink() -> Array:
	return _add(0.0, GORGEE)


static func pass_time(seconds: float, effort := 1.0) -> void:
	_add(-PLEIN * seconds / (FAIM * 60.0) * effort, -PLEIN * seconds / (SOIF * 60.0) * effort)


static func night() -> void:
	## Au réveil, on a un petit creux, jamais le ventre vide.
	var v: Dictionary = Jeu.state.ventre
	v.faim = maxf(float(v.faim) - NUIT, minf(float(v.faim), 12.0))
	v.soif = maxf(float(v.soif) - NUIT, minf(float(v.soif), 12.0))


static func _add(f: float, s: float) -> Array:
	var v: Dictionary = Jeu.state.ventre
	var was := [float(v.faim), float(v.soif)]
	v.faim = clampf(was[0] + f, 0.0, PLEIN)
	v.soif = clampf(was[1] + s, 0.0, PLEIN)
	return [float(v.faim) - was[0], float(v.soif) - was[1]]
