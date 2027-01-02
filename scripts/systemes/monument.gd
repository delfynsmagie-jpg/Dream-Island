class_name Monument
extends Systeme
## Le grand chantier de Belle-Étoile : toute la ville bâtit le même monument. Chacun apporte des bûches et des cailloux, quand il veut, et
## ce que l'on voit dans le hall est ce que la ville a vraiment construit (serveur/src/chantier.js).
## Rien ne se perd en route : ce que l'on donne part avec un jeton, et ce qui n'a pas servi revient dans le sac. Sans internet, ou si un
## parent ne le permet pas, le chantier existe quand même : on y travaille avec les habitants.

signal changed

const QUELS := ["tour", "fontaine", "arche"]
const NOMS := {"tour": ["La Tour de l'horloge", "horloge"], "fontaine": ["La Fontaine aux étoiles", "fontaine"], "arche": ["L'Arche des rencontres", "porte"]}
const ETAPES := [[24, 20], [36, 26], [36, 36], [30, 24]]      ## bûches, cailloux : les mêmes que le serveur
const ETAPE := ["Les fondations", "Les murs", "Le toit", "Les finitions"]
const PAR_JOUR := [40, 40]
const OBJETS := ["bois", "caillou"]
const SEULS := [30, 24]              ## ce qu'apportent les habitants chaque jour, quand on est sans internet
const POINT := 0.35                  ## un point du chantier pour trois matériaux, à peu près
const FETE := [1000, 30]             ## à l'inauguration : piécettes et points, pour ceux qui ont aidé
const PATIENCE := 12.0
const REFUS := {"assez": "Tu as bien travaillé ! Le chantier reprend demain.", "plus_tard": "Trop de monde au chantier d'un coup. Réessaie dans une minute."}

var d := {}                          ## l'état du chantier : {n, quel, etape, besoin, la, noms, aidants, dernier}
var left := [40, 40]                 ## ce que je peux encore apporter aujourd'hui
var given := 0                       ## ce que j'ai apporté à ce monument
var trouble := ""
var busy := false
var absent := false                  ## ce serveur-là ne connaît pas encore le chantier

var _http: HTTPRequest
var _what := []
var _queue: Array = []
var _look := 0.0
var _hall: LieuMaison
var _crew: Array[Copain] = []
var _hit := 0.0
var _shown := ""


func _setup() -> void:
	_http = HTTPRequest.new()
	_http.timeout = PATIENCE
	_http.max_redirects = 0
	_http.body_size_limit = 65536
	_http.request_completed.connect(_heard)
	add_child(_http)


static func mine() -> Dictionary:
	return Ville.store().get_or_add("chantier", {"envois": {}, "jour": "", "donne": [0, 0], "total": 0, "ici": {}})


func online() -> bool:
	return Marche.online() and not absent


static func key() -> String:
	return (Marche.key() + "|chantier").sha256_text()


# --- le même calcul que le serveur, pour travailler sans internet ---------------------------------------------------------------------------------

static func needs(stage: int, force: float) -> Array:
	return ETAPES[stage].map(func(x: int) -> int: return maxi(4, roundi(x * force))) if stage < ETAPES.size() else [0, 0]


static func begin(n: int, force: float, now: float) -> Dictionary:
	return {"n": n, "etape": 0, "la": [0, 0], "force": force, "debut": now, "aide": now, "moi": 0}


static func add(m: Dictionary, bois: int, pierre: int) -> Array:
	## Pose ce que l'étape peut prendre, et passe à la suivante quand elle est finie. Rend [ce qui a servi, fini].
	var took := [0, 0]
	var have := [bois, pierre]
	while int(m.etape) < ETAPES.size():
		var w := needs(m.etape, m.force)
		for k in 2:
			var x := mini(int(have[k]), int(w[k]) - int(m.la[k]))
			m.la[k] = int(m.la[k]) + x
			have[k] = int(have[k]) - x
			took[k] = int(took[k]) + x
		if int(m.la[0]) < int(w[0]) or int(m.la[1]) < int(w[1]):
			break
		m.etape = int(m.etape) + 1
		m.la = [0, 0]
	return [took, int(m.etape) >= ETAPES.size()]


func _here() -> Dictionary:
	## Le chantier sans internet : il avance aussi quand on n'est pas là, avec les habitants.
	var s := mine()
	if s.ici.is_empty():
		s["ici"] = begin(1, 1.0, Clock.now())
	var m: Dictionary = s.ici
	var days := clampf((Clock.now() - float(m.aide)) / 86400.0, 0.0, 4.0)
	var plus := SEULS.map(func(x: int) -> int: return floori(x * days))
	if int(plus[0]) >= 1:
		m.aide = Clock.now()
		if add(m, plus[0], plus[1])[1]:
			_done_here(m)
	return s.ici


func _done_here(m: Dictionary) -> void:
	## Fini : l'inauguration, et le suivant commence.
	var s := mine()
	s["dernier"] = {"n": int(m.n), "quel": QUELS[(int(m.n) - 1) % 3], "t": Clock.now()}
	if int(m.moi) > 0:
		_party(int(m.n), QUELS[(int(m.n) - 1) % 3])
	s["ici"] = begin(int(m.n) + 1, clampf(float(m.force) * 1.15, 0.6, 3.0), Clock.now())


func _read_here() -> void:
	var m := _here()
	var s := mine()
	d = {"n": int(m.n), "quel": QUELS[(int(m.n) - 1) % 3], "etape": int(m.etape), "besoin": needs(m.etape, m.force), "la": m.la, "noms": [["", Jeu.state.name, int(m.moi)]] if int(m.moi) > 0 else [], "aidants": 1 if int(m.moi) > 0 else 0, "dernier": {}}
	if s.has("dernier"):
		d.dernier = {"n": int(s.dernier.n), "quel": s.dernier.quel, "heures": int((Clock.now() - float(s.dernier.t)) / 3600.0), "noms": [], "aidants": 0}
	given = int(m.moi)
	left = _left_today()
	changed.emit()


static func _left_today() -> Array:
	var s := mine()
	if s.jour != Plaisirs.today():
		s["jour"] = Plaisirs.today()
		s["donne"] = [0, 0]
	return [maxi(0, PAR_JOUR[0] - int(s.donne[0])), maxi(0, PAR_JOUR[1] - int(s.donne[1]))]


# --- donner ---------------------------------------------------------------------------------------------------------------------------------------------

func can_give(k: int) -> int:
	## Combien de bûches (0) ou de cailloux (1) je peux donner maintenant : ce que j'ai, ce qu'il faut, et ce qui reste pour aujourd'hui.
	if d.is_empty():
		return 0
	var lack := 0
	var stage: int = d.etape
	lack = int(d.besoin[k]) - int(d.la[k])
	if int(d.la[1 - k]) >= int(d.besoin[1 - k]) and stage + 1 < ETAPES.size():
		lack += roundi(float(d.besoin[k]) / maxf(1.0, ETAPES[stage][k]) * ETAPES[stage + 1][k])      # l'étape finie, le reste sert à la suivante
	return maxi(0, mini(mini(Jeu.total(OBJETS[k]), int(left[k])), lack))


func give(bois: int, pierre: int) -> bool:
	bois = clampi(bois, 0, can_give(0))
	pierre = clampi(pierre, 0, can_give(1))
	if bois + pierre < 1 or dealing():
		return false
	var mat := {}
	if bois > 0:
		mat[OBJETS[0]] = bois
	if pierre > 0:
		mat[OBJETS[1]] = pierre
	if not Jeu.use_all(mat):
		return false
	Son.play("poser", -2.0)
	if online():
		var j := Crypto.new().generate_random_bytes(8).hex_encode()
		mine().envois[j] = [bois, pierre]
		main.save()
		ask(["donner", j])
	else:
		var m := _here()
		var r := add(m, bois, pierre)
		m.moi = int(m.moi) + int(r[0][0]) + int(r[0][1])
		_count(r[0])
		_back([bois, pierre], r[0])
		_thanks(r[0])
		if r[1]:
			_done_here(m)
		_read_here()
		main.save()
	return true


func dealing() -> bool:
	return busy and not _what.is_empty() and _what[0] == "donner"


func _count(took: Array) -> void:
	_left_today()
	var s := mine()
	s["donne"] = [int(s.donne[0]) + int(took[0]), int(s.donne[1]) + int(took[1])]


func _back(sent: Array, took: Array) -> void:
	## Ce qui n'a pas servi revient.
	for k in 2:
		var n := int(sent[k]) - int(took[k])
		if n > 0:
			Jeu.add_item(OBJETS[k], n, true)


func _thanks(took: Array) -> void:
	var n := int(took[0]) + int(took[1])
	if n < 1:
		main.hud.toast("Il y en a déjà assez pour l'instant : tout est revenu dans ton sac", Style.icon("sac_dos"))
		return
	var pts := ceili(n * POINT)
	var m: Dictionary = Defis.mine().grand_chantier
	m.pts = int(m.pts) + pts
	m.joues = int(m.joues) + 1
	mine()["total"] = int(mine().total) + n
	Jeu.stat("maisons")
	Jeu.stat("maison_grand_chantier")
	Jeu.stat("chantier", n)
	Jeu.gain(Jeu.share(0.003, 1))
	main.hud.toast("Merci ! %d point%s du chantier" % [pts, "s" if pts > 1 else ""], Style.icon("etoile"))
	Son.play("marteau", -3.0)
	if Passeport.stamp("grand_chantier"):
		main.news.push("Nouveau tampon : Le Grand Chantier", Style.icon("tampon"), [[Style.icon("passeport"), "Ton passeport de la ville : %d / %d" % [Passeport.count(), Maisons.TOUTES.size()]]], Style.SOLEIL)
		Passeport.reward(main)
	_cheer()


func _party(n: int, quel: String) -> void:
	## L'inauguration : ceux qui ont aidé reçoivent leur part.
	Jeu.earn(FETE[0])
	var m: Dictionary = Defis.mine().grand_chantier
	m.pts = int(m.pts) + FETE[1]
	m.gagnes = int(m.gagnes) + 1
	Jeu.stat("monuments")
	main.news.push("%s est inaugurée !" % NOMS[quel][0], Style.icon("fontaine" if quel == "fontaine" else "drapeau"), [[Style.icon("medaille"), "Ton nom est gravé sur la plaque"], [Style.icon("songe"), "%d piécettes, et %d points du chantier" % FETE, true, Besoins.OR], [Style.icon("marteau"), "Le monument numéro %d commence déjà" % (n + 1)]], Style.SOLEIL, 7.0)
	Son.play("bravo", -2.0)


# --- le serveur --------------------------------------------------------------------------------------------------------------------------------------------

func ask(q: Array) -> void:
	if not online():
		trouble = ""
		_read_here()
		return
	if q not in _queue and q != _what:
		_queue.append(q)
	_next()


func _next() -> void:
	if busy or _queue.is_empty():
		return
	_what = _queue.pop_front()
	var url := Caisse.base() + "/chantier/" + String(_what[0])
	var body := {"cle": key()}
	match _what[0]:
		"donner":
			var e: Array = mine().envois.get(_what[1], [])
			if e.size() != 2:
				_what = []
				_next()
				return
			body.merge({"nom": Marche._name(), "bois": int(e[0]), "pierre": int(e[1]), "jeton": _what[1]})
		"touche":
			body["n"] = int(_what[1])
		"signaler":
			body["numero"] = _what[1]
	busy = true
	changed.emit()
	if _http.request(url, ["Content-Type: text/plain"], HTTPClient.METHOD_POST, JSON.stringify(body)) != OK:
		_heard(HTTPRequest.RESULT_CANT_CONNECT, 0, [], PackedByteArray())


func _heard(result: int, code: int, _headers: PackedStringArray, raw: PackedByteArray) -> void:
	busy = false
	var q := _what
	_what = []
	var v: Variant = JSON.parse_string(raw.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS else null
	if code == 404 and not v is Dictionary:
		absent = true                    # un vieux serveur : on travaille avec les habitants, et l'on réessaiera plus tard
		_queue.clear()
		_return_all()
		_read_here()
		return
	if v is not Dictionary:
		trouble = "Pas de réponse du chantier. Ce que tu as donné partira tout seul dès qu'internet revient." if not mine().envois.is_empty() else "Pas de réponse du chantier. Vérifie internet, puis réessaie."
	elif v.has("refus"):
		trouble = REFUS.get(String(v.refus), "")
		if not q.is_empty() and q[0] == "donner" and code != 429:
			var e: Array = mine().envois.get(q[1], [])
			mine().envois.erase(q[1])
			if e.size() == 2:
				_back(e, [0, 0])
			main.save()
			_queue.append(["voir"])
	elif not q.is_empty():
		trouble = ""
		match q[0]:
			"voir":
				_read(v)
			"donner":
				var e: Array = mine().envois.get(q[1], [])
				mine().envois.erase(q[1])
				if e.size() == 2:
					var p := Protocole.list(v.get("pris"), 2)
					var took := [Protocole.num(p[0], 0, int(e[0])), Protocole.num(p[1], 0, int(e[1]))] if p.size() == 2 else [0, 0]
					_count(took)
					_back(e, took)
					_thanks(took)
				main.save()
				_queue.append(["voir"])
			"touche":
				if Protocole.yes(v.get("fait")):
					_party(int(q[1]), QUELS[(int(q[1]) - 1) % 3])
					main.save()
			_:
				_queue.append(["voir"])
	if code == 429:
		_queue.clear()
	changed.emit()
	_next()


func _return_all() -> void:
	for j: String in mine().envois.keys():
		_back(mine().envois[j], [0, 0])
	mine()["envois"] = {}


func _read(v: Dictionary) -> void:
	## Ce qui vient d'internet, remis au propre.
	var pair := func(x: Variant) -> Array:
		var l := Protocole.list(x, 2)
		return [Protocole.num(l[0], 0, 99999), Protocole.num(l[1], 0, 99999)] if l.size() == 2 else [0, 0]
	var n := Protocole.num(v.get("n"), 1, 1 << 30, 1)
	d = {"n": n, "quel": QUELS[(n - 1) % 3], "etape": Protocole.num(v.get("etape"), 0, 3), "besoin": pair.call(v.get("besoin")), "la": pair.call(v.get("la")), "noms": _names(v.get("noms")), "aidants": Protocole.num(v.get("aidants"), 0, 1 << 30), "dernier": {}}
	var last := Protocole.dict(v.get("dernier"))
	if not last.is_empty():
		var k := Protocole.num(last.get("n"), 1, 1 << 30, 1)
		d.dernier = {"n": k, "quel": QUELS[(k - 1) % 3], "heures": Protocole.num(last.get("heures"), 0, 1 << 20), "noms": _names(last.get("noms")), "aidants": Protocole.num(last.get("aidants"), 0, 1 << 30)}
	var me := Protocole.dict(v.get("moi"))
	if me.is_empty():
		return
	given = Protocole.num(me.get("donne"), 0, 1 << 30)
	left = pair.call(me.get("reste"))
	# un envoi dont la réponse s'était perdue : il repart avec le même jeton, et ne compte qu'une fois
	for j: String in mine().envois:
		_queue.append(["donner", j])
	for x: Variant in Protocole.list(me.get("prix"), 12):
		_queue.append(["touche", Protocole.num(x, 1, 1 << 30)])


static func _names(v: Variant) -> Array:
	var out := []
	for x: Variant in Protocole.list(v, 12):
		var l := Protocole.list(x, 3)
		if l.size() == 3 and l[0] is String:
			var t := Protocole.text(l[1], 24)
			out.append([String(l[0]).left(24), t if t != "" and Filtre.refuse(t) == "" else "Un joueur", Protocole.num(l[2], 0, 1 << 30)])
	return out


# --- dans le hall -------------------------------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	if i.kind != "chantier_ville":
		return false
	open_panel()
	return true


func open_panel() -> void:
	if main.panel != null or main._busy:
		return
	var p := MonumentPanel.new()
	p.site = self
	Son.play("ui_ouvrir", -6.0)
	main._open_panel(p)
	ask(["voir"])


func room_ready(r: Interieur) -> void:
	_hall = r as LieuMaison if r is LieuMaison and r.lieu == "grand_chantier" else null
	_crew.clear()
	_shown = ""
	if _hall == null:
		return
	if d.is_empty() and not online():
		_read_here()
	ask(["voir"])
	_look = 25.0
	show_site()
	for k in 3:
		var a := TAU * (k / 3.0 + 0.13)
		var at := Vector2(sin(a), cos(a)) * 3.05 + Vector2(_hall.info.monument[0], _hall.info.monument[1])
		var who: String = main.defis.players(3)[0] if k == 0 else (main.defis.players(9) as Array).filter(func(w: String) -> bool: return _crew.all(func(c: Copain) -> bool: return c.who != w))[0]
		var c := Copain.make(main, who, _hall.to_world(at), Vector2(-sin(a), -cos(a)), _hall, _hall.walk)
		_crew.append(c)
		_hall.walk.add_circle(_hall.to_world(at).x, _hall.to_world(at).y, 0.34)


func room_left() -> void:
	_hall = null
	_crew.clear()


func show_site() -> void:
	## Le monument tel que la ville l'a construit. Tout juste fini, on le garde une journée, avant que le suivant ne sorte de terre.
	if _hall == null or d.is_empty():
		return
	var last: Dictionary = d.dernier
	var old: bool = not last.is_empty() and int(d.etape) == 0 and int(last.heures) < 24 and int(d.la[0]) + int(d.la[1]) < 12
	_hall.monument(last.quel if old else d.quel, 4 if old else int(d.etape), not old)


func _cheer() -> void:
	if _hall:
		_hall.joy = 1.0
		for c in _crew:
			if is_instance_valid(c):
				c.hop(0.4)
				c.mood("rieur", 3.0)


func _process(delta: float) -> void:
	if main == null or _hall == null or not is_instance_valid(_hall):
		return
	_look -= delta
	if _look <= 0.0:
		_look = 25.0
		ask(["voir"])
	var now := str(d)
	if now != _shown:
		_shown = now
		show_site()
	_hit -= delta
	for c in _crew:
		if is_instance_valid(c):
			c.step(delta)
	if _hit <= 0.0 and not _crew.is_empty():
		# les ouvriers travaillent, chacun à son tour
		_hit = randf_range(0.7, 1.6)
		var any: Variant = _crew.pick_random()
		var c: Copain = any if is_instance_valid(any) else null
		if is_instance_valid(c):
			c.rig.play_action("craft" if c.rig.has_anim("craft") else "pickup", 0.1, 1.0)
			main.fx.burst("poussiere", c.global_position + Vector3(c.face.x, 0.6, c.face.y) * 0.8, 4)
			if main.mode == Main.Mode.JEU:
				Son.play("marteau", -19.0, randf_range(0.9, 1.15))
