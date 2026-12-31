class_name Reserve
extends Systeme
## La réserve : on remplit la mangeoire, et des animaux sauvages viennent s'installer, l'un après l'autre. Chacun a son plat préféré, que le
## carnet des pattes laisse deviner. Personne n'est enfermé : le portail reste ouvert, ils restent parce qu'ils s'y plaisent.

## nom, article, taille, robe, ce qu'il aime, son heure (éveillé de… à…), l'indice, et ce qu'il faut savoir de lui
const ESPECES := {
	"herisson": {"nom": "Hérisson", "un": "Un hérisson", "k": 1.25, "aime": ["champignon", "pomme"], "debout": [18.0, 9.0],
		"indice": "Des petites traces rondes, et une odeur de champignon.", "sait": "Il a environ cinq mille piquants. Il se roule en boule dès qu'il a peur."},
	"ecureuil": {"nom": "Écureuil", "un": "Un écureuil", "k": 1.45, "aime": ["pomme_de_pin", "tournesol"], "debout": [6.0, 21.0],
		"indice": "Une pomme de pin toute grignotée, au pied du grand arbre.", "sait": "Il cache des graines partout, et il en oublie. C'est comme ça que poussent des arbres."},
	"renardeau": {"nom": "Renard", "un": "Un renard", "k": 1.75, "aime": ["oeuf", "fraise"], "debout": [16.0, 11.0],
		"indice": "Une ombre rousse a tourné autour du poulailler. Elle regardait les œufs.", "sait": "Il entend une souris marcher sous la neige, à quarante pas de lui."},
	"tortue": {"nom": "Tortue", "un": "Une tortue", "k": 1.5, "aime": ["salade", "concombre"], "debout": [8.0, 20.0], "lent": true,
		"indice": "Une feuille de salade a disparu. Très, très lentement.", "sait": "Certaines tortues vivent plus de cent ans. Sa carapace fait partie de ses os."},
	"flamant": {"nom": "Flamant rose", "un": "Un flamant rose", "k": 1.9, "aime": ["algue", "corail"], "debout": [6.0, 21.0], "mare": true,
		"indice": "Une plume rose flotte sur la mare. Il paraît qu'il aime ce qui vient de la mer.", "sait": "Il naît gris. Ce sont les petites algues et les crevettes qu'il mange qui le rendent rose."},
	"capybara": {"nom": "Capybara", "un": "Un capybara", "k": 1.75, "aime": ["orange", "pasteque"], "debout": [7.0, 22.0], "lent": true,
		"indice": "Quelqu'un a posé une orange bien droite sur un caillou. Exprès.", "sait": "C'est le plus gros rongeur du monde. Tous les autres animaux aiment s'asseoir à côté de lui."},
	"panda_roux": {"nom": "Panda roux", "un": "Un panda roux", "k": 1.45, "aime": ["cerise", "poire"], "debout": [15.0, 10.0],
		"indice": "Une queue à rayures dépassait d'une branche. Il y avait des noyaux de cerise dessous.", "sait": "Il se sert de sa queue comme d'une couverture. Il n'est pas de la famille des pandas."},
	"cerf": {"nom": "Cerf", "un": "Un grand cerf", "k": 2.35, "aime": ["ble", "fleur"], "debout": [5.0, 22.0],
		"indice": "Des empreintes en forme de cœur, le long du champ de blé.", "sait": "Ses bois tombent chaque hiver, et repoussent plus grands au printemps."},
}
const ROBES := {"herisson": 0, "renardeau": 0, "panda_roux": 0, "ecureuil": ["#D9763E", "#FFF1DC", ""], "tortue": ["#9CC078", "#6E9A5A", "#C9A86A"], "flamant": ["#FF9FB4", "#FF7F9C", ""], "capybara": ["#A9805A", "#8A6446", ""], "cerf": ["#C08A5E", "#FFF1DC", ""]}
const REPAS := 3                     ## une mangeoire pleine tient trois tours
const COEURS := [3, 8, 15]
const CADEAUX := [["plume_macareux", 1], ["cristal", 1], ["or", 2]]

var d := {}
var _r := {}
var _lives := {}                     ## espèce -> {b Bete, i Interactable, p, but, attente, v}
var _look := 0.0
var _grain: MeshInstance3D
var _rng := RandomNumberGenerator.new()


# --- règles ------------------------------------------------------------------------------------------------------------------------

static func here() -> Array:
	return ESPECES.keys().filter(func(e: String) -> bool: return Annexes.store().has("sauvage:" + e))


static func row(e: String) -> Dictionary:
	return Annexes.store().get("sauvage:" + e, {})


static func colors_of(e: String) -> Array:
	if ROBES[e] is Array:
		return ROBES[e]
	var f := Compagnons.fiche(e)
	return Compagnons.colors_of({"p": f.robe[0], "v": f.robe[1], "c": 0})


static func hearts(e: String) -> int:
	return COEURS.filter(func(n: int) -> bool: return int(row(e).get("a", 0)) >= n).size()


static func manger() -> Dictionary:
	return Annexes.store().get("mangeoire", {})


static func foods() -> Array:
	## Ce que l'on a, et que les animaux mangent.
	var out := []
	for id: String in Db.items:
		var t: String = Db.items[id].type
		if (t in ["fruit", "legume", "fleur"] or id in ["champignon", "pomme_de_pin", "algue", "corail", "oeuf"]) and Jeu.total(id) > 0:
			out.append(id)
	return out


static func likes(e: String, item: String) -> bool:
	return item in ESPECES[e].aime or String(Db.items.get(item, {}).get("type", "")) in ESPECES[e].aime


static func fill(item: String) -> bool:
	## Remplit la mangeoire. Trois tours de repas ; le menu, c'est ce que l'on vient d'y mettre.
	if not Db.items.has(item) or not Jeu.creative() and not Jeu.use(item, 1):
		return false
	var m := manger()
	Annexes.store()["mangeoire"] = {"q": REPAS, "m": Clock.tour, "n": int(m.get("n", 0)) + 1, "i": item}
	Jeu.stat("mangeoires")
	return true


static func visitors(tour: int, seed_: int) -> Array:
	## Ceux qui se sont installés depuis la dernière fois. Le plat préféré attire à coup sûr ; un autre, une fois sur quatre.
	var m := manger()
	var out := []
	if m.is_empty():
		return out
	var from := int(m.get("m", tour))
	for t in range(from + 1, tour + 1):
		if int(m.q) <= 0:
			break
		m["q"] = int(m.q) - 1
		m["m"] = t
		var away := ESPECES.keys().filter(func(e: String) -> bool: return not Annexes.store().has("sauvage:" + e))
		if away.is_empty():
			continue
		var fans := away.filter(func(e: String) -> bool: return likes(e, m.get("i", "")))
		var r := RandomNumberGenerator.new()
		r.seed = hash("%d|%d|reserve" % [seed_, t])
		var who := ""
		if not fans.is_empty():
			who = fans[r.randi_range(0, fans.size() - 1)]
		elif r.randf() < 0.25:
			who = away[r.randi_range(0, away.size() - 1)]
		if who != "":
			Annexes.store()["sauvage:" + who] = {"j": t, "a": 0, "k": -9}
			out.append(who)
	if int(m.q) <= 0:
		m["m"] = tour
	return out


static func pat(e: String) -> int:
	## Une caresse par demi-heure compte. Rend le nouveau nombre de cœurs s'il vient de changer, sinon 0.
	var r := row(e)
	if r.is_empty() or int(r.get("k", -9)) == Clock.tour:
		return 0
	var was := hearts(e)
	r["k"] = Clock.tour
	r["a"] = int(r.get("a", 0)) + (2 if likes(e, manger().get("i", "")) and int(manger().get("q", 0)) > 0 else 1)
	return hearts(e) if hearts(e) > was else 0


# --- la réserve posée sur l'île ----------------------------------------------------------------------------------------------------

func _setup() -> void:
	d = Db.read_json("res://data/domaines.json").reserve
	_rng.randomize()


func clear() -> void:
	_forget()


func _forget() -> void:
	for e: String in _lives:
		main.inter.remove(_lives[e].i)
		if is_instance_valid(_lives[e].b):
			_lives[e].b.queue_free()
	_lives.clear()
	_grain = null
	_r = {}


func refresh(k := "") -> void:
	if k.begins_with("sauvage:") or k == "mangeoire" or k == "":
		_look = 0.0


func world_ready() -> void:
	_look = 0.0
	_arrivals(true)


func renew(_quiet := false) -> void:
	_arrivals()


func _arrivals(late := false) -> void:
	if not Jeu.own() or not Quetes.built("reserve"):
		return
	var new_ := visitors(Clock.tour, int(Jeu.monde.graine))
	for e: String in new_:
		Jeu.stat("sauvages")
		Jeu.gain(Jeu.share(0.05, 26))
		main.news.push("%s s'installe !" % ESPECES[e].un, Db.icon("bete_" + e), [[Style.icon("reserve"), "Une nouvelle page dans ton carnet des pattes"]], Style.MENTHE, 5.0)
		if not late:
			Son.play("decouverte", -4.0)
	if not new_.is_empty():
		main.nouvelles.write("La réserve", "%s s'est installé%s dans ta réserve." % [ESPECES[new_[0]].un, "e" if new_[0] == "tortue" else ""], "reserve", "")
		_look = 0.0
		main.share.hurry()
		main.save()
		main.goals.check_all()


func tick(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.8
		var r := main.batiments.ready_node("reserve") if not main.inside else _r
		if r.get("node") != _r.get("node"):
			_forget()
			_r = r
		if not _r.is_empty() and is_instance_valid(_r.get("node")):
			_settle()
	if _r.is_empty() or main.inside:
		return
	var far := main.player.global_position.distance_to(_r.at)
	if far > 26.0:
		return
	for e: String in _lives:
		_live(e, _lives[e], delta)


func _settle() -> void:
	for e: String in _lives.keys():
		if row(e).is_empty() or not is_instance_valid(_lives[e].b):
			main.inter.remove(_lives[e].i)
			if is_instance_valid(_lives[e].b):
				_lives[e].b.queue_free()
			_lives.erase(e)
	for e: String in here():
		if _lives.has(e):
			continue
		var b := Bete.make(e, colors_of(e), float(ESPECES[e].k))
		(_r.node as Node3D).add_child(b)
		var p := _place(e)
		b.position = Vector3(p.x, float(d.sol), p.y)
		b.rotation.y = _rng.randf() * TAU
		var i := main.inter.add(Interactable.make("sauvage", b.global_position, 0.01, "Caresser le %s" % String(ESPECES[e].nom).to_lower() if e != "tortue" and e != "ecureuil" else ("Caresser la tortue" if e == "tortue" else "Caresser l'écureuil"), "patte", {"e": e}, -2))
		_lives[e] = {"b": b, "i": i, "p": p, "but": Vector2.INF, "attente": _rng.randf_range(0.5, 4.0), "v": 0.0, "dir": Vector2.from_angle(_rng.randf() * TAU), "calme": 0.0}
	# ce qu'il reste dans la mangeoire
	var q := int(manger().get("q", 0))
	if q > 0 and not is_instance_valid(_grain):
		_grain = MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.40
		m.height = 0.34
		m.radial_segments = 14
		m.rings = 5
		_grain.mesh = m
		_grain.material_override = Modeles.objet({"teinte_a": Color("#f2c04a"), "lueur_jour": 0.3})
		(_r.node as Node3D).add_child(_grain)
	if is_instance_valid(_grain):
		_grain.visible = q > 0
		_grain.position = Vector3(float(d.mangeoire[0]), 0.50 + 0.03 * q, float(d.mangeoire[1]))
		_grain.scale = Vector3(1.0, 0.45 + 0.2 * q, 0.42)


func _place(e: String) -> Vector2:
	## Un endroit libre dans l'enclos, à sa convenance : le flamant a les pieds dans l'eau.
	var pond := Vector2(d.mare[0], d.mare[1])
	if ESPECES[e].get("mare", false) and _rng.randf() < 0.75:
		return pond + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.2, float(d.mare[2]) - 0.45)
	for t in 30:
		var q := Vector2(_rng.randf_range(-1.0, 1.0) * (float(d.hx) - 0.55), _rng.randf_range(-1.0, 1.0) * (float(d.hz) - 0.6))
		if _free(q, 0.35):
			return q
	return Vector2(0, 0.4)


func _free(q: Vector2, r: float) -> bool:
	if absf(q.x) > float(d.hx) - 0.35 or absf(q.y) > float(d.hz) - 0.35:
		return false
	for o: Array in [d.mare, d.abri] + d.arbres.map(func(a: Array) -> Array: return [a[0], a[1], 0.25]) + [[d.mangeoire[0], d.mangeoire[1], 0.62], [-0.55, -2.9, 0.3]]:
		if q.distance_to(Vector2(o[0], o[1])) < float(o[2]) + r:
			return false
	return true


func _clear_way(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.3))
	for k in range(1, n + 1):
		if not _free(a.lerp(b, float(k) / n), 0.18):
			return false
	return true


func _live(e: String, l: Dictionary, delta: float) -> void:
	## Il se promène, il broute, il dort à ses heures. Quand on approche doucement, il se laisse caresser ; si l'on court, il s'écarte.
	var b: Bete = l.b
	var f: Dictionary = ESPECES[e]
	var h: Array = f.debout
	var awake := Clock.is_between(h[0], h[1])
	var me := Vector2(main.player.global_position.x - _r.at.x, main.player.global_position.z - _r.at.z).rotated(_r.yaw)
	var gap: float = me.distance_to(l.p)
	var inside_ := absf(me.x) < float(d.hx) + 0.6 and absf(me.y) < float(d.hz) + 0.6
	var pond := Vector2(d.mare[0], d.mare[1])
	l.i.pos = b.global_position + Vector3(0, 0.4, 0)
	l.i.radius = 1.5 if inside_ and main.player.ride.id == "" else 0.01
	if l.calme > 0.0:
		l.calme = l.calme - delta
		l.but = Vector2.INF
	elif gap < 1.4 and main.player.speed > 2.4 and awake and l.but == Vector2.INF and not f.get("lent", false):
		var away: Vector2 = (l.p - me).normalized()
		for a: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var q: Vector2 = l.p + away.rotated(a) * 1.5
			if _clear_way(l.p, q):
				l.but = q
				l["vite"] = true
				break
	elif not awake:
		b.pose = Bete.Pose.DORT
		l.but = Vector2.INF
	elif l.but == Vector2.INF:
		b.pose = Bete.Pose.DEBOUT if b.pose == Bete.Pose.DORT else b.pose
		l.attente = l.attente - delta
		if l.attente <= 0.0:
			l.attente = _rng.randf_range(2.0, 6.5) * (1.8 if f.get("lent", false) else 1.0)
			var k := _rng.randf()
			b.eating = k < 0.30 and e != "flamant"
			b.pose = Bete.Pose.ASSIS if k > 0.80 and not Bete.points()[e].has("deux") else Bete.Pose.DEBOUT
			if k >= 0.30 and k <= 0.80:
				if f.get("mare", false):
					l.but = pond + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.1, float(d.mare[2]) - 0.4)
				else:
					for t in 6:
						var q := _place(e)
						if _clear_way(l.p, q):
							l.but = q
							break
	var want := 0.0
	if l.but != Vector2.INF:
		b.eating = false
		b.pose = Bete.Pose.DEBOUT
		var to: Vector2 = l.but - l.p
		want = (1.9 if l.get("vite", false) else (0.22 if f.get("lent", false) else 0.62))
		if to.length() < 0.08:
			l.but = Vector2.INF
			l["vite"] = false
			want = 0.0
		else:
			l.dir = (l.dir as Vector2).slerp(to.normalized(), 1.0 - exp(-delta * 7.0)) if absf((l.dir as Vector2).angle_to(to)) < 3.0 else to.normalized()
			l.p = (l.p as Vector2).move_toward(l.but, l.v * delta)
	l.v = lerpf(l.v, want, 1.0 - exp(-delta * 6.0))
	b.speed = l.v
	var wet: bool = (l.p as Vector2).distance_to(pond) < float(d.mare[2]) - 0.1
	b.position = Vector3(l.p.x, float(d.sol) - (0.05 if wet else 0.0), l.p.y)
	b.rotation.y = lerp_angle(b.rotation.y, atan2(l.dir.x, l.dir.y), 1.0 - exp(-delta * 6.0))
	if gap < 3.2 and awake and l.v < 0.3 and not b.eating:
		b.look_at_point(main.player.global_position + Vector3(0, 0.9, 0))
	else:
		b.look_away()


# --- ce que l'on y fait ------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"mangeoire":
			_open_manger()
		"carnet_reserve":
			main._open_panel(ReservePanel.new())
		"sauvage":
			_caress(i.data.e)
		_:
			return false
	return true


func _open_manger() -> void:
	if Jeu.right() < Protocole.Droit.CONSTRUIRE:
		main.hud.toast("C'est à ton hôte de choisir le menu", Style.icon("epi"))
		return
	var q := int(manger().get("q", 0))
	var note := "Chacun a son plat préféré. Le carnet des pattes donne des indices."
	if q > 0:
		note = "Il reste %d repas : %s. Si tu mets autre chose, ça remplace." % [q, Db.item_name(manger().get("i", "pomme")).to_lower()]
	var p := ChoixPanel.new("Que mets-tu dans la mangeoire ?", note)
	var l := foods()
	if Jeu.creative():
		l = ["champignon", "pomme_de_pin", "oeuf", "salade", "algue", "orange", "cerise", "ble"]
	for id: String in l:
		p.options.append([Db.item_name(id), "Tu en as %d" % Jeu.total(id) if not Jeu.creative() else "Autant que tu veux", Db.icon(id), func() -> void: _pour(id), true, Style.PECHE])
	if l.is_empty():
		main.hud.toast("Il faut un fruit, un légume, une fleur, un champignon… Le sac est vide de tout ça", Style.icon("epi"))
		Son.play("refus", -8.0)
		return
	main._open_panel(p)


func _pour(id: String) -> void:
	main._busy = true
	main.player.locked = true
	var at := main.batiments.spot("reserve", d.mangeoire[0], d.mangeoire[1])
	main.player.face_toward(Vector3(at.x, main.player.global_position.y, at.y))
	main.player.avatar.play_action("give")
	await main._wait(0.45)
	if fill(id):
		Son.play("semer", -4.0)
		main._float_icon(Db.icon(id), main.player.global_position + Vector3(0, 1.2, 0))
		var left := ESPECES.size() - here().size()
		main.hud.toast("La mangeoire est pleine. %s" % ("Quelqu'un viendra peut-être dans %s" % Clock.after() if left > 0 else "Ils sont tous là, et ils ont bon appétit"), Style.icon("epi"))
		for e: String in _lives:
			if likes(e, id):
				_lives[e].b.hop(2)
				main.fx.burst("coeur", _lives[e].b.global_position + Vector3(0, 0.9, 0), 4)
	_look = 0.0
	main.share.hurry()
	main.save()
	main.goals.check_all()
	main._refresh_goal()
	await main._wait(0.35)
	main._free()


func _caress(e: String) -> void:
	if not _lives.has(e):
		return
	var l: Dictionary = _lives[e]
	var b: Bete = l.b
	l.calme = 3.0
	b.pose = Bete.Pose.DEBOUT
	b.eating = false
	main._busy = true
	main.player.locked = true
	main.player.face_toward(b.global_position)
	l.dir = (Vector2(main.player.global_position.x - _r.at.x, main.player.global_position.z - _r.at.z).rotated(_r.yaw) - l.p).normalized()
	main.player.avatar.play_action("pickup")
	main.player.avatar.set_expression("content", 2.0)
	await main._wait(0.42)
	var may := Jeu.right() >= Protocole.Droit.CONSTRUIRE
	var fresh := may and int(row(e).get("k", -9)) != Clock.tour
	var up := pat(e) if may else 0
	if is_instance_valid(b):
		b.hop(1)
		main.fx.burst("coeur", b.global_position + Vector3(0, float(b.infos.h) * b.scale.y + 0.1, 0), 7 if fresh else 3)
	Son.play("ronron" if e in ["renardeau", "panda_roux", "capybara"] else "coeur", -7.0)
	Jeu.stat("caresses_sauvages")
	if up > 0:
		var gift: Array = CADEAUX[up - 1]
		Jeu.add_stock(gift[0], int(gift[1]))
		main._float_icon(Db.icon(gift[0]), main.player.global_position + Vector3(0, 1.3, 0))
		main.news.push("%s te fait confiance" % ("Le " + String(ESPECES[e].nom).to_lower() if e not in ["tortue", "ecureuil"] else ("La tortue" if e == "tortue" else "L'écureuil")), Style.icon("coeur"), [[Style.icon("coeur"), "%d cœur%s sur 3" % [up, "s" if up > 1 else ""]], [Db.icon(gift[0]), "Un cadeau : %s, rangé à la maison" % Db.item_name(gift[0]).to_lower()]], Style.PECHE, 5.0)
	main.share.hurry()
	main.save()
	main.goals.check_all()
	await main._wait(0.5)
	main._free()
