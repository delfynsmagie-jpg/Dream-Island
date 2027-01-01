class_name Expo
extends Systeme
## Le Concours des Îles, niveau 8. Chaque semaine, du lundi au dimanche : on inscrit son île telle qu'elle est, on se promène sur celles
## des autres, et l'on donne d'un à cinq cœurs. Le lundi, les plus belles montent sur le podium (serveur/src/expo.js).
##
## On n'envoie ni image, ni dessin, ni mot écrit : seulement la liste de ce qui est posé, bâti et planté dehors. À l'arrivée, chaque
## élément repasse par les contrôles d'une visite (Rustine.clean_host) : une île reçue ne contient que des objets du jeu. Chez un autre,
## on se promène : on ne ramasse rien, on ne déplace rien, et sa propre partie reste où elle en est.

signal changed                       ## des nouvelles du concours sont arrivées, ou ne sont pas arrivées

const PATIENCE := 25.0
const TOUR := 15.0                   ## on regarde un peu avant de donner ses cœurs (le serveur en demande douze secondes)
const SECTIONS := ["arbres", "buissons", "rochers", "fleurs", "poses", "batiments", "ponts", "reperes", "champs", "betes", "annexes", "chemins", "relief", "eau"]
const LOURD := 4 * 1024 * 1024
const TROP := 200000                 ## une île écrite en lettres : le serveur n'en veut pas davantage
const PRIX := [[3000, "coupe_ile_or"], [2000, "coupe_ile_argent"], [1200, "coupe_ile_bronze"]]
const DIX := 600                     ## pour les dix premières
const MERCI := 200                   ## pour toutes les autres
const VISITES := 5                   ## visites payées, chaque semaine
const PAR_VISITE := 40
const AVIS := ["Elle débute", "Elle est mignonne", "Elle est belle", "Elle est superbe", "J'y habiterais !"]

var info := {}                       ## ce que dit le serveur : {semaine, fin, inscrits, a_voir, faites, moi, podium, dernier}
var trouble := ""                    ## ce qui empêche, en clair
var busy := false
var guest_of := {}                   ## l'île que l'on visite : {numero, nom, ile, podium, vote}

var _http: HTTPRequest
var _what := []
var _queue: Array = []
var _bar: ExpoBarre
var _t := 0.0
var _asked := -99                    ## dernier jour où l'on a demandé les résultats
var _look := 20.0


func _setup() -> void:
	_http = HTTPRequest.new()
	_http.timeout = PATIENCE
	_http.max_redirects = 0
	_http.body_size_limit = 400000
	_http.request_completed.connect(_heard)
	add_child(_http)


# --- qui l'on est, et ce que l'on peut ------------------------------------------------------------------------------------------------

static func open_() -> bool:
	return Jeu.open("concours_iles")


static func here() -> bool:
	## Vrai pendant que l'on se promène sur l'île d'un autre.
	return Jeu.visite.has("expo")


static func mine() -> Dictionary:
	return Jeu.state.get_or_add("expo", {"sem": 0, "prix": 0, "visites": 0, "coeurs": 0, "payees": 0})


static func key() -> String:
	if String(Settings.get_v("cle_expo")).length() != 64:
		Settings.set_v("cle_expo", Crypto.new().generate_random_bytes(32).hex_encode())
	return Settings.get_v("cle_expo")


static func number() -> String:
	## Notre numéro là-bas : l'empreinte de la clé. Il ne permet pas de la retrouver.
	return ("expo|" + key()).sha256_text().left(24)


static func known() -> bool:
	## A-t-on déjà parlé au serveur ? Sinon, il ne sait rien de nous, et on ne lui dit rien.
	return String(Settings.get_v("cle_expo")).length() == 64


static func solo() -> bool:
	return not Jeu.multi() and not Jeu.creative() and not Jeu.state.get("vitrine", false)


func why_not() -> String:
	## Ce qui empêche de partir en visite, ou « ».
	if not Palmares.possible():
		return "Le concours passe par internet. Un parent peut l'autoriser dans Réglages, Famille."
	if not solo():
		return "Le concours se joue avec ta partie solo."
	if main.at_play() or Jeu.away() and not here():
		return "Rentre d'abord sur ton île."
	return ""


# --- une île, en quelques lettres ------------------------------------------------------------------------------------------------------

static func pack(w: Dictionary) -> String:
	## Une île, telle qu'on la voit dehors.
	var out := {}
	for s: String in SECTIONS:
		if w.get(s) is Dictionary and not w[s].is_empty():
			out[s] = w[s].duplicate(true)
	out["maison"] = {"niveau": int(w.maison.niveau)}
	_strip(out)
	var d := {"graine": int(w.graine), "phare": int(w.get("phare", 0)), "monde": out}
	return Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))


static func _strip(w: Dictionary) -> void:
	## Rien de ce qu'un joueur a pu écrire ou dessiner.
	for o: Dictionary in w.get("poses", {}).values():
		for k: String in ["txt", "m", "pret"]:
			o.erase(k)
	for s: String in ["betes", "annexes"]:
		for k: String in w.get(s, {}):
			if w[s][k].get("n") is String:
				w[s][k]["n"] = "Sans nom"


static func unpack(text: String) -> Dictionary:
	## L'île d'un autre, vérifiée élément par élément ; {} si elle est abîmée.
	if text.length() < 40 or text.length() > TROP + 20000:
		return {}
	var raw := Marshalls.base64_to_raw(text)
	if raw.size() > 20:
		raw = raw.decompress_dynamic(LOURD, FileAccess.COMPRESSION_DEFLATE)
	var j := JSON.new()
	if raw.size() < 20 or j.parse(raw.get_string_from_utf8()) != OK or not j.data is Dictionary:
		return {}
	var d: Dictionary = j.data
	var w := Monde.vide(Protocole.num(d.get("graine"), 0, 1 << 30, 1))
	w.maison.pieces["salon"] = {"papier": 0, "sol": 0, "poses": {}}
	var clean := Rustine.clean_host(Protocole.dict(d.get("monde")))
	for s: String in clean:
		if s not in SECTIONS and s != "maison":
			continue
		for k: String in clean[s]:
			if s != "maison" or k == "niveau":
				Rustine.write(w, s, k, clean[s][k])
	_strip(w)
	if not w.batiments.values().any(func(o: Dictionary) -> bool: return o.b == "maison"):
		return {}
	w["phare"] = Protocole.num(d.get("phare"), 0, 1)
	w["nord"] = 1
	w["cadre"] = 1                       # le concours ne montre que des îles de la même version
	w["large"] = 1
	return w


# --- demander ---------------------------------------------------------------------------------------------------------------------------

func ask(q: Array) -> void:
	if not Palmares.possible():
		trouble = "Le concours passe par internet. Un parent peut l'autoriser dans Réglages, Famille."
		changed.emit()
		return
	if q not in _queue and q != _what:
		_queue.append(q)
	_next()


func _next() -> void:
	if busy or _queue.is_empty():
		return
	_what = _queue.pop_front()
	var url := Caisse.base() + "/expo"
	var body := {}
	match _what[0]:
		"voir":
			url += "?v=%d%s" % [Protocole.NUMERO, "&moi=" + number() if known() else ""]
		"inscrire":
			url += "/inscrire"
			body = {"cle": key(), "nom": String(Jeu.state.name).strip_edges().left(24), "ile": Mairie.island_name().strip_edges().left(24), "v": Protocole.NUMERO, "data": pack(Jeu.state.world)}
			if body.data.length() > TROP:
				trouble = "Ton île est si remplie qu'elle ne tient pas dans l'enveloppe. Range quelques objets, et recommence."
				_what = []
				changed.emit()
				_next()
				return
		"visiter":
			url += "/visiter"
			body = {"cle": key(), "v": Protocole.NUMERO}
			if _what[1] != "":
				body["numero"] = _what[1]
		"voter":
			url += "/voter"
			body = {"cle": key(), "numero": _what[1], "coeurs": int(_what[2])}
		"signaler":
			url += "/signaler"
			body = {"cle": key(), "numero": _what[1]}
		"oublier":
			url += "/oublier"
			body = {"cle": key()}
	busy = true
	changed.emit()
	var e := _http.request(url) if body.is_empty() else _http.request(url, ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if e != OK:
		_heard(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())


const REFUS := {
	"nom": "Ton prénom ou le nom de ton île ne peut pas aller au concours. Change-le, et reviens.", "plus_tard": "Trop de demandes d'un coup : réessaie dans une minute.",
	"trop_grande": "Ton île est si remplie qu'elle ne tient pas dans l'enveloppe. Range quelques objets, et recommence.", "trop_vite": "Promène-toi encore un petit moment, puis donne tes cœurs.",
	"pas_visitee": "Cette visite est finie. Choisis une autre île.", "finie": "Cette île n'est plus au concours.",
}


func _heard(result: int, code: int, _headers: PackedStringArray, raw: PackedByteArray) -> void:
	busy = false
	var q := _what
	_what = []
	var d: Variant = JSON.parse_string(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if d is not Dictionary:
		trouble = "Pas de réponse du concours. Vérifie internet, puis réessaie."
	elif d.has("refus"):
		trouble = REFUS.get(String(d.refus), "Le concours n'a pas compris. Réessaie un peu plus tard.")
	elif not q.is_empty():
		trouble = ""
		match q[0]:
			"voir":
				info = clean(d)
				_reward()
			"inscrire":
				mine()["sem"] = int(info.get("semaine", 0))
				Jeu.stat("iles_inscrites")
				_queue.append(["voir"])
			"visiter":
				_receive(d, q[1])
			"voter":
				_thanks(int(q[2]))
			"signaler", "oublier":
				_queue.append(["voir"])
	if code == 429:
		_queue.clear()
	changed.emit()
	_next()


static func clean(d: Dictionary) -> Dictionary:
	## Ce qui vient d'internet ne passe jamais tel quel : bons genres, bonnes tailles, et des noms qui conviennent.
	var named := func(v: Variant, other: String) -> String:
		var n := Protocole.text(v, 24)
		return n if n != "" and Filtre.refuse(n) == "" else other
	var moi := []
	var l := Protocole.list(d.get("moi"), 5)
	if l.size() == 5:
		moi = [named.call(l[0], "Joueur"), named.call(l[1], "Son île"), Protocole.num(l[2], 0, 99999), Protocole.real(l[3], 0.0, 5.0), Protocole.num(l[4], 0, 1)]
	var top := []
	for x: Variant in Protocole.list(d.get("podium"), 10):
		var r := Protocole.list(x, 7)
		if r.size() == 7 and r[0] is String:
			top.append([String(r[0]).left(24), Protocole.num(r[1], 1, 10), named.call(r[2], "Joueur"), named.call(r[3], "Son île"), Protocole.real(r[4], 0.0, 5.0), Protocole.num(r[5], 0, 99999), Protocole.num(r[6], 0, 1)])
	var last := Protocole.list(d.get("dernier"), 4)
	return {"semaine": Protocole.num(d.get("semaine"), 0, 99999), "fin": Protocole.num(d.get("fin"), 0, 700000), "inscrits": Protocole.num(d.get("inscrits"), 0, 99999), "a_voir": Protocole.num(d.get("a_voir"), 0, 99999),
		"faites": Protocole.num(d.get("faites"), 0, 99999), "moi": moi, "podium": top,
		"dernier": [Protocole.num(last[0], 1, 99999), Protocole.num(last[1], 1, 99999), Protocole.real(last[2], 0.0, 5.0), Protocole.num(last[3], 0, 99999)] if last.size() == 4 else []}


# --- le lundi ---------------------------------------------------------------------------------------------------------------------------

func _reward() -> void:
	## Les prix de la semaine passée, une seule fois.
	var m := mine()
	var week := int(info.semaine)
	if info.dernier.is_empty() or int(m.prix) >= week or not solo():
		return
	m["prix"] = week
	var rank := int(info.dernier[0])
	var gold: int = PRIX[rank - 1][0] if rank <= 3 else (DIX if rank <= 10 else MERCI)
	Jeu.earn(gold)
	var lines := [[Style.icon("coeur"), "%s cœurs en moyenne, en %d visite%s" % [_hearts(info.dernier[2]), int(info.dernier[3]), "s" if int(info.dernier[3]) > 1 else ""]], [Style.icon("songe"), "%d piécettes" % gold]]
	if rank <= 3:
		Jeu.add_stock(PRIX[rank - 1][1], 1)
		Jeu.stat("podiums_iles")
		lines.append([Db.icon(PRIX[rank - 1][1]), "%s : dans ta réserve" % Db.items[PRIX[rank - 1][1]].nom])
	main.news.push("Concours des Îles : %s sur %d !" % [RollerUI.nth(rank), int(info.dernier[1])], Style.icon("coupe"), lines, Style.SOLEIL.darkened(0.06), 9.0)
	Son.play("quete", -4.0)
	main.save()


static func _hearts(v: float) -> String:
	return ("%.1f" % v).replace(".", Langue.t(","))


func tick(delta: float) -> void:
	if here():
		_t += delta
		if is_instance_valid(_bar):
			_bar.ready_ = _t >= TOUR
		return
	# une fois par jour, si l'on a participé : le concours est-il fini, a-t-on gagné quelque chose ?
	_look -= delta
	if _look > 0.0:
		return
	_look = 30.0
	if _asked != Clock.today() and known() and solo() and not Jeu.away() and Palmares.possible() and int(mine().sem) > int(mine().prix) - 1:
		_asked = Clock.today()
		ask(["voir"])


# --- la visite --------------------------------------------------------------------------------------------------------------------------

func visit(who := "") -> void:
	## Demande une île au serveur, puis y va. « who » : une île du podium.
	if why_not() != "":
		trouble = why_not()
		changed.emit()
		return
	ask(["visiter", who])


func _receive(d: Dictionary, asked: String) -> void:
	if Protocole.yes(d.get("vide")):
		trouble = "Cette île n'est plus là. Choisis-en une autre." if asked != "" else ("Tu as déjà visité toutes les îles de la semaine. Reviens demain, il y en aura d'autres !" if int(mine().visites) > 0 and int(info.get("inscrits", 0)) > 1 else "Personne d'autre n'a encore inscrit son île cette semaine. Dis-le à tes amis !")
		if here():
			main.hud.toast(trouble, Style.icon("ile"))
		return
	var w := unpack(Protocole.text(d.get("data"), TROP + 20000))
	if w.is_empty() or not d.get("numero") is String:
		trouble = "Cette île est arrivée tout abîmée. Essaies-en une autre."
		return
	var say := clean({"moi": [d.get("nom"), d.get("ile"), 0, 0, 0]})
	_land(w, {"numero": String(d.numero).left(24), "nom": say.moi[0], "ile": say.moi[1], "podium": Protocole.yes(d.get("podium"))})


func _land(w: Dictionary, who: Dictionary) -> void:
	## L'île se construit derrière le voile ; on arrive au bout de son ponton.
	if main._busy:
		return
	var from_home := not here()
	Son.play("depart", -6.0)
	main._busy = true
	main.player.locked = true
	main.player.stop_path()
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.7)
	main.mode = Main.Mode.CINEMATIQUE
	main.close_windows()
	main.hud.set_visible_hud(false)
	if main.player.sitting:
		main._stand_up()
	if main.inside:
		main._leave_room_now()
	if from_home:
		main.save()
	Clock.running = false
	_hide_bar()
	guest_of = who
	w["droit"] = 1
	w["expo"] = 1
	w["nom"] = who.ile
	w["maire"] = who.nom
	w["habitants"] = {}
	w["musee"] = {}
	w["sol"] = {}
	w["fentes"] = {}
	Jeu.visite = w
	main.share.host_name = who.nom
	await main.travel.show_island("")
	_t = 0.0
	var m := mine()
	m["visites"] = int(m.visites) + 1
	Jeu.stat("iles_visitees")
	Langue.keep([who.nom, who.ile])
	await main.voile.say("Bienvenue sur %s, chez %s." % [who.ile, who.nom], 1.8)
	await main.voile.open(0.9)
	main._busy = false
	main._start_controls()
	main.refresh_action()
	_show_bar()
	if from_home:
		main.news.push(who.ile, Style.icon("ile"), [[Style.icon("amis"), "Tout le monde est au bal du concours : l'île est à toi pour la visite"], [Style.icon("coeur"), "Promène-toi, puis donne tes cœurs"]], Style.CIEL, 6.0)


func _show_bar() -> void:
	_hide_bar()
	_bar = ExpoBarre.new(guest_of)
	_bar.vote.connect(_vote)
	_bar.leave.connect(ask_leave)
	main.layer.add_child(_bar)
	main.layer.move_child(_bar, main.hud.get_index() + 1)


func _hide_bar() -> void:
	if is_instance_valid(_bar):
		_bar.queue_free()
	_bar = null


func _vote() -> void:
	if main.panel != null or main.mode != Main.Mode.JEU or guest_of.get("vote", 0) or guest_of.get("podium", false):
		return
	if _t < TOUR:
		main.hud.toast(REFUS.trop_vite, Style.icon("coeur"))
		return
	var p := CoeursPanel.new(guest_of)
	p.given.connect(func(n: int) -> void: ask(["voter", guest_of.numero, n]))
	p.reported.connect(func() -> void:
		ask(["signaler", guest_of.numero])
		main.hud.toast("Merci. Si d'autres le disent aussi, on ne la verra plus.", Style.icon("bouclier"))
		home())
	main._open_panel(p)


func _thanks(n: int) -> void:
	## Les cœurs sont bien arrivés.
	guest_of["vote"] = n
	var m := mine()
	m["coeurs"] = int(m.coeurs) + n
	var week := int(info.get("semaine", 0))
	if int(m.get("sem_visites", 0)) != week:
		m["sem_visites"] = week
		m["payees"] = 0
	var pay := PAR_VISITE if int(m.payees) < VISITES else 0
	m["payees"] = int(m.payees) + 1
	if pay > 0:
		Jeu.earn(pay)
	Jeu.stat("coeurs_donnes")
	Son.play("quete", -7.0)
	main.fx.burst("coeur", main.player.global_position + Vector3(0, 1.6, 0), 10 + n * 4)
	if is_instance_valid(_bar):
		_bar.done(n)
	main._ask("Merci pour %s ! On continue la promenade ?" % guest_of.nom, [{"t": "Une autre île"}, {"t": "Rester encore un peu"}, {"t": "Rentrer chez moi"}], func(k: int) -> void:
		if k == 0:
			visit()
		elif k == 2:
			home())


func ask_leave() -> void:
	if main.panel != null or main.mode != Main.Mode.JEU:
		return
	main._ask("On rentre à la maison ?", [{"t": "Oui, larguez les amarres"}, {"t": "Encore un peu"}], func(k: int) -> void:
		if k == 0:
			home())


func home() -> void:
	if not here() or main._busy:
		return
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	_hide_bar()
	guest_of = {}
	main.share.host_name = ""
	await main.travel.go("")


func clear() -> void:
	if not here():
		_hide_bar()
