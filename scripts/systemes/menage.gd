class_name Menage
extends RefCounted
## « Tout enlever » : les objets posés sur l'île reviennent d'un seul coup dans la réserve, pour redécorer de zéro. Rien n'est vendu ni perdu.
## Le jeu demande d'abord (ChantierUI.ask_clear). Après, on garde l'île vide, ou l'on remet tout comme avant : l'ancienne décoration
## reste notée dans la partie, Jeu.monde.avant_menage = {poses, fleurs, champs, chemins}, jusqu'à ce que l'on choisisse.

const PARTOUT := IslandData.TERRE

var main: Main
var ch: Chantier


func _init(m: Main) -> void:
	main = m
	ch = m.chantier


func why_not() -> String:
	if main.inside:
		return "Sors d'abord : j'enlève ce qui est dehors"
	if Jeu.dream() or Jeu.right() < Protocole.Droit.CONSTRUIRE or Jeu.away() and not Salon.on() or not ch.fence.is_empty():
		return "Ici, c'est ton ami qui décore"
	if Salon.on() and not Salon.boss():
		return "Seul celui qui a créé la partie peut tout enlever"
	return ""


# --- ce qui part -----------------------------------------------------------------------------------------------------------------

func things() -> Array:
	## Les objets qui iront dans la réserve. Restent dehors ceux dont l'île a besoin : la boîte aux lettres, le panneau, le portail du
	## circuit, le seul établi, la maison des bêtes qui y vivent, et la tente d'Aubin tant qu'il y dort.
	var S := main.outside.store
	return S.keys().filter(func(id: String) -> bool:
		var o: Dictionary = S[id]
		return Db.items.has(o.i) and not o.has("pret") and not ch.stays(id, o) and not ch._needed(["poses", id]))


func flowers() -> Array:
	return Jeu.monde.fleurs.keys()


func paths() -> int:
	## Points de chemin visibles, peints ou nés avec l'île.
	return Array(main.data.zones).count(IslandData.Zone.CHEMIN)


# --- enlever ---------------------------------------------------------------------------------------------------------------------

func run(all := false) -> Dictionary:
	## Enlève tout. « all » : les fleurs et les chemins aussi. Rend {objets, fleurs, chemins}.
	var ids := things()
	var before := {"poses": {}, "fleurs": {}, "champs": {}}
	for id: String in ids:
		before.poses[id] = (main.outside.store[id] as Dictionary).duplicate(true)
	var old_crops: Dictionary = Jeu.monde.champs.duplicate(true)
	ch._begin()
	for id: String in ids:
		if Ferme.is_home(main.outside.store[id].i):
			Ferme.leave(id)
	ch.put_away(ids.map(func(id: String) -> Array: return ["poses", id]))
	for k: String in old_crops:
		if not Jeu.monde.champs.has(k) or JSON.stringify(Jeu.monde.champs[k]) != JSON.stringify(old_crops[k]):
			before.champs[k] = old_crops[k]
	var out := {"objets": ids.size(), "fleurs": 0, "chemins": 0}
	if all:
		var f := flowers()
		for id: String in f:
			before.fleurs[id] = (Jeu.monde.fleurs[id] as Dictionary).duplicate(true)
		out.fleurs = f.size()
		ch.put_away(f.map(func(id: String) -> Array: return ["fleurs", id]))
		before["chemins"] = Jeu.monde.chemins.duplicate()
		out.chemins = paths()
		_bare()
	Jeu.monde["avant_menage"] = before
	_settle()
	ch._commit()
	Jeu.inventory_changed.emit()
	return out


func _bare() -> void:
	## L'herbe partout : les chemins peints s'effacent, ceux d'origine passent dessous.
	var te := main.terrain
	var n := main.data.n
	var want := {}
	for k in te._zones.size():
		if te._zones[k] != IslandData.Zone.CHEMIN:
			continue
		for d in 25:                     # et leurs bords, sinon il en reste une trace
			@warning_ignore("integer_division")
			var q := k + (d / 5 - 2) * n + d % 5 - 2
			if q >= 0 and q < te._zones.size() and te._zones[q] in [IslandData.Zone.CHEMIN, IslandData.Zone.HERBE]:
				@warning_ignore("integer_division")
				want["%d,%d" % [q % n, q / n]] = Terrain.ERASER
	_repave(want)


func _repave(want: Dictionary) -> void:
	## Remplace tous les chemins de l'île, en notant les anciens pour pouvoir annuler.
	var now: Dictionary = Jeu.monde.chemins
	for key: String in now.keys():
		if int(want.get(key, -1)) != int(now[key]):
			ch._cur.chemins[key] = int(now[key])
			if not want.has(key):
				main.terrain.set_cell(key, -1)
	for key: String in want:
		if int(now.get(key, -1)) != int(want[key]):
			if not ch._cur.chemins.has(key):
				ch._cur.chemins[key] = -1
			main.terrain.set_cell(key, int(want[key]))
	main.terrain.repaint_all()


func _settle() -> void:
	main.walk.build_aside(true)          # des dizaines de milliers de cases : ici même, l'image se figeait plusieurs secondes
	main.world.refresh_grass(PARTOUT.get_center(), PARTOUT.size.length() * 0.5)
	main.outside.reserved = main.batiments.reserved()
	main.deco.touch()
	main.avent.touch()


# --- revenir en arrière ------------------------------------------------------------------------------------------------------------

static func can_go_back() -> bool:
	return Jeu.monde.has("avant_menage")


func go_back() -> int:
	## Chaque chose retrouve exactement sa place. Ce que l'on a posé entre-temps rejoint la réserve. Rend le nombre d'objets remis.
	if not can_go_back():
		return 0
	var b: Dictionary = Jeu.monde.avant_menage
	ch._begin()
	ch.put_away(things().map(func(id: String) -> Array: return ["poses", id]))
	var n := 0
	# d'abord les meubles, puis ce qui est posé dessus
	var ids: Array = b.get("poses", {}).keys()
	ids.sort_custom(func(p: String, q: String) -> bool: return int(String(b.poses[p].get("s", "")) != "") < int(String(b.poses[q].get("s", "")) != ""))
	for id: String in ids:
		var o: Dictionary = (b.poses[id] as Dictionary).duplicate(true)
		if o.get("s", "") != "" and not main.outside.store.has(o.s) or not _take(o.i):
			continue                     # vendu ou offert depuis
		ch._note("poses", id)
		main.outside.store[id] = o
		main.outside.put(id)
		n += 1
	for k: String in b.get("champs", {}):
		var c: Dictionary = b.champs[k]
		if not main.outside.store.has(k.get_slice(":", 0)) or c.get("c", "") != "" and not _take("graine_" + String(c.c)):
			continue
		ch._cur.champs[k] = (Jeu.monde.champs.get(k, {}) as Dictionary).duplicate(true)
		Jeu.monde.champs[k] = c.duplicate(true)
		main.garden.refresh(k)
	for id: String in b.get("fleurs", {}):
		var f: Dictionary = b.fleurs[id]
		if Jeu.monde.fleurs.has(id) or main.batiments.covers(f.x, f.z) or not _take(Chantier.item_of("fleur", f)):
			continue
		ch._note("fleurs", id)
		Jeu.monde.fleurs[id] = f.duplicate(true)
		main.nature.put("fleur", id)
		n += 1
	if b.has("chemins"):
		_repave(b.chemins)
	Jeu.monde.erase("avant_menage")
	_settle()
	ch._commit()
	Jeu.inventory_changed.emit()
	return n


func _take(item: String) -> bool:
	## Reprend un objet dans la réserve, s'il y est encore.
	if Jeu.creative() and Jeu.malle == null:
		return true
	if Jeu.in_stock(item) <= 0:
		return false
	ch._note_reserve(item)
	Jeu.add_stock(item, -1)
	return true


func keep() -> void:
	## « Garder l'île vide » : on oublie l'ancienne décoration.
	Jeu.monde.erase("avant_menage")
	ch._dirty = true
