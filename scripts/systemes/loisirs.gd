class_name Loisirs
extends Systeme
## Centre de loisirs, salle des fêtes, bibliothèque et kiosque : de quoi s'amuser sans rien devoir.

const PAID := 5                      ## parties récompensées par jour ; ensuite on joue pour le plaisir
const PARTY := {"fleurs": 260, "musique": 260, "lanternes": 320, "recoltes": 300, "neige": 340}

var _concert := false


static func pay(songes: int) -> Array:
	## Récompense d'une partie : les cinq premières de la journée rapportent des songes.
	var r: Dictionary = Jeu.state.records
	if int(r.get("jeux_jour", -1)) != Clock.day:
		r["jeux_jour"] = Clock.day
		r["jeux_n"] = 0
	r["jeux_n"] = int(r.jeux_n) + 1
	if int(r.jeux_n) > PAID or songes <= 0:
		return [[Style.icon("note"), "Pour le plaisir"]]
	Jeu.earn(songes)
	Jeu.gain(6)
	return [[Style.icon("songe"), "%d songes" % songes]]


func menu(who: String) -> Array:
	match who:
		"samare":
			return [{"t": "On joue ?", "vers": "action:jouer"}] if Habitants.state(who) == "installe" else []
		"clapotine":
			return [{"t": "Organiser une fête", "vers": "action:organiser"}] if Habitants.state(who) == "installe" else []
	return []


func dialogue(n: String) -> bool:
	match n:
		"jouer":
			main.dialogue_panel(_choices(), "Belle partie ! Pense à t'étirer.")
			return true
		"organiser":
			main.dialogue_panel(_party(), "J'ai déjà des confettis dans les poches !")
			return true
	return false


func act(i: Interactable) -> bool:
	match i.kind:
		"jeu", "borne":
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(_choices())
		"fete":
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(_party())
		"lire":
			Son.play("ui_ouvrir", -5.0)
			main._open_panel(LivresPanel.new())
		_:
			return false
	return true


func _choices() -> ChoixPanel:
	var p := ChoixPanel.new("Centre de loisirs", "Cinq parties récompensées par jour, puis on joue pour le plaisir.")
	p.leaves = true
	var r: Dictionary = Jeu.state.records
	p.options = [
		["Course aux étoiles", "Du belvédère au ponton, dix-sept anneaux." + (" Record : %s." % Course.text_time(float(r.course)) if r.has("course") else ""), "chrono", func() -> void: _launch("course")],
		["Pluie d'étoiles", "Glisse le panier, évite les nuages gris." + (" Record : %d." % int(r.pluie) if r.has("pluie") else ""), "etoile", func() -> void: _launch("pluie")],
		["Les paires de l'île", "Retrouve les images jumelles." + (" Record : %d coups." % int(r.paires) if r.has("paires") else ""), "carte", func() -> void: _launch("paires")],
	]
	return p


func _launch(kind: String) -> void:
	## Le choix referme sa fenêtre ; le jeu s'ouvre ensuite.
	await main._wait(0.25)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null:
		await main.get_tree().process_frame
	match kind:
		"course":
			main.race.start()
		"pluie":
			main._open_panel(PluiePanel.new())
		"paires":
			main._open_panel(PairesPanel.new())


func _party() -> ChoixPanel:
	var p := ChoixPanel.new("Organiser une fête", "Ce soir ou tout de suite, les habitants rappliquent sur la place. La fête dure trois heures de jeu.")
	for id: String in PARTY:
		var e: Dictionary = Db.evenements[id]
		p.options.append([e.nom, "%d songes. %s" % [PARTY[id], e.desc.get_slice(".", 0) + "."], Evenements.ICONS.get(e.icone, e.icone), func() -> void: _throw(id)])
	return p


func _throw(id: String) -> void:
	if not main.events.here.is_empty():
		main.hud.toast("Il y a déjà une fête en ce moment", Style.icon("note"))
		return
	if not Jeu.spend(PARTY[id]):
		Son.play("refus", -6.0)
		main.hud.toast("Il te manque des songes pour les lampions", Style.icon("songe"))
		return
	Jeu.stat("fetes_privees")
	main.events.private_party(id)


# --- kiosque : concert du soir ------------------------------------------------------------------------------------

func tick(_delta: float) -> void:
	var on: bool = Clock.is_between(17.0, 19.0) and main.batiments.opened("kiosque") and not main.inside
	if on:
		on = main.batiments.threshold("kiosque").distance_to(main.player.pos2()) < 16.0
	if on != _concert:
		_concert = on
		if Son.chosen == "" or Son.chosen == "musique_titre":
			Son.choose("musique_titre" if on else "")
		if on:
			main.hud.toast("Concert au kiosque : assieds-toi, c'est gratuit", Style.icon("note"))
		else:
			main._update_ambience(true)
