extends PanelContainer
## Fenster mit den Spielständen. mode "save" speichert, mode "load" lädt.
## Gibt Bescheid über die Signale closed und load_requested.

signal closed
signal load_requested(slot: String)

var mode := "load"
var _list: VBoxContainer
var _note: Label


func _init() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.C_BG
	sb.border_color = UiKit.C_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	v.add_child(UiKit.label("Spiel speichern" if mode == "save" else "Spiel laden", 24, UiKit.C_GOLD))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	v.add_child(_list)
	_note = UiKit.label("", 14, UiKit.C_DIM)
	v.add_child(_note)
	var back := UiKit.button("Zurück", 560)
	back.pressed.connect(func() -> void: closed.emit())
	v.add_child(back)
	_refresh()


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	var first: Button = null
	for slot in Game.SLOTS:
		if mode == "save" and slot == "auto":
			continue
		var exists := not Game.read_slot(slot).is_empty()
		var b := UiKit.button(Game.slot_summary(slot), 560)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		b.disabled = mode == "load" and not exists
		var s: String = slot
		b.pressed.connect(func() -> void: _on_slot(s))
		_list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if first != null:
		UiKit.focus_later(first)
	if mode == "load":
		_note.text = "Der automatische Spielstand wird vor jedem Kampf angelegt."
	else:
		_note.text = "Ein vorhandener Spielstand wird überschrieben."


func _on_slot(slot: String) -> void:
	if mode == "save":
		if Game.save_game(slot):
			_note.text = "Gespeichert in %s." % Game.slot_label(slot)
			_note.add_theme_color_override("font_color", UiKit.C_GOLD)
		else:
			_note.text = "Speichern fehlgeschlagen. Der Browser erlaubt eventuell keinen Speicher."
			_note.add_theme_color_override("font_color", UiKit.C_ENEMY)
		var keep := _note.text
		_refresh()
		_note.text = keep
	else:
		load_requested.emit(slot)
