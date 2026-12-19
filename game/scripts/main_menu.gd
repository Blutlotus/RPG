extends Control
## Hauptmenü: Fortsetzen, Neues Spiel, Spiel laden.

const SaveMenu := preload("res://scripts/save_menu.gd")

var content: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("0d0a0c")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var art := _Backdrop.new()
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	_show_main()


func _set_content(c: Control) -> void:
	if content != null:
		content.queue_free()
	content = UiKit.centered(c)
	add_child(content)


func _show_main() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var title := UiKit.label("Blutblüte", 64, Color("c8323f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("1a0508"))
	title.add_theme_constant_override("outline_size", 8)
	v.add_child(title)
	var sub := UiKit.label("Ein Taktik-RPG aus der Welt Nymbrea · Prototyp", 16, UiKit.C_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	v.add_child(spacer)
	var latest := Game.latest_slot()
	var first: Button = null
	if latest != "":
		var cont := UiKit.button("Fortsetzen", 300)
		cont.tooltip_text = Game.slot_summary(latest)
		cont.pressed.connect(func() -> void: _load(latest))
		v.add_child(cont)
		var info := UiKit.label(Game.slot_summary(latest), 12, UiKit.C_DIM)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(info)
		first = cont
	var new_game := UiKit.button("Neues Spiel", 300)
	new_game.pressed.connect(_new_game)
	v.add_child(new_game)
	var load_b := UiKit.button("Spiel laden", 300)
	load_b.disabled = latest == ""
	load_b.pressed.connect(_show_load)
	v.add_child(load_b)
	for b in v.get_children():
		if b is Button:
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if first == null:
		first = new_game
	UiKit.focus_later(first)
	_set_content(v)


func _show_load() -> void:
	var m := SaveMenu.new()
	m.mode = "load"
	m.closed.connect(_show_main)
	m.load_requested.connect(_load)
	_set_content(m)


func _new_game() -> void:
	Game.new_game()
	Game.return_to_overworld()


func _load(slot: String) -> void:
	if Game.load_game(slot):
		Game.return_to_overworld()


## Schlichte Hintergrundgrafik: eine Blüte aus Blutstropfen und ein Mond.
class _Backdrop extends Control:
	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, -150)
		draw_circle(c + Vector2(260, -40), 70, Color(0.85, 0.78, 0.7, 0.06))
		for i in 8:
			var a := i * TAU / 8.0
			var p := c + Vector2.RIGHT.rotated(a) * 34
			draw_set_transform(p, a, Vector2(1.6, 0.7))
			draw_circle(Vector2.ZERO, 16, Color(0.6, 0.06, 0.12, 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(c, 10, Color(0.85, 0.6, 0.25, 0.7))
		draw_rect(Rect2(0, size.y - 120, size.x, 120), Color(0.04, 0.03, 0.035, 0.9))
