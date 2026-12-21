extends PanelContainer
## Handel mit einem Händler aus data/haendler.json: kaufen, verkaufen und
## (beim Schmied) Waffen schärfen. Bezahlt wird in Bronze, Silber und Gold.

signal closed

var trader_id := ""
var tab := "kaufen"
var _trader: Dictionary = {}
var _content: VBoxContainer
var _message := ""
var _focus_first := true


func _init() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.C_BG
	sb.border_color = UiKit.C_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(900, 540)


func _ready() -> void:
	_trader = Data.traders.get(trader_id, {})
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	add_child(_content)
	_refresh()


func _refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	_content.add_child(head)
	head.add_child(UiKit.label(str(_trader.get("name", "Händler")), 24, UiKit.C_GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UiKit.label("Geld: %s" % Items.format_money(Game.geld), 18, UiKit.C_GOLD))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_content.add_child(tabs)
	var names := [["kaufen", "Kaufen"], ["verkaufen", "Verkaufen"]]
	if _trader.get("reparatur", false):
		names.append(["schaerfen", "Waffen schärfen"])
	for t in names:
		var b := UiKit.button(t[1], 180)
		UiKit.mark_selected(b, tab == t[0])
		var id: String = t[0]
		b.pressed.connect(func() -> void:
			tab = id
			_message = ""
			_refresh())
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	match tab:
		"kaufen":
			_buy_list(list)
		"verkaufen":
			_sell_list(list)
		"schaerfen":
			_repair_list(list)
	var foot := HBoxContainer.new()
	_content.add_child(foot)
	foot.add_child(UiKit.label(_message, 15, UiKit.C_GOLD))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	var done := UiKit.button("Fertig", 200)
	done.pressed.connect(func() -> void: closed.emit())
	foot.add_child(done)
	if _focus_first:
		_focus_first = false
		UiKit.focus_later(done)


## Eine Zeile: Name und Beschreibung, Preis, Knopf.
func _row(list: VBoxContainer, text: String, cost: int, button_text: String, enabled: bool, action: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	list.add_child(h)
	var r := UiKit.rich(560)
	r.text = text
	h.add_child(r)
	var p := UiKit.label(Items.format_money(cost), 15, UiKit.C_GOLD)
	p.custom_minimum_size.x = 120
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(p)
	var b := UiKit.button(button_text, 140)
	b.disabled = not enabled
	b.pressed.connect(action)
	h.add_child(b)


func _buy_list(list: VBoxContainer) -> void:
	for id in _trader.get("waren", []):
		var item_id := str(id)
		if not Items.exists(item_id):
			continue
		var cost := Items.buy_price(item_id)
		var owned := Game.count_item(item_id)
		var t := "[b]%s[/b]%s\n[color=#a89a8a][font_size=12]%s[/font_size][/color]" % [Items.name_of(item_id), ("  [color=#a89a8a](im Inventar: %d)[/color]" % owned) if owned > 0 else "", Items.info_text(item_id)]
		_row(list, t, cost, "Kaufen", Game.geld >= cost, func() -> void:
			if Game.geld < cost:
				return
			Game.geld -= cost
			Game.add_item(item_id)
			_message = "Gekauft: %s" % Items.name_of(item_id)
			_refresh())
		if Items.typ(item_id) == "nahrung":
			_row(list, "[color=#a89a8a]Vorrat für unterwegs: 10 Stück[/color]", cost * 10, "10 kaufen", Game.geld >= cost * 10, func() -> void:
				if Game.geld < cost * 10:
					return
				Game.geld -= cost * 10
				Game.add_item(item_id, 10)
				_message = "Gekauft: 10× %s" % Items.name_of(item_id)
				_refresh())


func _sell_list(list: VBoxContainer) -> void:
	var factor := float(_trader.get("ankauf", 0.5))
	if Game.inventar.is_empty():
		list.add_child(UiKit.label("Ihr habt nichts zu verkaufen.", 15, UiKit.C_DIM))
	for i in Game.inventar.size():
		var e: Dictionary = Game.inventar[i]
		var id := str(e.id)
		var dur := int(e.get("haltbarkeit", 0))
		var value := Items.sell_price(id, dur, factor)
		var t := "[b]%s[/b]" % Items.name_of(id)
		if int(e.get("anzahl", 1)) > 1:
			t += " ×%d" % int(e.anzahl)
		if e.has("haltbarkeit"):
			t += " · " + ("[color=#ff9a3c]stumpf[/color]" if dur <= 0 else "Haltbarkeit %d/%d" % [dur, Items.max_durability(id)])
		t += "\n[color=#a89a8a][font_size=12]%s[/font_size][/color]" % Items.info_text(id)
		var idx := i
		_row(list, t, value, "Verkaufen", value > 0, func() -> void:
			Game.take_item(idx, 1)
			Game.geld += value
			_message = "Verkauft: %s für %s" % [Items.name_of(id), Items.format_money(value)]
			_refresh())
	list.add_child(UiKit.label("Angelegte Ausrüstung erst im Gefolge (Taste G) ablegen, um sie zu verkaufen.", 12, UiKit.C_DIM))


func _repair_list(list: VBoxContainer) -> void:
	var factor := float(_trader.get("reparatur_faktor", 0.4))
	var any := false
	# angelegte Waffen der Gefährten
	for m in Game.roster.size():
		var d: Dictionary = Game.roster[m]
		var gear: Dictionary = d.get("ausruestung", {})
		var id := str(gear.get("waffe", ""))
		var dur := int(gear.get("haltbarkeit", 0))
		var cost := Items.repair_cost(id, dur, factor)
		if id == "" or cost <= 0:
			continue
		any = true
		var who := str(Data.unit_templates.get(str(d.vorlage), {}).get("kurzname", d.vorlage))
		var t := "[b]%s[/b] [color=#a89a8a](%s)[/color] · %s" % [Items.name_of(id), who, "[color=#ff9a3c]stumpf[/color]" if dur <= 0 else "Haltbarkeit %d/%d" % [dur, Items.max_durability(id)]]
		_row(list, t, cost, "Schärfen", Game.geld >= cost, func() -> void:
			if Game.geld < cost:
				return
			Game.geld -= cost
			gear["haltbarkeit"] = Items.max_durability(id)
			d["ausruestung"] = gear
			_message = "%s ist wieder scharf." % Items.name_of(id)
			_refresh())
	# Waffen im Inventar
	for i in Game.inventar.size():
		var e: Dictionary = Game.inventar[i]
		var id := str(e.id)
		if not e.has("haltbarkeit"):
			continue
		var dur := int(e.haltbarkeit)
		var cost := Items.repair_cost(id, dur, factor)
		if cost <= 0:
			continue
		any = true
		var t := "[b]%s[/b] [color=#a89a8a](Inventar)[/color] · %s" % [Items.name_of(id), "[color=#ff9a3c]stumpf[/color]" if dur <= 0 else "Haltbarkeit %d/%d" % [dur, Items.max_durability(id)]]
		_row(list, t, cost, "Schärfen", Game.geld >= cost, func() -> void:
			if Game.geld < cost:
				return
			Game.geld -= cost
			e["haltbarkeit"] = Items.max_durability(id)
			_message = "%s ist wieder scharf." % Items.name_of(id)
			_refresh())
	if not any:
		list.add_child(UiKit.label("Alle Waffen sind scharf.", 15, UiKit.C_DIM))
