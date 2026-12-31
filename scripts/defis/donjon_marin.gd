class_name DonjonMarin
extends Donjon
## Le donjon sous l'eau : le temple englouti, ses gardiens, le Roi Bernard. À la fin, c'est à nous d'aller ouvrir le coffre.
## On n'y tombe pas sans fin : à la troisième chute, il se referme, et l'on recommence depuis sa grande porte (Defis._shut_out). À plusieurs,
## les chances sont à toute l'équipe : trois pour chacun, dans le même pot. Et chacun ouvre son propre coffre.

const CHANCES := 3                   ## chutes avant de devoir recommencer

const DIT := {
	"porte": "La grande coquille s'ouvre…", "libre": "Salle vidée ! La coquille s'ouvre", "quitter": "Tu gardes tes %d piécettes. Le coffre, lui, reste au Roi Bernard.",
	"victoire": "Le Roi Bernard te laisse son coffre !", "coeurs": "De l'air pur : tous tes cœurs sont revenus !", "colere": ["", "« Pas ma couronne ! Elle est toute neuve ! »", "« Là, je sors de ma coquille ! »"],
	"assis": "Assis %d fois : un peu moins de piécettes en chemin",
	"chef": "Le Roi Bernard", "vaincu": "Le Roi Bernard est vaincu !", "compte": "%d gardiens en étoiles", "icone": "bulles", "fini": "Temple libéré !",
}

var opened := false
var failed := false                  ## trop de chutes : tout est à refaire
var _falls := 0
var _theirs := {}                    ## joueur -> ses chutes à lui
var _pal: Bete                       ## le petit poulpe sort du coffre, la première fois
var _since := 0.0                    ## l'instant de la victoire : on laisse le temps de la savourer avant d'ouvrir


func _army() -> OmbresManoir:
	return GardiensMarins.new()


func mots() -> Dictionary:
	return DIT


func first() -> bool:
	## Le coffre du roi n'a encore jamais été ouvert.
	return Abysses.first_time()


func pal() -> String:
	## Celui qui dort dans le coffre, la première fois.
	return "poulpe"


func air() -> String:
	## La musique des salles calmes.
	return "abysses"


func sparks() -> String:
	return "bulle"


func left_() -> int:
	## Les chances qu'il reste à l'équipe.
	var n := CHANCES * crew.size() - war.lost
	for id: int in _theirs:
		if id in crew:
			n -= int(_theirs[id])
	return n


func _turn(delta: float) -> void:
	super(delta)
	if war.lost == _falls or phase not in ["combat", "libre"]:
		return
	_falls = war.lost
	if not alone():
		recess.tell({"e": "chute", "n": war.lost})
	_tally_falls()


func _tally_falls() -> void:
	var left := left_()
	if left <= 0:
		if boss and not alone():
			recess.tell({"e": "ferme"})
		_fail()
	else:
		say("Dernière chance !" if left == 1 else "Encore %d chances" % left, 2.2, Color("#ffc2d6"))


func hears(from: int, d: Dictionary) -> void:
	match Protocole.text(d.get("e"), 12):
		"chute":
			_theirs[from] = Protocole.num(d.get("n"), 0, 99)
			if phase in ["combat", "libre"] and not failed:
				_tally_falls()
		"ferme":
			if from == crew[0] and not boss and not failed and not won:
				_fail()
		"pluie":
			if from == crew[0] and not boss and war is BetesCimes:
				(war as BetesCimes).rain_from(Protocole.list(d.get("l"), 12))
		_:
			super(from, d)


func _fail() -> void:
	## La chute de trop. Le temps de souffler, et le donjon se referme.
	if failed:
		return
	failed = true
	phase = "fin"
	_end = 2.6
	Son.music("", 1.0)
	Son.play("gong", -3.0, 0.8)
	say("Trois chutes : on recommence !", 2.6, Color("#ffc2d6"))


func _on_cleared() -> void:
	if not failed:
		super()


func _victory() -> void:
	phase = "coffre"
	won = true
	_since = t
	home.show_prize(main.player)
	Son.play("bravo", -2.0)
	Son.music("", 1.2)
	say(mots().victoire, 3.0, Color("#ffe08a"))
	var at := Interieur.ORIGIN + home.tresor.position
	for k in 5:
		main.fx.burst(sparks(), at + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), 10)


func _around(p: Vector2) -> void:
	super(p)
	if phase == "coffre" and not opened and t > _since + 1.6 and p.distance_to(Vector2(home.tresor.position.x, home.tresor.position.z)) < 1.75:
		_open()


func _open() -> void:
	## Le grand coffre.
	opened = true
	phase = "fin"
	_end = 3.6
	home.open_box(home.tresor)
	Son.play("prendre", 0.0)
	Son.play("quete", -2.0)
	Settings.vibrate(60)
	main.player.face_toward(Interieur.ORIGIN + home.tresor.position)
	main.player.avatar.set_expression("rieur", 4.0)
	var at := Interieur.ORIGIN + home.tresor.position
	for k in 6:
		main.fx.burst("etoile", at + Vector3(randf_range(-0.8, 0.8), 0.9, randf_range(-0.8, 0.8)), 14)
	if first():
		say("Quelqu'un dormait dedans…", 2.6, Color("#ffc2d6"))
		var f := Compagnons.fiche(pal())
		_pal = Bete.make(pal(), Compagnons.colors_of({"p": f.robe[0], "v": f.robe[1], "c": 0}), 1.25)
		home.add_child(_pal)
		_pal.position = home.tresor.position + Vector3(0, -0.15, 0.1)
		_pal.scale = Vector3.ONE * 0.4
		var tw := create_tween().set_parallel()
		tw.tween_property(_pal, "position:y", 0.95, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.35)
		tw.tween_property(_pal, "scale", Vector3.ONE * 1.25, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.35)
	else:
		say("Quel trésor !", 2.0, Color("#ffe08a"))


func _exit_tree() -> void:
	if is_instance_valid(_pal):
		_pal.queue_free()
	super()


func result() -> Dictionary:
	var r := super()
	if not won:
		r.lignes.append(["songe", "%d piécettes ramassées en chemin" % share()])
	return r


func _gem() -> Array:
	return [Style.icon("songe"), Color("#f7b531")]


func _paint() -> void:
	super()
	var left := left_()
	if running and not won and left > 0:
		# sous les cœurs : ce qu'il reste de chances
		var w := Langue.t("Dernière chance" if left == 1 else "%d chances" % left)
		var px := Style.ts(22)
		var long := Style.F_FORT.get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var at := _row + Vector2(-26.0, 38.0)
		draw_style_box(Style.box(Color(0.13, 0.09, 0.30, 0.62), 15, 0, 0), Rect2(at, Vector2(long + 28.0, px + 14.0)))
		draw_string(Style.F_FORT, at + Vector2(14.0, px + 3.0), w, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("#ffc2d6") if left <= 1 else Color.WHITE)
	if phase == "coffre" and running:
		var t := home.tresor.position
		_pointer(Vector2(Interieur.ORIGIN.x + t.x, Interieur.ORIGIN.z + t.z), Color("#ffe08a"))
		if _word_t <= 0.0:
			_text(Style.F_TITRE, "Va ouvrir le coffre !", Vector2(size.x * 0.5, Style.safe_margins(self).y + 150.0), 34, Color("#ffe8a8"))


func tune() -> String:
	if phase in ["coffre", "fin"]:
		return air()
	return "finale" if room == DERNIERE else "combat" if phase == "combat" else air()
