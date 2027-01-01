extends Node
## État de la partie : avatar, sac, réserve, songes, éclats, amitiés, île. Sauvegarde locale fiable (fichier + copie).

signal inventory_changed
signal item_added(id: String, count: int)
signal friendship_changed(who: String, points: int, gained: int)
signal flag_changed(flag: String)
signal look_changed
signal songes_changed(total: int, gained: int)
signal eclats_changed(total: int, gained: int)
signal level_up(level: int)
signal stat_changed(key: String, value: int)

const PATH := "user://partie.json"
const BACKUP := "user://partie.bak"
const VERSION := 10
const BAG_SIZE := 24
const STACK := 99
const LEVEL_ALL := 30                ## à ce niveau, tout est débloqué. Il n'y a pas de dernier niveau : la suite est sans fin
const TO_RESERVE := ["meuble", "plant", "pousse"]      ## ce qui va directement à la réserve

var state := {}                       ## remplie au démarrage, une fois la base de contenu lue
var has_save := false
var visite := {}                     ## île d'un ami pendant une visite, vide sinon
var slot := ""                       ## suffixe de fichier : « » pour la vraie partie, un autre pour l'île commune

## île affichée : la sienne, ou celle d'un ami pendant une visite
var monde: Dictionary:
	get:
		return visite if not visite.is_empty() else state.world


func away() -> bool:
	## Vrai quand on n'est pas sur sa propre île (île rêvée ou visite chez un ami).
	return not visite.is_empty()


func dream() -> bool:
	## Vrai sur une île rêvée : on y cueille, on y pêche, mais on n'y bâtit pas.
	return visite.has("reve")


func in_town() -> bool:
	## Vrai dans la grande ville.
	return visite.get("reve", "") == "ville"


func abroad() -> bool:
	## Vrai là où vivent d'autres gens que ceux de l'île : la grande ville, le Monde des Nuages, ou les deux îles du bout du monde.
	return visite.get("reve", "") in ["ville", "nuages", "volcan", "froid"]


func guest() -> bool:
	## Vrai quand un autre téléphone anime l'île que l'on a sous les yeux.
	return visite.has("droit")


func partner() -> bool:
	## Vrai dans une partie privée animée par un autre téléphone, avec le droit d'y faire tout ce que l'on fait en solo.
	return guest() and visite.has("chez") and right() >= 3


func own() -> bool:
	## Vrai quand on fait ici ce que l'on veut : chez soi, ou dans une partie privée. Faux en ville, en voyage, ou en simple visite.
	return not away() or partner() and not dream()


func right() -> int:
	## Ce que l'on peut faire sur l'île affichée : 1 se promener, 2 ramasser, 3 construire. Chez soi, tout.
	return int(visite.get("droit", 1)) if guest() else 3


signal exploit(genre: String, cle: String, n: int)      ## ce que l'on vient de réussir : chez un ami, son île le retient aussi
signal tool_worn(tool: String, left: int)         ## un outil classique vient de servir

## l'île dont on suit l'histoire : la sienne, ou celle de l'ami chez qui l'on joue
var home: Dictionary:
	get:
		return visite if guest() else state.world


func creative() -> bool:
	## Île créative : tout est débloqué, rien ne se paie ni ne s'épuise.
	return bool(monde.get("creatif", 0)) and not dream()


func loose() -> bool:
	## Construire sans rien payer ni attendre : île créative, ou île d'essai.
	return creative() or state.get("vitrine", false)


const PLENTY := 99
static var _catalogue := {}


static func catalogue() -> Dictionary:
	## Tout ce qui peut se poser ou se planter, en quantité, pour l'île créative.
	if _catalogue.is_empty():
		for id: String in Db.items:
			var it: Dictionary = Db.items[id]
			if it.type in ["meuble", "plant", "pousse", "graine"]:
				_catalogue[id] = PLENTY
	return _catalogue


var malle = null                     ## objets prêtés pendant un concours : le chantier ne connaît plus qu'eux

## réserve où puise le mode construction : la sienne, ou celle de l'ami chez qui l'on construit
var stock: Dictionary:
	get:
		if malle != null:
			return malle
		if creative():
			return catalogue()
		return visite.reserve if guest() and visite.has("reserve") else state.reserve


## la réserve où l'on range et où l'on puise : dans une partie privée, c'est celle de l'île, la même pour tous ; chacun garde son sac
var pantry: Dictionary:
	get:
		return visite.reserve if guest() and visite.has("chez") and visite.has("reserve") else state.reserve


func _put_away(id: String, n: int) -> void:
	## Ajoute ou retire à la réserve ; celui qui anime l'île en tient le compte.
	var d := pantry
	var left := int(d.get(id, 0)) + n
	if left > 0:
		d[id] = left
	else:
		d.erase(id)
	if not is_same(d, state.reserve):
		exploit.emit("i", id, n)


static func new_state() -> Dictionary:
	return {
		"version": VERSION, "created": "", "name": "", "look": {}, "started": false,
		"day": 1, "beat": 0, "real_day": 0, "pos": [], "inside": "",      # day : tours vécus par l'île (voir Clock) ; beat, real_day : ce qui est déjà compté
		"songes": 0, "eclats": 0, "vu_niveau": 1, "suivi": "",
		"bag": [], "bag_size": BAG_SIZE, "reserve": {}, "chute": [], "outils": [], "usure": {}, "recettes": [], "styles": ["rustique"],
		"seen_items": [], "flags": {}, "quests": {}, "outfits": [], "saved_looks": [null, null, null, null, null, null],
		"friends": {}, "talked": {}, "gifts": {}, "habitants": {},
		"missions": {}, "objectifs": {}, "collection": {}, "musee": {}, "courrier": [], "succes": {}, "records": {}, "effets": {}, "ventre": {"faim": 100.0, "soif": 100.0},
		"rollers": {"pts": 0, "courses": 0, "victoires": 0, "record": 0.0, "dernier": 0, "vu": false},
		"minuit": {"pts": 0, "parties": 0, "record": 0, "ombres": 0, "jour": -1},
		"nuages": {"visites": 0, "jour": -1, "pris": [], "invites": []},
		"boutique": {}, "calendrier": {}, "profil": {"badge": "", "titre": "", "fond": 0, "phrase": ""},
		"amis": {}, "bloques": [], "permis": {"entrer": "amis", "toucher": false},
		"world": Monde.nouveau(1),
		"stats": {"steps": 0.0, "picked": 0, "days": 1, "gifts": 0, "talks": 0, "play_seconds": 0.0},
	}


func _enter_tree() -> void:
	for p: String in [PATH.replace(".json", "_vitrine.json"), BACKUP.replace(".bak", "_vitrine.bak")]:
		if FileAccess.file_exists(p):    # l'île modèle n'existe plus depuis la 0.8.1 : sa partie à part s'en va avec elle
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	has_save = load_game()
	_collect_mine()


# --- sauvegarde -----------------------------------------------------------------------------

func path() -> String:
	return PATH.replace(".json", slot + ".json")


func backup() -> String:
	return BACKUP.replace(".bak", slot + ".bak")


func fresh_path() -> String:
	## La sauvegarde en train de s'écrire. Elle ne prend la place de l'autre qu'une fois entière et relue.
	return path() + ".neuf"


func load_game() -> bool:
	# une écriture finie mais pas encore échangée (le téléphone s'est éteint juste là) est la plus récente ; à moitié écrite, sa somme ne va pas
	for p in ["", fresh_path(), path(), backup()]:
		var raw := ""
		if p == "":
			raw = Navigateur.kept(path())      # dans un navigateur, cette copie-ci est toujours la plus fraîche
		elif FileAccess.file_exists(p):
			raw = FileAccess.get_file_as_string(p)
		if raw == "":
			continue
		var box = JSON.parse_string(raw)
		if box is Dictionary and box.has("data") and box.get("sum", "") == _sum(box.data):
			var d = JSON.parse_string(box.data)
			if d is Dictionary and d.get("started", false):
				state = _migrate(d)
				return true
		elif p == path():
			_torn[p] = true              # illisible : la prochaine sauvegarde ne la rangera pas à la place de la copie de secours
	state = new_state()
	return false


func save_game() -> bool:
	if not state.started or slot == Vitrine.SLOT:      # l'île terminée se visite, elle ne s'enregistre pas
		return false
	if not Clock.guided:                 # chez un ami, c'est lui qui compte les tours : on garde les siens
		state.day = Clock.tour
		state.beat = Clock.beat
	if state.has("salon"):
		state["vu"] = int(Time.get_unix_time_from_system())
	var data := JSON.stringify(Salon.whole())      # dans une partie privée, chacun garde l'île entière
	var txt := JSON.stringify({"data": data, "sum": _sum(data)})
	full = not _write(txt.to_utf8_buffer())
	if full:
		return false                     # plus de place : l'ancienne partie est restée entière
	Navigateur.keep(path(), txt)
	has_save = true
	return true


var _torn := {}                      ## fichier principal abîmé -> vrai
var full := false                    ## la dernière sauvegarde n'a pas pu s'écrire : le téléphone n'a plus de place


func _write(b: PackedByteArray) -> bool:
	## On écrit à côté, on vérifie la taille, puis on échange les fichiers : une coupure ne laisse jamais une partie à moitié écrite, et
	## un fichier abîmé ne remplace jamais la copie de secours.
	var t := fresh_path()
	if not Fichiers.write(t, b):
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(t))
		return false
	var f := FileAccess.open(t, FileAccess.READ)
	var whole := f != null and f.get_length() == b.size()
	if f:
		f.close()
	if not whole:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(t))
		return false
	if FileAccess.file_exists(path()) and not _torn.has(path()):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path()), ProjectSettings.globalize_path(backup()))
	_torn.erase(path())
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(t), ProjectSettings.globalize_path(path())) == OK


func export_bytes() -> PackedByteArray:
	## La partie en cours, telle qu'elle est enregistrée, à ranger ailleurs ou à passer sur un autre téléphone.
	save_game()
	return FileAccess.get_file_as_bytes(path())


func import_bytes(b: PackedByteArray) -> String:
	## Remplace la partie en cours par une copie. « » si c'est fait, sinon la raison. L'ancienne reste en secours.
	if slot == Vitrine.SLOT:
		return "Reviens d'abord à l'écran titre"
	if b.is_empty() or b.size() > 4_000_000:
		return "Ce fichier est vide ou trop gros"
	var box = JSON.parse_string(b.get_string_from_utf8())
	if not box is Dictionary or not box.get("data") is String or box.get("sum", "") != _sum(box.data):
		return "Ce n'est pas une partie, ou le fichier est abîmé"
	var d = JSON.parse_string(box.data)
	if not d is Dictionary or not d.get("started", false) or int(d.get("version", 0)) > VERSION:
		return "Cette partie vient d'une version plus récente du jeu" if d is Dictionary and int(d.get("version", 0)) > VERSION else "Ce fichier ne contient pas de partie commencée"
	if not _write(b):
		return "Le téléphone n'a plus de place"
	Navigateur.keep(path(), b.get_string_from_utf8())
	has_save = load_game()
	if has_save:
		read_clock()
	return "" if has_save else "Cette partie n'a pas pu être lue"


func read_clock() -> void:
	## Reprend le compte des tours là où cette partie en était. L'heure, elle, est toujours celle du téléphone.
	Clock.tour = int(state.day)
	Clock.beat = int(state.beat)


func days_here() -> int:
	## Vrais jours écoulés depuis le premier matin de cette partie, aujourd'hui compris. À ne pas confondre avec « state.day », qui compte
	## les demi-heures de l'île (voir Clock) et ne se montre jamais.
	var born := String(state.created).left(19)
	if born == "":
		return 1
	return maxi(1, Clock.today() - floori((Time.get_unix_time_from_datetime_string(born) - Clock.MORNING * 3600.0) / 86400.0) + 1)


func erase() -> void:
	Navigateur.forget(path())
	for p in [path(), backup(), fresh_path()]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	state = new_state()
	has_save = false
	read_clock()


func slot_exists(s: String) -> bool:
	return [PATH.replace(".json", s + ".json"), PATH.replace(".json", s + ".json.neuf"), BACKUP.replace(".bak", s + ".bak")].any(FileAccess.file_exists)


func other_saves() -> bool:
	## A-t-on déjà joué autrement qu'en solo sur ce téléphone ?
	return ["_commune", "_creatif", GUEST, GUEST + "_creatif"].any(slot_exists)


func peek(s: String) -> Dictionary:
	## Regarde une autre partie sans l'ouvrir : {} si elle n'existe pas encore.
	var was := slot
	var here := state
	var has := has_save
	slot = s
	var out := {}
	if load_game():
		out = {"day": days_here(), "name": state.name, "salon": state.get("salon", {}), "vu": int(state.get("vu", 0)), "creatif": state.world.has("creatif"),
			"ile": String(state.world.get("nom", "")) if String(state.world.get("nom", "")) != "" else "L'île " + Style.de(String(state.get("salon", {}).get("par", state.name)))}
	slot = was
	state = here
	has_save = has
	return out


var guest_copy := false              ## essais : l'invité part avec une copie de sa partie
const GUEST := "_invite"             ## partie de l'invité : l'île de l'ami y passe, sans jamais toucher à son solo
## Ce qui est à soi, et que l'on emporte partout : en visite, on a ses piécettes, son sac, ses tenues et ses compagnons, ceux de sa partie. Tout le
## reste (niveau, outils, véhicules, bâtiments…) est celui de l'île où l'on se trouve.
const PERSO := ["songes", "bag", "bag_size", "look", "outfits", "saved_looks", "ventre", "effets", "profil", "fards", "compagnons", "allures", "motifs", "atifer", "galerie",
	"rollers", "minuit", "vol", "parties", "duos", "fosse", "concours", "cocardes", "records", "tel", "nouvelles", "courrier"]      # ses points, ses records, son téléphone et ses lettres aussi


func multi() -> bool:
	## Vrai dans une partie à plusieurs, que l'on soit chez soi ou invité.
	return slot in ["_commune", "_creatif"] or slot.begins_with(GUEST) or slot.begins_with(Salon.PREFIXE)


func fresh(nom: String, look: Dictionary) -> void:
	## Une partie neuve pour ce personnage, sans toucher aux autres parties.
	state = new_state()
	state.name = nom
	state.look = look.duplicate(true)
	state.started = true
	state.created = Time.get_datetime_string_from_unix_time(int(Clock.now()))
	state.songes = 100


func guest_look(creatif := false) -> Dictionary:
	## La tenue que porte notre invité : celle de sa dernière visite, ou celle du solo.
	if not creatif and slot == "" and state.get("started", false):
		return state.look                # en visite, on garde ses vêtements
	var was := slot
	var here := state
	var has := has_save
	slot = GUEST + ("_creatif" if creatif else "")
	var l: Dictionary = state.look if load_game() else here.look
	slot = was
	state = here
	has_save = has
	return l


func be_guest(creatif: bool) -> void:
	## On accoste chez un ami : on laisse sa partie solo où elle en est, et l'on emporte ce qui est à soi (voir PERSO, et _collect_mine au retour).
	var nom: String = state.name
	var look: Dictionary = state.look
	var own_ := {}
	if slot == "" and state.get("started", false) and not creatif and not state.world.has("creatif"):
		own_ = _personal(state)
	slot = GUEST + ("_creatif" if creatif else "")
	var mine: Dictionary = state.duplicate(true) if guest_copy else {}
	has_save = load_game()
	if not has_save:
		fresh(nom, look)
		if guest_copy:
			state = mine
	elif not own_.is_empty() and not state.has("sien"):
		# les visites d'avant avaient un sac à part : ce qu'il contenait revient à son propriétaire
		own_.songes = int(own_.songes) + maxi(0, int(state.songes) - 100)
		own_["ancien"] = [state.bag.duplicate(true), state.reserve.duplicate(true)]
	if not own_.is_empty():
		var old: Array = own_.get("ancien", [[], {}])
		own_.erase("ancien")
		state.merge(own_, true)
		state.reserve = old[1]
		for s: Array in old[0]:
			state.reserve[s[0]] = int(state.reserve.get(s[0], 0)) + int(s[1])
		state["sien"] = "%d_%d" % [int(Time.get_unix_time_from_system()), randi() % 100000]
	state.name = nom
	for f in ["rencontre_aubin", "tutoriel"]:
		state.flags[f] = true
	inventory_changed.emit()
	songes_changed.emit(int(state.songes), 0)


static func _personal(s: Dictionary) -> Dictionary:
	var out := {}
	for k: String in PERSO:
		if s.has(k):
			out[k] = s[k].duplicate(true) if s[k] is Dictionary or s[k] is Array else s[k]
	return out


func _collect_mine() -> void:
	## Retour d'une visite, ou jeu fermé pendant une visite : ce que l'on portait revient dans sa partie, avec ce que l'on a ramassé là-bas.
	## Chaque visite a son billet : même si le téléphone s'éteint au mauvais moment, rien n'est compté deux fois.
	if slot != "" or not has_save or not slot_exists(GUEST):
		return
	var here := state
	slot = GUEST
	var there := load_game()
	var g := state
	slot = ""
	state = here
	has_save = true
	if not there or not g.has("sien"):
		return
	var tour_ := Clock.guided
	Clock.guided = true                  # chaque fichier garde ses propres tours : ce n'est pas le moment de les recompter
	if String(here.get("repris", "")) != String(g.sien):
		var suit: bool = here.outfits.has(Plongee.SUIT)
		here.merge(_personal(g), true)
		if not suit:
			here.outfits.erase(Plongee.SUIT)      # la combinaison était celle de l'île
		for id: String in g.reserve:
			here.reserve[id] = int(here.reserve.get(id, 0)) + int(g.reserve[id])
		here["repris"] = g.sien
		save_game()
	g.erase("sien")
	g.reserve = {}
	g.bag = []
	g.songes = 100
	slot = GUEST
	state = g
	save_game()
	Clock.guided = tour_
	slot = ""
	state = here


func join_salon(id: String, creatif: bool) -> void:
	## On entre dans une partie privée animée par un autre : on y retrouve son sac et ses piécettes de la dernière fois. Le solo reste
	## où il en est. La toute première partie rejointe reprend les affaires que l'on avait chez les amis avant les parties privées.
	var nom: String = state.name
	var look: Dictionary = state.look
	var to := Salon.slot_of(id)
	if slot == to and has_save and state.get("salon", {}).get("id", "") == id:
		return                           # on n'en était pas parti
	Salon.make_room()
	slot = to
	has_save = load_game()
	if not has_save:
		var old := GUEST + ("_creatif" if creatif else "")
		if slot_exists(old):
			slot = old
			has_save = load_game()
			slot = to
			if has_save:
				state["a_donner"] = state.reserve      # elle rejoindra la réserve de l'île
				state.reserve = {}
			if has_save and save_game():
				drop_slot(old)           # rangé sous son nouveau nom : l'ancien fichier ne sert plus
		if not has_save:
			fresh(nom, look)
			state.name = nom
	for f in ["rencontre_aubin", "tutoriel"]:
		state.flags[f] = true
	inventory_changed.emit()
	songes_changed.emit(int(state.songes), 0)


func drop_slot(s: String) -> void:
	## Efface une partie à plusieurs, et elle seule. Jamais le solo.
	if s == "" or s == slot:
		return
	Navigateur.forget(PATH.replace(".json", s + ".json"))
	for p in [PATH.replace(".json", s + ".json"), PATH.replace(".json", s + ".json.neuf"), BACKUP.replace(".bak", s + ".bak")]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func use_slot(s: String) -> void:
	## Passe d'une partie à l'autre (la sienne, l'île commune) sans mélanger les fichiers.
	slot = s
	has_save = load_game()
	_collect_mine()
	if has_save:
		read_clock()                     # tout de suite : une sauvegarde faite pendant le changement garderait sinon les tours de l'autre partie


func _migrate(d: Dictionary) -> Dictionary:
	## Complète une ancienne sauvegarde avec les champs ajoutés depuis.
	var base := new_state()
	base.erase("world")                # sinon un arbre retiré par le joueur reviendrait à chaque chargement
	_whole_numbers(d)
	# sans numéro lisible, la partie est du prototype si son île n'a pas encore d'objets posés
	var ver := Reparer.num(d.get("version"), VERSION if Reparer.box(d.get("world")).has("poses") else 1)
	if ver < 2:
		d.world = Monde.depuis_v1(Reparer.box(d.get("world")))
		d.inside = "maison:salon" if d.get("inside") is bool and d.inside else ""
		# le temps passé dans le prototype n'est pas perdu : il devient des songes et des éclats
		var picked := Reparer.num(Reparer.box(d.get("stats")).get("picked"), 0)
		d.songes = 100 + picked * 2
		d.eclats = mini(80, picked + Reparer.num(Reparer.box(d.get("friends")).get("aubin"), 0))
	d.version = ver
	_fill(d, base)
	for k: String in base:
		if base[k] is int and d[k] is float:
			d[k] = int(clampf(d[k], -1.0e9, 1.0e9))      # un nombre démesuré
	if not d.get("world") is Dictionary:
		d.world = Monde.nouveau(1)
	Monde.recadrer(d.world)              # 0.27 : avant tout le reste, qui lit le terrain case par case
	_fill(d.world, Monde.vide(1))
	Reparer.mend(d)
	# un objet inconnu (fichier bricolé, objet retiré du jeu) bloquerait le sac ou la réserve
	d.bag = d.bag.filter(func(s: Variant) -> bool: return s is Array and s.size() == 2 and s[0] is String and Db.items.has(s[0]) and s[1] is int and s[1] > 0)
	for id: String in d.reserve.keys():
		if not Db.items.has(id) or not d.reserve[id] is int:
			d.reserve.erase(id)
	if ver < 3:
		# certaines recettes sont devenues secrètes : on ne retire rien à qui les connaissait déjà
		var lv := 1
		for l in range(1, LEVEL_ALL + 1):
			if int(d.eclats) >= _short(l):
				lv = l
		for id: String in Db.secretes:       # un objet secret peut ne pas se fabriquer du tout
			if Db.recettes.has(id) and not Db.items[id].has("saison") and lv >= int(Db.recettes[id].niv) and not d.recettes.has(id):
				d.recettes.append(id)
		_give_bench(d)
		if d.get("started", false):
			Monde.agrandir(d.world)
			d.flags["ile_agrandie"] = 1
	if ver < 4 and d.get("started", false):
		Monde.enrichir(d.world)
		Monde.fixer(d.world)
	if ver < 5 and d.get("started", false):
		Monde.parceller(d.world)         # 0.8.2 : les carrés bêchés deviennent des parcelles
	if ver < 6 and d.get("started", false) and not d.world.has("plan"):
		d.world["plan"] = Village.PLAN if d.world.has("creatif") else 1      # 0.9.1 : les rues du village (voir Village.relier)
	if ver < 7:
		d.eclats = lengthen(int(d.eclats))      # 0.10 : les niveaux sont plus longs, chacun garde le sien
	if ver < 8 and d.get("started", false):
		Monde.liberer(d.world)           # 0.14 : le camp et la boîte aux lettres se déplacent
	if ver < 9:
		_real_dates(d)                   # 0.17 : l'île suit la vraie date
	if not d.world.has("nord"):
		Monde.elargir(d.world)           # 0.25 : deux plaines de plus au nord de l'île
		if d.get("started", false):
			d.flags["ile_nord"] = 1
	if not d.world.has("large"):
		Monde.etendre(d.world)           # 0.27 : la prairie du nord, son lac, et les deux côtes
		if d.get("started", false):
			d.flags["ile_large"] = 1
	if not d.world.has("nu"):
		# 0.27 : plus aucun décor ajouté par le jeu, et tous les bâtiments se déplacent
		var was := Village.common(d.world)
		var had: Dictionary = d.world.get_or_add("commun", {})
		for item: String in was:
			had[item] = maxi(int(had.get(item, 0)), int(was[item]))      # ils nous sont donnés, pas à revendre
		Monde.degarnir(d.world, d.reserve)
		if d.get("quests", {}).get("pierre", "") == "finie":
			Monde.lever_camp(d.world, d.reserve)
		if d.get("started", false) and not d.world.has("creatif"):
			d.flags["ile_nue"] = 1
	Monde.roulettes(d.world)
	d.version = VERSION
	Monde.degager(d.get("world", {}))    # 0.23 : un rocher sur la passerelle empêchait d'entrer à l'aéroport
	Galerie.tidy(d)                      # un achat remboursé repart d'où il vient
	if d.has("appart"):
		d.appart = Appart.clean(d.appart)
		if d.appart.is_empty():
			d.erase("appart")
	return d


func _real_dates(d: Dictionary) -> void:
	## Ce qui était daté en jours du jeu garde son ancienneté : « il y a trois jours » reste vrai. Un numéro de vrai jour dépasse
	## vingt mille : une date déjà convertie ne bouge plus.
	var was := int(d.get("day", 1))
	var now := Clock.today()
	var to := func(box: Variant, k: Variant) -> void:
		if (box[k] is int or box[k] is float) and int(box[k]) < 10000:
			box[k] = now - maxi(0, was - int(box[k]))
	var journals := []
	for h: Variant in d.get("habitants", {}).values() + d.get("ville", {}).get("gens", {}).values():
		if h is Dictionary:
			for k: String in ["jour", "emmenage"]:
				if h.has(k):
					to.call(h, k)
			journals.append(h.get("journal", []))
	for l: Array in journals:
		for m: Array in l:
			to.call(m, 0)
	for k: String in ["musee", "succes", "gifts"]:
		for id: Variant in d.get(k, {}):
			to.call(d[k], id)
	for c: Variant in d.get("collection", {}).values() + d.get("compagnons", {}).get("liste", []) + d.world.get("betes", {}).values():
		if c is Dictionary and c.has("j"):
			to.call(c, "j")
	for l: Variant in d.get("courrier", []) + d.get("missions", {}).get("histoires", {}).values() + [d.get("minuit", {})]:
		if l is Dictionary and l.has("jour"):
			to.call(l, "jour")
	for p: Variant in d.world.get("projets", {}):
		to.call(d.world.projets, p)
	var dates: Dictionary = d.get("calendrier", {})
	for k: String in dates:
		if k == "artifice" or k.begins_with("fete"):
			to.call(dates, k)
	for id: Variant in dates.get("reussies", {}):
		to.call(dates.reussies, id)
	if d.get("records", {}).has("voeu"):
		to.call(d.records, "voeu")
	var v: Dictionary = d.get("visiteurs", {})
	if not v.is_empty():
		for id: Variant in v.get("vus", {}):
			to.call(v.vus, id)
		if v.has("jour"):
			to.call(v, "jour")
		v["prochain"] = now
	for k: String in ["jour", "le", "hebdo", "sem"]:
		d.get("objectifs", {}).erase(k)      # les idées du jour et de la semaine se tirent à nouveau ; les quêtes de niveau restent
	d.erase("hour")
	if d.get("started", false):
		d.flags["vraie_heure"] = 1           # Aubin l'expliquera (voir Courrier)


func _give_bench(d: Dictionary) -> void:
	## Jusqu'à la version 0.4, aucun établi n'attendait le joueur : on en pose un devant la maison.
	var lists: Array = [d.world.poses]
	for k in d.world.maison.pieces:
		lists.append(d.world.maison.pieces[k].get("poses", {}))
	var free := true
	for l: Dictionary in lists:
		for id in l:
			if l[id].i == "etabli":
				return
			if l == d.world.poses and Vector2(l[id].x, l[id].z).distance_to(Vector2(-14.8, 0.0)) < 1.6:
				free = false
	if int(d.reserve.get("etabli", 0)) > 0:
		return
	if free:
		Monde.poser(d.world.poses, d.world, "etabli", -14.8, 0.0, 22.0)
	else:
		d.reserve["etabli"] = 1


func _whole_numbers(v: Variant) -> void:
	## Le format JSON rend tous les nombres à virgule : on rétablit les entiers.
	var keys: Array = v.keys() if v is Dictionary else range(v.size())
	for k in keys:
		var x = v[k]
		if x is float and x == floorf(x) and absf(x) < 1e9:
			v[k] = int(x)
		elif x is Dictionary or x is Array:
			_whole_numbers(x)


func _fill(d: Dictionary, base: Dictionary) -> void:
	## Ajoute ce qui manque, et remplace ce qui n'est pas du bon genre (fichier bricolé, vieille version).
	for k in base:
		if not d.has(k) or typeof(d[k]) != typeof(base[k]) and not ((d[k] is int or d[k] is float) and (base[k] is int or base[k] is float)):
			d[k] = base[k]
		elif base[k] is Dictionary and d[k] is Dictionary and not base[k].is_empty():
			_fill(d[k], base[k])


func _sum(s: String) -> String:
	return (s + "|ile|" + str(s.length())).sha256_text().left(24)


# --- sac et réserve ---------------------------------------------------------------------------

func count(id: String) -> int:
	## Quantité dans le sac.
	var n := 0
	for s in state.bag:
		if s[0] == id:
			n += int(s[1])
	return n


func stored(id: String) -> int:
	return int(pantry.get(id, 0))


func in_stock(id: String) -> int:
	return int(stock.get(id, 0))


func add_stock(id: String, n: int) -> void:
	## Ajoute (ou retire) des objets à la réserve du mode construction.
	if malle == null and creative():
		return
	var left := in_stock(id) + n
	if left > 0:
		stock[id] = left
	else:
		stock.erase(id)


func total(id: String) -> int:
	## Quantité disponible, sac et réserve réunis. « @type » compte tous les objets d'un type.
	if creative():
		return maxi(PLENTY, count(id))
	if id.begins_with("@"):
		var n := 0
		for k in _of_type(id):
			n += count(k) + stored(k)
		return n
	return count(id) + stored(id)


func _of_type(id: String) -> Array:
	## Objets possédés d'un type donné, les moins précieux d'abord.
	var t := id.trim_prefix("@")
	var out := {}
	for s in state.bag:
		if Db.items.has(s[0]) and Db.items[s[0]].type == t:
			out[s[0]] = true
	for k in pantry:
		if Db.items.has(k) and Db.items[k].type == t:
			out[k] = true
	var l := out.keys()
	l.sort_custom(func(a, b): return Db.items[a].valeur < Db.items[b].valeur)
	return l


func can_add(id: String) -> bool:
	## Vrai s'il reste de la place dans le sac (sinon l'objet file à la réserve).
	if state.bag.size() < int(state.bag_size):
		return true
	for s in state.bag:
		if s[0] == id and s[1] < STACK:
			return true
	return false


func add_item(id: String, n := 1, quiet := false) -> int:
	## Range des objets : dans le sac d'abord, dans la réserve de la maison ensuite. Rien ne se perd.
	if not Db.items.has(id) or n <= 0:
		return 0
	var type: String = Db.items[id].type
	if type == "outil":
		if not state.outils.has(id):
			state.outils.append(id)
			exploit.emit("o", id, 1)
			if Db.items[id].has("dore"):
				stat("outils_or")
		state.usure.erase(Db.items[id].get("dore", id))
		n = 1
	elif type == "amelioration":
		state.bag_size = maxi(int(state.bag_size), int(Db.items[id].sac))
		n = 1
	else:
		var left := n
		if type not in TO_RESERVE:
			for s in state.bag:
				if s[0] == id and s[1] < STACK and left > 0:
					var k := mini(left, STACK - int(s[1]))
					s[1] = int(s[1]) + k
					left -= k
			while left > 0 and state.bag.size() < int(state.bag_size):
				var k := mini(left, STACK)
				state.bag.append([id, k])
				left -= k
		if left > 0:
			if (type in TO_RESERVE or visite.has("chez")) and guest() and visite.has("reserve") and not creative():
				# sur une île à plusieurs, ce qui se pose va dans la réserve commune : chacun peut s'en servir
				visite.reserve[id] = int(visite.reserve.get(id, 0)) + left
				exploit.emit("i", id, left)
			else:
				state.reserve[id] = stored(id) + left
	if not state.seen_items.has(id):
		state.seen_items.append(id)
	inventory_changed.emit()
	if not quiet:
		item_added.emit(id, n)
	return n


func remove_item(id: String, n := 1) -> bool:
	## Retire des objets du sac seulement.
	if n <= 0 or count(id) < n:
		return false
	_take_bag(id, n)
	inventory_changed.emit()
	return true


func _take_bag(id: String, n: int) -> int:
	var left := n
	for i in range(state.bag.size() - 1, -1, -1):
		var s: Array = state.bag[i]
		if s[0] == id and left > 0:
			var k := mini(left, int(s[1]))
			s[1] = int(s[1]) - k
			left -= k
			if s[1] <= 0:
				state.bag.remove_at(i)
	return n - left


func use(id: String, n := 1) -> bool:
	## Consomme des objets, dans le sac puis dans la réserve.
	if creative():
		return true
	if n <= 0 or total(id) < n:
		return false
	var ids := _of_type(id) if id.begins_with("@") else [id]
	var left := n
	for k in ids:
		if left <= 0:
			break
		left -= _take_bag(k, mini(left, count(k)))
		var r := mini(left, stored(k))
		if r > 0:
			_take_store(k, r)
			left -= r
	inventory_changed.emit()
	return true


func _take_store(id: String, n: int) -> void:
	_put_away(id, -n)


func has_all(mat: Dictionary) -> bool:
	for id in mat:
		if total(id) < int(mat[id]):
			return false
	return true


func use_all(mat: Dictionary) -> bool:
	if not has_all(mat):
		return false
	for id in mat:
		use(id, int(mat[id]))
	return true


func store(id: String, n := 1) -> bool:
	## Du sac vers la réserve.
	if count(id) < n:
		return false
	_take_bag(id, n)
	_put_away(id, n)
	inventory_changed.emit()
	return true


func unstore(id: String, n := 1) -> int:
	## De la réserve vers le sac, tant qu'il y a de la place. Rend la quantité déplacée.
	if Db.items[id].type in TO_RESERVE:
		return 0
	var want := mini(n, stored(id))
	if want <= 0:
		return 0
	_take_store(id, want)
	var before := count(id)
	add_item(id, want, true)
	inventory_changed.emit()
	return count(id) - before


func discover(id: String, size := 0.0, n := 1) -> bool:
	## Inscrit une trouvaille dans les collections. Vrai si c'est la toute première.
	var first: bool = not state.collection.has(id)
	var r: Dictionary = state.collection.get_or_add(id, {"n": 0, "j": Clock.today()})
	r["n"] = int(r.n) + n
	exploit.emit("k", id, n)
	if size > float(r.get("max", 0.0)):
		r["max"] = snappedf(size, 0.1)
	return first


## ce que dure un outil classique, en gestes réussis. Les outils dorés ne s'usent jamais
const DUREE := {"hache": 160, "pioche": 200, "pelle": 80, "canne": 70, "filet": 80, "arrosoir": 120}


func golden(t: String) -> bool:
	return state.outils.has(t + "_or")


func made(t: String) -> bool:
	## A-t-on déjà fabriqué cet outil, cassé ou non ? C'est ce que regardent les quêtes.
	return state.outils.has(t) or golden(t)


func tool_left(t: String) -> int:
	## Les gestes qu'il lui reste ; -1 si rien ne l'use.
	if not DUREE.has(t) or golden(t) or loose():
		return -1
	return maxi(0, int(DUREE[t]) - int(state.usure.get(t, 0)))


func has_tool(t: String) -> bool:
	return made(t) and tool_left(t) != 0


func wear(t: String) -> void:
	## Un geste de plus. Prévient quand l'outil fatigue, puis quand il casse.
	if not made(t) or tool_left(t) <= 0:
		return
	state.usure[t] = int(state.usure.get(t, 0)) + 1
	tool_worn.emit(t, tool_left(t))


# --- songes, éclats, niveaux --------------------------------------------------------------------

func earn(n: int) -> void:
	if n > 0:
		state.songes = int(state.songes) + n
		stat("songes_gagnes", n)
		songes_changed.emit(int(state.songes), n)


func refund(n: int) -> void:
	## Rend des piécettes qui n'ont finalement servi à rien : ce n'est pas un gain.
	if n > 0 and not creative():
		state.songes = int(state.songes) + n
		songes_changed.emit(int(state.songes), n)


func spend(n: int) -> bool:
	if creative():
		return true
	if n < 0 or int(state.songes) < n:
		return false
	state.songes = int(state.songes) - n
	songes_changed.emit(int(state.songes), -n)
	return true


static func threshold(level: int) -> int:
	## Éclats nécessaires pour atteindre un niveau : 40 pour le premier passage, puis toujours un peu plus, sans dernier niveau.
	var n := maxi(level - 1, 0)
	@warning_ignore("integer_division")
	return 40 * n + 16 * n * (n - 1) + n * (n - 1) * (2 * n - 1) / 12


static func cost(l: int) -> int:
	## Ce que demande un niveau, du début à la fin.
	return threshold(l + 1) - threshold(l)


static func _short(l: int) -> int:
	## Les niveaux d'avant la 0.10, plus courts.
	return roundi(30.0 * pow(maxf(l - 1.0, 0.0), 1.6))


static func lengthen(e: int) -> int:
	## Une partie d'avant la 0.10 garde son niveau, et ce qui était déjà fait pour le suivant.
	var l := 1
	while l < LEVEL_ALL and e >= _short(l + 1):
		l += 1
	var part := clampf(float(e - _short(l)) / float(_short(l + 1) - _short(l)), 0.0, 0.99)
	return threshold(l) + int(part * cost(l))


var _lv := [-1, 1]                   ## dernier compte : éclats, niveau


func level() -> int:
	var e := int(state.eclats)
	if e != _lv[0]:
		var n: int = _lv[1] if e >= threshold(_lv[1]) else 1
		while e >= threshold(n + 1):
			n += 1
		_lv = [e, n]
	return _lv[1]


func share(k: float, least := 1) -> int:
	## Une part du niveau en cours. Les quêtes rapportent ainsi toujours autant, à tous les niveaux.
	return maxi(least, roundi(cost(level()) * k))


func gain(n: int) -> void:
	## Ajoute des éclats ; annonce chaque niveau franchi.
	if n <= 0 or loose():
		return
	var before := level()
	state.eclats = int(state.eclats) + n
	eclats_changed.emit(int(state.eclats), n)
	exploit.emit("e", "", n)
	for l in range(before + 1, level() + 1):
		level_up.emit(l)


func open(key: String) -> bool:
	## Un système est-il débloqué ? (voir data/niveaux.json)
	return level() >= int(Db.cles.get(key, 1))


func stat(key: String, n := 1) -> int:
	state.stats[key] = int(state.stats.get(key, 0)) + n
	stat_changed.emit(key, state.stats[key])
	exploit.emit("t", key, n)
	return state.stats[key]


func knows(id: String) -> bool:
	## Recette connue : apprise, du bon niveau, ou d'un style de meubles possédé.
	var r: Dictionary = Db.recettes.get(id, {})
	if r.is_empty():
		return false
	if state.recettes.has(id):
		return true
	if Db.secretes.has(id):
		return false
	var it: Dictionary = Db.items.get(id, {})
	if it.get("style", "") != "":
		return state.styles.has(it.style) or level() >= int(Db.styles[it.style].niv)
	return not it.has("saison") and level() >= int(r.niv)


func learn(id: String) -> bool:
	## Apprend une recette ; faux si elle était déjà connue.
	if not Db.recettes.has(id) or knows(id):
		return false
	state.recettes.append(id)
	exploit.emit("r", id, 1)
	stat("recettes")
	return true


func learn_from(source: String) -> String:
	## Première recette secrète de cette source que l'on ne connaît pas encore ; « » s'il n'y en a plus.
	for id: String in Db.secretes:
		if Db.secretes[id].s == source and learn(id):
			return id
	return ""


# --- amitié, quêtes, souvenirs ----------------------------------------------------------------

func friendship(who: String) -> int:
	return int(state.friends.get(who, 0))


func hearts(who: String) -> int:
	return clampi(friendship(who) / 20, 0, hearts_max())


func hearts_max() -> int:
	## Le sixième cœur s'ouvre au niveau 19.
	return 6 if level() >= 11 else 5


func add_friendship(who: String, pts: int) -> void:
	if pts > 0 and Themes.really() == "valentin":
		pts *= 2                         # à la Saint-Valentin, l'amitié compte double
	var b := friendship(who)
	state.friends[who] = clampi(b + pts, 0, hearts_max() * 20)
	if state.friends[who] != b:
		friendship_changed.emit(who, state.friends[who], state.friends[who] - b)
		exploit.emit("a", who, state.friends[who] - b)


func flag(f: String) -> bool:
	return bool(state.flags.get(f, false))


func set_flag(f: String, v := true) -> void:
	state.flags[f] = v
	if v:
		exploit.emit("f", f, 1)
	flag_changed.emit(f)


func quest(q: String) -> String:
	return state.quests.get(q, "")


func set_quest(q: String, step: String) -> void:
	state.quests[q] = step
	exploit.emit("q", q, (Avancee.ETAPES.get(q, []) as Array).find(step))
	flag_changed.emit("quest:" + q)


func corps() -> String:
	## « h » : un homme, « f » : une femme, « » : pas encore choisi (partie d'avant la 0.23).
	return String(state.get("look", {}).get("corps", ""))


func suits(item: Dictionary) -> bool:
	## Ce vêtement est-il fait pour notre personnage ? Les boutiques ne montrent que ceux-là. Dans l'île terminée, elles montrent tout.
	return Vitrine.here() or Avatar.fits(item, corps())


func twin(id: String) -> String:
	## Certains cadeaux ont deux dessins, un pour chacun : celui qui va à notre personnage.
	if suits(Db.wardrobe_item(id)):
		return id
	for w: Dictionary in Db.wardrobe["items"]:
		if w.get("jumelle", "") == id and suits(w):
			return w.id
	return id


func owns(item: Dictionary) -> bool:
	## Vêtement disponible : libre, gagné, ou débloqué par l'amitié.
	if item.has("galerie"):
		return Galerie.has_look(item.id)
	if not item.has("verrou") or state.outfits.has(item.id) or item.has("jumelle") and state.outfits.has(item.jumelle):
		return true
	return item.has("coeurs") and hearts(item.coeurs[0]) >= int(item.coeurs[1])


func set_look(l: Dictionary) -> void:
	state.look = l.duplicate(true)
	look_changed.emit()
