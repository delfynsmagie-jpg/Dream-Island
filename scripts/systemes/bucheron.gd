class_name Bucheron
extends Systeme
## Abattre un arbre qui a donné tout son bois du jour : il tombe et laisse des bûches, une pousse à replanter
## et une souche où s'asseoir. Rien ne se perd, et l'île peut toujours reverdir.

const BUCHES := 3


func extras(i: Interactable) -> Array:
	if i.kind != "arbre" or not can(i.data.tree) or i.data.get("jeune", false) or main.pickups.wood_left(i.data.tree) > 0:
		return []
	return [["abattre", "Abattre l'arbre", "hache"]]


static func can(id: String) -> bool:
	## Seulement chez soi : chez un ami ou sur une île rêvée, les arbres restent debout.
	return Jeu.has_tool("hache") and Jeu.own() and Jeu.monde.arbres.has(id)


func second(i: Interactable, kind: String) -> bool:
	if kind != "abattre":
		return false
	var id: String = i.data.tree
	var q := Question.new("Abattre cet arbre ?", "Il tombera pour de bon. Tu gardes des bûches, une pousse à replanter où tu veux, et sa souche devient un tabouret.", "Abattre", "Le laisser")
	q.answered.connect(func(ok: bool) -> void:
		if ok:
			fell.call_deferred(id))
	main._open_panel(q)
	return true


func remove(id: String) -> bool:
	## Un ami vient d'abattre cet arbre : il a ramassé les bûches, il reste la souche.
	if not Jeu.monde.arbres.has(id):
		return false
	var left := take(id)
	main.pickups.unhang(id)
	main.nature.take_away("arbre", id)
	main.outside.add(left.souche)
	main.chantier._settle(Rect2(float(left.souche.x) - 0.5, float(left.souche.z) - 0.5, 1.0, 1.0))
	return true


static func take(id: String) -> Dictionary:
	## Retire l'arbre de la partie et rend ce qu'il laisse : objets à ramasser et souche. Ne touche pas à l'affichage.
	var o: Dictionary = Jeu.monde.arbres.get(id, {"t": "pommier", "x": 0.0, "z": 0.0, "r": 0.0})
	Jeu.monde.arbres.erase(id)
	Jeu.monde.pris.bois.erase(id)
	Jeu.monde.pris.fruits.erase(id)
	var loot := []
	for k in BUCHES:
		loot.append("bois")
	loot.append("pousse_" + String(o.t))
	return {"objets": loot, "souche": {"i": "tabouret_souche", "x": float(o.x), "z": float(o.z), "r": fposmod(float(o.r), 360.0)}}


func fell(id: String) -> void:
	if not main.nature.trees.has(id) or not can(id) or main.inside:
		return
	while main.mode != Main.Mode.JEU:
		await get_tree().process_frame
	if main._busy or not main.nature.trees.has(id):
		return
	main._busy = true
	main.player.locked = true
	var t: Node3D = main.nature.trees[id]
	var av := main.player.avatar
	main.player.face_toward(t.global_position)
	av.hold_tool("hache")
	for k in 3:
		av.play_action("hack" if av.has_anim("hack") else "shake")
		await main._wait(0.34)
		main.pickups._shiver(t, main.player.global_position, 1.6 + k * 1.2)
		main.fx.burst("feuille", t.global_position + Vector3(0, 1.9 * t.scale.y, 0), 6)
		Son.play("hache", -4.0, 0.92 + k * 0.06)
		Settings.vibrate(35)
		await main._wait(0.36)
	av.hold_tool("")
	Jeu.wear("hache")
	# la partie change tout de suite : même si l'on quitte pendant la chute, rien ne se perd
	var at := t.global_position
	var hung := main.pickups.cargo(id)
	var guest := Jeu.guest()
	var was: Dictionary = Jeu.monde.arbres[id]
	if guest:
		main.nature.trees.erase(id)      # il tombe ici, et disparaît chez les autres : c'est le même arbre
		if not await main.share.orders.ask("abattre", [id]):
			t.queue_free()
			main.nature.take_away("arbre", id)
			if Jeu.monde.arbres.has(id):
				main.nature.put("arbre", id)
			main._free()
			return
	Jeu.monde.arbres[id] = was           # la nouvelle est peut-être déjà revenue jusqu'ici
	var left := take(id)
	left.objets.append_array(hung)       # ce qui pendait encore aux branches tombe avec lui
	main.pickups.unhang(id)
	main.nature.trees.erase(id)          # l'arbre affiché nous appartient : il lui reste à tomber
	main.nature.take_away("arbre", id)
	if not guest:
		main.outside.add(left.souche)
	main.chantier._settle(Rect2(at.x - 0.5, at.z - 0.5, 1.0, 1.0))
	Jeu.stat("abattus")
	Jeu.gain(2)
	main.share.hurry()                   # les amis présents le voient disparaître aussi
	await _fall(t, at)
	for k: int in left.objets.size():
		main.pickups.let_fall(left.objets[k], at + Vector3(0, 0.7, 0), at, main.player.global_position, k, left.objets.size())
	main._free()
	main.refresh_action()


func _fall(t: Node3D, at: Vector3) -> void:
	## L'arbre bascule du côté opposé au bûcheron, d'abord lentement, puis s'éparpille en feuilles.
	var away := at - main.player.global_position
	away = Vector3(away.x, 0, away.z).normalized()
	if away == Vector3.ZERO:
		away = Vector3.FORWARD
	var axis := Vector3.UP.cross(away).normalized()
	var base := t.global_basis
	var high := 2.2 * t.scale.y
	Son.play("arbre", -3.0, 0.72)
	var tw := create_tween()
	tw.tween_method(func(a: float) -> void: t.global_basis = Basis(axis, a) * base, 0.0, deg_to_rad(84.0), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Son.play("poser", -1.0, 0.55)
		Son.play("arbre", -4.0, 1.1)
		Settings.vibrate(70)
		for k in 4:
			var p := at + away * high * (0.3 + 0.3 * k)
			main.fx.burst("feuille", Vector3(p.x, main.walk.height(p.x, p.z) + 0.4, p.z), 9)
			main.fx.burst("poussiere", Vector3(p.x, main.walk.height(p.x, p.z) + 0.1, p.z), 5))
	tw.tween_method(func(a: float) -> void: t.global_basis = Basis(axis, a) * base, deg_to_rad(84.0), deg_to_rad(80.0), 0.10)
	tw.tween_method(func(a: float) -> void: t.global_basis = Basis(axis, a) * base, deg_to_rad(80.0), deg_to_rad(85.0), 0.12)
	tw.tween_interval(0.25)
	tw.tween_method(func(k: float) -> void: t.global_basis = (Basis(axis, deg_to_rad(85.0)) * base).scaled_local(Vector3.ONE * k), 1.0, 0.03, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await tw.finished
	main.fx.burst("feuille", at + away * high * 0.6 + Vector3(0, 0.4, 0), 12)
	t.queue_free()
