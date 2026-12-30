class_name Langue
extends Translation
## Le jeu est écrit en français partout : données, scripts, sauvegardes, messages entre les téléphones. Dans une autre langue, chaque phrase
## est retrouvée au tout dernier moment, quand elle s'affiche : d'abord mot pour mot, puis d'après son modèle (« Il te manque %d
## piécettes »), dont les trous reprennent ce qui s'y trouve, traduit à son tour. Rien d'autre ne change : deux joueurs de langues
## différentes jouent ensemble, et une partie passe d'une langue à l'autre sans rien perdre.
##
## data/langues/fr.json liste les phrases (tools/langues/extraire.py) ; <code>.json donne leurs traductions, dans le même ordre.
## Une traduction garde les trous de la phrase, dans le même ordre (%s, %d, {nom}), ou les numérote :
##   {0}             le premier trou, tel quel
##   {0~}            le même, sans son article (« d'Aubin » donne « Aubin »)
##   {0?one|many}    l'un ou l'autre, selon le nombre du trou

const LANGUES := {"fr": "Français", "en": "English", "es": "Español", "de": "Deutsch", "it": "Italiano", "pt": "Português"}
const JEU := "World of Living Lands"        # le nom du jeu reste le même partout
const DOSSIER := "res://data/langues/"
const TROU := "%[-+0-9.]*[sdfx]|\\{[A-Za-z_]+\\}"
## Les noms espagnols dont la fin trompe sur le genre.
const ELLAS := ["luz", "flor", "red", "nube", "noche", "llave", "miel", "leche", "fuente", "torre", "calle", "tarde", "voz", "pared", "imagen", "mano", "foto", "sal", "raíz", "nuez", "clase", "vez", "piel", "carne", "nieve", "nave", "serpiente", "flores", "luces", "nubes", "redes", "llaves", "fotos", "manos", "raíces", "estatua", "nueces", "torres"]
const ELLOS := ["avión", "camión", "gorrión", "mapa", "día", "planeta", "cometa", "agua", "alba", "alga", "ancla", "arpa", "hacha", "ala", "ave", "águila", "ama", "arma", "pirata", "panda", "alma"]
const MOIS := ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
const RETENUES := 4000               # phrases déjà traduites, gardées sous la main

static var current: Langue           # aucune en français
static var _task := -1                 ## la langue qui se lit en ce moment sur un autre cœur
static var _next: Langue
static var watch := false            # pour les essais : retenir ce qui reste en français
static var misses := {}
static var made := {}                # pour les essais : les phrases composées, que personne n'a relues telles quelles
static var names := {}               # les noms donnés par les joueurs ne se traduisent pas

static var _trou: RegEx
static var _mot: RegEx
static var _fait: RegEx
static var _phrases: RegEx
static var _article: RegEx
static var _coeur: RegEx
static var _rang: RegEx
static var _aparte: RegEx
static var _lieu: RegEx
static var _pluriel: RegEx
static var _jour: RegEx
static var _heure: RegEx
static var _virgule: RegEx
static var _grade: RegEx
static var _metres: RegEx

var _exact := {}
var _small := {}
var _cores := {}                     # sans les chiffres ni les signes du bord : « ·  ton record ! » donne « ton record »
var _models: Array[Modele] = []
var _words := {}                     # mot rare -> modèles où il figure
var _loose: Array[int] = []          # modèles sans un seul mot entier
var _done := {}
var _tried := {}
var _lock := Mutex.new()


class Modele:
	var head := ""
	var tail := ""
	var pattern := ""
	var re: RegEx
	var out := []
	var n := 0                       # lettres écrites en toutes lettres
	var size := 0                    # la même chose, espaces et signes compris
	var lines := false               # écrit sur plusieurs lignes


# --- choisir ----------------------------------------------------------------------------------------------------------------------------------

static func ready_ones() -> Array:
	## Les langues dont les textes sont dans le jeu.
	return LANGUES.keys().filter(func(c: String) -> bool: return c == "fr" or ResourceLoader.exists(DOSSIER + c + ".json") or FileAccess.file_exists(DOSSIER + c + ".json"))


static func choose(code: String) -> void:
	settle()
	if code == Langue.code():
		return
	var l: Langue = null
	if code != "fr":
		l = Langue.new()
		l.locale = code
		if not l._load(code):
			l = null
	_put(l)


static func begin(code: String) -> void:
	## La même chose sans arrêter l'image : la langue se lit sur un autre cœur, puis settle() la met en place.
	settle()
	if code == Langue.code():
		return
	if code == "fr":
		_put(null)
		return
	_tools()
	_next = Langue.new()
	_next.locale = code
	var l := _next
	_task = WorkerThreadPool.add_task(func() -> void: l._load(code), true, "Langue")


static func reading() -> bool:
	return _task >= 0 and not WorkerThreadPool.is_task_completed(_task)


static func settle() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_put(_next if not _next._exact.is_empty() else null)
	_next = null


static func close() -> void:
	## Le jeu se ferme. Une langue écrite en script doit partir avant les scripts : sinon le moteur s'arrête en erreur.
	settle()
	if current != null:
		TranslationServer.remove_translation(current)
		current = null


static func _put(l: Langue) -> void:
	if current != null:
		TranslationServer.remove_translation(current)
	current = l
	if l != null:
		TranslationServer.add_translation(l)
	TranslationServer.set_locale(code())


static func keep(given: Array) -> void:
	## Les noms que les joueurs ont choisis (eux, leur île, leurs compagnons) s'affichent tels quels : un chien appelé Filou reste Filou.
	var fresh := false
	for n: Variant in given:
		var s := String(n).strip_edges()
		if s.length() > 1 and not names.has(s):
			names[s] = true
			fresh = true
	if fresh and current != null:
		current._lock.lock()
		current._done.clear()
		current._lock.unlock()


static func t(s: String) -> String:
	## Pour les textes dessinés à la main ou mesurés : les étiquettes et les boutons, eux, se traduisent tout seuls.
	return s if current == null else current.say(s)


static func code() -> String:
	return "fr" if current == null else current.locale


func _get_message(src: StringName, _context: StringName) -> StringName:
	return StringName(say(String(src)))


# --- lire les textes -----------------------------------------------------------------------------------------------------------------------------

static func _tools() -> void:
	if _trou != null:
		return
	_trou = RegEx.create_from_string(TROU)
	_mot = RegEx.create_from_string("[\\p{L}œŒ]+")
	_fait = RegEx.create_from_string("\\{(\\d)(~?)(?:\\?([^|}]*)\\|([^}]*))?\\}|" + TROU)
	_phrases = RegEx.create_from_string("(?<=[.!?…»])[  ]+(?=[\\p{Lu}«])")
	_rang = RegEx.create_from_string("^(\\d+)(?:er|re|e)( .*| !)?$")
	_coeur = RegEx.create_from_string("(?s)^([^\\p{L}]*)(.*?)([^\\p{L}]*)$")
	_aparte = RegEx.create_from_string("^(.*\\S) \\(([^()]+)\\)$")
	_pluriel = RegEx.create_from_string("\\p{L}+\\([sx]\\)")
	_jour = RegEx.create_from_string("^(?:([\\p{L}]+) )?(\\d+|1er) ([\\p{L}]+\\.?)( \\d{4})?$")
	_heure = RegEx.create_from_string("(?i)\\b(at|from|until|to) (\\d{1,2}) h\\b(?! ?\\d)")
	_grade = RegEx.create_from_string("\\b(a|de|con|en|para|por) (Comandante|Capitán|Maestro) ")
	_virgule = RegEx.create_from_string("(\\d),(\\d)")
	_metres = RegEx.create_from_string("^[\\d.,]+ ?(?:m|km|cm)$")
	_lieu = RegEx.create_from_string(" (à |au |aux |chez |dans |sur |sous |près d)")
	_article = RegEx.create_from_string("^(de l['’]|de la |de |du |des |d['’]|l['’]|le |la |les |une |un |aux |au |à la |à l['’]|à )(.+)$")


func _load(c: String) -> bool:
	_tools()
	var fr: Variant = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + "fr.json"))
	var to: Variant
	if c == "xx":                    # pour les essais : le texte lui-même, entre crochets
		to = fr.map(func(s: String) -> String: return "‹%s›" % s)
	elif FileAccess.file_exists(DOSSIER + c + ".json"):
		to = JSON.parse_string(FileAccess.get_file_as_string(DOSSIER + c + ".json"))
	if not fr is Array or not to is Array:
		return false
	_exact[JEU] = JEU
	var often := {}
	var seen := []
	for k in mini(fr.size(), to.size()):
		# les espaces du bord ne comptent pas : la phrase est retrouvée avec ou sans
		var src := String(fr[k]).strip_edges()
		var dst := String(to[k]).strip_edges()
		if dst == "" or src == "":
			continue
		if _trou.search(src) == null:
			_know(src.replace("%%", "%"), dst.replace("%%", "%"))
			continue
		var m := _model_of(src, dst)
		_models.append(m[0])
		seen.append(m[1])
		for w: String in m[1]:
			often[w] = int(often.get(w, 0)) + 1
	# chaque modèle se range sous son mot le plus rare : une phrase n'est comparée qu'aux quelques modèles qui peuvent lui aller
	for k in _models.size():
		var best := ""
		for w: String in seen[k]:
			if best == "" or int(often[w]) < int(often[best]):
				best = w
		if best == "":
			_loose.append(k)
		else:
			_words.get_or_add(best, []).append(k)
	return true


func _know(src: String, dst: String) -> void:
	## Une phrase et sa traduction. Écrite sur plusieurs lignes, chaque ligne se retrouve aussi toute seule.
	_exact[src] = dst
	_small[src.to_lower()] = src
	if src.contains("\n"):
		var a := src.split("\n", false)
		var b := dst.split("\n", false)
		if a.size() == b.size():
			for k in a.size():
				var line := a[k].strip_edges()
				if line != "" and not _exact.has(line):
					_exact[line] = b[k].strip_edges()
					_small[line.to_lower()] = line
	elif src.length() < 60:
		var ca := _coeur.search(src)
		var cb := _coeur.search(dst)
		if ca.get_string(2) != src and ca.get_string(2) != "" and cb.get_string(2) != "":
			_cores[ca.get_string(2)] = cb.get_string(2)


func _model_of(src: String, dst: String) -> Array:
	var m := Modele.new()
	var names_ := []
	var at := 0
	var parts := PackedStringArray()
	var words := {}
	var pat := "(?s)^"
	m.lines = src.contains("\n")
	var cut := ""
	for h: RegExMatch in _trou.search_all(src):
		parts.append(src.substr(at, h.get_start() - at).replace("%%", "%"))
		var hole := h.get_string()
		names_.append(hole)
		at = h.get_end()
		var before := _maybe_many(_escape(parts[-1]))
		if hole[0] == "{" and (parts[-1].ends_with("de ") or parts[-1].ends_with("que ")):      # « le potager de Mika », « d'Alix » : Style.fill
			before = before.left(-2) + "(?:e |['’])" if parts[-1].ends_with("de ") else before.left(-3) + "(?:ue |u['’])"
			if parts.size() == 1:
				cut = parts[0].left(-2 if parts[0].ends_with("de ") else -3)
		pat += before + ("(-?\\d(?:[\\d  ]*\\d)?)" if hole[-1] == "d" else ("(-?\\d+(?:[.,]\\d+)?)" if hole[-1] == "f" else "(.*?)"))
	parts.append(src.substr(at).replace("%%", "%"))
	pat += _maybe_many(_escape(parts[-1])) + "$"
	# « objet(s) » s'écrit « objet » ou « objets » : ni la fin de la phrase, ni ce mot-là ne servent à la retrouver
	for k in parts.size():
		parts[k] = _pluriel.sub(parts[k], " ", true)
	m.head = parts[0] if cut == "" else cut
	m.tail = parts[-1] if not src.contains("(s)") and not src.contains("(x)") else ""
	m.pattern = pat
	for k in parts.size():
		var p := parts[k]
		m.size += p.length()
		for w: RegExMatch in _mot.search_all(p):
			m.n += w.get_string().length()
			# un mot collé à un trou n'est peut-être pas entier : « bûche%s »
			if (w.get_start() > 0 or k == 0) and (w.get_end() < p.length() or k == parts.size() - 1):
				words[w.get_string()] = true
	# la traduction : des morceaux de texte et des trous
	at = 0
	var next := 0
	for h: RegExMatch in _fait.search_all(dst):
		if h.get_start() > at:
			m.out.append(dst.substr(at, h.get_start() - at).replace("%%", "%"))
		at = h.get_end()
		var g := h.get_string()
		if h.get_string(1) != "":
			m.out.append([int(h.get_string(1)), h.get_string(2) != "", h.get_string(3), h.get_string(4)] if g.contains("?") else [int(h.get_string(1)), h.get_string(2) != ""])
		elif g[0] == "{":
			m.out.append([maxi(0, names_.find(g)), false])
		else:
			# %s et %d se suivent dans l'ordre, sans compter les trous qui ont un nom
			while next < names_.size() - 1 and String(names_[next])[0] == "{":
				next += 1
			m.out.append([mini(next, names_.size() - 1), false])
			next += 1
	if at < dst.length():
		m.out.append(dst.substr(at).replace("%%", "%"))
	return [m, words.keys()]


static func _maybe_many(s: String) -> String:
	return s.replace("\\(s\\)", "(?:\\(s\\)|s)?").replace("\\(x\\)", "(?:\\(x\\)|x)?")


static func _escape(s: String) -> String:
	var out := ""
	for c in s:
		out += "\\" + c if c in "\\^$.|?*+()[]{}-#" else c
	return out


# --- traduire -------------------------------------------------------------------------------------------------------------------------------------

func say(s: String) -> String:
	_lock.lock()
	if not _done.has(s):
		var r := _find(s, 0)
		# l'espace devant « : », « ! » et « ? » n'existe qu'en français
		if r[0] != s and s.contains(" "):
			r = [String(r[0]).replace(" : ", ": ").replace(" !", "!").replace(" ?", "?").replace(" ;", ";"), r[1]]
		if r[0] != s or not r[1]:
			r = [_polished(s, r[0]), r[1]]
		if _done.size() > RETENUES:
			_done.clear()
		_done[s] = r[0]
		if watch:
			if not r[1]:
				misses[s] = true
			elif not _exact.has(s) and _speaks(s):
				made[s] = r[0]
	var out: String = _done[s]
	_lock.unlock()
	return out


func _polished(src: String, s: String) -> String:
	## Les habitudes d'écriture de chaque langue, une fois la phrase faite.
	var out := s
	match locale:
		"en":
			if out.contains("«") or out.contains("»"):
				out = out.replace("« ", "“").replace("«", "“").replace(" »", "”").replace("»", "”")
			if out.contains(" h"):
				out = _english_hours(out)
			out = _virgule.sub(out, "$1.$2", true).replace(" %", "%")       # 63.1 cm, 5.00 €, 37%
		"es":
			out = out.replace("« ", "«").replace(" »", "»")
			out = out.replace(" a el ", " al ").replace(" de el ", " del ")
			out = _grade.sub(out, "$1 el $2 ", true).replace(" a el ", " al ").replace(" de el ", " del ")      # « hablar con el Comandante »
	# une phrase qui commençait par une majuscule la garde
	var a := src.left(1)
	var b := out.left(1)
	if a != a.to_lower() and b != b.to_upper():
		out = b.to_upper() + out.substr(1)
	return out


static func _english_hours(s: String) -> String:
	## « from 7 h to 22 h » s'écrit « from 7 am to 10 pm ». Une durée (« in 4 h ») reste comme elle est.
	var out := s
	for m: RegExMatch in _heure.search_all(s):
		var n := m.get_string(2).to_int() % 24
		var said := "midnight" if n == 0 else ("noon" if n == 12 else "%d %s" % [n if n < 12 else n - 12, "am" if n < 12 else "pm"])
		out = out.replace(m.get_string(), m.get_string(1) + " " + said)
	return out


static func _speaks(s: String) -> bool:
	return _mot.search(s) != null


func _find(s: String, depth: int) -> Array:
	## [la phrase traduite, vrai si tout l'est]. Un même morceau revient souvent dans les essais successifs : on ne le cherche qu'une fois.
	if depth == 0:
		_tried.clear()
	elif _tried.has(s):
		return _tried[s]
	var r := _seek(s, depth)
	if depth < 4 or r[1]:
		_tried[s] = r
	return r


func _seek(s: String, depth: int) -> Array:
	if s == "" or names.has(s):
		return [s, true]
	if _exact.has(s):
		return [_exact[s], true]
	if not _speaks(s):
		return [s, true]
	var day := _dated(s)
	if day != "":
		return [day, true]
	var bare := s.strip_edges()
	if bare != s:
		var r := _find(bare, depth)
		var k := s.find(bare)
		return [s.left(k) + r[0] + s.substr(k + bare.length()), r[1]]
	var nth := _rang.search(s)
	if nth != null and depth < 6:            # « 1er », « 5e place »
		var r := _find(nth.get_string(2), depth + 1)
		if r[1]:
			return [_ranked(int(nth.get_string(1))) + r[0], true]
	var rough := [s, false]
	if depth < 6:
		# un reste de phrase : « : à l'ombre des sapins », « , à 5 m »
		for lead: String in [": ", ", ", "·  ", "· "]:
			if s.begins_with(lead):
				var r := _find(s.substr(lead.length()), depth + 1)
				if r[1]:
					return [lead + r[0], true]
		# la même phrase avec d'autres majuscules passe avant toute devinette
		var same := _by_letters(s)
		if not same.is_empty():
			return same
		# plusieurs lignes : chacune a son modèle, sauf les lettres, écrites d'un bloc
		if s.contains("\n"):
			rough = _by_model(s, depth, true)
			if rough[1]:
				return rough
			var r := _pieces(s.split("\n"), "\n", depth)
			if r[1]:
				return r
		rough = _by_model(s, depth)
		if rough[1]:
			return rough
		var comma := s.find(", ")
		if comma > 0:
			var first := _dated(s.left(comma))
			if first != "":
				var r := _find(s.substr(comma + 2), depth + 1)
				if r[1]:
					return [first + ", " + r[0], true]
		# « Argile  0 / 3 », « 5 avril », « (en ville) » : les chiffres et les signes du bord restent en place
		var core := _coeur.search(s)
		if core != null and core.get_string(2) != s and core.get_string(2) != "":
			var r: Array = [_cores[core.get_string(2)], true] if _cores.has(core.get_string(2)) and not _exact.has(core.get_string(2)) else _find(core.get_string(2), depth + 1)
			if r[1]:
				var said := String(r[0])
				if locale == "es" and not said.contains("¡") and not said.contains("¿"):
					# le signe s'ouvre au début de ce qui est demandé ou crié : « Aquí va la pregunta. ¿Quién…? »
					var from := 0
					for stop: String in [". ", ": ", "… ", "! ", "? "]:
						from = maxi(from, said.rfind(stop) + stop.length() if said.contains(stop) else 0)
					said = said.left(from) + ("¡" if core.get_string(3).contains("!") else ("¿" if core.get_string(3).contains("?") else "")) + said.substr(from)
				return [(core.get_string(1).trim_prefix(" ") if core.get_string(1) == " : " else core.get_string(1)) + said + core.get_string(3), true]
		# plusieurs lignes, plusieurs phrases, une liste : morceau par morceau
		for sep: String in ["\n", "  ·  ", " · ", "  ", " – ", " — ", " : "]:
			if s.contains(sep):
				var r := _pieces(s.split(sep), ": " if sep == " : " else sep, depth)
				if r[1] or sep == "\n":
					return r
		var cuts := _phrases.search_all(s)
		if not cuts.is_empty():
			var bits := PackedStringArray()
			var at := 0
			for c in cuts:
				bits.append(s.substr(at, c.get_start() - at))
				at = c.get_end()
			bits.append(s.substr(at))
			var r := _pieces(bits, " ", depth)
			if r[1] or rough[0] == s:
				return r
		if s.contains(", ") or s.contains(" et "):
			var r := _listed(s, depth)
			if r[1]:
				return r
		var a := _article.search(s)
		# « de 7 h à 22 h » : la même phrase que « De 7 h à 22 h »
		if s.begins_with("de ") and s.substr(3, 1).is_valid_int():
			var up := _by_model(s.left(1).to_upper() + s.substr(1), depth + 1)
			if up[1]:
				return [String(up[0]).left(1).to_lower() + String(up[0]).substr(1), true]
		if a != null:
			if a.get_string(1) == "le " and _dated(a.get_string(2)) != "":
				return [{"en": "on ", "es": "el ", "it": "il ", "pt": "a ", "de": "am "}.get(locale, "") + _dated(a.get_string(2)), true]
			var r := _find(a.get_string(2), depth + 1)
			if r[1] or _named(a.get_string(2)):          # « de Mika »
				return [_determined(a.get_string(1).strip_edges(), r[0], a.get_string(2)), true]
		var p := _many(s)
		if p != "":
			return [p, true]
		if _cores.has(s):
			return [_cores[s], true]
		# « Secouer (plus rien) », « Aubin à la mairie » : deux textes du jeu mis bout à bout
		var side := _aparte.search(s)
		if side != null:
			var r1 := _find(side.get_string(1), depth + 1)
			var r2 := _find(side.get_string(2), depth + 1)
			if r1[1] and r2[1]:
				return ["%s (%s)" % [r1[0], r2[0]], true]
		var where := _lieu.search(s)
		if where != null:
			var r1 := _find(s.left(where.get_start()), depth + 1)
			var r2 := _find(s.substr(where.get_start() + 1), depth + 1)
			if r2[1] and (r1[1] or _named(s.left(where.get_start()))):
				return [r1[0] + " " + r2[0], true]
		var c := _coloured(s)
		if c != "":
			return [c, true]
		var last := _by_model(s, depth, false, true)
		if last[1]:
			return last
	return rough


func _dated(s: String) -> String:
	## « Lundi 5 avril », « 1er mai », « 12 janv. », « 30 décembre 2026 »
	var d := _jour.search(s)
	if d == null:
		return ""
	var month := d.get_string(3).trim_suffix(".")
	if month not in MOIS and month not in ["janv", "févr", "avr", "juil", "sept", "oct", "nov", "déc"] or d.get_string(1) != "" and d.get_string(1).to_lower() not in Saison.JOURS:
		return ""
	var to: String = _find(month, 5)[0] + ("." if d.get_string(3).ends_with(".") else "")
	var week := "" if d.get_string(1) == "" else String(_find(d.get_string(1), 5)[0]) + (", " if locale in ["es", "pt"] else " ")
	return week + str(d.get_string(2).to_int()) + (" de " if locale in ["es", "pt"] and not to.ends_with(".") else (". " if locale == "de" else " ")) + to + d.get_string(4).replace(" ", " de " if locale in ["es", "pt"] else " ")


func _ranked(n: int) -> String:
	match locale:
		"en":
			var tail := "th" if n % 100 in [11, 12, 13] else String({1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th"))
			return str(n) + tail
		"de":
			return "%d." % n
		"es":
			return "%d.º" % n
	return "%dº" % n


func _many(s: String) -> String:
	## Un nom du jeu mis au pluriel : « cailloux », « coquillages roses ».
	var one := PackedStringArray()
	for w in s.split(" "):
		one.append(w.left(-1) if w.length() > 3 and w[-1] in "sx" else w)
	var bare := " ".join(one)
	if bare == s or not _small.has(bare.to_lower()):
		return ""
	var r: String = _by_letters(bare)[0]
	var words := r.split(" ")
	match locale:
		"en":
			var k := words.find("of") - 1 if words.has("of") else words.size() - 1
			var w := words[maxi(0, k)]
			if not w.ends_with("s"):
				words[maxi(0, k)] = (w.left(-1) + "ies") if w.ends_with("y") and w.length() > 1 and w[-2] not in "aeiou" else w + ("es" if w.ends_with("sh") or w.ends_with("ch") or w.ends_with("x") else "s")
		"es", "pt":
			for k in words.size():
				var w := words[k]
				if w in ["de", "del", "do", "da", "con", "com", "en", "em", "a", "la", "el", "para"]:
					break
				if w.ends_with("s") or w == "":
					continue
				words[k] = w.left(-1) + "ces" if w.ends_with("z") and locale == "es" else w + ("s" if w[-1] in "aeiouáéó" else "es")
		"it":
			var w := words[0]
			if w != "":
				words[0] = w.left(-1) + ("e" if w.ends_with("a") else "i") if w[-1] in "aeo" else w
	return " ".join(words)


func _coloured(s: String) -> String:
	## « Marguerite orange » : une fleur et sa couleur, collées l'une à l'autre au dernier moment.
	var at := s.find(" ")
	while at > 0:
		var a := s.left(at)
		var b := s.substr(at + 1)
		var la := a.to_lower() in ["tulipe", "cosmos", "jacinthe", "marguerite"] and (_exact.has(a) or _small.has(a.to_lower()))
		if la and (_exact.has(b) or _small.has(b.to_lower())) and a.length() > 3:
			var ta: String = _exact[a] if _exact.has(a) else _by_letters(a)[0]
			var tb: String = _exact[b] if _exact.has(b) else _by_letters(b)[0]
			if locale in ["en", "de"]:
				return tb.left(1).to_upper() + tb.substr(1) + " " + (ta.left(1).to_lower() + ta.substr(1) if locale == "en" else ta)
			return ta + " " + tb.left(1).to_lower() + tb.substr(1)
		at = s.find(" ", at + 1)
	return ""


func _by_letters(s: String) -> Array:
	## La même phrase, écrite avec d'autres majuscules : « le grand rocher », « TRUFFE ».
	var key := s.to_lower()
	if not _small.has(key):
		return []
	var out: String = _exact[_small[key]]
	if s == s.to_upper() and s.length() > 1:
		return [out.to_upper(), true]
	if s.left(1) != s.left(1).to_upper():
		return [out if locale == "de" or _titled(out, s) else out.left(1).to_lower() + out.substr(1), true]
	return [out.left(1).to_upper() + out.substr(1), true]


func _pieces(bits: PackedStringArray, sep: String, depth: int) -> Array:
	var out := PackedStringArray()
	var ok := true
	for b in bits:
		var r := _find(b, depth + 1)
		out.append(r[0])
		ok = ok and r[1]
	return [sep.join(out), ok]


func _listed(s: String, depth: int) -> Array:
	var and_: String = {"en": " and ", "es": " y ", "de": " und ", "it": " e ", "pt": " e "}.get(locale, " et ")
	var out := PackedStringArray()
	for group in s.split(" et "):
		var r := _pieces(group.split(", "), ", ", depth)
		if not r[1]:
			return [s, false]
		out.append(r[0])
	return [and_.join(out), true]


func _by_model(s: String, depth: int, lines := false, loose := false) -> Array:
	## « lines » : seulement les modèles écrits sur plusieurs lignes. « loose » : seulement ceux qui n'ont aucun mot, « {b} ! ».
	var ids := {}
	if loose:
		for k in _loose:
			ids[k] = true
	else:
		for w: RegExMatch in _mot.search_all(s):
			for k: int in _words.get(w.get_string(), []):
				ids[k] = true
	var order := ids.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return _models[a].n > _models[b].n or _models[a].n == _models[b].n and _models[a].size > _models[b].size)
	var rough := []
	for k: int in order:
		var m := _models[k]
		if lines and not m.lines:
			continue
		if s.length() < m.head.length() + m.tail.length() or not s.begins_with(m.head) or not s.ends_with(m.tail):
			continue
		if m.re == null:
			m.re = RegEx.create_from_string(m.pattern)
		var x := m.re.search(s)
		if x == null:
			continue
		var given := []
		var ok := true
		for g in range(1, x.get_group_count() + 1):
			var raw := x.get_string(g)
			var r := _hole(raw, depth + 1)
			given.append([raw, r[0]])
			ok = ok and r[1]
		if ok:
			return [_fill(m, given, depth), true]
		if rough.is_empty() and m.n * 2 >= s.length():
			rough = [_fill(m, given, depth), false]
	return rough if not rough.is_empty() else [s, false]


func _hole(raw: String, depth: int) -> Array:
	## Ce qui remplit un trou : un nombre, une marque de pluriel, un nom propre, ou un texte du jeu.
	if raw in ["", "s", "x", "e", "es", "nt", "ne", "le"] or not _speaks(raw) or raw.begins_with("/"):
		return [raw, true]
	var r := _find(raw, depth)
	if not r[1] and _named(raw):
		return [r[0], true]
	return r


static func _named(s: String) -> bool:
	## Un nom de joueur ou d'île : trois mots au plus, avec sa majuscule.
	return s.length() <= 24 and s.count(" ") <= 2 and s.left(1) != s.left(1).to_lower()


func _fill(m: Modele, given: Array, depth: int) -> String:
	var out := ""
	for p: Variant in m.out:
		if p is String:
			out += p
			continue
		var k := mini(int(p[0]), given.size() - 1)
		if p.size() == 4:
			out += String(p[2] if String(given[k][0]).to_int() == 1 else p[3])
		elif p[1]:
			var a := _article.search(given[k][0])
			out += String(given[k][1]) if a == null else String(_hole(a.get_string(2), depth + 2)[0])
		else:
			out += String(given[k][1])
	return out


func _place(small: String) -> String:
	## « au Café », « à la mairie »
	var last := small.get_slice(" ", 0)
	var she := _she(last)
	if locale == "es" and last.ends_with("s"):
		return ("en las " if she else "en los ") + small
	return {"en": "at the ", "es": "en la " if she else "en el ", "it": "a ", "pt": "na " if she else "no ", "de": ""}.get(locale, "") + small


func _she(word: String) -> bool:
	## Un nom féminin ? En espagnol, « el agua » et « la flor » se retiennent, le reste se devine à la dernière lettre.
	if locale == "es" and (word in ELLAS or word in ELLOS):
		return word in ELLAS
	if locale == "es" and word.ends_with("ión"):
		return word not in ["avión", "camión", "gorrión"]
	return word.ends_with("a") or word.ends_with("as") or word.ends_with("ção") or (locale == "es" and word.ends_with("dad"))


static func _titled(noun: String, src: String) -> bool:
	## « Garden Shop », « Café del Oso » : un nom propre à plusieurs majuscules les garde toutes. « Meet Grisou » n'en est pas un.
	var words := noun.split(" ", false)
	var verb := src.get_slice(" ", 0)
	if words.size() < 2 or verb.ends_with("er") or verb.ends_with("ir") or verb.ends_with("re"):
		return false
	if words[0].to_lower() in ["the", "a", "an", "el", "la", "los", "las", "un", "una", "unos", "unas", "il", "lo", "gli", "le", "o", "os", "as", "um", "uma"]:
		return false
	# tous les mots qui comptent ont leur majuscule : « Café del Oso », mais pas « Ferris wheel of Belle-Étoile »
	for k in range(1, words.size()):
		if words[k].left(1) == words[k].left(1).to_lower() and words[k] not in ["of", "the", "de", "del", "la", "las", "los", "el", "and", "y", "a"]:
			return false
	return words[words.size() - 1].left(1) != words[words.size() - 1].left(1).to_lower()


func _determined(article: String, noun: String, src: String) -> String:
	## Un nom et son article, dans la langue choisie. L'allemand s'en passe : on n'y devine pas le genre d'un mot.
	var small := noun if locale == "de" or src.left(1) != src.left(1).to_lower() or _titled(noun, src) else noun.left(1).to_lower() + noun.substr(1)
	var first := small.left(1).to_lower()
	if article == "à" and _metres.search(src) != null and locale == "en":       # « à 5 m »
		return small + " away"
	if article == "à" and src.left(1).is_valid_int():                   # « trophée d'or à 40 »
		return {"en": "at ", "es": "a ", "it": "a ", "pt": "a ", "de": "bei "}.get(locale, "") + small
	if article == "à" and src.left(1) != src.left(1).to_lower():        # « à Grisou »
		return {"en": "to ", "es": "a ", "it": "a ", "pt": "a ", "de": "zu "}.get(locale, "") + small
	if article.begins_with("au") or article.begins_with("à"):
		return _place(small)
	var kind := "un" if article in ["un", "une"] else ("des" if article in ["des", "du", "de la", "de l'", "de l’"] else ("de" if article in ["de", "d'", "d’"] else ("a" if article.begins_with("à") or article.begins_with("au") else "le")))
	if src.left(1) != src.left(1).to_lower():
		# un nom propre : « d'Aubin », « à Zoé »
		return small if kind != "de" else {"en": "of ", "es": "de ", "it": "di ", "pt": "de ", "de": "von "}.get(locale, "") + small
	var last := small.get_slice(" ", 0)
	var many := last.ends_with("s") if locale != "it" else (last.ends_with("i") or (last.ends_with("e") and kind == "des"))
	var she := _she(last) or (locale == "it" and last.ends_with("e") and many)
	match locale:
		"en":
			match kind:
				"un": return ("an " if first in "aeiou" else "a ") + small
				"des": return "some " + small
				"le": return "the " + small
				"de": return "of " + small
				"a": return "at the " + small
		"es":
			match kind:
				"un": return ("una " if she else "un ") + small
				"le": return (("las " if she else "los ") if many else ("la " if she else "el ")) + small
				"de": return "de " + small
		"it":
			match kind:
				"un": return ("un'" if she and first in "aeiou" else ("una " if she else "un ")) + small
				"de": return "di " + small
		"pt":
			match kind:
				"un": return ("uma " if she else "um ") + small
				"le": return (("as " if she else "os ") if many else ("a " if she else "o ")) + small
				"de": return "de " + small
	return small
