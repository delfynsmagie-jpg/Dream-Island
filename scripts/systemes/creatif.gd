class_name Creatif
extends Systeme
## Île créative : elle commence vide. Un bâtiment posé amène aussitôt son habitant ; retiré, l'habitant s'en va.

var _t := 0.0


func tick(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not Jeu.creative() or Jeu.away() or main.inside:
		return
	_t = 0.8
	sync()


func world_ready() -> void:
	if Jeu.creative() and not Jeu.away():
		sync()


func sync() -> void:
	for who: String in ["aubin"] + Habitants.everyone():
		var b: String = Db.habitants[who].lieu
		var there := Quetes.built(b)
		var st := Habitants.state(who) if Jeu.state.habitants.has(who) else ""
		if there and st != "installe":
			Jeu.state.habitants[who] = {"etat": "installe", "jour": Clock.today(), "emmenage": Clock.today()}
			if who == "aubin":
				continue
			var v := main.folk._spawn(who)
			v.place_for_hour()
			main.hud.toast("%s emménage !" % Db.habitants[who].nom, CourrierPanel.face(who))
		elif not there and st != "":
			Jeu.state.habitants.erase(who)
			if who != "aubin" and main.folk.all.has(who):
				if main.talk_with == main.folk.all[who]:
					continue
				main.folk._remove(who)
