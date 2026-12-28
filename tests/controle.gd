extends Node
## Contrôle de toute l'île : rien ne flotte, rien ne se chevauche, rien ne bouche un chemin ou une porte, et l'on peut
## aller à pied jusqu'à chaque chose que l'on peut toucher. Sans image : godot --headless --path . res://tests/controle.tscn
## Options : graines=1,2,3 jours=3 vitrine=1

const CROWN := {"palmier": 1.5}

var main: Main
var bad := 0
var seen := 0


func _ready() -> void:
	Porte.web_off = true                 # un essai ne va jamais frapper au vrai serveur
	Themes.force = "aucun"               # ni dépendre de la date du jour
	var o := {"graines": "1,7,42", "jours": "3", "vitrine": "0"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	Jeu.erase()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.mode != Main.Mode.TITRE or not main.voile.is_open():
		await get_tree().process_frame
	main.panel.queue_free()
	main.panel = null
	for g: String in String(o.graines).split(","):
		Jeu.state = Jeu.new_state()
		Jeu.state.world = Monde.nouveau(int(g))
		if o.vitrine == "1":
			Vitrine.prepare()
		Jeu.state.started = true
		Jeu.state.name = "Mika"
		Jeu.state.look = Avatar.default_look()
		Jeu.state.outils = ["hache", "pioche", "pelle", "arrosoir", "canne", "filet"]
		Jeu.state.day = 2
		Jeu.state.hour = 10.0
		main.mode = Main.Mode.CINEMATIQUE
		await main._enter_play(true)
		await main._frames(4)
		_still(g)
		for d in int(o.jours):
			Clock.advance(24.0)
			await main._frames(4)
			_day("%s jour %d" % [g, d + 1])
	print("[controle] TERMINE vus=%d defauts=%d" % [seen, bad])
	get_tree().quit(1 if bad > 0 else 0)


func say(what: String) -> void:
	bad += 1
	print("[controle] DEFAUT ", what)


func reach(from: Vector2, i: Interactable) -> bool:
	## Peut-on se placer à portée de cette chose, à pied ?
	var p := Vector2(i.pos.x, i.pos.z)
	if i.stand != Vector2.INF:
		var w := main.walk.find_path(from, i.stand)
		return not w.is_empty() and w[-1].distance_to(i.stand) < 0.35
	var pts := main.walk.approach(from, p, i.radius)
	return not pts.is_empty() and pts[-1].distance_to(p) <= i.radius + 0.25


func _still(tag: String) -> void:
	## Ce qui ne change pas d'un jour à l'autre.
	var D := main.world.data
	var w: Dictionary = Jeu.monde
	var things := []                      # [liste, id, x, z, rayon]
	for l: Array in [["arbres", "arbre"], ["buissons", "buisson"], ["rochers", "rocher"], ["fleurs", "fleur"]]:
		for id: String in w[l[0]]:
			var t: Dictionary = w[l[0]][id]
			var p := Vector2(t.x, t.z)
			var name_ := "%s %s %s (%.1f, %.1f)" % [tag, l[1], id, p.x, p.y]
			var r := maxf(0.12, Nature.radius_of(l[1], t))
			seen += 1
			things.append([name_, p, r, l[1], t])
			var h := D.height(p.x, p.y)
			var z := D.zone(p.x, p.y)
			if l[1] != "rocher" and (h < 0.05 or z == IslandData.Zone.EAU):
				say("%s : dans l'eau (%.2f)" % [name_, h])
			if D.slope(p.x, p.y) > 0.9 and l[1] != "rocher":
				say("%s : sur une pente raide (%.2f)" % [name_, D.slope(p.x, p.y)])
			if main.batiments.covers(p.x, p.y, r):
				say("%s : contre un bâtiment" % name_)
			for q: Vector2 in [Vector2.ZERO, Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
				if z != IslandData.Zone.ROCHE and h > 0.1 and D.zone(p.x + q.x * 0.8, p.y + q.y * 0.8) == IslandData.Zone.CHEMIN:
					say("%s : sur un chemin" % name_)
					break
			for k: String in w.batiments:
				# le feuillage dans un mur ou un toit
				if l[1] == "arbre":
					var b: Dictionary = w.batiments[k]
					var hf := Batiments.half_of(b.b)
					var q := (p - Vector2(b.x, b.z)).rotated(deg_to_rad(b.r)).abs() - hf
					var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
					if d < float(CROWN.get(t.t, 1.25)) * float(t.s) - 0.45:
						say("%s : le feuillage entre dans %s (%.2f)" % [name_, k, d])
	for i in things.size():
		for j in range(i + 1, things.size()):
			var a: Array = things[i]
			var b: Array = things[j]
			var d: float = (a[1] as Vector2).distance_to(b[1])
			if d < (float(a[2]) + float(b[2])) * (0.75 if a[3] != "fleur" and b[3] != "fleur" else 0.9):
				say("%s et %s l'un dans l'autre (%.2f)" % [a[0], b[0], d])
	for id: String in w.poses:
		var p: Dictionary = w.poses[id]
		seen += 1
		var why: String = main.outside.check(p.i, p.x, p.z, p.r, id, float(p.get("h", 0.0)))
		if p.has("fixe") and why.begins_with("Laisse le passage") and not main.batiments.reserved().any(func(z: Array) -> bool: return Vector2(p.x, p.z).distance_to(z[0]) < float(z[1]) + 0.9):
			why = ""                         # le banc du belvédère fait partie de l'endroit que l'on garde libre
		if why != "":
			say("%s objet %s %s (%.1f, %.1f) : %s" % [tag, id, p.i, p.x, p.z, why])
	for id: String in w.batiments:
		seen += 1
		var why: String = main.batiments.check(w.batiments[id].b, w.batiments[id].x, w.batiments[id].z, w.batiments[id].r, id)
		var b: Dictionary = w.batiments[id]
		if b.b in Village.A_L_EAU:
			# les deux ports sont bâtis au-dessus de l'eau : c'est leur plancher qui doit être au sec
			if main.walk.height(main.batiments.threshold(id).x, main.batiments.threshold(id).y) < 0.5:
				say("%s bâtiment %s : le seuil est au ras de l'eau" % [tag, id])
		elif why != "" and id not in ["maison", "kiosque"]:      # le plancher du kiosque compte comme un sol : il se gêne lui-même
			say("%s bâtiment %s : %s" % [tag, id, why])
		var t := main.batiments.threshold(id)
		var way := main.walk.find_path(Main.START, t)
		if way.is_empty() or way[-1].distance_to(t) > 0.4:
			say("%s bâtiment %s : porte hors d'atteinte" % [tag, id])
	_day(tag + " jour 0")


func _day(tag: String) -> void:
	## Ce qui se ramasse, se fouille et se touche ce jour-là : tout doit être à portée de pied.
	for i: Interactable in main.inter.all():
		seen += 1
		if not i.enabled or i.kind in ["habitant", "ami"]:
			continue
		if i.pos.y > main.walk.height(i.pos.x, i.pos.z) + 0.9 and i.kind in ["objet", "ramasser", "buisson", "fleur", "rocher"]:
			say("%s %s (%.1f, %.1f) : en l'air de %.2f" % [tag, i.kind, i.pos.x, i.pos.z, i.pos.y - main.walk.height(i.pos.x, i.pos.z)])
		if not reach(Main.START, i):
			say("%s %s %s (%.1f, %.1f) : hors d'atteinte" % [tag, i.kind, i.label, i.pos.x, i.pos.z])
