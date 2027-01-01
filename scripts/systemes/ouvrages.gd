class_name Ouvrages
extends Systeme
## Chantiers en cours : chaque construction prend un temps, en minutes réelles. Il avance même jeu fermé. Une bonne
## nuit de sommeil termine tout ; on peut aussi payer des piécettes gagnées dans le jeu, jamais d'argent réel.

const EPOCH := 1767225600            ## 1er janvier 2026 : les instants enregistrés restent de petits nombres entiers
const DORMIR := "Et si tu dors, ce sera prêt au réveil."

static var skew := 0.0               ## chez un ami : écart entre son horloge et la nôtre, en secondes
static var pace := 1.0               ## les essais automatiques accélèrent les chantiers

var _t := 0.0
var _tags: Control


static func now() -> float:
	return Time.get_unix_time_from_system() - EPOCH + skew


static func seconds_for(c: Dictionary) -> int:
	## Durée des travaux : les ponts ont la leur ; un bâtiment prend autant de minutes que son niveau, deux au moins.
	if Jeu.creative():
		return 1
	return int(c.get("temps", 60 * clampi(int(c.get("niv", 2)), 2, 15)))


static func begin(o: Dictionary, secs: int) -> void:
	var d := maxi(1, roundi(secs * pace))
	o["fin"] = ceili(now()) + d
	o["dur"] = d


static func left(o: Dictionary) -> float:
	## Secondes restantes. Jamais plus que la durée prévue, même si l'horloge du téléphone a reculé.
	return clampf(float(o.fin) - now(), 0.0, float(o.get("dur", 60))) if o.has("fin") else 0.0


static func text(s: float) -> String:
	## « 1 h 05 min », « 2 min 05 s », « 40 s ».
	var n := ceili(s)
	if n >= 3600:
		return "%d h %02d min" % [n / 3600, n % 3600 / 60]
	if n >= 60:
		return "%d min %02d s" % [n / 60, n % 60] if n % 60 > 0 else "%d min" % (n / 60)
	return "%d s" % maxi(n, 1)


static func rush_price(w: Dictionary) -> int:
	## Finir tout de suite, contre des piécettes gagnées dans le jeu. C'est cher exprès : attendre ne coûte jamais rien.
	## Les trois quarts du prix du bâtiment (75 piécettes par minute au moins), au prorata du temps qui reste.
	var c: Dictionary = Plans.TRAVAUX[int(w.cle)] if w.genre == "maison" else (Plans.cost(w.cle) if w.genre == "batiment" else Terrain.bridge_info(w.cle))
	var full := maxf(float(c.prix) * 0.75, seconds_for(c) * 75.0 / 60.0)
	return maxi(50, ceili(full * clampf(float(w.reste) / maxf(float(w.dur), 1.0), 0.0, 1.0) / 10.0) * 10)


static func rush(id: String, share: Partage = null) -> bool:
	## Paie pour terminer ce chantier. Faux s'il manque des piécettes, ou s'il est déjà fini.
	for w: Dictionary in current():
		if w.id != id or not Jeu.own() or not Jeu.spend(rush_price(w)):
			continue
		var paid := rush_price(w)
		if not (finish_now(id) if share == null else await share.orders.ask("fini", [id])):
			Jeu.refund(paid)                # quelqu'un l'a déjà terminé : on ne paie pas pour rien
			return false
		Jeu.stat("accelere")
		return true
	return false


static func finish_now(id: String) -> bool:
	## Ce chantier se termine à l'instant. Faux s'il est déjà fini.
	for w: Dictionary in current():
		if w.id == id:
			var o: Dictionary = {"batiment": Jeu.monde.batiments, "pont": Jeu.monde.ponts}[w.genre][id] if w.genre != "maison" else Jeu.monde.maison.travaux
			o["fin"] = floori(now())
			return true
	return false


static func rest() -> void:
	## Une nuit de sommeil : les ouvriers ont fini pendant ce temps.
	for o: Dictionary in _records():
		o["fin"] = floori(now())


static func _records() -> Array:
	var w := Jeu.monde
	var out: Array = w.batiments.values() + w.ponts.values()
	if w.maison.get("travaux") is Dictionary:
		out.append(w.maison.travaux)
	return out.filter(func(o: Dictionary) -> bool: return o.has("fin"))


static func current() -> Array:
	## Ce qui se construit en ce moment, le plus tôt prêt d'abord : [{genre, id, nom, reste, dur, tex, at}, …].
	var out := []
	var w := Jeu.monde
	for id: String in w.batiments:
		var o: Dictionary = w.batiments[id]
		if left(o) > 0.0:
			out.append({"genre": "batiment", "id": id, "cle": o.b, "nom": Db.batiments[o.b].nom, "reste": left(o), "dur": float(o.dur), "tex": Db.icon("bat_" + String(o.b)), "at": Vector2(o.x, o.z), "haut": 2.5})
	for id: String in w.ponts:
		var o: Dictionary = w.ponts[id]
		if left(o) > 0.0:
			out.append({"genre": "pont", "id": id, "cle": o.s, "nom": Terrain.bridge_info(o.s).nom, "reste": left(o), "dur": float(o.dur), "tex": Db.icon(o.s), "at": Vector2(o.x, o.z), "haut": 1.7})
	var t: Variant = w.maison.get("travaux")
	if t is Dictionary and left(t) > 0.0 and w.batiments.has("maison"):
		out.append({"genre": "maison", "id": "maison", "cle": int(t.l), "nom": Plans.TRAVAUX[int(t.l)].nom, "reste": left(t), "dur": float(t.dur), "tex": Style.icon("maison"), "at": Vector2(w.batiments.maison.x, w.batiments.maison.z), "haut": 4.6})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.reste < b.reste)
	return out


func _setup() -> void:
	_tags = Panonceaux.new()
	_tags.main = main
	# les étiquettes vont sous les boutons et les fenêtres
	main.layer.add_child(_tags)
	main.layer.move_child(_tags, 0)


func load_world() -> void:
	_t = 0.0
	if Jeu.away():
		return
	for o: Dictionary in _records():
		if float(o.fin) - now() > float(o.get("dur", 60)) + 2.0:
			o["fin"] = ceili(now()) + int(o.get("dur", 60))      # l'horloge du téléphone a reculé : on repart de la durée prévue


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	check()


func check() -> void:
	## Ouvre ce qui est terminé.
	if Jeu.dream():
		return
	if Jeu.guest():
		# chez un ami, c'est son île qui fait foi : on montre seulement ce qui vient de s'achever
		for id: String in main.batiments.nodes.keys():
			if main.batiments.nodes[id].work and not Batiments.building(Jeu.monde.batiments.get(id, {})):
				_open(id)
		for id: String in main.terrain.bridges.keys():
			if main.terrain.bridges[id].get("work", false) and left(Jeu.monde.ponts.get(id, {})) <= 0.0:
				_span(id)
		return
	var w := Jeu.monde
	var any := false
	for id: String in w.batiments.keys():
		var o: Dictionary = w.batiments[id]
		if not o.has("fin") or left(o) > 0.0:
			continue
		o.erase("fin")
		o.erase("dur")
		o["j"] = 0
		_open(id)
		var b: Dictionary = Db.batiments[o.b]
		main.news.push("%s : c'est construit !" % b.nom, Db.icon("bat_" + String(o.b)), [[Style.icon("porte"), "Les portes sont ouvertes, entre donc"]], Color.WHITE)
		any = true
	for id: String in w.ponts.keys():
		var o: Dictionary = w.ponts[id]
		if not o.has("fin") or left(o) > 0.0:
			continue
		o.erase("fin")
		o.erase("dur")
		_span(id)
		main.hud.toast("%s : on peut traverser !" % Terrain.bridge_info(o.s).nom, Db.icon(o.s))
		any = true
	var t: Variant = w.maison.get("travaux")
	if t is Dictionary and left(t) <= 0.0:
		w.maison.erase("travaux")
		main.finish_house(int(t.l))
		any = true
	if any:
		Son.play("quete", -5.0)
		main.folk.welcome()
		main._refresh_goal()
		main.save()


func _open(id: String) -> void:
	main.batiments.refresh(id)
	var r: Dictionary = main.batiments.nodes[id]
	main.walk.rebuild_area(Vector2(r.at.x, r.at.z), 6.0)
	_free_way()
	if not main.inside:
		main.fx.burst("poussiere", r.at + Vector3(0, 0.4, 0), 12)
		main.fx.burst("etoile", r.at + Vector3(0, 2.2, 0), 14)


func _span(id: String) -> void:
	var o: Dictionary = Jeu.monde.ponts[id]
	main.terrain._drop_bridge(id)
	main.terrain.put_bridge(id)
	main.walk.rebuild_area(Vector2(o.x, o.z), float(o.l) * 0.5 + 3.0)
	if not main.inside:
		main.fx.burst("etoile", Vector3(o.x, float(o.y) + 0.8, o.z), 10)


func _free_way() -> void:
	## Un mur vient d'apparaître là où l'on se tenait : on fait un pas de côté.
	if not main.inside and not main.player.swimming and main.player.walk.blocked(main.player.pos2(), 0.2):
		main.chantier._free_player()


static func note(o: Dictionary) -> String:
	return "encore %s" % text(left(o))
