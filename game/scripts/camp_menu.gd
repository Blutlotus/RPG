extends PanelContainer
## Feldlager und Taverne: festlegen, wer bleibt und wer mitkommt, und rasten.
## kind = "lager" oder "taverne".

signal closed
## Rasten: Stunden und Art
signal rest_chosen(hours: float, kind: String)

var kind := "lager"
var _content: VBoxContainer
var _rows: VBoxContainer


func _init() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.C_BG
	sb.border_color = UiKit.C_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)


func _ready() -> void:
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 8)
	add_child(_content)
	_refresh()


func _refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	_content.add_child(UiKit.label("Taverne" if kind == "taverne" else "Feldlager", 24, UiKit.C_GOLD))
	var r := UiKit.rich(760)
	if kind == "taverne":
		r.text = "Wer hier bleibt, ruht sich aus und wird verköstigt: %s pro Tag und Kopf. Alle anderen ziehen weiter. Ohne Seldanna sind keine Hauptmissionen möglich." % Items.format_money(int(Game.time_rules().get("taverne_preis_pro_kopf", 20)))
	else:
		r.text = "Wer im Feldlager bleibt, ruht sich aus und isst von eurem Proviant (%d Stück, %d pro Tag). Alle anderen ziehen weiter. Ohne Seldanna sind keine Hauptmissionen möglich." % [Game.count_item("proviant"), Game.food_need()]
	_content.add_child(r)
	_rows = UiKit.scroll_list(_content, Game.roster.size(), 48)
	for i in Game.roster.size():
		_row(i)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	_content.add_child(buttons)
	var night := UiKit.button("Bis zum Morgen rasten" + (" (%s)" % Items.format_money(Game.inn_price()) if kind == "taverne" else ""), 290)
	night.disabled = kind == "taverne" and Game.geld < Game.inn_price()
	night.pressed.connect(func() -> void: rest_chosen.emit(Game.hours_until_morning(), kind))
	buttons.add_child(night)
	if kind == "lager":
		var short := UiKit.button("4 Stunden ausruhen", 190)
		short.pressed.connect(func() -> void: rest_chosen.emit(4.0, kind))
		buttons.add_child(short)
		var pack := UiKit.button("Lager abbauen", 160)
		pack.pressed.connect(func() -> void:
			Game.break_camp()
			closed.emit())
		buttons.add_child(pack)
	var done := UiKit.button("Weiterziehen", 160)
	done.pressed.connect(func() -> void: closed.emit())
	buttons.add_child(done)
	UiKit.focus_later(done)


func _row(i: int) -> void:
	var d: Dictionary = Game.roster[i]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_rows.add_child(h)
	var who := UiKit.rich(400)
	var place := Game.place_of(d)
	who.text = "[b]%s[/b]  %s\n[color=#a89a8a]%s[/color]" % [Game.name_of(d), Game.condition_text(d), Game.place_text(d)]
	h.add_child(who)
	if Game.in_training(d):
		return
	if Game.is_present(d):
		var stay := UiKit.button("Bleibt hier", 160)
		stay.disabled = Game.is_last_present(i)
		stay.pressed.connect(func() -> void:
			Game.leave_behind(i, kind)
			_refresh())
		h.add_child(stay)
	elif place == kind:
		var come := UiKit.button("Kommt mit", 160)
		come.pressed.connect(func() -> void:
			Game.take_along(i)
			_refresh())
		h.add_child(come)
