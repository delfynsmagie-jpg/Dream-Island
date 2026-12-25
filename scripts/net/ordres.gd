class_name Ordres
extends RefCounted
## Ce qu'un joueur décide pour toute l'île : agrandir la maison, voter un projet, inviter un villageois, dormir… Seul, ou quand on
## anime l'île soi-même, c'est fait tout de suite. Sinon on le demande au téléphone qui l'anime : il vérifie, il le fait, et tout
## le monde le voit. Chez soi ou chez les autres, c'est le même chemin : rien n'est permis à l'un et refusé à l'autre.

const CHEF := ["renvoyer", "bloquer", "rouvrir", "droit", "code"]      ## seul celui qui a créé la partie le peut
const LIBRE := ["dodo", "debout"]    ## même sans le droit de tout faire

var share: Partage


func _init(s: Partage) -> void:
	share = s


func ask(what: String, args: Array = []) -> bool:
	## Vrai si c'est fait. À attendre : la réponse peut venir d'un autre téléphone.
	if not Jeu.guest():
		if Salon.on() and Jeu.away() and what == "attendu":
			(Salon.card().get_or_add("ordres", []) as Array).append([what, args])      # à répéter à l'île en rentrant
		return obey(what, args, 0)
	return await share.demand(what, args)


func allowed(id: int, what: String) -> bool:
	## Côté animation : ce joueur a-t-il le droit de demander cela ?
	var f: Dictionary = share.friends.get(id, {})
	if f.is_empty() or f.etat != "joue":
		return false
	if what in CHEF:
		return Salon.on() and Salon.boss(String(f.moi))
	return what in LIBRE or int(f.droit) >= Protocole.Droit.CONSTRUIRE


func obey(what: String, args: Array, from: int) -> bool:
	## Le fait, si c'est possible. « from » : qui le demande, 0 pour soi.
	var main := share.main
	var s := String(args[0]) if args.size() > 0 and (args[0] is String or args[0] is StringName) else ""
	var n := Protocole.num(args[0], 0, 1 << 30) if args.size() > 0 else 0
	var who: String = share.friends[from].nom if from > 0 and share.friends.has(from) else String(Jeu.state.name)
	match what:
		"nom":
			if s.length() > 22 or Filtre.refuse(s) != "":
				return false
			Jeu.monde.nom = s
			return true
		"projet":
			if not Mairie.PROJETS.has(s) or Mairie.has(s):
				return false
			Jeu.monde.get_or_add("projets", {})[s] = Clock.day
			for id: String in Mairie.PROJETS[s].get("objets", {}):
				Jeu.add_stock(id, int(Mairie.PROJETS[s].objets[id]))
			Jeu.gain(30)
			Jeu.stat("projets")
			if from > 0:
				main.news.push("%s a voté un projet" % who, Style.icon("marteau"), [[null, String(Mairie.PROJETS[s].nom)]], Style.MENTHE, 4.0)
			return true
		"artifice":
			if int(Jeu.state.calendrier.get("artifice", -1)) == Clock.day:
				return false
			Jeu.state.calendrier["artifice"] = Clock.day
			main.hud.toast("Feu d'artifice ce soir, de 21 h à 23 h !", Style.icon("eclat"))
			return true
		"travaux":
			if n != int(Jeu.monde.maison.niveau) + 1 or n >= Plans.TRAVAUX.size() or Jeu.monde.maison.has("travaux"):
				return false
			main._house_works(n)
			return true
		"fini":
			return Ouvrages.finish_now(s)
		"reste":
			if not Residents.is_one(s) or Habitants.state(s) != "tente" or Residents.invited(s) or Residents.count() >= Residents.MAX:
				return false
			Jeu.state.habitants[s]["invite"] = true
			main._refresh_goal()
			main.save()
			return true
		"depart":
			if not Residents.is_one(s) or not Jeu.state.habitants.has(s) or int(Jeu.state.habitants[s].get("part", 0)) > 0:
				return false
			main.residents.farewell(s)
			return true
		"attendu":
			if not Residents.is_one(s) or not Citadins.is_one(s) or Residents.awaited() != "" or Residents.count() >= Residents.MAX or Jeu.state.habitants.get(s, {}).get("etat", "") != "":
				return false
			Residents.store()["attendu"] = s
			Residents.store()["dit"] = Clock.day
			return true
		"fete":
			if not Db.evenements.has(s) or not main.events.here.is_empty():
				return false
			main.events.private_party(s)
			return true
		"dodo":
			return share.night.wish(from, Protocole.real(args[0], 0.0, 23.99, 7.0) if args.size() > 0 else 7.0)
		"debout":
			return share.night.wake(from)
		"renvoyer", "bloquer":
			if share.friends.has(n) and n != from:
				share.kick(n, what == "bloquer")
				return true
			if what == "bloquer" and s.length() == 16:
				Salon.card().bannis.append(s)
				return true
		"rouvrir":
			Salon.card().get_or_add("bannis", []).erase(s)
			return true
		"droit":
			if share.friends.has(n) and args.size() == 2:
				share.set_right(n, Protocole.num(args[1], 1, 3, 3))
				return true
		"code":
			return share.new_code(Salon.tidy_code(s))
	return false
