class_name Protocole
extends RefCounted
## Langue commune des téléphones en multijoueur local : messages, limites et vérification de tout ce qui arrive.
## Rien de ce qu'envoie un autre téléphone n'est utilisé sans passer par ici.

const NUMERO := 19                   ## change dès qu'un message change de forme : deux versions différentes ne jouent pas ensemble
const PORT := 47556                  ## jeu
const PORT_RECHERCHE := 47555        ## l'hôte y répond aux « qui est là ? »
const PORT_ECOUTE := 47554           ## les amis y entendent les îles qui s'annoncent
const JOUEURS := 5                   ## hôte compris
const EN_VILLE := 20                 ## joueurs réunis à Belle-Étoile
const PAQUET_MAX := 900_000          ## octets, une fois décompressé
const PHRASE_MAX := 90
const NOM_MAX := 14

## voies : messages sûrs, états rapides (le dernier suffit), île entière
enum Voie { SURE, VIVE, ILE }

enum M {
	QUI,          ## hôte → ami : {n} nombre à mêler au code
	BONJOUR,      ## ami → hôte : version, preuve du code, prénom, tenue
	NON,          ## hôte → ami : refus, avec sa raison
	ILE,          ## hôte → ami : l'île entière
	PRET,         ## ami → hôte : l'île est affichée
	ARRIVEE,      ## hôte → amis : un joueur de plus
	DEPART,       ## hôte → amis : un joueur de moins
	MOI,          ## ami → hôte : où je suis, ce que je fais
	ETATS,        ## hôte → amis : tout le monde, l'heure et le temps
	RUSTINE,      ## hôte → amis : ce qui a changé sur l'île
	BATIR,        ## ami → hôte : ce que je viens de construire
	REFUS,        ## hôte → ami : ce qui n'a pas été gardé, avec la bonne valeur
	DEMANDE,      ## ami → hôte : puis-je prendre, arroser, allumer…
	REPONSE,      ## hôte → ami
	GESTE,        ## geste ou coup d'outil, à montrer aux autres
	TENUE,        ## changement de tenue
	PHRASE,       ## message court
	DROITS,       ## hôte → ami : ce qu'il peut faire ici
	PARLE,        ## ami → hôte : je parle à cet habitant
	EFFET,        ## arbre secoué, rocher frappé : à voir de tous
	TROC,         ## cadeaux et échanges
	FIN,          ## hôte → amis : l'île se referme
	JEU,          ## course et concours entre amis
	BAVARDE,      ## hôte → amis : ce que dit un villageois
	EXPLOIT,      ## ami → hôte : ce que je viens de réussir, à compter pour l'île
	ORDRE,        ## ami → hôte : fais ceci pour l'île (voir Ordres)
	FAIT,         ## hôte → ami : c'est fait, ou non
	NUIT,         ## hôte → amis : quelqu'un se couche, on dort, c'est le matin (voir Nuit)
}

enum Droit { PROMENER = 1, RAMASSER, CONSTRUIRE }

## raisons d'un refus ou d'une séparation
enum Raison { AUCUNE, CODE, COMPLET, VERSION, BLOQUE, NOM, RETIRE, FERMEE, PERDUE, TROP, DEMENAGE, RELAIS }

const RAISONS := {
	Raison.CODE: "Ce n'est pas le bon code. Demande à ton ami de le relire.",
	Raison.COMPLET: "L'île est déjà pleine : cinq joueurs au plus.",
	Raison.VERSION: "Vos deux jeux n'ont pas la même version. Installez la même APK des deux côtés.",
	Raison.BLOQUE: "Cette île n'est pas ouverte pour toi.",
	Raison.NOM: "Ton prénom ne passe pas le filtre de l'île. Change-le dans ton profil.",
	Raison.RETIRE: "Ton ami a refermé sa porte pour aujourd'hui.",
	Raison.FERMEE: "L'île s'est refermée. À bientôt !",
	Raison.PERDUE: "La liaison s'est coupée. Vérifiez que vous êtes sur le même Wi-Fi.",
	Raison.TROP: "Trop d'essais. Attends une minute avant de recommencer.",
}

const BOUCLES := ["idle", "walk", "run", "sit", "sit_ground", "sleep", "dance", "think", "fish", "lookout", "flute", "talk", "water", "clap", "jump", "stretch", "swim", "float", "guitare", "clavier", "batterie",
	"duo_danse", "glisse", "parachute", "cheval", "galop", "borne", "cuisine", "hourra", "equilibre", "patine"]
const OUTILS := ["", "hache", "pelle", "arrosoir", "canne", "pioche", "filet", "marteau", "lampe", "guitare", "basse", "flute", "baguettes", "hache_or", "pioche_or", "pelle_or", "canne_or", "filet_or", "arrosoir_or", "ballon_or"]
const VISAGES := ["neutre", "content", "rieur", "surpris", "triste", "fache", "reveur", "dort", "pensif", "gene"]
const GESTES := ["wave", "dance", "happy", "surprise", "think", "give", "show", "pickup", "shake", "hack", "dig", "water", "net", "cast", "jump", "clap", "nod", "talk", "stretch", "eat", "turn_pose", "paint", "merveille", "tape", "calin", "tir", "planche", "salto", "vrille", "retourne"]

static var _lieux: Array = []


static func version() -> String:
	return String(ProjectSettings.get_setting("application/config/version"))


static var _common := 0


static func common() -> int:
	## Deux versions du jeu qui ont les mêmes lieux, véhicules, habitants et vêtements peuvent se retrouver en ville, même si l'une
	## des deux n'a pas encore fait sa mise à jour. De 1000 à 99999.
	if _common == 0:
		var clothes: Array = Db.wardrobe["items"].map(func(w: Dictionary) -> String: return "%s%d" % [w.id, w.colors.size()])
		_common = 1000 + absi(hash(JSON.stringify([NUMERO, places(), Db.vehicules.keys(), Db.habitants.keys(), clothes, Db.betes.keys() if "betes" in Db else [], BOUCLES, OUTILS, VISAGES, GESTES, M.size()]))) % 99000
	return _common


static func same_version(v: String) -> bool:
	## Le numéro de fabrication (quatrième nombre) peut différer, pas la version du jeu.
	return ".".join(v.split(".").slice(0, 3)) == ".".join(version().split(".").slice(0, 3))


# --- paquets --------------------------------------------------------------------------------------------------

static func pack(kind: int, data: Variant) -> PackedByteArray:
	var raw := var_to_bytes(data)
	var out := PackedByteArray([kind, 0])
	if raw.size() > 700:
		out[1] = 1
		raw = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	out.append_array(raw)
	return out


static func unpack(b: PackedByteArray) -> Array:
	## [genre, contenu], ou [] si le paquet n'est pas lisible. Les objets et les scripts ne sont jamais décodés.
	if b.size() < 6 or b.size() > PAQUET_MAX or b[1] > 1 or b[0] >= M.size():
		return []
	var raw := b.slice(2)
	if b[1] == 1:
		raw = raw.decompress_dynamic(PAQUET_MAX, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() < 4:
		return []
	return [int(b[0]), bytes_to_var(raw)]


static func proof(code: String, nonce: String, who: String) -> String:
	## Le code n'est jamais envoyé tel quel : seulement la preuve qu'on le connaît.
	return ("%s|%s|%s|ile" % [code, nonce, who]).sha256_text().left(32)


# --- lecture prudente --------------------------------------------------------------------------------------------

static func text(v: Variant, longest: int) -> String:
	if not (v is String or v is StringName):
		return ""
	var out := ""
	for c in String(v).left(longest):
		if c.unicode_at(0) >= 32:
			out += c
	return out.strip_edges()


static func num(v: Variant, lo: int, hi: int, otherwise := 0) -> int:
	if v is int:
		return clampi(v, lo, hi)
	if v is float and is_finite(v):
		return int(clampf(v, lo, hi))    # borné avant d'être arrondi : un nombre énorme ferait sinon le tour du compteur
	return otherwise


static func real(v: Variant, lo: float, hi: float, otherwise := 0.0) -> float:
	if v is int or v is float and is_finite(v):
		return clampf(float(v), lo, hi)
	return otherwise


static func metre(v: Variant) -> float:
	## Une place sur une île, en mètres depuis son milieu : aucun terrain ne va plus loin.
	return real(v, -112.0, 112.0)


static func yes(v: Variant) -> bool:
	## Comparer un texte à « true » est une erreur : on regarde d'abord ce que c'est.
	return v is bool and v


static func dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func list(v: Variant, longest: int) -> Array:
	return (v as Array).slice(0, longest) if v is Array else []


static func look(v: Variant) -> Dictionary:
	## Une tenue reçue : seulement des pièces qui existent, à leur place.
	var out := Avatar.default_look()
	var d := dict(v)
	var w := Db.wardrobe
	for k: Array in [["skin", "skins"], ["eyes", "eyes"], ["eye_color", "eye_colors"], ["brows", "brows"], ["mouth", "mouths"], ["cheeks", "cheeks"], ["hair", "hair"], ["hair_color", "hair_colors"]]:
		out[k[0]] = num(d.get(k[0]), 0, w[k[1]].size() - 1, int(out[k[0]]))
	var body := text(d.get("corps"), 1)
	out["corps"] = body if body in Avatar.CORPS else ""
	out["barbe"] = num(d.get("barbe"), 0, w.beards.size() - 1)
	out["fard"] = Fards.clean(d.get("fard"))
	for slot: String in Avatar.SLOTS:
		var a := list(d.get(slot), 2)
		out[slot] = []
		if a.size() == 2 and a[0] is String:
			var it := Db.wardrobe_item(a[0])
			if not it.is_empty() and it.slot == slot:
				out[slot] = [String(a[0]), num(a[1], 0, it.colors.size() - 1)]
	out.erase("name")
	# le dessin d'un tee-shirt : jamais en ville, et seulement si les parents d'ici le veulent bien
	var code := Motifs.clean(d.get("motif")) if Motifs.shown() and not out.top.is_empty() and out.top[0] == Motifs.TEE else ""
	if code != "":
		out["motif"] = code
		out["motif_p"] = num(d.get("motif_p"), 0, 1)
	var pet := Compagnons.clean_look(d.get("compagnon"))
	if not pet.is_empty():
		out["compagnon"] = pet
	return out


# --- lieux et états ----------------------------------------------------------------------------------------------

static func places() -> Array:
	## Tous les endroits où l'on peut se trouver, dans le même ordre sur tous les téléphones. Le premier est dehors.
	if _lieux.is_empty():
		_lieux = [""]
		var rooms := Plans.PIECES.keys().map(func(k: String) -> String: return "maison:" + k)
		rooms.sort()
		var shops := Db.interieurs.keys()
		shops.sort()
		_lieux.append_array(rooms)
		_lieux.append_array(shops)
		_lieux.append_array(Grotte.NAMES.map(func(k: String) -> String: return "grotte:" + k))
		_lieux.append_array(LieuSpecial.NOMS.keys())
		_lieux.append(Appart.LIEU)
	return _lieux


static func write_state(s: Dictionary) -> PackedByteArray:
	## Un joueur ou un habitant en 15 octets : lieu, place (cm), angle, allure, pose, outil, visage, véhicule.
	var b := PackedByteArray()
	b.resize(15)
	b[0] = maxi(0, places().find(s.lieu))
	b.encode_s16(1, clampi(roundi(s.p.x * 100.0), -32000, 32000))
	b.encode_s16(3, clampi(roundi(s.p.y * 100.0), -32000, 32000))
	b.encode_s16(5, clampi(roundi(s.p.z * 100.0), -32000, 32000))
	b[7] = posmod(roundi(s.a / TAU * 256.0), 256)
	b[8] = clampi(roundi(s.get("v", 0.0) * 20.0), 0, 255)
	b[9] = maxi(0, BOUCLES.find(s.get("pose", "idle")))
	b[10] = maxi(0, OUTILS.find(s.get("outil", "")))
	b[11] = maxi(0, VISAGES.find(s.get("visage", "neutre")))
	b[12] = int(s.get("roule", 0))
	b[13] = int(s.get("teinte", 0))
	b[14] = int(s.get("etat", 0))
	return b


static func read_state(b: PackedByteArray, at := 0) -> Dictionary:
	if b.size() < at + 15:
		return {}
	return {
		"lieu": places()[mini(b[at], places().size() - 1)],
		"p": Vector3(b.decode_s16(at + 1), b.decode_s16(at + 3), b.decode_s16(at + 5)) * 0.01,
		"a": b[at + 7] / 256.0 * TAU, "v": b[at + 8] / 20.0,
		"pose": BOUCLES[mini(b[at + 9], BOUCLES.size() - 1)], "outil": OUTILS[mini(b[at + 10], OUTILS.size() - 1)],
		"visage": VISAGES[mini(b[at + 11], VISAGES.size() - 1)],
		"roule": b[at + 12] if b[at + 12] in [Equipage.PASSAGER, Ballon.NACELLE, Ballon.TOILE] else mini(b[at + 12], Db.vehicules.size()), "teinte": b[at + 13] % 12, "etat": b[at + 14],
	}
