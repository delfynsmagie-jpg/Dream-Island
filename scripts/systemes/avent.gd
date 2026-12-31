class_name Avent
extends Systeme
## Le calendrier de l'Avent. Le premier décembre, une petite maison de bois à vingt-quatre portes attend près de chez soi. On ouvre la porte
## du jour, et toutes celles d'avant : un jour manqué n'est jamais perdu. Elle reste jusqu'au 6 janvier, puis remonte au grenier.
##
## Jeu.state.calendrier.avent = {an, l : portes ouvertes}

## ce qu'il y a derrière chaque porte : [objet, nombre, le mot]. « songes » : des piécettes.
const CADEAUX := [
	["songes", 150, "Cent cinquante piécettes, rangées de la plus petite à la plus petite."], ["pain_epices", 2, "Deux pains d'épices. Il y en avait trois, hier."],
	["bois", 20, "Vingt bûches. Le calendrier a dû se serrer un peu."], ["chocolat_chaud", 2, "Encore chaud. On ne sait pas comment."],
	["bougies", 1, "Des bougies. Quelqu'un a soufflé dessus pour les essayer."], ["songes", 200, "Deux cents piécettes, dans une chaussette. Propre."],
	["pousse_sapin", 2, "Deux pousses de sapin. Dans quelques jours, elles te dépasseront."], ["perle_reve", 1, "Une perle de rêve : de quoi partir en voyage."],
	["coussins", 1, "Une montagne de coussins, pliée en huit."], ["tisane_miel", 3, "Pour les soirs où le vent parle fort."],
	["minerai", 6, "Du minerai. C'est lourd, un petit cadeau."], ["songes", 250, "Deux cent cinquante piécettes, enveloppées une par une. Désolé."],
	["lanterne_papier", 2, "Deux lanternes de papier. Une pour la porte, une pour la nuit."], ["gateau_etoile", 1, "Un gâteau étoilé. Il manque une bougie, mais pas une miette."],
	["poussiere_etoile", 6, "De la poussière d'étoile. Ne fais pas le ménage tout de suite."], ["encre_etoile", 2, "De l'encre étoilée. Elle écrit surtout la nuit."],
	["bonhomme_neige", 1, "Un bonhomme de neige. Il était à l'étroit."], ["songes", 300, "Trois cents piécettes. La porte grinçait, elle grince moins."],
	["borne_etoile", 1, "Une borne-étoile, pour ne plus chercher ses clés."], ["the_fleurs", 3, "Du thé aux fleurs. En hiver, c'est un exploit."],
	["neon_etoile", 1, "Un néon étoile. On voyait la lumière sous la porte depuis trois jours."], ["chocolat_chaud", 3, "Trois chocolats chauds. Invite quelqu'un. Ou pas."],
	["songes", 500, "Cinq cents piécettes. Chut."], ["boule_neige", 1, "Toute l'île, dans une boule. Cherche bien : on te voit, à la fenêtre."],
]
const MARCHE := 0.262                ## d'une porte à l'autre, en largeur
const RANGEE := 0.300                ## et en hauteur
const TAILLE := 1.15

var at := Vector2.INF

var _root: Node3D
var _read: Interactable
var _shape := -1
var _doors: MultiMeshInstance3D
var _holes: MultiMeshInstance3D
var _late := 0.0
var _day := -1


# --- quand ---------------------------------------------------------------------------------------------------------------------------------

static func open_(d := {}) -> bool:
	## Tout le mois de décembre, et jusqu'au 6 janvier pour finir d'ouvrir.
	var t: Dictionary = d if not d.is_empty() else Clock.date(Clock.civil())
	return int(t.month) == 12 or int(t.month) == 1 and int(t.day) <= 6


static func doors(d := {}) -> int:
	## Combien de portes peut-on ouvrir ce jour-là ?
	var t: Dictionary = d if not d.is_empty() else Clock.date(Clock.civil())
	if not open_(t):
		return 0
	return mini(24, int(t.day)) if int(t.month) == 12 else 24


static func book() -> Dictionary:
	## Les portes de cet hiver. Un nouveau calendrier a toutes ses portes fermées.
	var t := Clock.date(Clock.civil())
	var y := int(t.year) - (1 if int(t.month) == 1 else 0)
	var b: Dictionary = Jeu.state.calendrier.get_or_add("avent", {"an": y, "l": []})
	if int(b.an) != y:
		b.an = y
		b.l = []
	return b


static func opened(k: int) -> bool:
	return (book().l as Array).any(func(x: Variant) -> bool: return int(x) == k)


static func left() -> int:
	## Portes que l'on peut ouvrir tout de suite.
	return range(1, doors() + 1).filter(func(k: int) -> bool: return not opened(k)).size() if open_() else 0


func here() -> bool:
	return open_() and Jeu.own() and not Jeu.dream() and not Jeu.creative() and not Vitrine.here() and Jeu.flag("rencontre_aubin")


# --- la petite maison ------------------------------------------------------------------------------------------------------------------------

func clear() -> void:
	_forget()


func world_ready() -> void:
	_build()
	_tell()


func touch() -> void:
	## Le chantier vient de se fermer : la petite maison se range, si l'on a bâti sur sa place.
	if _root:
		_late = 1.0


func _forget() -> void:
	if _read:
		main.inter.remove(_read)
	_read = null
	if _shape >= 0:
		main.walk.soft.erase(_shape)
		main.walk.remove_shape(_shape)
	_shape = -1
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	at = Vector2.INF


func _build() -> void:
	_forget()
	_day = Clock.civil()
	if not here():
		return
	var from := main.batiments.threshold("maison")
	if from == Vector2.INF:
		from = Main.START
	at = main.deco._site(from, 1.15, 2.7)
	if at == Vector2.INF:
		at = main.deco._site(from, 1.15)
	if at == Vector2.INF:
		return                           # une île pleine à craquer : on le retrouve dans le téléphone, page Événements
	var look := (from - at).normalized()
	var yaw := atan2(look.x, look.y)
	_root = Node3D.new()
	_root.name = "Avent"
	main.world.add_child(_root)
	_root.position = main.world.ground_pos(at.x, at.y)
	_root.rotation.y = yaw
	_root.scale = Vector3.ONE * TAILLE
	var mat := Decorations.paint("noel")
	var h := MeshInstance3D.new()
	h.mesh = Decorations.model("calendrier_avent")
	h.material_override = mat
	h.layers = 1 | 2
	h.visibility_range_end = 80.0
	_root.add_child(h)
	_doors = _many("porte_avent", mat)
	_holes = _many("case_avent", mat)
	_shape = main.walk.add_box(at.x, at.y, 1.02, 0.30, yaw)
	main.walk.soft[_shape] = true
	main.walk.rebuild_area(at, 2.2)
	_read = main.inter.add(Interactable.make("avent", _root.position + Vector3(look.x, 0.9 / TAILLE, look.y) * TAILLE * Vector3(0.35, 1, 0.35), 2.1, "Le calendrier de l'Avent", "calendrier", {}, 3))
	refresh()


func _many(n: String, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Decorations.model(n)
	mm.instance_count = 24
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_end = 50.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)
	return mi


func refresh() -> void:
	## Chaque porte à sa place, ouverte ou fermée. Les numéros se suivent de gauche à droite.
	if not is_instance_valid(_root):
		return
	var l: Array = Decorations.PAPIERS.noel
	for k in 24:
		var p := Vector3((k % 6 - 3) * MARCHE + (MARCHE - 0.235) * 0.5, 1.50 - (k / 6 + 1) * RANGEE + 0.02, 0.131)
		var open := opened(k + 1)
		var c: Array = l[(k * 5 + k / 6) % l.size()]
		var tint := Color(c[0])
		_doors.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, deg_to_rad(-118.0 if open else 0.0)), p))
		_doors.multimesh.set_instance_color(k, Color.WHITE)
		_doors.multimesh.set_instance_custom_data(k, Color(tint.r, tint.g, tint.b, float(c[1])))
		_holes.multimesh.set_instance_transform(k, Transform3D(Basis() if open else Basis().scaled(Vector3.ONE * 0.001), p))
		_holes.multimesh.set_instance_color(k, Color.WHITE)
		_holes.multimesh.set_instance_custom_data(k, Color(1, 1, 1, 0))


func tick(delta: float) -> void:
	if _late > 0.0 and not main.chantier.active:
		_late -= delta
		if _late <= 0.0:
			_build()
	if _day != Clock.civil() and not main.inside and main.mode == Main.Mode.JEU:
		_build()                         # le calendrier arrive, ou repart, sans qu'on ait à relancer le jeu
		_tell()


func _tell() -> void:
	## Une lettre, le premier jour où il est là.
	if not here() or int(book().get("dit", 0)) == int(book().an):
		return
	book()["dit"] = int(book().an)
	Courrier.deliver("ile", "Vingt-quatre petites portes", Courrier.fill("{nom},\n\nOn a posé quelque chose tout près de ta porte. C'est une maison, mais une petite : elle a vingt-quatre portes, et personne n'habite dedans. On a vérifié. Enfin, on a frappé.\n\nTu peux ouvrir la porte du jour, et toutes celles d'avant. Rien ne presse : si tu en manques une, elle t'attend, jusqu'au 6 janvier.\n\nToute l'île "))
	main.news.push("Le calendrier de l'Avent est arrivé", Style.icon("calendrier"), [[null, "Une petite maison de bois t'attend, tout près de chez toi"], [Style.icon("cadeau"), "Vingt-quatre portes, vingt-quatre surprises, jusqu'au 6 janvier"]], Color("#e0453f"), 7.0)


func act(i: Interactable) -> bool:
	if i.kind != "avent":
		return false
	open_panel()
	return true


func open_panel() -> void:
	var p := AventPanel.new()
	p.asked.connect(func(k: int) -> void: p.show_gift(k, take(k)))
	main._open_panel(p)


func take(k: int) -> bool:
	## Ouvre une porte. Rend faux si ce n'est pas encore son jour, ou si elle est déjà ouverte.
	if k < 1 or k > doors() or opened(k):
		return false
	book().l.append(k)
	var g: Array = CADEAUX[k - 1]
	if g[0] == "songes":
		Jeu.earn(int(g[1]))
	elif Db.items[g[0]].type in Jeu.TO_RESERVE or not Jeu.add_item(g[0], int(g[1]), true):
		Jeu.add_stock(g[0], int(g[1]))
	Jeu.stat("portes_avent")
	Son.play("cadeau" if k == 24 else "porte", -4.0)
	refresh()
	main.save()
	return true
