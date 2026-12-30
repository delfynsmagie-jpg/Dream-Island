extends Node
## La chaîne de paiement en entier, sans argent : le jeu, un faux magasin, le vrai serveur du jeu (wrangler dev) et un faux Google.
##   node serveur/essai/galerie.mjs --garder &
##   godot --headless --path . res://tests/caisse.tscn

const SERVEUR := "http://127.0.0.1:8799"
const FAUX := "http://127.0.0.1:9911"

var ok := 0
var ko := 0
var words: Array[String] = []
var box: Caisse
var shop: FauxMagasin


func check(what: String, good: bool) -> void:
	if good:
		ok += 1
	else:
		ko += 1
	print("OK    " if good else "ECHEC ", what)


func until(c: Callable, seconds := 12.0) -> bool:
	var t := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < t:
		if c.call():
			return true
		await get_tree().process_frame
	return false


func _ready() -> void:
	Jeu.slot = "_caisse"
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	Galerie.path = "user://galerie_essai.json"
	_clean()
	var h := HTTPRequest.new()
	add_child(h)
	h.request(SERVEUR + "/galerie")
	var r: Array = await h.request_completed
	var d: Variant = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	check("le serveur d'essai repond", d is Dictionary and d.has("cle"))
	if not d is Dictionary:
		_end()
		return
	Relais.address = "wss://nulle.part/ville"

	# sans module, sans cle : rien ne se vend
	box = await _box()
	box.start()
	check("sans Google Play : la caisse est absente", box.state == Caisse.Etat.ABSENTE)
	box.buy("licorne")
	check("et l'on ne peut rien acheter", box.busy == "")
	shop = FauxMagasin.new()
	shop.google = FAUX
	add_child(shop)
	Caisse.store = shop
	Caisse.server = SERVEUR
	Galerie.key = ""
	box.start()
	check("sans la cle du serveur : fermee", box.state == Caisse.Etat.FERMEE)
	var other := Crypto.new().generate_rsa(2048).save_to_string(true)
	Galerie.key = other
	box.start()
	await until(func() -> bool: return box.state != Caisse.Etat.OUVRE)
	check("un serveur qui n'a pas la bonne cle : fermee", box.state == Caisse.Etat.FERMEE)
	Galerie.key = String(d.cle)

	# un article
	box = await _box()
	await _open()
	check("la caisse ouvre, avec les prix de Google", box.state == Caisse.Etat.PRETE and box.on_sale("licorne") and Galerie.prices.size() == Galerie.all().size())
	check("Google ne connait de nous qu'une empreinte", shop.account == Galerie.number() and shop.account != Galerie.secret() and shop.account.length() == 64)
	box.buy("licorne")
	box.buy("phenix")
	check("un achat a la fois", box.busy == "licorne")
	check("la licorne est a nous", await until(func() -> bool: return Galerie.paid("licorne")))
	await until(func() -> bool: return box.busy == "")
	check("et rien d'autre", not Galerie.paid("phenix") and Galerie.history().size() == 1)
	check("Google sait qu'elle est livree", int((await shop.tell({"article": "licorne", "jeton": _token("licorne"), "etat": "?"})).get("acknowledgementState", 0)) == 1)
	box.buy("licorne")
	check("on ne la paie pas deux fois", box.busy == "")
	check("elle attend sur l'ile", Galerie.waiting() == [["bete", "licorne"]])

	# un pack, deux fois de suite
	for k in 2:
		var had := int(Jeu.state.songes)
		box.buy("pieces_5")
		await until(func() -> bool: return Galerie.waiting().any(func(w: Array) -> bool: return w[0] == "pack"))
		var w: Array = Galerie.waiting().filter(func(x: Array) -> bool: return x[0] == "pack")[0]
		check("pack %d : verse une fois" % (k + 1), Galerie.receive(w, _save) and int(Jeu.state.songes) == had + 5500 and not Galerie.receive(w, _save) and int(Jeu.state.songes) == had + 5500)
		check("pack %d : plus rien n'attend" % (k + 1), not Galerie.waiting().any(func(x: Array) -> bool: return x[0] == "pack"))
		await until(func() -> bool: return _token("pieces_5") == "" and box.busy == "")
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	check("une autre partie ne le recoit pas en plus", not Galerie.waiting().any(func(x: Array) -> bool: return x[0] == "pack"))
	check("mais elle recoit sa licorne", Galerie.waiting() == [["bete", "licorne"]])

	# un meuble
	box.buy("lampe_meduse")
	await until(func() -> bool: return Galerie.paid("lampe_meduse"))
	var lamp: Array = Galerie.waiting().filter(func(x: Array) -> bool: return x[0] == "objet")[0]
	check("un meuble va dans la reserve", Galerie.receive(lamp, _save) and Jeu.stored("lampe_meduse") == 1 and not Galerie.receive(lamp, _save))
	check("on ne le demande pas deux fois", not Galerie.again("lampe_meduse") and Jeu.stored("lampe_meduse") == 1)
	Jeu.state.reserve.erase("lampe_meduse")
	check("perdu : il se redemande", Galerie.again("lampe_meduse") and Jeu.stored("lampe_meduse") == 1)

	# les refus
	await until(func() -> bool: return box.busy == "")
	words.clear()
	shop.next = "annule"
	box.buy("tee")
	check("annule : rien n'est paye, et on le dit", await until(func() -> bool: return box.busy == "") and not Galerie.paid("tee") and words == [Caisse.MOTS[1]])
	words.clear()
	shop.next = "refuse"
	box.buy("tee")
	check("refuse par Google", await until(func() -> bool: return box.busy == "") and not Galerie.paid("tee") and words == [Caisse.MOTS[3]])
	words.clear()
	shop.next = "paye"
	shop.missing = ["tee"]
	box.buy("tee")
	check("pas encore en vente", await until(func() -> bool: return box.busy == "") and not Galerie.paid("tee") and words == [Caisse.MOTS[4]])
	shop.missing = []

	# en attente, puis paye
	words.clear()
	shop.next = "attente"
	box.buy("tee")
	check("en attente : on ne donne rien", await until(func() -> bool: return box.busy == "") and box.waiting.has("tee") and not Galerie.paid("tee") and words.size() == 1)
	await shop.finish()
	box._notification(NOTIFICATION_APPLICATION_RESUMED)
	check("paye pour de bon : il arrive tout seul", await until(func() -> bool: return Galerie.paid("tee")) and not box.waiting.has("tee"))
	shop.next = "paye"

	# le serveur du jeu en panne au mauvais moment
	words.clear()
	Caisse.server = "http://127.0.0.1:9"
	box.buy("baskets")
	check("serveur muet : c'est paye, et on le dit", await until(func() -> bool: return box.busy == "", 20.0) and not Galerie.paid("baskets") and words.size() == 1 and words[0].begins_with("C'est payé"))
	Caisse.server = SERVEUR
	box._again = 0.1
	check("il revient : l'article arrive", await until(func() -> bool: return Galerie.paid("baskets")))
	await shop.tell({"panne": true})
	box.buy("sac")
	check("Google muet : pareil", await until(func() -> bool: return box.busy == "", 20.0) and not Galerie.paid("sac"))
	await shop.tell({"panne": false})
	box.queue_free()                     # on ferme le jeu, on le rouvre
	box = await _box()
	await _open()
	check("jeu referme puis rouvert : l'article arrive", await until(func() -> bool: return Galerie.paid("sac")))

	# trafiquer le fichier
	var good := FileAccess.get_file_as_string(Galerie.path)
	var f: Dictionary = JSON.parse_string(good)
	var fake := f.duplicate(true)
	fake.recu = String(fake.recu).replace("\"licorne\"", "\"phenix\"")
	_write(JSON.stringify(fake))
	check("recu change a la main : il ne vaut plus rien", not Galerie.paid("phenix") and not Galerie.paid("licorne"))
	fake = f.duplicate(true)
	fake.secret = "0".repeat(64)
	_write(JSON.stringify(fake))
	check("recu de quelqu'un d'autre : non plus", not Galerie.paid("licorne"))
	_write("{{{")
	check("fichier abime : pas de plantage", not Galerie.paid("licorne") and Galerie.history().is_empty())
	_write(good)
	check("le vrai fichier : tout est la", Galerie.paid("licorne") and Galerie.paid("sac") and Galerie.history().size() == 7)
	check("un vieux recu ne remplace pas le neuf", not Galerie.accept(String(f.recu), "AAAA") and Galerie.paid("licorne"))
	check("ce que l'on a depense ce mois-ci", Galerie.spent() == 300 + 500 + 500 + 200 + 50 + 100 + 100)

	# un nouveau telephone, avec le meme compte Google
	box.queue_free()
	_clean()
	box = await _box()
	await _open()
	words.clear()
	box.restore()
	check("nouveau telephone : les articles reviennent", await until(func() -> bool: return not words.is_empty()) and ["licorne", "lampe_meduse", "tee", "baskets", "sac"].all(func(id: String) -> bool: return Galerie.paid(id)))
	check("et on le dit", words == ["5 articles retrouvés."])
	check("les piecettes deja depensees, non", not Galerie.waiting().any(func(x: Array) -> bool: return x[0] == "pack"))

	# un remboursement
	Jeu.state = Jeu.new_state()
	Jeu.state.started = true
	for w: Array in Galerie.waiting():
		if w[0] == "objet":
			Galerie.receive(w, _save)
		else:
			Compagnons.welcome_gift(Galerie.fiche(w[1]).bete, 0, 0, 0, "Nacre")
			Galerie.here().recus[w[1]] = 1
	Jeu.state.look = Avatar.default_look().merged({"shoes": ["g_baskets", 0], "bag": ["g_sac", 0]}, true)
	var t_licorne := _token("licorne")
	await shop.tell({"article": "licorne", "jeton": t_licorne, "etat": 1})
	await shop.tell({"article": "baskets", "jeton": _token("baskets"), "etat": 1})
	await shop.tell({"article": "lampe_meduse", "jeton": _token("lampe_meduse"), "etat": 1})
	for id: String in ["licorne", "baskets", "lampe_meduse"]:
		shop.list.erase(_token(id))      # Google ne montre plus un achat rembourse
	box.queue_free()
	box = await _box()
	await _open()
	check("rembourse : ce n'est plus a nous", await until(func() -> bool: return Galerie.refunded("licorne")) and Galerie.refunded("baskets") and Galerie.paid("sac"))
	var gone := Galerie.tidy(Jeu.state)
	gone.sort()
	check("la licorne repart, et la lampe aussi", gone == ["lampe_meduse", "licorne"] and Compagnons.all().is_empty() and Galerie.around("lampe_meduse") == 0)
	check("on se rechausse", Jeu.state.look.shoes == ["baskets", 0] and Jeu.state.look.bag == ["g_sac", 0])
	check("son nom est garde, au cas ou", Jeu.state.galerie.partis.licorne.n == "Nacre")
	check("l'historique le dit", Galerie.history().filter(func(x: Array) -> bool: return x[3] == "annule").size() == 3)
	box.buy("licorne")
	check("et l'on peut la racheter", await until(func() -> bool: return Galerie.paid("licorne")))
	_clean()
	_end()


func _box() -> Caisse:
	var b := Caisse.new()
	b.said.connect(func(t: String, _g: bool) -> void: words.append(t))
	add_child(b)
	await get_tree().process_frame
	return b


func _open() -> void:
	box.start()
	await until(func() -> bool: return box.state == Caisse.Etat.PRETE and Galerie.prices.size() == Galerie.all().size() and box._asking == "")
	await get_tree().create_timer(0.4).timeout


func _token(id: String) -> String:
	for t: String in shop.list:
		if shop.list[t].product_ids[0] == id:
			return t
	return ""


func _save() -> bool:
	return true


func _write(t: String) -> void:
	var f := FileAccess.open(Galerie.path, FileAccess.WRITE)
	f.store_string(t)
	f.close()
	Galerie.forget()


func _clean() -> void:
	if FileAccess.file_exists(Galerie.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Galerie.path))
	Galerie.forget()
	Galerie.prices.clear()


func _end() -> void:
	print("CAISSE reussis=%d echecs=%d" % [ok, ko])
	get_tree().quit(1 if ko > 0 else 0)
