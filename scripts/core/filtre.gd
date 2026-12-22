class_name Filtre
extends RefCounted
## Garde-fou des textes écrits par les joueurs : grossièretés, coordonnées et liens sont refusés.
## La même liste sert au serveur : un téléphone modifié ne peut pas la contourner.

static var _list := {}


static func refuse(text: String) -> String:
	## Renvoie « » si le texte convient, sinon la raison à afficher.
	if text == "":
		return ""
	if _list.is_empty():
		var d: Dictionary = Db.read_json("res://data/filtre.json")
		_list = {"racines": d.racines.map(_rot), "exact": d.exact.map(_rot)}
	for c in text:
		var u := c.unicode_at(0)
		if u < 32 or (u >= 0x2000 and u <= 0x200F) or (u >= 0x202A and u <= 0x202E):
			return "Ce texte contient un caractère invisible"
	if has_contact(text):
		return "Pas de lien, d'adresse ni de numéro : c'est pour ta sécurité"
	var plain := simplify(text)
	var words := plain.split(" ", false)
	for w in words:
		if w in _list.exact:
			return "Essaie avec des mots plus doux"
		for r: String in _list.racines:
			if w.begins_with(r) or (r.length() > 4 and w.contains(r)):
				return "Essaie avec des mots plus doux"
	# mots coupés par des espaces : « m e r d e »
	var tight := plain.replace(" ", "")
	if words.size() >= 4 and words.size() >= tight.length() - 1:
		for r: String in _list.racines + _list.exact:
			if tight.contains(r):
				return "Essaie avec des mots plus doux"
	return ""


static func has_contact(text: String) -> bool:
	## Adresse, lien ou numéro de téléphone.
	var digits := 0
	for c in text:
		if c >= "0" and c <= "9":
			digits += 1
	if digits >= 7 or text.contains("@"):
		return true
	var low := text.to_lower().replace(" ", "")
	for k in ["http", "www.", ".com", ".fr", ".net", ".gg", ".io", "discord", "snap", "insta", "whatsapp", "telegram", "tiktok"]:
		if low.contains(k):
			return true
	return false


static func simplify(text: String) -> String:
	## Minuscules, sans accents ni chiffres déguisés, lettres répétées réduites.
	var t := text.to_lower()
	for p in ["àa", "âa", "äa", "ãa", "ée", "èe", "êe", "ëe", "îi", "ïi", "ôo", "öo", "ùu", "ûu", "üu", "çc", "0o", "1i", "3e", "4a", "5s", "7t", "$s", "€e", "!i"]:
		t = t.replace(p[0], p[1])
	var out := ""
	var last := ""
	var run := 0
	for c in t:
		if c < "a" or c > "z":
			c = " "
		run = run + 1 if c == last else 1
		last = c
		if run <= 2:
			out += c
	return out


static func _rot(w: String) -> String:
	var o := ""
	for c in w:
		var u := c.unicode_at(0)
		o += char((u - 97 + 13) % 26 + 97) if u >= 97 and u <= 122 else c
	return o
