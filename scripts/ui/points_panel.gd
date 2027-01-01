class_name PointsPanel
extends LivrePanel
## Une boutique où l'on paie en points gagnés sur place (course de rollers). Chaque prix est écrit ; rien ne s'y achète en argent.

signal bought(id: String)

var goods: Array = []                ## [[« tenue:id » ou objet, points], …]
var unit := "points"
var ic := "etoile"
var purse := func() -> int: return 0
var pay := func(_n: int) -> bool: return false
var word := ""                       ## la phrase du marchand

var _sum: Label


func _init(title := "", list := [], unit_ := "points", icon_ := "etoile") -> void:
	super(title, Vector2(1280, 680))
	goods = list
	unit = unit_
	ic = icon_
	side_w = 390.0
	if goods.size() <= 8:
		cell = Vector2(196, 196)         # quelques prix seulement : on les voit en grand


func _build() -> void:
	super()
	_sum = Style.title("", 30, Style.NUIT)
	_sum.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(_sum)
	_count()


func _count() -> void:
	_sum.text = "%d %s" % [int(purse.call()), unit]
	_sum.reset_size()


func _layout() -> void:
	super()
	if _sum:
		_sum.reset_size()
		_sum.position = Vector2(card.size.x - _sum.size.x - 100, 26)


func refresh() -> void:
	super()
	if _sum:
		_count()
		_layout()


static func mine(id: String) -> bool:
	return id.begins_with("tenue:") and id.trim_prefix("tenue:") in Jeu.state.outfits


func entries(_t: String) -> Array:
	return goods.map(func(g: Array) -> Dictionary:
		var got := mine(g[0])
		return {"id": g[0], "tex": Commerce.icon_of(g[0]), "cap": "à toi" if got else str(int(g[1])), "marque": "valider" if got else ""})


func sheet(id: String) -> Dictionary:
	for g: Array in goods:
		if g[0] != id:
			continue
		var price := int(g[1])
		var rich := int(purse.call()) >= price
		var l := [[Style.icon(ic), "%d %s" % [price, unit], rich, Color("#f7b531")]]
		var b := []
		if mine(id):
			l.append([Style.icon("valider"), "Il est déjà à toi", true, Style.MENTHE])
			b.append(["Porter", Style.LAVANDE, "cintre", func() -> void: _wear(id)])
		else:
			if not rich:
				l.append([Style.icon("coupe"), "Il t'en manque %d" % (price - int(purse.call())), false])
			elif not id.begins_with("tenue:") and Jeu.total(id) > 0:
				l.append([Style.icon("coffre"), "Tu en as déjà %d" % Jeu.total(id)])
			b.append(["Prendre", Style.MENTHE, ic, func() -> void: _take(id, price), rich, true])
		return {"tex": Commerce.icon_of(id), "nom": Commerce.name_of(id), "sous": word, "desc": Commerce.desc_of(id), "lignes": l, "boutons": b}
	return {}


func _take(id: String, price: int) -> void:
	if mine(id) or not pay.call(price):
		Son.play("refus", -6.0)
		return
	if id.begins_with("tenue:"):
		Jeu.state.outfits.append(id.trim_prefix("tenue:"))
	else:
		Jeu.add_item(id, 1, true)
	Son.play("songes", -3.0)
	Settings.vibrate(15)
	bought.emit(id)
	refresh()


func _wear(id: String) -> void:
	var w := Db.wardrobe_item(id.trim_prefix("tenue:"))
	var l: Dictionary = Jeu.state.look.duplicate(true)
	Avatar.don(l, w.id)
	Jeu.set_look(l)
	Jeu.stat("tenues")
	Son.play("ui_valider", -4.0)
	refresh()
