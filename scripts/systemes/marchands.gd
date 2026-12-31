class_name Marchands
extends Systeme
## La journée des marchands de l'île. La nuit, ils dorment à la Maison des marchands ; le matin, chacun marche jusqu'à sa porte et
## ouvre ; à la fermeture, il tourne la clé et rentre. Le mercredi, le samedi et le dimanche, de 8 h à midi, c'est le marché : les
## boutiques sortent un étal devant leur porte, et l'on achète dehors. Seulement sur l'île : en ville, chacun a sa vie.

const LOGIS := "pension"
const JOURS := [3, 6, 7]             ## mercredi, samedi, dimanche
const DE := 8.0
const A := 12.0
const BOUTIQUES := ["boutique", "jardinerie", "port", "atelier", "musee", "cafe", "couture", "garage"]      ## celles qui vendent quelque chose
const TAILLE := Vector2(1.62, 0.62)  ## demi-taille d'un étal au sol
const ESTRADE := 0.24                ## une petite marche derrière la table
const LONG := 75.0                   ## secondes : au-delà, il est arrivé sans qu'on le voie
const OUVRE := ["On ouvre !", "Voilà, c'est ouvert.", "Bonjour, bonjour ! Entrez.", "La clé, la clé… Ah ! C'est ouvert."]
const FERME := ["C'est fermé. À demain !", "Un tour de clé, et au lit.", "Bonne nuit, la boutique.", "Je rentre. Mes chaussons m'attendent."]
const MARCHE := ["Tout est frais !", "Approchez, approchez !", "C'est jour de marché !", "On touche avec les yeux. Bon, avec les mains aussi."]

var _at := {}                        ## marchand -> « pension », « boutique » ou « etal »
var _way := {}                       ## marchand -> {vers, depuis, fait} : il est en route
var stalls := {}                     ## boutique -> {n: décor, corps: obstacle, i: action, c, yaw, dos: place du marchand}
var _look := 0.0
var _call := 8.0


# --- règles (sans affichage) ----------------------------------------------------------------------------------------------------

static func market_day(n := -1) -> bool:
	return Clock.weekday(n if n >= 0 else Clock.civil()) in JOURS


static func market(hour := -1.0, n := -1) -> bool:
	var h := hour if hour >= 0.0 else Clock.hour
	return market_day(n) and h >= DE and h < A


static func hours(b: String) -> Array:
	var h: Array = Db.batiments[b].get("heures", [0, 24])
	return [float(h[0]), float(h[1])]


static func opens(b: String) -> int:
	## L'heure à laquelle on y vend de nouveau : un jour de marché, c'est parfois plus tôt que d'habitude.
	var h := hours(b)
	var day := Clock.civil() + (1 if Clock.hour >= h[0] else 0)
	return int(minf(h[0], DE)) if b in BOUTIQUES and market_day(day) else int(h[0])


static func phase(b: String, hour: float, market_: bool) -> String:
	## Où se trouve celui qui tient cette boutique, à cette heure-là.
	if market_ and b in BOUTIQUES:
		return "etal"
	var h := hours(b)
	if h[1] > 24.0:
		return "boutique" if hour >= h[0] or hour < h[1] - 24.0 else "pension"
	return "boutique" if hour >= h[0] and hour < h[1] else "pension"


static func when() -> String:
	## Quel jour se tient le prochain marché, s'il n'est pas pour aujourd'hui : « samedi, ».
	var d := next_market() - Clock.civil()
	return "" if d == 0 else ("demain, " if d == 1 else "%s, " % ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"][Clock.weekday(next_market()) - 1])


static func next_market(n := -1) -> int:
	## Le prochain jour de marché, aujourd'hui compris s'il n'est pas fini.
	var d := n if n >= 0 else Clock.civil()
	for k in 8:
		if market_day(d + k) and (k > 0 or n >= 0 or Clock.hour < A):
			return d + k
	return d


# --- qui, et où ----------------------------------------------------------------------------------------------------------------

func active() -> bool:
	## Seulement chez soi, ou chez un ami : jamais en ville, dans les nuages ou sur les îles à ressources.
	return main.data != null and main.data.id() == "" and main.mode != Main.Mode.TITRE


func leads() -> bool:
	## C'est ce téléphone qui fait marcher les marchands (chez un ami, c'est le sien).
	return active() and Jeu.own()


func lodged() -> bool:
	return main.batiments.threshold(LOGIS) != Vector2.INF


func crew() -> Array:
	## Tous ceux qui tiennent un lieu de l'île et habitent la pension.
	return Habitants.order().filter(func(w: String) -> bool: return Habitants.state(w) == "installe" and main.folk.all.has(w) and main.batiments.threshold(Db.habitants[w].lieu) != Vector2.INF)


func place_of(who: String) -> String:
	if not leads():
		return _want(who) if active() else "boutique"      # chez un ami : mêmes horaires, même marché
	return _at.get(who, "boutique")


func home(who: String) -> bool:
	## Est-il rentré à la pension (ou en chemin) ?
	return place_of(who) == "pension" or _way.get(who, {}).get("vers", "") == "pension"


func at_stall(who: String) -> bool:
	return place_of(who) == "etal" or _way.get(who, {}).get("vers", "") == "etal"


func hurry(who: String) -> void:
	## On entre chez lui à l'heure où il devrait y être, alors qu'il est encore en chemin : il a pressé le pas, le voilà au comptoir.
	if leads() and _at.has(who) and place_of(who) != "boutique" and _want(who) == "boutique":
		_put(who, "boutique")


func closed(b: String) -> bool:
	## Porte close : c'est fermé, et il n'y a plus personne derrière.
	var who := Habitants.keeper(b)
	return who != "" and lodged() and not Residents.is_one(who) and not Batiments.open_now(b) and active()


# --- la vie des marchands ------------------------------------------------------------------------------------------------------

func clear() -> void:
	_pack_up()
	_at.clear()
	_way.clear()


func world_ready() -> void:
	_look = 0.0
	if not active():
		return
	if market():
		_set_up()
	if leads():
		for who: String in crew():
			_put(who, _want(who))


func new_date() -> void:
	_look = 0.0


func _want(who: String) -> String:
	var b: String = Db.habitants[who].lieu
	var w := phase(b, Clock.hour, market())
	if w == "etal" and not stalls.has(b):
		w = phase(b, Clock.hour, false)
	return "boutique" if w == "pension" and not lodged() else w


func tick(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.4
	if not active():
		return
	if market() != not stalls.is_empty():
		if stalls.is_empty():
			_set_up()
			_tell()
		else:
			_pack_up()
	if not leads():
		return
	for who: String in crew():
		var v: Voisin = main.folk.all[who]
		if v.in_room or v == main.talk_with or not v.duty.is_empty() and not v.duty.has("marchand"):
			continue                     # il est avec nous, ou une fête le retient
		var want := _want(who)
		if _way.has(who) and _way[who].vers == want:
			_follow(who, v)
		elif _way.has(who) or place_of(who) != want:
			_way.erase(who)              # l'heure a tourné pendant qu'il marchait : il change de route
			if main.inside or not _at.has(who):
				_put(who, want)
			else:
				_send(who, v, want)
	_call -= 0.4
	if _call <= 0.0 and not stalls.is_empty() and not main.inside:
		_call = randf_range(14.0, 30.0)
		_shout()


func _door(who: String, where: String) -> Vector2:
	return main.batiments.threshold(LOGIS if where == "pension" else Db.habitants[who].lieu)


func _put(who: String, where: String) -> void:
	## Il y est déjà : au chargement, ou pendant que le joueur est à l'intérieur.
	var v: Voisin = main.folk.all[who]
	_way.erase(who)
	_at[who] = where
	v.lodge = LOGIS if where == "pension" else ""
	if where == "etal":
		v.duty = _behind(Db.habitants[who].lieu)
		v.place_for_hour()
		return
	v.duty = {}
	v.place_for_hour()


func _send(who: String, v: Voisin, where: String) -> void:
	## Il sort de là où il est, et marche jusqu'où il va.
	var b: String = Db.habitants[who].lieu
	var from := place_of(who)
	if v.away:
		var d := _door(who, from)
		if d == Vector2.INF:
			_put(who, where)
			return
		v._warp(d)
		v._appear()
	var spot := {}
	if where == "etal":
		spot = _behind(b)
	else:
		var p := _door(who, where)
		var f := main.batiments.facing_of(LOGIS if where == "pension" else b)
		spot = {"p": [p.x, p.y], "face": [-f.x, -f.y], "anim": "idle", "expr": "content", "duree": [900, 901], "marchand": true}
	v.duty = spot
	v.lodge = LOGIS if where == "pension" else ""
	_way[who] = {"vers": where, "t": 0.0, "la": 0.0}
	if from == "boutique" and where == "pension":
		_near(v, "declic", FERME)
	v._timer = 0.0
	v.mode = Villager.Mode.CHOOSING


func _follow(who: String, v: Voisin) -> void:
	var w: Dictionary = _way[who]
	w.t += 0.4
	var to := Vector2(v.duty.p[0], v.duty.p[1]) if not v.duty.is_empty() else v.pos2()
	if v.pos2().distance_to(to) > 0.7 and w.t < LONG:
		if v.mode == Villager.Mode.BUSY and v._spot != v.duty:
			v._timer = 0.0               # quelqu'un l'a arrêté pour bavarder : il repart
		return
	if w.vers == "etal" or w.t >= LONG:
		_put(who, w.vers)
		return
	w.la += 0.4
	if w.la < 0.5:
		if w.vers == "boutique":
			_near(v, "declic", OUVRE)
		return
	if w.la < 2.6:
		return                           # devant la porte, le temps de tourner la clé
	if v.pos2().distance_to(main.player.pos2()) < 16.0:
		Son.play("porte", -9.0)
	_put(who, w.vers)


func _near(v: Voisin, sound: String, words: Array) -> void:
	if v.pos2().distance_to(main.player.pos2()) < 16.0:
		Son.play(sound, -5.0)
		v.say(words[randi() % words.size()], 2.6)



# --- le marché ----------------------------------------------------------------------------------------------------------------------

func _behind(b: String) -> Dictionary:
	## La place du marchand, derrière sa table.
	var s: Dictionary = stalls[b]
	return {"p": [s.dos.x, s.dos.y], "face": [sin(s.yaw), cos(s.yaw)], "anim": "idle", "expr": "content", "duree": [900, 901], "marchand": true}


func _set_up() -> void:
	## Chaque boutique sort son étal : à côté de sa porte, jamais devant, là où rien ne gêne.
	for b: String in BOUTIQUES:
		var id := main.batiments.find(b)
		var who := Habitants.keeper(b)
		if id == "" or stalls.has(b) or who == "" or Habitants.state(who) != "installe" or not main.batiments.opened(b):
			continue
		var at := _spot(b, Jeu.monde.batiments[id])
		if at.is_empty():
			continue
		var c: Vector2 = at[0]
		var yaw: float = at[1]
		var n := Node3D.new()
		n.name = "Etal_" + b
		main.world.add_child(n)
		n.position = main.world.ground_pos(c.x, c.y)
		n.rotation.y = yaw
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("etals", "etal_" + b)
		mi.material_override = Modeles.objet()
		mi.layers = 1 | 2
		mi.visibility_range_end = 62.0
		n.add_child(mi)
		_goods(b, n)
		var i := Interactable.make("etal_marche", n.position + Vector3(sin(yaw), 0, cos(yaw)) * 0.55 + Vector3(0, 0.7, 0), 1.75, "Acheter au marché", "etal", {"b": b}, 2)
		main.inter.add(i)
		stalls[b] = {"n": n, "corps": main.walk.add_box(c.x, c.y, TAILLE.x, TAILLE.y - 0.12, yaw), "i": i, "c": c, "yaw": yaw, "dos": c - Vector2(sin(yaw), cos(yaw)) * 0.98}
		var y := n.position.y + ESTRADE
		stalls[b]["sol"] = main.walk.add_floor(stalls[b].dos.x, stalls[b].dos.y, 0.86, 0.32, yaw, func(_x: float, _z: float) -> float: return y)
		main.walk.rebuild_area(c, 3.0)


func _spot(b: String, o: Dictionary) -> Array:
	## [endroit, angle] : le premier emplacement libre près de la porte.
	var yaw := deg_to_rad(float(o.r))
	var hf := Batiments.half_of(b)
	var c0 := Vector2(o.x, o.z)
	var door := main.batiments.threshold(b)
	for z: float in [2.05, 2.5, 3.0, 3.6, 4.6, 5.4, 6.2]:      # d'abord tout contre la boutique, puis un peu plus loin
		for x: float in [2.65, -2.65, 3.1, -3.1, 3.7, -3.7, 4.4, -4.4, 1.4, -1.4, 0.0, 5.2, -5.2]:
			var c := Batiments.local2(c0, yaw, x, hf.y + z)
			if main.walk.hit(c, TAILLE + Vector2(0.30, 0.42), yaw) != WalkMap.NONE or c.distance_to(door) < (2.15 if absf(x) > 2.0 else 3.4):
				continue
			var ok := true
			for q: Vector2 in [Vector2(-1.6, -1.1), Vector2(1.6, -1.1), Vector2(-1.6, 1.2), Vector2(1.6, 1.2), Vector2(0, 1.4), Vector2.ZERO, Vector2(0, -1.0)]:
				var p := Batiments.local2(c, yaw, q.x, q.y)
				ok = ok and main.walk.ground_ok(p.x, p.y) and absf(main.walk.height(p.x, p.y) - main.walk.height(c.x, c.y)) < 0.30 and not main.batiments.covers(p.x, p.y, 0.1)
			if ok and not stalls.values().any(func(s: Dictionary) -> bool: return (s.c as Vector2).distance_to(c) < 3.8) and not _doorstep(c, b):
				return [c, yaw]
	return []


func _doorstep(c: Vector2, own: String) -> bool:
	## L'étal gênerait-il la porte d'à côté ?
	for id: String in Jeu.monde.batiments:
		var b: String = Jeu.monde.batiments[id].b
		if b != own and main.batiments.nodes.has(id) and main.batiments.threshold(b) != Vector2.INF and main.batiments.threshold(b).distance_to(c) < 2.4:
			return true
	return false


func _goods(b: String, n: Node3D) -> void:
	## Les vrais articles du jour, posés sur la table.
	var ids := []
	if b == "garage":
		for v: String in Vehicules.sold():
			if ids.size() < 3:
				ids.append("v:" + v)
	else:
		for s: Dictionary in Commerce.today(b):
			if not String(s.id).contains(":") and Db.items.has(s.id) and Modeles.item(s.id) != null:
				ids.append(s.id)
	var wide := 1.75 if b in ["couture", "musee", "cafe", "jardinerie", "boutique"] else 2.10
	var most := mini(ids.size(), 5 if b != "garage" else 3)
	for k in most:
		var id: String = ids[k * ids.size() / most]
		var mi: Node3D = Vehicules.model(id.substr(2), k) if id.begins_with("v:") else Modeles.show(id)
		var bb := _box(mi)
		var room := minf(wide / most * 0.86, 0.46)
		var s := minf(room / maxf(maxf(bb.size.x, bb.size.z), 0.05), 0.62 / maxf(bb.size.y, 0.05))
		var h := Node3D.new()
		h.position = Vector3(-wide * 0.5 + (k + 0.5) * wide / most, 0.845, 0.08 + 0.09 * (k % 2))
		h.rotation.y = 0.25 * (k - most * 0.5) / most
		h.scale = Vector3.ONE * s
		mi.position += Vector3(-bb.get_center().x, -bb.position.y, -bb.get_center().z)
		h.add_child(mi)
		n.add_child(h)


static func _box(n: Node3D, t := Transform3D.IDENTITY) -> AABB:
	## La taille d'un modèle entier, toutes ses pièces comprises.
	var out := AABB()
	var at := t * n.transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = at * (n as MeshInstance3D).mesh.get_aabb()
	for c: Node in n.get_children():
		if c is Node3D:
			var b := _box(c, at)
			if b.size != Vector3.ZERO:
				out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func _pack_up() -> void:
	## Midi : on range.
	for b: String in stalls:
		var s: Dictionary = stalls[b]
		if is_instance_valid(s.n):
			s.n.queue_free()
		main.inter.remove(s.i)
		main.walk.remove_shape(s.corps)
		main.walk.remove_floor(s.sol)
		main.walk.rebuild_area(s.c, 3.0)
	stalls.clear()


func _tell() -> void:
	## Huit heures sonnent : une fois par jour de marché.
	if int(Jeu.state.calendrier.get("marche", -1)) == Clock.civil() or not Jeu.flag("rencontre_grisou"):
		return
	Jeu.state.calendrier["marche"] = Clock.civil()
	Son.play("cloches", -8.0)
	main.news.push("C'est jour de marché !", Style.icon("etal"), [[Style.icon("chrono"), "Jusqu'à midi, les boutiques vendent dehors, devant leur porte"]], Style.CORAIL)


func _shout() -> void:
	## De temps en temps, le marchand le plus proche appelle le client.
	var best: Voisin = null
	for b: String in stalls:
		var v: Voisin = main.folk.all.get(Habitants.keeper(b)) as Voisin
		if v and v.visible and v.duty.has("marchand") and v.mode == Villager.Mode.BUSY and v.pos2().distance_to(main.player.pos2()) < 11.0 and (best == null or v.pos2().distance_to(main.player.pos2()) < best.pos2().distance_to(main.player.pos2())):
			best = v
	if best and leads() and main.talk_with == null and not main.chats.busy(best):
		best.say(MARCHE[randi() % MARCHE.size()], 2.6)


func extras(i: Interactable) -> Array:
	## Derrière son étal, un marchand bavarde aussi : pour un service, une histoire, ou juste pour dire bonjour.
	return [["parler_etal", "Parler", "parler"]] if i.kind == "etal_marche" and _at_stall(i.data.b) != null else []


func second(i: Interactable, k: String) -> bool:
	if k != "parler_etal":
		return false
	var v := _at_stall(i.data.b)
	if v != null:
		main._talk(v)
	return true


func _at_stall(b: String) -> Voisin:
	var v: Voisin = main.folk.all.get(Habitants.keeper(b)) as Voisin
	return v if v != null and v.visible and v.global_position.x < 300.0 else null


func act(i: Interactable) -> bool:
	if i.kind == "registre_marchands":
		main._open_panel(RegistrePanel.new(main))
		return true
	if i.kind != "etal_marche":
		return false
	var b: String = i.data.b
	Jeu.stat("etals")
	Son.play("ui_ouvrir", -6.0)
	var p: Panneau = VehiculesPanel.new() if b == "garage" else BoutiquePanel.new(b)
	p.closed.connect(func() -> void: _restock(b))
	main._open_panel(p)
	return true


func _restock(b: String) -> void:
	## Ce que l'on vient d'acheter n'est plus sur la table.
	if not stalls.has(b) or not is_instance_valid(stalls[b].n):
		return
	for c: Node in stalls[b].n.get_children():
		if not c is MeshInstance3D:
			c.queue_free()
	_goods(b, stalls[b].n)


# --- la salle commune de la pension ------------------------------------------------------------------------------------------------

func room_ready(r: Interieur) -> void:
	if r.lieu != LOGIS or not active():
		return
	_front_desk(r)
	var taken := main.folk.guests.map(func(v: Voisin) -> Vector2: return Vector2(v.global_position.x, v.global_position.z) - Vector2(Interieur.ORIGIN.x, Interieur.ORIGIN.z))
	var free: Array = r.plan.get("clients", []).filter(func(c: Array) -> bool: return not taken.any(func(p: Vector2) -> bool: return p.distance_to(Vector2(c[0], c[1])) < 0.5))
	var here := crew().filter(func(w: String) -> bool: return home(w) and _awake(main.folk.all[w]))
	for who: String in here:
		if free.is_empty():
			break
		var c: Array = free.pop_front()
		var v: Voisin = main.folk.all[who]
		main.folk._bring(v, r, Interieur.ORIGIN + Vector3(c[0], 0, c[1]), deg_to_rad(c[2]), 1.6, Vector2.INF)
		v.rig.play_loop(["idle", "talk", "idle"][absi(hash(who)) % 3], 0.0)
		r.walk.add_circle(Interieur.ORIGIN.x + c[0], Interieur.ORIGIN.z + c[1], 0.30)
		main.folk.guests.append(v)
	if here.is_empty():
		main.hud.toast("Tout le monde est au travail" if Clock.is_between(8.0, 21.0) else "Tout le monde dort. On entend ronfler au premier", Style.icon("lit"))


func _front_desk(r: Interieur) -> void:
	## L'accueil, le registre et les clés. Le registre dit où est chacun, et quand il rouvre.
	var a: Array = r.plan.accueil
	var yaw := deg_to_rad(float(a[2]))
	var at := Interieur.ORIGIN + Vector3(a[0], 0, a[1])
	var mi := MeshInstance3D.new()
	mi.mesh = Modeles.mesh("etals", "pupitre")
	mi.material_override = Modeles.objet()
	mi.position = at - Interieur.ORIGIN
	mi.rotation.y = yaw
	r.add_child(mi)
	r.walk.add_box(at.x, at.z, 0.66, 0.30, yaw)
	var i := Interactable.make("registre_marchands", at + Vector3(sin(yaw), 0, cos(yaw)) * 0.3 + Vector3(0, 0.95, 0), 1.35, "Lire le registre", "livre", {}, 3)
	i.stand = Vector2(at.x, at.z) + Vector2(sin(yaw), cos(yaw)) * 0.85
	r.inter.add(i)


static func _awake(v: Voisin) -> bool:
	var h := Clock.hour
	return (h >= v.up and h < v.bed) if v.up < v.bed else (h >= v.up or h < v.bed)
