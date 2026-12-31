class_name SousMarin
extends JeuIle
## La visite des abysses en sous-marin, chez Nérée. On ne le fabrique pas : on y monte, seul, avec un habitant, ou à deux avec un ami.
## Le sous-marin avance tout doucement ; on le guide, on éteint ou on allume le phare, et l'on photographie ce qui passe.
## À deux, l'un conduit et l'autre tient l'appareil photo.
##
## Jeu.state.fosse = {vus: {espèce: étoiles}, n: visites, sans: [visites sans la bête rare, par fosse], dons: [fosses déjà récompensées]}

const PRIX := 60                     ## le billet
const FIN := 186.0
const PELLICULE := 14
## espèce -> [nom, ce que l'on en dit, où la trouver]
const ESPECES := {
	"nautile": ["Le nautile", "Il a la même coquille depuis cinq cents millions d'années. Il trouve qu'elle lui va encore très bien.", "Au Balcon, près des coraux"],
	"raie_lune": ["La raie lune", "Sa cape fait cinq mètres. Elle salue toujours en passant, c'est une question d'éducation.", "Au Balcon, au-dessus de l'arche"],
	"tortue_luth": ["La tortue luth", "Elle descend à mille mètres pour déjeuner. Elle remonte pour le café.", "Au Balcon, elle nage à côté de toi"],
	"meduse_reine": ["La méduse reine", "Personne ne l'a élue. La couronne est d'origine.", "Au Balcon, là où l'eau devient violette"],
	"lune_geante": ["Le poisson-lune géant", "Rond comme une assiette, lourd comme une voiture, et toujours l'air surpris.", "Au Balcon, tout au bout. Il ne vient pas chaque fois"],
	"crabe_geant": ["Le crabe-araignée géant", "Quatre mètres de pattes. Il met une demi-heure à faire ses lacets.", "Au Cimetière, au pied d'un bateau"],
	"pieuvre_dumbo": ["La pieuvre aux grandes oreilles", "Ce ne sont pas des oreilles. Elle s'en sert quand même pour écouter.", "Au Cimetière, au milieu du varech"],
	"baudroie": ["La baudroie", "Elle lit le soir, à la lumière de sa canne. N'allume pas : elle perd sa page.", "Au Cimetière, phare éteint"],
	"requin_baleine": ["Le requin-baleine", "Le plus grand poisson du monde ne mange que de la soupe.", "Au Cimetière, il passe au-dessus de toi"],
	"coelacanthe": ["Le cœlacanthe", "On le croyait disparu depuis soixante-six millions d'années. Personne ne l'avait prévenu.", "Au Cimetière, dans la dernière épave. Il ne se montre pas chaque fois"],
	"lanternes_nuee": ["Les poissons-lanternes", "Ils sont quarante-six, et ils n'ont qu'une seule facture d'électricité.", "À la Plaine noire, phare éteint"],
	"regalec_geant": ["Le régalec", "Un ruban de onze mètres. C'est lui, les serpents de mer.", "À la Plaine noire, près des cheminées"],
	"calmar_geant": ["Le calmar géant", "Ses yeux sont grands comme des assiettes. Il voulait juste voir qui passait.", "À la Plaine noire. Il s'approchera"],
	"cachalot": ["Le cachalot", "Il retient son souffle une heure et demie, et il chante quand même.", "À la Plaine noire, il passe à droite"],
	"sourire": ["Le grand sourire", "Dans le noir : deux yeux immenses. Allumé : un poisson gros comme un melon, très fier de sa pancarte.", "À la Plaine noire, phare éteint. Pas chaque fois"],
}
const RARES := ["lune_geante", "coelacanthe", "sourire"]
const DONS := ["hublot_mural", "maquette_sousmarin", "lampe_calmar"]
const MOTS := ["Tu as vu ? Tu as VU ?", "Je touche à rien. Promis.", "Il y a un bouton rouge. Il sert à quoi, le bouton rouge ?", "On dirait le ciel, mais mouillé.",
	"Chut. Ça dort, en bas.", "Je voulais être poisson, quand j'étais petit.", "Si on remonte, on dira que c'était encore plus grand."]

var route := 0
var guest := ""                      ## l'habitant assis à côté de nous
var mate := 0                        ## l'ami assis à côté de nous, 0 s'il n'y en a pas
var pilot := true                    ## à deux : celui qui conduit
var place_: LieuFosse
var there: Array = []                ## les bêtes de sortie aujourd'hui
var d := 0.0                         ## mètres parcourus
var off := Vector2.ZERO              ## écart au milieu du couloir : côté, hauteur
var lamp := true
var film := PELLICULE
var shots := {}                      ## espèce -> étoiles de la plus belle photo de cette visite
var fresh: Array = []                ## espèces jamais vues avant
var target := ""                     ## la bête dans le viseur
var quality := 0.0

var sub: Node3D
var robot := Callable()              ## pour les essais : () -> Vector2 (le manche)
var _dome: MeshInstance3D
var _prop: MeshInstance3D
var _beam: SpotLight3D
var _cone: MeshInstance3D
var _cone_mat: ShaderMaterial
var _speed := 0.0
var _vel := Vector2.ZERO
var _power := 1.0
var _flash := 0.0
var _wait := 0.0
var _eye := Vector3.INF
var _look := Vector3.INF
var _ring := {"c": Vector2.ZERO, "r": 60.0, "a": 0.0}
var _say := 9.0
var _bump := 0.0
var _card: CarteDemande
var _asked := {}                     ## ce que l'on a proposé à un ami : {a, r, t}
var _seen_mate := 0.0
var _folk: Array[Node3D] = []
var _hidden: Ami
var _call := 0.0


static func open_() -> bool:
	return Jeu.open("sous_marin")


static func book() -> Dictionary:
	return Jeu.state.get_or_add("fosse", {"vus": {}, "n": 0, "sans": [0, 0, 0], "dons": []})


static func seen() -> int:
	return (book().vus as Dictionary).size()


static func unlocked(r: int) -> bool:
	## La deuxième fosse s'ouvre avec trois photos, la troisième avec sept.
	return r == 0 or Jeu.creative() or seen() >= [0, 3, 7][r]


static func of_route(r: int) -> Array:
	return LieuFosse.LA[r].map(func(q: Array) -> String: return q[0])


static func done(r: int) -> int:
	return of_route(r).filter(func(e: String) -> bool: return book().vus.has(e)).size()


# --- chez Nérée -------------------------------------------------------------------------------------------------------------------------

func menu(who: String) -> Array:
	if who != "neree" or Jeu.in_town() or not open_():
		return []
	return [{"t": "Visiter les abysses en sous-marin", "vers": "action:fosse"}]


func dialogue(n: String) -> bool:
	if n != "fosse":
		return false
	main.dialogue_panel(_panel(), "Il est jaune, il est rond, et il fait « blop ». Que demande le peuple ?")
	return true


func _panel() -> ChoixPanel:
	var p := ChoixPanel.new("La visite en sous-marin", "Guide-le, éteins ou allume le phare, et photographie ce qui passe. Rien n'est dangereux, tout est immense.", Vector2(1080, 640))
	p.leaves = true
	var ticket := 0 if int(book().n) == 0 else PRIX
	for r in 3:
		var ok := unlocked(r)
		var rich: bool = ticket <= int(Jeu.state.songes) or Jeu.creative()
		var text := "À %d mètres. %d bêtes photographiées sur 5" % [LieuFosse.FONDS[r], done(r)]
		if not ok:
			text = "S'ouvre avec %d photos de bêtes différentes (tu en as %d)" % [[0, 3, 7][r], seen()]
		elif not rich:
			text = "Il faut %d piécettes pour le billet" % ticket
		p.options.append([LieuFosse.FOSSES[r], text + ("" if not ok or not rich else ("  ·  première visite offerte" if ticket == 0 else "  ·  %d piécettes" % ticket)), "sousmarin" if ok else "verrou",
			func() -> void: _with_whom(r), ok and rich, [Style.CIEL, Style.MENTHE, Style.LAVANDE][r]])
	p.options.append(["Mon carnet des abysses", "%d bêtes sur 15" % seen(), "livre", func() -> void: _open_book(), true, Style.SOLEIL])
	return p


func _open_book() -> void:
	await main._wait(0.25)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null or main._busy:
		await main.get_tree().process_frame
	main._open_panel(CarnetFossePanel.new())


func _company() -> Array:
	## Avec qui partir : les amis qui sont sur la même île, puis les habitants que l'on connaît le mieux.
	var out: Array = []
	if main.share.role != "":
		for id: int in main.pair.here():
			out.append(["ami", id, main.share.friends[id].nom])
	var l := Residents.settled().filter(func(w: String) -> bool: return main.folk.all.has(w) and Habitants.state(w) == "installe")
	l.sort_custom(func(a: String, b: String) -> bool: return int(Jeu.state.friends.get(a, 0)) > int(Jeu.state.friends.get(b, 0)))
	for w: String in l.slice(0, 3):
		out.append(["voisin", w, Db.habitants[w].nom])
	return out


func _with_whom(r: int) -> void:
	await main._wait(0.25)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null or main._busy:
		await main.get_tree().process_frame
	var l := _company()
	if l.is_empty():
		start(r)
		return
	var p := ChoixPanel.new("Qui monte avec toi ?", "Il y a deux sièges. À deux joueurs, tu conduis et ton ami prend les photos.")
	p.options.append(["Partir seul", "Tu conduis et tu photographies", "sousmarin", func() -> void: start(r), true, Style.CIEL])
	for q: Array in l:
		if q[0] == "ami":
			p.options.append([q[2], "Ton ami tient l'appareil photo", "amis", func() -> void: _invite(int(q[1]), r), true, Style.LAVANDE])
		else:
			p.options.append([q[2], "Un habitant ravi de s'asseoir", Portraits.of(q[1]) if main.share.role == "" or main.share.hosting() else "amis", func() -> void: start(r, q[1]), true, Style.MENTHE])
	main._open_panel(p)


# --- à deux -----------------------------------------------------------------------------------------------------------------------------

func _invite(id: int, r: int) -> void:
	_asked = {"a": id, "r": r, "t": Time.get_ticks_msec()}
	main.share.one_word({"j": "fosse", "a": id, "k": "viens", "r": r})
	main.hud.toast("On demande à %s" % main.share.friends[id].nom, Style.icon("amis"))


func hears(from: int, w: Dictionary) -> void:
	## Ce que l'autre téléphone nous dit.
	if not main.share.friends.has(from):
		return
	var nom: String = main.share.friends[from].nom
	if w.has("oui"):
		if int(_asked.get("a", 0)) != from or Time.get_ticks_msec() - int(_asked.get("t", 0)) > 60000:
			return
		var r: int = _asked.r
		_asked = {}
		if not Protocole.yes(w.oui):
			main.hud.toast("%s est occupé" % nom if Protocole.yes(w.get("occupe", false)) else "%s préfère plus tard" % nom, Style.icon("amis"))
			return
		if playing != "" or main._busy or main.mode != Main.Mode.JEU or main.panel != null:
			main.share.one_word({"j": "fosse", "a": from, "k": "stop"})
			return
		var rare := _rare_comes(r)
		main.share.one_word({"j": "fosse", "a": from, "k": "part", "r": r, "x": rare})
		start(r, "", from, true, rare)
		return
	match Protocole.text(w.get("k"), 6):
		"viens":
			if is_instance_valid(_card) or playing != "" or main.mode != Main.Mode.JEU or main._busy or main.at_play():
				main.share.one_word({"j": "fosse", "a": from, "oui": false, "occupe": true})
				return
			_card = CarteDemande.new("%s t'invite dans son sous-marin" % nom, "Une visite des abysses. Tu prends les photos !", "sousmarin", "Je monte", "Plus tard")
			_card.answered.connect(func(yes: bool) -> void:
				if is_instance_valid(_card):
					_card.queue_free()
				_card = null
				main.share.one_word({"j": "fosse", "a": from, "oui": yes})
				if yes:
					_asked = {"p": from, "t": Time.get_ticks_msec()})
			main.layer.add_child(_card)
			main.layer.move_child(_card, main.hud.get_index() + 1)
			Son.play("visite", -6.0)
		"part":
			if int(_asked.get("p", 0)) == from and Time.get_ticks_msec() - int(_asked.t) < 60000:
				_asked = {}
				start(Protocole.num(w.get("r"), 0, 2), "", from, false, Protocole.yes(w.get("x", false)))
		"stop":
			if mate == from and playing != "":
				_alone(nom)
			elif int(_asked.get("p", 0)) == from:
				_asked = {}
		"phare":
			if mate == from and not pilot:
				_set_lamp(Protocole.yes(w.get("on", true)))
		"photo":
			if mate == from and pilot and playing != "":
				var e := Protocole.text(w.get("e"), 20)
				if e in there:
					_keep(e, Protocole.num(w.get("n"), 1, 3))
				else:
					_flash = 1.0
		"fin":
			if mate == from and playing != "" and running and not pilot:
				finish("Retour à la surface !")


func _alone(nom: String) -> void:
	## L'autre est remonté : on continue sans lui.
	mate = 0
	if is_instance_valid(_hidden):
		_hidden.visible = true
	_hidden = null
	if is_instance_valid(ui):
		ui.big("%s est remonté" % nom, Color("#ffe08a"), 1.4)
	if not pilot:
		pilot = true
		_keys()


static func _rare_comes(r: int) -> bool:
	## La bête rare vient une fois sur trois ; et toujours, si l'on revient pour la troisième fois sans l'avoir vue.
	return int(book().sans[r]) >= 2 or randf() < 0.34


# --- la visite --------------------------------------------------------------------------------------------------------------------------

func start(r: int, who := "", friend := 0, driving := true, rare := -1) -> void:
	await main._wait(0.2)
	while main.mode == Main.Mode.DIALOGUE or main.panel != null or main._busy:
		await main.get_tree().process_frame
	if playing != "" or not driving and not main.share.friends.has(friend):
		return
	if main.inside:
		await main._go_out("")
	if main.inside:
		return
	var b := book()
	if driving and int(b.n) > 0 and not Jeu.creative():
		if int(Jeu.state.songes) < PRIX:
			main.hud.toast("Il faut %d piécettes pour le billet" % PRIX, Style.icon("songe"))
			return
		Jeu.spend(PRIX)
	route = r
	guest = who
	mate = friend
	pilot = driving
	LieuFosse.route = r
	there = of_route(r)
	var comes: bool = rare == 1 if rare >= 0 else _rare_comes(r)
	if not comes:
		there = there.filter(func(e: String) -> bool: return e not in RARES)
	await main._go_in("fosse")
	if not main.inside or not main.room is LieuFosse:
		return
	place_ = main.room
	place_.only(there)
	limit = 0.0
	await play("fosse")


func _title() -> String:
	return LieuFosse.FOSSES[route]


func _cry() -> String:
	return "On plonge !"


func _music() -> String:
	return "musique_abysses" if ResourceLoader.exists("res://assets/audio/musique_abysses.ogg") else ""


func _stage() -> void:
	d = 0.0
	off = Vector2.ZERO
	film = PELLICULE
	shots.clear()
	fresh.clear()
	target = ""
	lamp = true
	_power = 1.0
	_speed = 0.0
	_vel = Vector2.ZERO
	_eye = Vector3.INF
	_look = Vector3.INF
	_say = 9.0
	_seen_mate = 0.0
	_build()
	ui.icon = "camera"
	ui.paint = _paint
	_keys()
	if not ui.pad.hit.is_connected(_hit):
		ui.pad.hit.connect(_hit)
	main.player.visible = false
	main.cam.pilot = _camera
	_pose(0.0)
	Son.play("bulle", -4.0, 0.6)


func _keys() -> void:
	ui.pad.keys.clear()
	ui.pad.stick_off = not pilot
	ui.pad.tip = "Glisse pour le guider"
	if mate == 0 or not pilot:
		ui.pad.add_key("photo", "camera", Style.CORAIL, 92, Vector2(134, 134), "Photo")
	if pilot:
		ui.pad.add_key("phare", "ampoule", Style.SOLEIL, 58, Vector2(292, 104) if mate == 0 else Vector2(134, 134), "Phare")


func _build() -> void:
	## Le sous-marin, ses deux passagers, son phare.
	sub = Node3D.new()
	place_.add_child(sub)
	var body := Node3D.new()
	body.rotation.y = PI * 0.5           # le modèle regarde vers +X ; on part vers -Z
	sub.add_child(body)
	var m := LieuSpecial.neon()
	for n: String in ["sousmarin", "sousmarin_helice", "sousmarin_dome"]:
		var mi := MeshInstance3D.new()
		mi.mesh = Modeles.mesh("fosse", n)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
		if n == "sousmarin_helice":
			mi.position = Vector3(-2.24, 0.10, 0)
			_prop = mi
		elif n == "sousmarin_dome":
			mi.position = Vector3(0.22, 0.52, 0)
			var g := ShaderMaterial.new()
			g.shader = preload("res://shaders/dome_verre.gdshader")
			mi.material_override = g
			_dome = mi
	_folk.clear()
	_sit(_me(), -0.33 if pilot else 0.33)
	if mate != 0:
		var a: Ami = main.share.friends.get(mate, {}).get("noeud")
		if a:
			var v := Avatar.new()
			v.look = a.avatar.look.duplicate(true)
			_sit(v, 0.33 if pilot else -0.33)
	elif guest != "":
		var h := HabitantRig.new()
		place_.add_child(h)
		h.build(Db.habitants[guest])
		h.dress("")
		place_.remove_child(h)
		_sit(h, 0.33)
	_beam = SpotLight3D.new()
	_beam.light_color = Color("#fff0c8")
	_beam.light_energy = 5.0
	_beam.spot_range = 30.0
	_beam.spot_angle = 27.0
	_beam.spot_attenuation = 0.8
	_beam.spot_angle_attenuation = 0.9
	_beam.position = Vector3(0, 0.30, -1.5)
	sub.add_child(_beam)
	_cone = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.24
	c.bottom_radius = 3.6
	c.height = 11.0
	c.radial_segments = 28
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	_cone.mesh = c
	_cone.rotation.x = PI * 0.5
	_cone.position = Vector3(0, 0.30, -7.0)
	_cone_mat = ShaderMaterial.new()
	_cone_mat.shader = preload("res://shaders/faisceau.gdshader")
	_cone_mat.set_shader_parameter("teinte", Color("#ffe9b0"))
	_cone_mat.set_shader_parameter("force", 0.75)
	_cone.material_override = _cone_mat
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sub.add_child(_cone)


func _me() -> Avatar:
	var v := Avatar.new()
	v.look = (main.player.avatar.look as Dictionary).duplicate(true)
	return v


func _sit(who: Node3D, side: float) -> void:
	sub.add_child(who)
	# un siège regarde vers l'avant : -Z ; le côté du modèle (+Z) est à droite quand on regarde l'avant
	who.position = Vector3(side, 0.05, -0.02)
	who.rotation.y = PI
	if who is Avatar:
		(who as Avatar).play_loop("sit", 0.0)
	elif who is HabitantRig:
		(who as HabitantRig).play_loop("sit", 0.0)
	_folk.append(who)


func _strike() -> void:
	if is_instance_valid(sub):
		sub.queue_free()
	sub = null
	_folk.clear()
	if is_instance_valid(_hidden):
		_hidden.visible = true
	_hidden = null
	main.player.visible = true
	if mate != 0 and main.share.role != "":
		main.share.one_word({"j": "fosse", "a": mate, "k": "stop"})
	mate = 0
	guest = ""


func _hit(id: String) -> void:
	if not running:
		return
	if id == "photo":
		_snap()
	elif id == "phare":
		_set_lamp(not lamp)
		if mate != 0:
			main.share.one_word({"j": "fosse", "a": mate, "k": "phare", "on": lamp})


func _set_lamp(on: bool) -> void:
	lamp = on
	Son.play("declic", -4.0, 1.1 if on else 0.8)
	if is_instance_valid(ui) and ui.pad.keys.has("phare"):
		ui.pad.keys.phare.col = Style.SOLEIL if on else Color("#7d78a8")
	if not on and is_instance_valid(ui) and not Jeu.flag("phare_eteint"):
		Jeu.set_flag("phare_eteint")
		ui.big("Chut… on y voit quand même", Color("#bfe8ff"), 1.3)


func _frame(delta: float) -> void:
	_sail(delta)
	_pose(delta)
	_aim_photo(delta)
	_talk(delta)
	score = 0
	for e: String in shots:
		score += int(shots[e]) * (200 if e in RARES else 100)
	ui.line = "− %d m" % roundi(LieuFosse.FONDS[route] + d * 0.9)
	ui.gauge = d / FIN
	ui.gauge_col = Style.CIEL
	if d >= FIN and running and pilot:
		if mate != 0:
			main.share.one_word({"j": "fosse", "a": mate, "k": "fin"})
		finish("Retour à la surface !")


func _idle(delta: float) -> void:
	if is_instance_valid(sub):
		_pose(delta)


func _sail(delta: float) -> void:
	## On avance tout seul, plus lentement quand il y a quelque chose à voir.
	if mate != 0 and not pilot:
		_follow(delta)
		return
	var s: Vector2 = robot.call() if robot.is_valid() else ui.stick()
	var want := 2.7
	for e: String in there:
		var gap := float(place_.beasts[e].d) - d
		if gap > 1.0 and gap < 17.0 and (not shots.has(e) or int(shots[e]) < 3):
			want = 1.35
	_speed = lerpf(_speed, want, 1.0 - exp(-delta * 1.1))
	d = minf(d + _speed * delta, FIN + 0.1)
	_vel = _vel.lerp(Vector2(s.x, -s.y) * Vector2(3.6, 2.7), 1.0 - exp(-delta * 2.6))
	off += _vel * delta
	var a := place_.axis(d)
	var arch := place_.under_arch(d)
	var wide := lerpf(minf(6.2, a.z * 0.56), 3.4, arch)
	if absf(off.x) > wide:
		off.x = clampf(off.x, -wide, wide)
		if absf(_vel.x) > 1.6:
			_knock()
		_vel.x = 0.0
	var low := place_.height(a.x + off.x, -d) + 1.7 - (a.y + LieuFosse.HAUT)
	if off.y < low:
		if _vel.y < -1.6:
			_knock()
		off.y = low
		_vel.y = maxf(0.0, _vel.y)
	off.y = minf(off.y, lerpf(4.4, 0.5, arch))      # sous l'arche, il reste de la place au-dessus pour la caméra


func _knock() -> void:
	if _bump > 0.0:
		return
	_bump = 1.0
	Son.play("rebond", -6.0, 0.6)
	Settings.vibrate(25)


func _follow(delta: float) -> void:
	## Celui qui photographie est assis à côté : il voit ce que voit le pilote.
	var a: Ami = main.share.friends.get(mate, {}).get("noeud")
	if a == null:
		_alone("Ton ami")
		return
	if a.lieu != "fosse":
		_seen_mate += delta
		if _seen_mate > 14.0:
			_alone(a.nom)
		return
	_seen_mate = 0.0
	if _hidden != a:
		_hidden = a
	a.visible = false
	var p := a.global_position - LieuSpecial.ORIGIN
	var was := d
	d = clampf(lerpf(d, -p.z, 1.0 - exp(-delta * 8.0)), 0.0, FIN + 0.1)
	_speed = lerpf(_speed, (d - was) / maxf(delta, 0.001), 0.1)
	var m := place_.on_way(d)
	var to := Vector2(p.x - m.x, p.y - m.y)
	_vel = _vel.lerp((to - off) / maxf(delta, 0.016) * 0.1, 0.1)
	off = off.lerp(to, 1.0 - exp(-delta * 8.0))


func _pose(delta: float) -> void:
	if sub == null:
		return
	var p := place_.on_way(d, off.x, off.y) + Vector3(0, sin(t * 1.3) * 0.06, 0)
	var f := place_.ahead(d)
	_bump = maxf(0.0, _bump - delta * 1.6)
	sub.position = p
	sub.rotation = Vector3(asin(clampf(f.y, -0.5, 0.5)) * 0.6 + _vel.y * 0.07, atan2(-f.x, -f.z) - _vel.x * 0.07, -_vel.x * 0.075 + sin(t * 30.0) * 0.05 * _bump)
	_prop.rotation.x += delta * (4.0 + _speed * 5.0)
	_power = move_toward(_power, 1.0 if lamp else 0.0, delta * 2.6)
	_beam.light_energy = 5.0 * _power
	_beam.visible = _power > 0.02
	_cone.visible = _power > 0.02
	_cone_mat.set_shader_parameter("force", 0.75 * _power)
	for e: String in place_.beasts:
		place_.place(e, t, p, d, _power, maxf(delta, 0.0001))
	place_._snow.position = p
	# c'est par là que l'autre téléphone sait où l'on est
	if pilot:
		main.player.global_position = LieuSpecial.ORIGIN + p
		main.player.rotation.y = PI
	else:
		main.player.global_position = LieuSpecial.ORIGIN + p + Vector3(0, 0, 1.0)
	_flash = maxf(0.0, _flash - delta * 2.4)
	_wait = maxf(0.0, _wait - delta)
	_call -= delta
	if _call <= 0.0:
		_call = 7.0
		if place_.beasts.has("cachalot") and "cachalot" in there and absf(float(place_.beasts.cachalot.d) - d) < 45.0:
			Son.play("chant_baleine", -5.0) if ResourceLoader.exists("res://assets/audio/chant_baleine.ogg") else Son.play("bulle", -9.0, 0.5)


func _talk(delta: float) -> void:
	if guest == "":
		return
	_say -= delta
	if _say <= 0.0 and _folk.size() > 1 and is_instance_valid(_folk[1]):
		_say = randf_range(13.0, 19.0)
		ui.pop("« %s »" % MOTS[randi() % MOTS.size()], _folk[1].global_position + Vector3(0, 1.3, 0), Color("#fff6e0"), 24)


# --- la photo ---------------------------------------------------------------------------------------------------------------------------

func _aim_photo(delta: float) -> void:
	## La bête la plus proche que l'on voit assez bien pour la photographier.
	target = ""
	quality = 0.0
	var eye := main.cam.cam
	var size := ui.size
	var best := 1e9
	for e: String in there:
		var b: Dictionary = place_.beasts[e]
		if not b.node.visible or float(b.show) < 0.6:
			continue
		var p := place_.spot(e)
		if eye.is_position_behind(p):
			continue
		var far := sub.global_position.distance_to(p)
		var reach := 11.0 + 2.4 * float(b.r)
		var s := eye.unproject_position(p)
		var c := Vector2((s.x / size.x - 0.5) / 0.44, (s.y / size.y - 0.46) / 0.46)
		if far > reach or c.length() > 1.0 or far > best:
			continue
		best = far
		target = e
		quality = clampf(1.12 - 0.52 * far / reach - 0.42 * c.length(), 0.0, 1.0)
		var focal := size.y * 0.5 / tan(deg_to_rad(eye.fov * 0.5))
		_ring.c = (_ring.c as Vector2).lerp(s, 1.0 - exp(-delta * 14.0)) if float(_ring.a) > 0.1 else s
		_ring.r = lerpf(float(_ring.r), clampf(float(b.r) / maxf(eye.global_position.distance_to(p), 1.0) * focal, 46.0, size.y * 0.40), 1.0 - exp(-delta * 9.0))
	_ring.a = move_toward(float(_ring.a), 1.0 if target != "" else 0.0, delta * 5.0)


static func stars_of(q: float) -> int:
	return 3 if q >= 0.60 else (2 if q >= 0.40 else 1)


func _snap() -> void:
	if _wait > 0.0:
		return
	if film <= 0:
		Son.play("refus", -8.0)
		ui.big("Plus de pellicule !", Color("#ffb0a0"), 0.8)
		return
	film -= 1
	_wait = 0.75
	_flash = 1.0
	Son.play("photo", -3.0)
	Settings.vibrate(20)
	if target == "":
		ui.pop("Raté…", sub.global_position + Vector3(0, 1.6, -4.0), Color("#ffd0c0"), 30)
	else:
		_keep(target, stars_of(quality))
	if mate != 0:
		main.share.one_word({"j": "fosse", "a": mate, "k": "photo", "e": target, "n": stars_of(quality)})


func _keep(e: String, n: int) -> void:
	## Une photo de plus dans le carnet.
	var b := book()
	var first: bool = not b.vus.has(e)
	if first and e not in fresh:
		fresh.append(e)
	b.vus[e] = maxi(int(b.vus.get(e, 0)), n)
	var better := n > int(shots.get(e, 0))
	shots[e] = maxi(int(shots.get(e, 0)), n)
	_flash = 1.0
	var at := place_.spot(e)
	ui.pop(["Un peu floue", "Jolie photo !", "Splendide !"][n - 1], at + Vector3(0, 0.6, 0), [Color("#ffe08a"), Color("#c9f0ff"), Color("#a8ffd0")][n - 1], 36)
	if first:
		ui.big("Nouveau : %s !" % ESPECES[e][0].to_lower(), Color("#ffe08a"), 1.7)
		Son.play("succes", -4.0)
	elif better:
		Son.play("borne_ok", -7.0, 1.1)


func _paint(face: Control) -> void:
	## Le viseur, la pellicule, l'éclair.
	var a: float = _ring.a
	if a > 0.02:
		var c: Vector2 = _ring.c
		var r: float = float(_ring.r) * (1.25 - 0.25 * a)
		var n := stars_of(quality)
		var col: Color = [Color("#ffffff"), Color("#bfeaff"), Color("#8dffc4")][n - 1]
		col.a = a
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var k := c + s * r
			var l := minf(34.0, r * 0.5)
			face.draw_polyline(PackedVector2Array([k - Vector2(s.x * l, 0), k, k - Vector2(0, s.y * l)]), Color(0.1, 0.1, 0.3, 0.35 * a), 10.0, true)
			face.draw_polyline(PackedVector2Array([k - Vector2(s.x * l, 0), k, k - Vector2(0, s.y * l)]), col, 5.0, true)
		for j in 3:
			face.draw_texture_rect(Style.icon("etoile"), Rect2(c + Vector2(-51 + j * 34, r + 8), Vector2(30, 30)), false, Color(Color("#ffd84a") if j < n else Color(1, 1, 1, 0.35), a))
		if target != "":
			ui.text(Style.F_TITRE, ESPECES[target][0] if book().vus.has(target) else "Qu'est-ce que c'est ?", c + Vector2(0, -r - 16.0), 25, col, true)
	var m := Style.safe_margins(face)
	var x := face.size.x - m.z - 22.0
	for j in PELLICULE:
		face.draw_circle(Vector2(x - (j % 7) * 21.0, m.y + 30.0 + (j / 7) * 21.0), 7.0, Color("#ffe08a") if j < film else Color(1, 1, 1, 0.22), true, -1, true)
	if _flash > 0.0:
		face.draw_rect(Rect2(Vector2.ZERO, face.size), Color(1, 1, 1, 0.75 * pow(_flash, 2.2)))


func world_tap(_s: Vector2, _g: Vector3) -> bool:
	return playing != ""


func _camera(delta: float) -> Array:
	if sub == null:
		return [main.cam.cam.global_position, main.cam.cam.global_position + Vector3(0, 0, -5), 52.0]
	var o := LieuSpecial.ORIGIN
	var f := place_.ahead(d)
	var p := sub.position
	var eye := p - Vector3(f.x, f.y * 0.5, f.z) * 6.6 + Vector3(0, 2.25, 0)
	var back := place_.height(eye.x, eye.z) + 0.9
	eye.y = maxf(eye.y, back)
	var look := p + f * 7.0 + Vector3(0, 0.35, 0)
	if _eye == Vector3.INF:
		_eye = eye
		_look = look
	var k := 1.0 - exp(-delta * 4.2)
	_eye = _eye.lerp(eye, k)
	_look = _look.lerp(look, k)
	return [o + _eye, o + _look, 54.0]


# --- compter ----------------------------------------------------------------------------------------------------------------------------

func reward(game: String, points: int, l: Array) -> Dictionary:
	marks = [200, 700, 1100]
	pay = [50, 95, 150]
	var b := book()
	b.n = int(b.n) + 1
	var rare: String = of_route(route)[4]
	b.sans[route] = 0 if b.vus.has(rare) and shots.has(rare) else int(b.sans[route]) + 1
	l.append(["camera", "%d bêtes photographiées sur %d" % [shots.size(), there.size()]])
	if not fresh.is_empty():
		var bonus := fresh.size() * 40
		Jeu.earn(bonus)
		Jeu.gain(Jeu.share(0.008 * fresh.size(), 4 * fresh.size()))
		l.append(["etoile", "%d nouvelle%s dans ton carnet : +%d piécettes" % [fresh.size(), "s" if fresh.size() > 1 else "", bonus]])
	if done(route) == 5 and route not in b.dons.map(func(q: Variant) -> int: return int(q)):
		b.dons.append(route)
		Jeu.add_stock(DONS[route], 1)
		l.append(["cadeau", "Les cinq bêtes ! %s, rangé à la maison" % Db.item_name(DONS[route])])
		Jeu.stat("fosses_completes")
	elif there.size() < 5 and not b.vus.has(rare):
		l.append(["livre", "Il en manque une, qui ne vient pas chaque fois…"])
	Jeu.stat("visites_fosse")
	Jeu.state.stats["especes_fosse"] = seen()
	if mate != 0 or guest != "":
		Jeu.stat("fosse_deux")
	if guest != "":
		Jeu.add_friendship(guest, 2)
		l.append(["coeur", "%s n'est pas près d'oublier ça" % Db.habitants[guest].nom])
	main.goals.check_all.call_deferred()
	return super(game, points, l)


func _home() -> void:
	main.voile.aim(Vector2(0.5, 0.5))
	await main.voile.close(0.35)
	_tidy()
	if main.inside and main.room is LieuFosse:
		main._leave_room_now()
		main.player.teleport(main.way_back(), main._gate[1] if main._gate.size() > 1 else Vector2(0, 1))
	place_ = null
	main.cam.snap()
	main._busy = false
	await main.voile.open(0.4)
	main._after_door()
	main._start_controls()
	main.refresh_action()


func room_left() -> void:
	if playing != "":
		_tidy()
		main._busy = false
	place_ = null
