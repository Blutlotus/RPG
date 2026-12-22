extends CanvasLayer
## Oberfläche der Overworld: Ortsname, Hinweis zum Interagieren, Dialogfenster,
## Pausemenü (Gefolge, Speichern, Laden, Hauptmenü), Gefolge-Übersicht, Handel
## und kurze Meldungen.

signal option_chosen(index: int)
signal rest_requested
signal rest_chosen(hours: float, kind: String)
signal menu_opened
signal menu_closed

const SaveMenu := preload("res://scripts/save_menu.gd")
const PartyMenu := preload("res://scripts/party_menu.gd")
const ShopMenu := preload("res://scripts/shop_menu.gd")
const CampMenu := preload("res://scripts/camp_menu.gd")
const QuestMenu := preload("res://scripts/quest_menu.gd")
const TeacherMenu := preload("res://scripts/teacher_menu.gd")

var root: Control
var place_label: Label
var prompt_panel: PanelContainer
var prompt_label: Label
var dialog_panel: PanelContainer
var dialog_speaker: Label
var dialog_text: RichTextLabel
var dialog_options: VBoxContainer
var toast: Label
var toast_tween: Tween
var menu_layer: Control
## Was gerade im Menü offen ist: "menu", "gefolge", "handel" …
var menu_kind := ""
var money_label: Label
var time_label: Label
var quest_label: RichTextLabel
var dialog_open := false
var area_map: Control
var map_layer: Control


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var pp := UiKit.panel()
	pp.offset_left = 10
	pp.offset_top = 10
	root.add_child(pp)
	var pv := VBoxContainer.new()
	pp.add_child(pv)
	place_label = UiKit.label("", 18, UiKit.C_GOLD)
	pv.add_child(place_label)
	money_label = UiKit.label("", 14, UiKit.C_TEXT)
	pv.add_child(money_label)
	time_label = UiKit.label("", 14, UiKit.C_TEXT)
	pv.add_child(time_label)
	pv.add_child(UiKit.label("Klick oder WASD: laufen · E: sprechen · T: trinken · R: Feldlager · Esc: Menü", 12, UiKit.C_DIM))
	quest_label = UiKit.rich(370)
	pv.add_child(quest_label)
	refresh_status()

	var mb := UiKit.button("Menü", 110)
	mb.anchor_left = 1.0
	mb.anchor_right = 1.0
	mb.offset_left = -120
	mb.offset_right = -10
	mb.offset_top = 10
	mb.offset_bottom = 46
	mb.pressed.connect(open_menu)
	root.add_child(mb)
	var kb := UiKit.button("Karte", 110)
	kb.anchor_left = 1.0
	kb.anchor_right = 1.0
	kb.offset_left = -240
	kb.offset_right = -130
	kb.offset_top = 10
	kb.offset_bottom = 46
	kb.pressed.connect(toggle_map)
	root.add_child(kb)
	var gb := UiKit.button("Gefolge", 110)
	gb.anchor_left = 1.0
	gb.anchor_right = 1.0
	gb.offset_left = -360
	gb.offset_right = -250
	gb.offset_top = 10
	gb.offset_bottom = 46
	gb.pressed.connect(open_party)
	root.add_child(gb)

	var qb := UiKit.button("Quests", 110)
	qb.anchor_left = 1.0
	qb.anchor_right = 1.0
	qb.offset_left = -480
	qb.offset_right = -370
	qb.offset_top = 10
	qb.offset_bottom = 46
	qb.pressed.connect(open_quests)
	root.add_child(qb)

	prompt_panel = UiKit.panel(UiKit.C_GOLD)
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_top = -60
	prompt_panel.offset_bottom = -60
	prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(prompt_panel)
	prompt_label = UiKit.label("", 15, UiKit.C_TEXT)
	prompt_panel.add_child(prompt_label)
	prompt_panel.visible = false

	dialog_panel = UiKit.panel(UiKit.C_GOLD)
	dialog_panel.anchor_left = 0.5
	dialog_panel.anchor_right = 0.5
	dialog_panel.anchor_top = 1.0
	dialog_panel.anchor_bottom = 1.0
	dialog_panel.offset_top = -16
	dialog_panel.offset_bottom = -16
	dialog_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dialog_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dialog_panel.add_child(dv)
	dialog_speaker = UiKit.label("", 18, UiKit.C_GOLD)
	dv.add_child(dialog_speaker)
	dialog_text = UiKit.rich(700)
	dialog_text.add_theme_font_size_override("normal_font_size", 16)
	dv.add_child(dialog_text)
	dialog_options = VBoxContainer.new()
	dialog_options.add_theme_constant_override("separation", 5)
	dv.add_child(dialog_options)
	dialog_panel.visible = false

	toast = UiKit.label("", 16, UiKit.C_GOLD)
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.offset_top = 60
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	toast.add_theme_constant_override("outline_size", 5)
	root.add_child(toast)


## Übersichtskarte des Gebiets (wird von der Overworld erzeugt).
func set_area_map(m: Control) -> void:
	area_map = m
	map_layer = UiKit.dimmer()
	map_layer.visible = false
	root.add_child(map_layer)
	var pc := UiKit.panel(UiKit.C_GOLD)
	var center := UiKit.centered(pc)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_layer.add_child(center)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pc.add_child(v)
	v.add_child(UiKit.label("Karte", 20, UiKit.C_GOLD))
	v.add_child(m)
	var hint := UiKit.label("M, Esc oder Klick: schließen", 12, UiKit.C_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	map_layer.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			toggle_map())


func toggle_map() -> void:
	if map_layer == null or dialog_open or menu_is_open():
		return
	map_layer.visible = not map_layer.visible
	if map_layer.visible:
		area_map.queue_redraw()


func map_is_open() -> bool:
	return map_layer != null and map_layer.visible


func refresh_money() -> void:
	var food := Game.count_item("proviant")
	money_label.text = "Geld: %s · Proviant: %d (%d pro Tag)" % [Items.format_money(Game.geld), food, Game.food_need()]
	var low := food < Game.food_need() or Game.hunger > 0
	money_label.add_theme_color_override("font_color", Color("ff9a3c") if low else UiKit.C_TEXT)


## Uhrzeit, Geld, Proviant und die drei dringendsten Quests.
func refresh_status() -> void:
	refresh_money()
	time_label.text = "Tag %d, %d Uhr%s" % [Game.day(), Game.hour(), " · Die Gruppe hungert" if Game.hunger > 0 else ""]
	var lines: Array = []
	var tired := Game.present_members().filter(func(d: Dictionary) -> bool: return not Game.is_leader(d) and int(Game.energy_level(d).get("malus", 0)) > 0)
	if not tired.is_empty():
		lines.append("[color=#ff9a3c]Müde: %s[/color]" % Game.names_of(tired))
	if not Game.leader_away():
		lines.append("Seldannas Blut: [color=#%s]%s[/color]" % [Game.blood_level().get("farbe", "e8dccb"), Game.blood_level().get("name", "")])
	if Game.suspicion_name() != "":
		lines.append("Verdacht: [color=#ff9a3c]%s[/color]" % Game.suspicion_name())
	for id in Quests.active_ids().slice(0, 3):
		var left := Quests.time_text(id)
		var t := "[color=#d9b26a]•[/color] %s" % Quests.get_def(id).get("titel", id)
		if Quests.is_ready(id):
			t += " [color=#7fbf4d](abgeben)[/color]"
		elif left != "":
			t += " [color=#%s](%s)[/color]" % ["e0485a" if Quests.hours_left(id) < 24.0 else "a89a8a", left]
		lines.append(t)
	var text := "\n".join(lines)
	if quest_label.text != text:
		quest_label.text = text


func set_place(name: String) -> void:
	place_label.text = name


func show_prompt(text: String) -> void:
	prompt_label.text = text
	prompt_panel.visible = text != "" and not dialog_open


func show_toast(text: String) -> void:
	toast.text = text
	toast.modulate.a = 1.0
	if toast_tween != null:
		toast_tween.kill()
	var tw := create_tween()
	toast_tween = tw
	tw.tween_interval(maxf(1.8, text.length() * 0.045))
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)


# ---------------------------------------------------------------- Dialog

## options: Array von Texten. Ein Klick meldet den Index über option_chosen.
func show_dialog(speaker: String, text: String, options: Array, allowed: Array = []) -> void:
	dialog_open = true
	prompt_panel.visible = false
	dialog_panel.visible = true
	dialog_speaker.text = speaker
	dialog_speaker.visible = speaker != ""
	dialog_text.text = text
	for c in dialog_options.get_children():
		c.queue_free()
	for i in options.size():
		var b := UiKit.button("%d. %s" % [i + 1, options[i]], 700)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = i < allowed.size() and not allowed[i]
		var idx: int = i
		b.pressed.connect(func() -> void: option_chosen.emit(idx))
		dialog_options.add_child(b)
		if i == 0:
			UiKit.focus_later(b)


func hide_dialog() -> void:
	dialog_open = false
	dialog_panel.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if not dialog_open or not (event is InputEventKey) or not event.pressed:
		return
	var n: int = event.keycode - KEY_1
	if n >= 0 and n < dialog_options.get_child_count():
		get_viewport().set_input_as_handled()
		option_chosen.emit(n)


# ---------------------------------------------------------------- Menü

func menu_is_open() -> bool:
	return menu_layer != null


func open_menu() -> void:
	if menu_layer != null or dialog_open:
		return
	menu_opened.emit()
	_show_main_menu()


func close_menu() -> void:
	if menu_layer != null:
		menu_layer.queue_free()
		menu_layer = null
	menu_kind = ""
	refresh_status()
	menu_closed.emit()


## Gefolge-Übersicht (Taste G oder Knopf „Gefolge“).
func open_party(from_menu: bool = false) -> void:
	if dialog_open or map_is_open() or (menu_layer != null and not from_menu):
		return
	if not from_menu:
		menu_opened.emit()
	var m := PartyMenu.new()
	m.closed.connect(_show_main_menu if from_menu else close_menu)
	_new_layer(m)
	menu_kind = "gefolge"


## Questbuch (Taste Q oder Knopf „Quests“).
func open_quests(from_menu: bool = false) -> void:
	if dialog_open or map_is_open() or (menu_layer != null and not from_menu):
		return
	if not from_menu:
		menu_opened.emit()
	var m := QuestMenu.new()
	m.closed.connect(_show_main_menu if from_menu else close_menu)
	_new_layer(m)
	menu_kind = "quests"


## Feldlager oder Taverne: Wer bleibt, wer kommt mit, rasten.
func open_camp(kind: String) -> void:
	if menu_layer != null:
		return
	menu_opened.emit()
	var m := CampMenu.new()
	m.kind = kind
	m.closed.connect(close_menu)
	m.rest_chosen.connect(func(hours: float, k: String) -> void:
		close_menu()
		rest_chosen.emit(hours, k))
	_new_layer(m)
	menu_kind = "lager"


## Handelsfenster eines Händlers aus data/haendler.json.
func open_shop(trader_id: String) -> void:
	if menu_layer != null:
		return
	menu_opened.emit()
	var m := ShopMenu.new()
	m.trader_id = trader_id
	m.closed.connect(close_menu)
	_new_layer(m)
	menu_kind = "handel"


## Fenster eines Waffenlehrers aus data/lehrer.json.
func open_teacher(teacher_id: String) -> void:
	if menu_layer != null:
		return
	menu_opened.emit()
	var m := TeacherMenu.new()
	m.teacher_id = teacher_id
	m.closed.connect(close_menu)
	_new_layer(m)
	menu_kind = "lehrer"


func _new_layer(content: Control) -> void:
	if menu_layer != null:
		menu_layer.queue_free()
	menu_layer = UiKit.dimmer(0.6)
	prompt_panel.visible = false
	root.add_child(menu_layer)
	menu_layer.add_child(UiKit.centered(content))


func _show_main_menu() -> void:
	var p := UiKit.panel(UiKit.C_GOLD)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.label("Menü", 24, UiKit.C_GOLD))
	v.add_child(UiKit.label("Spielzeit: %s" % UiKit.format_time(Game.play_time), 13, UiKit.C_DIM))
	var items := [
		["Weiterspielen", close_menu],
		["Gefolge", func() -> void: open_party(true)],
		["Questbuch", func() -> void: open_quests(true)],
		["Feldlager", func() -> void:
			close_menu()
			rest_requested.emit()],
		["Speichern", func() -> void: _show_saves("save")],
		["Laden", func() -> void: _show_saves("load")],
		["Hauptmenü", func() -> void: Game.to_main_menu()],
	]
	for it in items:
		var b := UiKit.button(it[0], 260)
		b.pressed.connect(it[1])
		v.add_child(b)
		if it[0] == "Weiterspielen":
			UiKit.focus_later(b)
	_new_layer(p)
	menu_kind = "menu"


func _show_saves(mode: String) -> void:
	var m := SaveMenu.new()
	m.mode = mode
	m.closed.connect(_show_main_menu)
	m.load_requested.connect(func(slot: String) -> void:
		if Game.load_game(slot):
			Game.return_to_overworld())
	_new_layer(m)
