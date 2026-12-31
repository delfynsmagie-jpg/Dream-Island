class_name Cabane
extends Systeme
## La cabane dans les arbres : une petite pièce à meubler, tout en haut d'une échelle, et une balançoire dessous. On touche l'écran au bon
## moment pour aller plus haut ; on bouge pour descendre. Et les bornes de la salle de jeux, chez soi.

const LONG := 1.98                   ## de la branche au siège
const FORT := 1.02                   ## plus haut, la corde se détendrait

var _on := false
var _a := 0.0                        ## angle, et sa vitesse
var _w := 0.0
var _r := {}
var _look := 0.0
var _creak := 0.0
var _best := 0.0


static func built() -> bool:
	return Jeu.monde.batiments.values().any(func(o: Dictionary) -> bool: return o.b == "cabane" and not o.has("pret"))


func _swing() -> Node3D:
	return _r.get("mobiles", {}).get("balancoire") if not _r.is_empty() and is_instance_valid(_r.get("node")) else null


func clear() -> void:
	_off()
	_r = {}


func act(i: Interactable) -> bool:
	match i.kind:
		"balancelle":
			_up(i)
		"borne_jeu":
			Son.play("ui_ouvrir", -6.0)
			var id: String = Db.items.get(i.data.de.store.get(i.data.pose, {}).get("i", ""), {}).get("jeu", "casse")
			main.duel.ask("arcade", func() -> void: main._open_panel(BornePanel.create(id)), id)
		_:
			return false
	return true


func play_together(id: String) -> void:
	## La même borne que mes amis : chacun son écran, et l'on compare à la fin.
	if BornePanel.JEUX.has(id) and main.panel == null:
		var p := BornePanel.create(id)
		p.duel = main.duel
		main._open_panel(p)


func _up(i: Interactable) -> void:
	_r = main.batiments.ready_node("cabane")
	var s := _swing()
	if s == null or _on:
		return
	var face := Vector2(sin(_r.yaw), cos(_r.yaw))
	main._sit(Interactable.make("assise", i.pos, 1.0, "", "assis", {"at": Vector2(s.global_position.x, s.global_position.z), "y": s.global_position.y - LONG, "face": face}))
	if not main.player.sitting:
		return
	_on = true
	_a = 0.0
	_w = 0.9
	_best = 0.0
	main.player.avatar.set_expression("content", 4.0)
	main.hud.toast("Touche l'écran quand tu passes en bas : tu iras plus haut", Style.icon("joie"))


func _off() -> void:
	if not _on:
		return
	_on = false
	if main.player and main.player.avatar:
		main.player.avatar.rotation.x = 0.0


func world_tap(_screen: Vector2, _ground: Vector3) -> bool:
	## Une poussée au bon moment : dans le sens où l'on va, et près du bas.
	if not _on:
		return false
	if absf(_a) < 0.45:
		_w += 0.62 * (signf(_w) if _w != 0.0 else 1.0)
		Son.play("elan", -16.0, 1.2)
	else:
		_w *= 0.86
	return true


func tick(delta: float) -> void:
	var s := _swing()
	if s == null:
		if _on:
			_off()
		_look -= delta
		if _look <= 0.0 and not main.inside:
			_look = 1.0
			_r = main.batiments.ready_node("cabane")
		return
	if _on and not main.player.sitting:
		_off()
	if not _on and absf(_a) < 0.004 and absf(_w) < 0.01:
		return
	_w += -9.8 / LONG * sin(_a) * delta
	_w *= exp(-delta * (0.10 if _on else 0.55))
	_a = clampf(_a + _w * delta, -FORT, FORT)
	if absf(_a) >= FORT:
		_w *= -0.2
	s.rotation.x = _a
	if not _on:
		return
	var low := s.global_transform * Vector3(0, -LONG, 0)
	main.player.global_position = low
	main.player.avatar.rotation.x = _a
	_creak -= delta
	if absf(_a) > 0.18 and absf(_w) < 0.12 and _creak <= 0.0:
		_creak = 0.7
		Son.play("roule", -24.0, 0.7)
		if absf(_a) > 0.8:
			main.player.avatar.set_expression("rieur", 1.6)
			main.fx.burst("petale", low + Vector3(0, 0.6, 0), 3)
	if absf(_a) > _best:
		if _best < 0.85 and absf(_a) >= 0.85:
			Jeu.stat("balancoires")
			Son.play("coeur", -6.0)
			main.hud.toast("On voit le port, d'ici !", Style.icon("joie"))
		_best = absf(_a)
