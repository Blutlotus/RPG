class_name UiKit
extends RefCounted
## Gemeinsamer Stil für alle Menüs, Fenster und Knöpfe.

const C_BG := Color(0.075, 0.06, 0.07, 0.94)
const C_BORDER := Color("6e1c26")
const C_TEXT := Color("e8dccb")
const C_DIM := Color("a89a8a")
const C_GOLD := Color("d9b26a")
const C_PLAYER := Color("6fa8dc")
const C_ENEMY := Color("d0453a")


static func panel(border: Color = C_BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func label(text: String, size: int = 15, color: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func rich(width: float) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size = Vector2(width, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_color_override("default_color", C_TEXT)
	r.add_theme_font_size_override("normal_font_size", 14)
	r.add_theme_font_size_override("bold_font_size", 15)
	return r


static func button(text: String, width: float = 230.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 36)
	b.add_theme_font_size_override("font_size", 15)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(3)
		sb.set_content_margin_all(6)
		sb.set_border_width_all(1)
		match state:
			"normal":
				sb.bg_color = Color("2a1a1e")
				sb.border_color = Color("7a2a35")
			"hover":
				sb.bg_color = Color("4a1f27")
				sb.border_color = C_GOLD
			"pressed":
				sb.bg_color = Color("6e1c26")
				sb.border_color = C_GOLD
			"disabled":
				sb.bg_color = Color("1a1517")
				sb.border_color = Color("3a3033")
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
				sb.border_color = C_GOLD
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("5a5052"))
	return b


## Hebt einen Knopf als ausgewählt hervor (für Reiter und Listen).
static func mark_selected(b: Button, selected: bool) -> void:
	if not selected:
		return
	b.toggle_mode = true
	b.button_pressed = true
	b.add_theme_color_override("font_pressed_color", C_GOLD)
	b.add_theme_color_override("font_hover_pressed_color", C_GOLD)


## Halbdurchsichtiger Hintergrund, der alles darunter abdunkelt und Klicks abfängt.
static func dimmer(alpha: float = 0.65) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0, 0, 0, alpha)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	return c


## Zentriert ein Fenster in einem Vollbild-Container.
static func centered(child: Control) -> CenterContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.add_child(child)
	return center


## Setzt den Tastaturfokus, sobald das Element angezeigt wird.
static func focus_later(c: Control) -> void:
	var id := c.get_instance_id()
	(func() -> void:
		var o := instance_from_id(id)
		if o is Control and o.is_inside_tree() and not o.is_queued_for_deletion():
			o.grab_focus()).call_deferred()


static func format_time(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d Std." % [s / 3600, (s / 60) % 60]


## Liste, die ab etwa sieben Zeilen scrollt, damit das Fenster auf den Bildschirm passt.
static func scroll_list(parent: Control, rows: int, row_height: int) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if rows <= 7:
		parent.add_child(list)
		return list
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(0, 7 * (row_height + 8))
	parent.add_child(scroll)
	scroll.add_child(list)
	return list
