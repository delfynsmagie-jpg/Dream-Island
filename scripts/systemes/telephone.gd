class_name Telephone
extends Systeme
## Le téléphone du joueur : les messages des habitants, leurs appels, les petits papiers cachés et leurs codes, et tout ce qui touche au dehors
## (amis, photos, événements, météo). Soi et son île, c'est le carnet : aucune page n'est dans les deux.
## Les vrais joueurs, eux, ne s'écrivent que des phrases toutes faites : voir Partage.
##
## Jeu.state.tel = {fils: {qui: [[0 lui / 1 moi, texte, jour, heure], …]}, att: {qui: id du message qui attend une réponse}, faits: {id: 1},
## lu: {qui: nombre de lignes lues}, papiers: {lieu: 1 trouvé, 2 code tapé}, prochain: heure (en tours) du prochain message}

const FIL := 30                      ## lignes gardées par habitant
const PAR_JOUR := 5

var _t := 8.0
var _notes: Array[Interactable] = []
var _papers: Array[Node3D] = []
var _coming := {}                    ## celui que l'on a appelé : {v, t}


# --- règles --------------------------------------------------------------------------------------------------------------------------

static func store() -> Dictionary:
	var s: Dictionary = Jeu.state.get_or_add("tel", {})
	for k: String in ["fils", "att", "faits", "lu", "papiers"]:
		s.get_or_add(k, {})
	return s


static func open_() -> bool:
	return Jeu.open("telephone") or Jeu.loose()


static func contacts() -> Array:
	## Ceux que l'on peut appeler : tous ceux que l'on a rencontrés et qui vivent sur l'île, puis ceux d'ailleurs.
	var out := []
	for w: String in Db.habitants:
		if Jeu.flag("rencontre_" + w) and (w == "aubin" or Residents.at_home(w) == "installe" or not Residents.is_one(w) and not Citadins.is_one(w)):
			out.append(w)
	return out


static func far(who: String) -> bool:
	## Vit-il ailleurs que là où l'on est ?
	return Jeu.dream() != Citadins.is_one(who) or Missions.in_city(who)


static func unread_of(who: String) -> int:
	return maxi(0, (store().fils.get(who, []) as Array).size() - int(store().lu.get(who, 0)))


static func unread() -> int:
	var n := 0
	for w: String in store().fils:
		n += 1 if unread_of(w) > 0 else 0
	return n


static func when(day: int, hour: float) -> String:
	## « 10:28 » aujourd'hui, « Hier, 10:28 », « Le 21 décembre, 10:28 ».
	var h := "%d:%02d" % [int(hour), int((hour - int(hour)) * 60.0)]
	return h if day == Clock.today() else "%s, %s" % [Saison.cap(Saison.when(day)), h]


static func papers_found() -> int:
	## Les codes trouvés que l'on n'a pas encore tapés.
	return store().papiers.values().filter(func(n: Variant) -> bool: return int(n) == 1).size()


static func badge() -> int:
	return Nouvelles.unread() + unread() + papers_found() if open_() else 0


static func texts_for(who: String) -> Array:
	## Ce qu'il pourrait écrire maintenant : d'abord ce qui n'est qu'à lui, puis ce qui va à tout le monde ; jamais deux fois la même chose.
	var done: Dictionary = store().faits
	var ok := func(t: Dictionary) -> bool:
		if done.has(t.id) or t.qui != "*" and t.qui != who:
			return false
		var h: Array = t.si.get("heure", [])
		var m: Array = t.si.get("meteo", [])
		return (h.is_empty() or Clock.is_between(h[0], h[1])) and (m.is_empty() or Saison.weather() in m)
	var l: Array = Db.telephone.textos.filter(ok)
	var own := l.filter(func(t: Dictionary) -> bool: return t.qui == who)
	return own if not own.is_empty() else l


static func text_of(id: String) -> Dictionary:
	for t: Dictionary in Db.telephone.textos:
		if t.id == id:
			return t
	return {}


static func add_line(who: String, mine: bool, text: String) -> void:
	var l: Array = store().fils.get_or_add(who, [])
	l.append([1 if mine else 0, text, Clock.today(), snappedf(Clock.hour, 0.01)])
	while l.size() > FIL:
		l.pop_front()
		store().lu[who] = maxi(0, int(store().lu.get(who, 0)) - 1)


static func receive(who := "") -> String:
	## Un habitant écrit. Rend son nom, ou « » si personne n'a rien à dire.
	var from := [who] if who != "" else contacts().filter(func(w: String) -> bool: return not store().att.has(w))
	from.shuffle()
	for w: String in from:
		var l := texts_for(w)
		if l.is_empty():
			continue
		var t: Dictionary = l[randi() % l.size()]
		add_line(w, false, t.m)
		store().att[w] = t.id
		store().faits[t.id] = 1
		return w
	return ""


static func answer(who: String, k: int) -> void:
	## Le joueur choisit une réponse, l'habitant réagit.
	var t := text_of(store().att.get(who, ""))
	store().att.erase(who)
	if t.is_empty() or k < 0 or k >= t.r.size():
		return
	add_line(who, true, t.r[k][0])
	add_line(who, false, t.r[k][1])
	store().lu[who] = (store().fils[who] as Array).size()
	if Habitants.state(who) != "" or Citadins.is_one(who):
		Jeu.add_friendship(who, int(t.r[k][2]))
	Jeu.stat("textos")


static func read(who: String) -> void:
	store().lu[who] = (store().fils.get(who, []) as Array).size()


# --- les codes ----------------------------------------------------------------------------------------------------------------------------

static func plain(t: String) -> String:
	## Majuscules, sans espaces ni tirets : on tape comme on veut.
	var out := ""
	for c in t.to_upper():
		if c >= "A" and c <= "Z" or c >= "0" and c <= "9":
			out += c
	return out


static func paper(where: String) -> Dictionary:
	for p: Dictionary in Db.telephone.papiers:
		if p.ou == where:
			return p
	return {}


static func papers_used() -> int:
	return store().papiers.values().filter(func(n: Variant) -> bool: return int(n) >= 2).size()


static func enter_code(typed: String) -> Dictionary:
	## Rend {ok, texte, papier}. Un code ne sert qu'une fois.
	var want := plain(typed)
	if want == "":
		return {"ok": false, "texte": "Écris un code trouvé sur un petit papier."}
	for p: Dictionary in Db.telephone.papiers:
		if plain(p.mot) != want:
			continue
		if int(store().papiers.get(p.ou, 0)) >= 2:
			return {"ok": false, "texte": "Ce code a déjà servi. Un cadeau, une fois."}
		store().papiers[p.ou] = 2
		Jeu.earn(int(p.songes))
		Jeu.add_item(p.objet, int(p.n), true)
		Jeu.stat("codes")
		Jeu.gain(Jeu.share(0.02, 12))
		return {"ok": true, "texte": "%s et %s" % [Besoins.coins(int(p.songes)), Besoins.some(p.objet, int(p.n))], "papier": p}
	return {"ok": false, "texte": "Ce code ne va avec rien. Vérifie bien chaque lettre."}


# --- le petit papier de l'endroit ------------------------------------------------------------------------------------------------------------

func clear() -> void:
	for i in _notes:
		main.inter.remove(i)
	_notes.clear()
	for n in _papers:
		if is_instance_valid(n):
			n.queue_free()
	_papers.clear()


func world_ready() -> void:
	main.hud.show_phone(open_())


func load_world() -> void:
	if Jeu.guest() and not Jeu.partner():
		return
	var id := main.data.id()
	_hide_paper(id if id != "" else "ile")
	if id == "":
		_hide_paper("enigmes")


func room_ready(r: Interieur) -> void:
	## Tout au fond de la mer, un papier attend devant la grande porte, sous un galet.
	if not r is LieuAbysses or int(store().papiers.get("abysses", 0)) > 0 or Jeu.guest() and not Jeu.partner():
		return
	var t: Array = r.plan_.temple
	var at: Vector3 = r.on_floor(float(t[0]) + 5.6, float(t[1]) + 4.4, 0.05)
	var n := _sheet_of_paper()
	n.scale = Vector3.ONE * 1.8
	n.position = at
	r.add_child(n)
	r.inter.add(Interactable.make("papier", Interieur.ORIGIN + at + Vector3(0, 0.9, 0), 1.9, "Ramasser le papier", "lire", {"ou": "abysses", "n": n}, 2))


func _hide_paper(where: String) -> void:
	var p := paper(where)
	if p.is_empty() or int(store().papiers.get(where, 0)) > 0:
		return
	var at := _spot(where)
	if at == Vector2.INF:
		return
	var q := Vector3(at.x, main.walk.height(at.x, at.y), at.y)
	var n := _sheet_of_paper()
	n.position = q
	main.world.add_child(n)
	_papers.append(n)
	_notes.append(main.inter.add(Interactable.make("papier", q + Vector3(0, 0.1, 0), 1.35, "Ramasser le papier", "lire", {"ou": where, "n": n}, 2)))


func _spot(where: String) -> Vector2:
	## Un coin où l'on ne passe pas par hasard, mais où l'on arrive à pied.
	var L := main.data.layout
	match where:
		"ile":
			return _near(Places.at("pierre", Vector2(3.4, 1.2)))
		"ville":
			return _near(Vector2(46.5, -36.5))
		"nuages":
			return _near(Vector2(L.lieux.lyra[0], L.lieux.lyra[1]) + Vector2(3.0, -2.0))
		"enigmes":
			# derrière la maison de Maître Rébus
			if not Large.plan().ilots.has("enigmes"):
				return Vector2.INF
			var house: Array = Large.plan().ilots.enigmes.maison
			var o := Large.center("enigmes") + Vector2(house[0], house[1])
			for k in 24:
				var q := o + Vector2(0, -1).rotated((float(k / 2) * 0.26) * (1.0 if k % 2 == 0 else -1.0)) * 3.0
				if main.walk.ground_ok(q.x, q.y) and not main.walk.blocked(q, 0.3) and main.walk.connected(q, Large.center("enigmes") + Vector2(Large.plan().ilots.enigmes.porte[0], Large.plan().ilots.enigmes.porte[1])):
					return q
			return Vector2.INF
	var from := Vector2(L.depart[0], L.depart[1])
	var spots: Array = (L.trouvailles as Array).map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) > b.distance_to(from))
	for s: Vector2 in spots:
		var way := main.walk.find_path(from, s)
		if not way.is_empty() and way[-1].distance_to(s) < 1.2:
			return _near(s + Vector2(0.7, 0.5))
	return Vector2.INF


func _near(p: Vector2) -> Vector2:
	return p if not main.walk.blocked(p, 0.3) else Vector2(main.walk.nearest_free(p))


static func _sheet_of_paper() -> Node3D:
	## Une feuille pliée en quatre, un coin levé par le vent.
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(-0.17, 0.03, -0.12), Vector3(0.0, 0.055, -0.13), Vector3(0.17, 0.03, -0.11), Vector3(-0.17, 0.03, 0.12), Vector3(0.0, 0.055, 0.12), Vector3(0.18, 0.10, 0.13)]
	for f: Array in [[0, 1, 4], [0, 4, 3], [1, 2, 5], [1, 5, 4]]:
		for i: int in f:
			st.add_vertex(pts[i])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#fff6dc")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = true
	mat.emission = Color("#fff0c0")
	mat.emission_energy_multiplier = 0.45
	m.material_override = mat
	m.scale = Vector3.ONE * 1.9
	n.add_child(m)
	n.add_child(Eclat.make("etincelles", 0.55, Color("#ffe9a0"), Color.WHITE, 5))
	return n


func act(i: Interactable) -> bool:
	if i.kind != "papier":
		return false
	var p := paper(i.data.ou)
	store().papiers[i.data.ou] = 1
	if main.inside:
		main.room.inter.remove(i)
	else:
		main.inter.remove(i)
		_notes.erase(i)
	if is_instance_valid(i.data.n):
		i.data.n.queue_free()
	main.player.avatar.play_action("pickup")
	Son.play("decouverte", -4.0)
	Jeu.stat("papiers")
	main._narrate(["Un petit papier plié en quatre. L'encre est un peu passée.", "« %s »" % p.mot, "Ça ressemble à un code. Dans ton téléphone, ouvre « Codes » et tape-le."])
	Nouvelles.write("Un code trouvé : %s" % p.mot, "Tape-le dans « Codes », et regarde ce qui arrive.", "code", "codes")
	main.nouvelles.refresh()
	main.save()
	return true


# --- le temps qui passe -------------------------------------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 6.0
	_follow_up()
	if not open_() or not Jeu.state.started or Jeu.guest() and not Jeu.partner() or Jeu.creative() or main.at_play() or main.inside:
		return
	var s := store()
	if s.get("jour", -1) != Clock.today():
		s["jour"] = Clock.today()
		s["n"] = 0
	if int(s.n) >= PAR_JOUR or int(s.get("tour", -9)) == Clock.tour or s.att.size() >= 4:
		return
	s["tour"] = Clock.tour
	if randf() > 0.55 and not s.fils.is_empty():
		return                           # pas à chaque demi-heure : ils ont leur vie
	var who := receive()
	if who == "":
		return
	s["n"] = int(s.n) + 1
	Son.play("message", -7.0)
	main.hud.toast("%s t'a écrit" % Db.habitants[who].nom, CourrierPanel.face(who), Style.LAVANDE)
	main.nouvelles.refresh()


# --- appeler quelqu'un ----------------------------------------------------------------------------------------------------------------------------

static func _one(l: Array) -> String:
	return l[randi() % l.size()]


func awake(who: String) -> bool:
	var v: Voisin = main.folk.all.get(who) as Voisin
	return v == null or not v.is_sleeping()


func where_text(who: String) -> String:
	var a: Dictionary = Db.telephone.appels
	if Habitants.stays_in(who):
		return _one(a.boutique)
	var v: Villager = main.folk.all.get(who)
	return _one(a.dehors if v != null and v.visible else a.dedans)


func can_come(who: String) -> String:
	## « oui », « boutique » (il tient un magasin) ou « loin ».
	if far(who) or not main.folk.all.has(who) or main.inside or Jeu.guest():
		return "loin"
	return "boutique" if Habitants.stays_in(who) or who == "aubin" and Clock.is_between(7.0, 22.0) else "oui"


func come(who: String) -> void:
	## Il laisse ce qu'il faisait et vient nous trouver.
	var v: Voisin = main.folk.all[who]
	if not v.visible:
		v._come_out()
	_coming = {"v": who, "t": 75.0}
	_send(v)
	Jeu.stat("appels_viens")


func _send(v: Voisin) -> void:
	var p := main.player.pos2()
	var away := v.pos2() - p
	if away.length() > 34.0:
		# trop loin pour faire attendre : il apparaît au coin du chemin, hors de vue
		var from := p + away.normalized().rotated(randf_range(-0.5, 0.5)) * 24.0
		v.force_near(from if not main.walk.blocked(from, 0.3) else Vector2(main.walk.nearest_free(from)), -away.normalized())
	var at := main.folk.free_spot(v, p, 1.1, 2.0)
	if at == Vector2.INF:
		at = p
	v.plan(main.folk._spot_at(at, (p - at).normalized() if at != p else Vector2(0, 1), "idle", "rieur", [22, 34], {"geste": "wave", "rythme": 3.0}))


func call_one(who: String) -> void:
	## On l'appelle : ça sonne, puis il décroche, ou il dort.
	if main.panel != null and main.panel is AppelPanel:
		return
	main._open_panel(AppelPanel.new(self, who))


func _follow_up() -> void:
	if _coming.is_empty():
		return
	_coming.t = float(_coming.t) - 6.0
	var v: Voisin = main.folk.all.get(_coming.v) as Voisin
	if v == null or main.inside or float(_coming.t) <= 0.0:
		_coming = {}
		return
	if v.pos2().distance_to(main.player.pos2()) < 2.6:
		main.hud.toast("%s est là !" % Db.habitants[v.id].nom, CourrierPanel.face(v.id), Style.MENTHE)
		v.react("wave")
		_coming = {}
	elif v.pos2().distance_to(main.player.pos2()) > 5.0 and main.talk_with == null:
		_send(v)                         # on a bougé : il corrige sa route


# --- la fenêtre --------------------------------------------------------------------------------------------------------------------------------------

func open(page := "") -> void:
	if main.panel != null or main.mode != Main.Mode.JEU or main._busy:
		return
	Son.play("ui_ouvrir", -5.0)
	Jeu.stat("telephone")
	go_to(page)


func go_to(page: String) -> void:
	## Ouvre une page du téléphone ; « » : l'écran d'accueil.
	var p: Panneau
	match page:
		"messages":
			p = MessagesPanel.new(self)
		"appels":
			p = AppelsPanel.new(self)
		"nouvelles":
			p = NouvellesPanel.new(self)
		"codes":
			p = CodesPanel.new(self)
		"meteo":
			p = MeteoPanel.new()
		"evenements":
			main.board.open()
			return
		"ville":
			main.board.open_town()
			return
		"photo":
			main.photo.open()
			return
		"album":
			main._open_panel(AlbumPanel.new())
			return
		"amis":
			main._open_friends()
			return
		"concours":
			p = ExpoPanel.new(main.expo)
		_:
			p = TelephonePanel.new(self)
	main._open_panel(p)
