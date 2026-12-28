class_name Celestes
extends RefCounted
## Ceux du Monde des Nuages. Célestine tient sa boutique. Les quatre êtres rares, Aurore, Lyra, Cendre et Azur, sont toujours là, chacun
## sur son îlot, mais ne descendent vivre sur une île qu'avec quelqu'un en qui ils ont toute confiance : cinq conditions, écrites noir sur blanc.

const RARES := ["aurore", "lyra", "cendre", "azur"]
const COEURS := 5                    ## il faut être très proches
## ce qui plaît à chacun : [texte, ce que l'on compte, combien, icône]
const CONFIANCE := {
	"aurore": [["%d fleurs plantées de ta main", "stat:fleurs_plantees", 40, "fleur"], ["Un lit nuage, dehors ou chez toi", "pose:lit_nuage", 1, "lit_nuage"], ["%d cotons de nuage récoltés", "stat:coton_ciel", 60, "coton_nuage"]],
	"lyra": [["%d fils de lumière attrapés", "stat:fils_ciel", 20, "fil_lumiere"], ["Un mobile de nuit claire, dehors ou chez toi", "pose:mobile_etoiles", 1, "mobile_etoiles"], ["%d espèces d'insectes au musée", "insectes", 12, "insecte"]],
	"cendre": [["%d feux, braseros ou cheminées, dehors ou chez toi", "feux", 4, "brasero"], ["%d éclats de soleil cassés", "stat:eclats_ciel", 40, "eclat_soleil"], ["%d plats cuisinés", "stat:plats", 25, "manger"]],
	"azur": [["%d gouttes d'arc-en-ciel recueillies", "stat:gouttes_ciel", 24, "goutte_arc"], ["%d livres lus", "stat:livres", 8, "livre"], ["Le Grand Soleil réveillé", "soleil", 1, "etoile"]],
}
const FEUX := ["feu", "brasero", "cheminee"]


static func is_one(who: String) -> bool:
	return Db.habitants.has(who) and Db.habitants[who].get("nuee", false)


static func rare(who: String) -> bool:
	return who in RARES


static func nook(who: String) -> Vector2:
	## Le coin de chacun, là-haut.
	var l: Dictionary = Db.read_json("res://data/iles/nuages.json").lieux
	var k := who if l.has(who) else "boutique"
	return Vector2(l[k][0], l[k][1] + (4.2 if k == "boutique" else 0.0))


static func settle(v: Voisin) -> void:
	## Toujours là, toujours éveillés : au-dessus des nuages, on n'a pas sommeil.
	v.up = 0.0
	v.bed = 24.5
	v.hours = []


# --- la confiance ----------------------------------------------------------------------------------------------------------------

static func terms(who: String) -> Array:
	## Les cinq conditions : [{t, a, n, tex}, …]
	var name_: String = Db.habitants[who].nom
	var out := [{"t": "%d cœurs d'amitié avec %s" % [COEURS, name_], "a": mini(Jeu.hearts(who), COEURS), "n": COEURS, "tex": Style.icon("coeur")}]
	var told := range(3).filter(func(k: int) -> bool: return Missions.store().histoires.get("%s_%d" % [who, k], {}).get("etat", "") == "finie").size()
	out.append({"t": "Ses trois histoires, jusqu'au bout", "a": told, "n": 3, "tex": Style.icon("quete")})
	for c: Array in CONFIANCE[who]:
		var ic: String = c[3]
		out.append({"t": c[0] % c[2] if "%d" in c[0] else c[0], "a": mini(_count(c[1]), c[2]), "n": c[2], "tex": Db.icon(ic) if Db.items.has(ic) else Style.icon(ic)})
	return out


static func trusted(who: String) -> bool:
	return terms(who).all(func(t: Dictionary) -> bool: return int(t.a) >= int(t.n))


static func kept(who: String) -> int:
	return terms(who).filter(func(t: Dictionary) -> bool: return int(t.a) >= int(t.n)).size()


static func best_kept() -> int:
	var best := 0
	for w: String in RARES:
		best = maxi(best, kept(w))
	return best


static func best_hearts() -> int:
	## Le plus de cœurs gagnés auprès d'un être rare.
	return RARES.reduce(func(m: int, w: String) -> int: return maxi(m, Jeu.hearts(w)), 0)


static func stories() -> int:
	## Leurs histoires déjà vécues jusqu'au bout.
	var h: Dictionary = Missions.store().histoires
	return h.keys().filter(func(k: String) -> bool: return k.get_slice("_", 0) in RARES and h[k].get("etat", "") == "finie").size()


static func met() -> int:
	return RARES.filter(func(w: String) -> bool: return Jeu.flag("rencontre_" + w)).size()


static func _count(what: String) -> int:
	match what.get_slice(":", 0):
		"stat":
			return int(Jeu.state.stats.get(what.get_slice(":", 1), 0))
		"pose":
			return 1 if Guide.owns_placed(what.get_slice(":", 1)) else 0
		"feux":
			var all: Array = Jeu.home.poses.values()
			for p: Dictionary in Jeu.home.maison.pieces.values():
				all = all + p.get("poses", {}).values()
			return all.filter(func(o: Dictionary) -> bool: return o.i in FEUX).size()
		"insectes":
			return Jeu.state.musee.keys().filter(func(id: String) -> bool: return Db.items.has(id) and Db.items[id].type == "insecte").size()
		"soleil":
			return 1 if Nuages.lit() else 0
	return 0


# --- ce qu'ils font ------------------------------------------------------------------------------------------------------------------

static func activity(folk: Habitants, v: Voisin) -> Dictionary:
	## Chacun a ses habitudes, près de chez lui. Quand le Grand Soleil brille, on se retrouve aussi sur la place.
	var rng := v._rng
	var c := nook(v.id)
	var far := 4.6 if v.id == "cendre" else 6.4
	if Nuages.lit() and rng.randf() < 0.22:
		c = Vector2(0, 11)
		var q := folk.free_spot(v, c, 4.2, 7.6)
		if q != Vector2.INF:
			var way := (c - q).normalized()
			return folk._spot_at(q, way, ["dance", "clap", "idle", "lookout"][rng.randi_range(0, 3)], "rieur", [14, 28], {"geste": "happy", "rythme": 4.0})
	var p := folk.free_spot(v, c, 0.4, far)
	if p == Vector2.INF:
		p = folk.free_spot(v, c, 0.0, far + 4.0)
	if p == Vector2.INF:
		return folk._spot_at(v.door() if v.away else v.pos2(), v.dir, "idle", "content", [4, 8])
	var look := Vector2.from_angle(rng.randf() * TAU)
	var south := Vector2(rng.randf_range(-0.6, 0.6), 1).normalized()
	var night := CielDecor.night()
	var acts: Array = {
		"aurore": [["lookout", "reveur", look, "nod"], ["think", "content", south, "nod"], ["idle", "reveur", south, "wave"], ["idle", "content", look, "happy"]],
		"lyra": [["lookout", "pensif", Vector2(rng.randf_range(-0.5, 0.5), -1).normalized(), "nod"], ["lookout", "reveur", look, "nod"], ["think", "neutre", south, "nod"]],
		"cendre": [["dance", "rieur", look, "happy"], ["clap", "rieur", south, "happy"], ["idle", "content", south, "jump"], ["idle", "rieur", south, "wave"]],
		"azur": [["idle", "content", south, "eat"], ["think", "reveur", look, "nod"], ["lookout", "content", south, "nod"], ["idle", "content", look, "wave"]],
	}.get(v.id, [["idle", "content", south, "wave"]])
	var a: Array = acts[rng.randi_range(0, acts.size() - 1)]
	var s := folk._spot_at(p, a[2], a[0], "reveur" if night and v.id != "cendre" else a[1], [12, 30], {"geste": a[3], "rythme": rng.randf_range(4.0, 8.0)})
	s["genre"] = "observer"
	return s


static func make(v: Voisin, _kind: String, folk: Habitants) -> Dictionary:
	return activity(folk, v)
