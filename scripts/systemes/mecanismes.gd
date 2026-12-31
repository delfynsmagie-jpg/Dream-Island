class_name Mecanismes
extends Systeme
## Les boutons : on en pose un, on lui donne une couleur, et tout ce qui porte cette couleur au même endroit lui obéit — lampes, grand
## portail, haie secrète, bibliothèque secrète. Une dalle magique fait pareil, sous nos pieds.

const NOMS := ["Aucun", "Rouge", "Jaune", "Vert", "Bleu", "Violet", "Blanc"]

var _slab := ""                      ## la dalle où l'on se tient
var _look := 0.0


func _here() -> Poses:
	return main.room.poses if main.inside and main.room else main.outside


# --- règles ------------------------------------------------------------------------------------------------------------------------

static func is_button(p: Dictionary) -> bool:
	return Db.items.has(p.i) and (Db.items[p.i].get("action", "") == "bouton" or Db.items[p.i].get("dalle", false))


static func is_door(p: Dictionary) -> bool:
	return Db.items.has(p.i) and Db.items[p.i].has("porte")


static func obeys(p: Dictionary) -> bool:
	## Ce qui peut répondre à un bouton : une porte, ou une lampe.
	return is_door(p) or Db.items.has(p.i) and Db.items[p.i].has("lum") and not is_button(p)


static func active(p: Dictionary) -> bool:
	## Une lampe est allumée tant que l'on n'a rien dit ; une porte est fermée.
	return bool(p.get("off", false)) if is_door(p) else not p.get("off", false)


static func linked(store_: Dictionary, k: int) -> Array:
	return store_.keys().filter(func(id: String) -> bool: return k > 0 and obeys(store_[id]) and Poses.canal(store_[id]) == k)


static func set_active(p: Dictionary, on: bool) -> void:
	if on == is_door(p):
		p["off"] = true
	else:
		p.erase("off")


static func fire(store_: Dictionary, k: int) -> Dictionary:
	## Tout s'allume et s'ouvre ; si quelque chose l'est déjà, tout s'éteint et se ferme. Rend {ids, on}.
	var ids := linked(store_, k)
	var on := not ids.any(func(id: String) -> bool: return active(store_[id]))
	for id: String in ids:
		set_active(store_[id], on)
	return {"ids": ids, "on": on}


# --- à l'écran ---------------------------------------------------------------------------------------------------------------------

func act(i: Interactable) -> bool:
	match i.kind:
		"bouton":
			_press(i.data.de, i.data.pose)
		"porte_auto":
			var p: Poses = i.data.de
			if Jeu.right() < Protocole.Droit.RAMASSER:
				main.hud.toast("Le portail attend son propriétaire", Style.icon("verrou"))
				return true
			set_active(p.store[i.data.pose], not active(p.store[i.data.pose]))
			_changed(p, [i.data.pose])
			Son.play("porte", -4.0)
		"dalle":
			if Jeu.right() >= Protocole.Droit.CONSTRUIRE:
				_choose(i.data.de, i.data.pose, false)
			else:
				return false
		_:
			return false
	return true


func _press(p: Poses, id: String) -> void:
	if not p.store.has(id):
		return
	if Jeu.right() < Protocole.Droit.RAMASSER:
		main.hud.toast("Ce bouton n'obéit qu'à son propriétaire", Style.icon("verrou"))
		return
	p.press(id)
	Son.play("declic", -3.0)
	Settings.vibrate(20)
	var k := Poses.canal(p.store[id])
	var r := fire(p.store, k)
	if (r.ids as Array).is_empty():
		main.hud.toast("Rien ne répond au %s. Donne la même couleur à une lampe ou à un portail." % NOMS[k].to_lower(), Style.icon("bouton"))
		return
	_changed(p, r.ids)
	Jeu.stat("boutons")
	if (r.ids as Array).any(func(x: String) -> bool: return is_door(p.store[x])):
		Son.play("porte", -5.0)
		Jeu.stat("portes_bouton")
	main.goals.check_all()


func _changed(p: Poses, ids: Array) -> void:
	for id: String in ids:
		p.refresh(id)
	main.share.hurry()
	main.refresh_action()
	main.save()


func tick(delta: float) -> void:
	## Les dalles : on marche dessus, elles s'enfoncent ; elles ne recommencent que si l'on en est descendu.
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.08
	var p := _here()
	if p == null or main.player.sitting or main.player.aloft:
		return
	var q := main.player.pos2()
	var on := ""
	for id: String in p.slabs():
		var at := Vector2(p.store[id].x, p.store[id].z) + p.origin
		if q.distance_squared_to(at) < 0.20:
			on = id
			break
	if on != "" and on != _slab:
		_press(p, on)
	_slab = on


func extras(i: Interactable) -> Array:
	if not Jeu.open("boutons") or Jeu.right() < Protocole.Droit.CONSTRUIRE or not i.data.get("de") is Poses:
		return []
	var p: Poses = i.data.de
	if not p.store.has(i.data.get("pose", "")):
		return []
	if i.kind in ["bouton", "porte_auto"] or i.kind == "lampe" and p.store.values().any(is_button):
		return [["canal", "Sa couleur" if i.kind != "lampe" else "Relier", "palette"]]
	return []


func second(i: Interactable, kind: String) -> bool:
	if kind != "canal":
		return false
	_choose(i.data.de, i.data.pose, i.kind == "lampe")
	return true


func _choose(p: Poses, id: String, lamp: bool) -> void:
	var o: Dictionary = p.store[id]
	var c := ChoixPanel.new("À quel bouton répond-elle ?" if lamp else "De quelle couleur ?", "Un bouton commande tout ce qui porte sa couleur, au même endroit : dehors sur l'île, ou dans la même pièce.")
	for k in range(0 if lamp else 1, NOMS.size()):
		var n := linked(p.store, k).size()
		c.options.append([NOMS[k] if k > 0 else "Aucun bouton", "Elle ne s'allume qu'à la main" if k == 0 else ("Rien ne porte encore cette couleur" if n == 0 else "%d chose%s répond%s au %s" % [n, "s" if n > 1 else "", "ent" if n > 1 else "", NOMS[k].to_lower()]), "ampoule" if lamp else "bouton", func() -> void:
			o["b"] = k
			Son.play("ui_valider", -5.0)
			Jeu.set_flag("canal")
			_changed(p, [id])
			main.goals.check_all(), true, Color(Poses.CANAUX[k]).darkened(0.12)])
	main._open_panel(c)
