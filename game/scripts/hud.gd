extends CanvasLayer
## Benutzeroberfläche des Kampfes: Zugreihenfolge, Einheiteninfo,
## Kampfvorschau, Aktionsmenü, Kampflog sowie Start- und Endbildschirm.

signal action_chosen(id: String)
signal start_pressed

const C_BG := Color(0.075, 0.06, 0.07, 0.92)
const C_BORDER := Color("6e1c26")
const C_TEXT := Color("e8dccb")
const C_DIM := Color("a89a8a")
const C_GOLD := Color("d9b26a")
const C_PLAYER := Color("6fa8dc")
const C_ENEMY := Color("d0453a")

var root: Control
var turn_bar: HBoxContainer
var info: RichTextLabel
var forecast_panel: PanelContainer
var forecast: RichTextLabel
var action_panel: PanelContainer
var action_box: VBoxContainer
var hint: Label
var log_box: RichTextLabel
var lines: Array = []
var overlay: Control
var goal_label: Label
var level_panel: PanelContainer


func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Zugreihenfolge oben in der Mitte
	var tp := _panel()
	tp.anchor_left = 0.5
	tp.anchor_right = 0.5
	tp.offset_top = 8
	tp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(tp)
	var tv := VBoxContainer.new()
	tp.add_child(tv)
	var tl := _label("Zugreihenfolge – wer als Nächstes handelt", 12, C_DIM)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(tl)
	turn_bar = HBoxContainer.new()
	turn_bar.add_theme_constant_override("separation", 4)
	tv.add_child(turn_bar)
	goal_label = _label("", 13, C_GOLD)
	goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(goal_label)

	# Einheiteninfo oben links
	var ip := _panel()
	ip.offset_left = 10
	ip.offset_top = 106
	root.add_child(ip)
	info = _rich(300)
	ip.add_child(info)

	# Kampfvorschau oben rechts
	forecast_panel = _panel()
	forecast_panel.anchor_left = 1.0
	forecast_panel.anchor_right = 1.0
	forecast_panel.offset_left = -10
	forecast_panel.offset_right = -10
	forecast_panel.offset_top = 86
	forecast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(forecast_panel)
	forecast = _rich(290)
	forecast_panel.add_child(forecast)
	forecast_panel.visible = false

	# Aktionsmenü unten rechts
	action_panel = _panel()
	action_panel.anchor_left = 1.0
	action_panel.anchor_right = 1.0
	action_panel.anchor_top = 1.0
	action_panel.anchor_bottom = 1.0
	action_panel.offset_left = -10
	action_panel.offset_right = -10
	action_panel.offset_top = -10
	action_panel.offset_bottom = -10
	action_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	action_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	action_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(action_panel)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 6)
	action_panel.add_child(av)
	hint = _label("", 13, C_DIM)
	hint.custom_minimum_size = Vector2(230, 0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(hint)
	action_box = VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 5)
	av.add_child(action_box)

	# Kampflog unten links
	var lp := _panel()
	lp.anchor_top = 1.0
	lp.anchor_bottom = 1.0
	lp.offset_left = 10
	lp.offset_top = -10
	lp.offset_bottom = -10
	lp.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(lp)
	log_box = _rich(470)
	log_box.add_theme_font_size_override("normal_font_size", 13)
	lp.add_child(log_box)


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_BG
	sb.border_color = C_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _rich(width: float) -> RichTextLabel:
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


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(230, 36)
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
	b.add_theme_color_override("font_disabled_color", Color("5a5052"))
	return b


func team_color(u: Unit) -> Color:
	return C_PLAYER if u.team == "spieler" else C_ENEMY


func set_goal(text: String) -> void:
	goal_label.text = text


func show_turn_order(order: Array) -> void:
	for c in turn_bar.get_children():
		c.queue_free()
	for i in order.size():
		var u: Unit = order[i]
		var chip := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = team_color(u).darkened(0.72)
		sb.border_color = C_GOLD if i == 0 else team_color(u).darkened(0.2)
		sb.set_border_width_all(2 if i == 0 else 1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		chip.add_theme_stylebox_override("panel", sb)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(_label(u.short_name, 13, C_GOLD if i == 0 else C_TEXT))
		turn_bar.add_child(chip)


func show_unit(u: Unit, terrain: Dictionary) -> void:
	if u == null:
		info.text = ""
		return
	var col := team_color(u).to_html(false)
	var w := u.weapon
	var t := "[b][color=#%s]%s[/color][/b]\n[color=#a89a8a]%s[/color]\n" % [col, u.display_name, u.class_label]
	t += "Stufe [b]%d[/b]" % u.level
	if u.team == "spieler":
		t += " · EXP %d / %d" % [u.exp_points, Progression.exp_needed()]
	t += "   Initiative: %d\n" % u.ct
	t += "Lebenspunkte: [b]%d / %d[/b]\n" % [u.hp, u.max_hp]
	t += "STÄ %d · MAG %d · GES %d · TEM %d\nGLÜ %d · VER %d · RES %d · BEW %d\n" % [u.stat("staerke"), u.stat("magie"), u.stat("geschick"), u.stat("tempo"), u.stat("glueck"), u.stat("verteidigung"), u.stat("resistenz"), u.stat("bewegung")]
	t += "Rüstung: %s" % Data.display_name(u.armor)
	var worn: Array = []
	for slot in Items.SLOTS:
		var item := str(u.gear.get(slot, ""))
		if slot != "waffe" and not Items.get_def(item).get("boni", {}).is_empty():
			worn.append(Items.name_of(item))
	if not worn.is_empty():
		t += " · " + ", ".join(worn)
	t += "\n"
	t += "Waffe: [b]%s[/b] (%s, %s)" % [w.get("name", "–"), Data.display_name(str(w.get("klasse", ""))), Data.display_name(str(w.get("schadensart", "")))]
	if u.weapon_broken():
		t += " [color=#ff9a3c]%s ist stumpf[/color]" % Items.name_of(u.weapon_id)
	elif u.durability >= 0 and u.weapon_id != "":
		if u.weapon_points.has(w.get("klasse", "")):
			t += " · Rang %s" % WeaponRanks.rank_for(int(u.weapon_points[w.klasse]))
		t += " · Haltbarkeit %d/%d" % [u.durability, Items.max_durability(u.weapon_id)]
	t += "\n"
	t += "  Macht %d · Treffer %d · Krit %d · Reichweite %s" % [int(w.get("macht", 0)), int(w.get("treffer", 0)), int(w.get("krit", 0)), _range_text(w)]
	if int(w.get("schlaege", 1)) > 1:
		t += " · %d Schläge" % int(w.get("schlaege", 1))
	t += "\n"
	if not u.abilities.is_empty():
		var names: Array = []
		for a in u.abilities:
			names.append(str(Data.abilities.get(a, {}).get("name", a)))
		t += "Fähigkeiten: %s\n" % ", ".join(names)
	if u.team == "gegner":
		t += "[color=#ff9a3c]Orange Felder: Hier kann diese Einheit im nächsten Zug angreifen.[/color]\n"
	t += "[color=#a89a8a]Gelände: %s" % terrain.get("name", "?")
	if int(terrain.get("ausweichen", 0)) > 0 or int(terrain.get("verteidigung", 0)) > 0:
		t += " (Ausweichen +%d, Verteidigung +%d)" % [int(terrain.get("ausweichen", 0)), int(terrain.get("verteidigung", 0))]
	t += "[/color]"
	info.text = t


func _range_text(src: Dictionary) -> String:
	var a := int(src.get("reichweite_min", 1))
	var b := int(src.get("reichweite_max", 1))
	return str(a) if a == b else "%d–%d" % [a, b]


func show_forecast(att: Unit, def: Unit, f: Dictionary, ability: Dictionary) -> void:
	var a: Dictionary = f.atk
	var d: Dictionary = f.def
	var t := "[b]Kampfvorschau[/b]\n"
	if not ability.is_empty():
		t += "[color=#e0485a]%s[/color]" % ability.get("name", "")
		if int(ability.get("lp_kosten", 0)) > 0:
			t += " – kostet %d LP" % int(ability.get("lp_kosten", 0))
		t += "\n"
	t += "[color=#%s]%s[/color] (%d LP)\n" % [team_color(att).to_html(false), att.display_name, att.hp]
	t += "  Schaden [b]%d[/b]%s · Treffer [b]%d %%[/b] · Krit %d %%\n" % [a.damage, (" ×%d" % a.hits) if a.hits > 1 else "", a.hit, a.crit]
	var notes: Array = []
	if a.triangle > 0:
		notes.append("[color=#7fbf4d]Waffenvorteil[/color]")
	elif a.triangle < 0:
		notes.append("[color=#e0485a]Waffennachteil[/color]")
	if a.factor > 1.0:
		notes.append("[color=#7fbf4d]effektiv gegen %s[/color]" % Data.display_name(def.armor))
	elif a.factor < 1.0:
		notes.append("[color=#e0485a]schwach gegen %s[/color]" % Data.display_name(def.armor))
	if a.magic:
		notes.append("ignoriert Rüstung")
	if a.drain > 0.0:
		notes.append("heilt %d %% des Schadens" % int(a.drain * 100))
	if not notes.is_empty():
		t += "  " + ", ".join(notes) + "\n"
	t += "[color=#%s]%s[/color] (%d LP)\n" % [team_color(def).to_html(false), def.display_name, def.hp]
	if d.get("can_counter", false):
		t += "  Gegenangriff: Schaden [b]%d[/b]%s · Treffer [b]%d %%[/b] · Krit %d %%\n" % [d.damage, (" ×%d" % d.hits) if d.hits > 1 else "", d.hit, d.crit]
	else:
		t += "  [color=#a89a8a]Kein Gegenangriff möglich[/color]\n"
	var max_dmg: int = a.damage * a.hits
	if max_dmg >= def.hp:
		t += "[color=#d9b26a]Kann das Ziel besiegen.[/color]"
	else:
		t += "[color=#a89a8a]Ziel danach höchstens noch %d LP.[/color]" % maxi(0, def.hp - max_dmg)
	forecast.text = t
	forecast_panel.visible = true


func hide_forecast() -> void:
	forecast_panel.visible = false


func set_actions(actions: Array, hint_text: String) -> void:
	for c in action_box.get_children():
		c.queue_free()
	hint.text = hint_text
	for a in actions:
		var b := _button(str(a.label))
		b.disabled = not bool(a.get("enabled", true))
		if a.has("tooltip"):
			b.tooltip_text = str(a.tooltip)
		var id := str(a.id)
		b.pressed.connect(func() -> void: action_chosen.emit(id))
		action_box.add_child(b)


## Fenster beim Stufenaufstieg: alle acht Werte, gestiegene in Gold mit +1.
func show_level_up(u: Unit, before: Dictionary, gains: Dictionary) -> void:
	hide_level_up()
	level_panel = _panel()
	var sb: StyleBoxFlat = level_panel.get_theme_stylebox("panel").duplicate()
	sb.border_color = C_GOLD
	sb.set_content_margin_all(16)
	level_panel.add_theme_stylebox_override("panel", sb)
	level_panel.anchor_left = 0.5
	level_panel.anchor_right = 0.5
	level_panel.anchor_top = 0.5
	level_panel.anchor_bottom = 0.5
	level_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	level_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(level_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	level_panel.add_child(v)
	var title := _label("Stufenaufstieg!", 26, C_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := _label("%s erreicht Stufe %d" % [u.display_name, u.level], 16, C_TEXT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for k in Progression.GROWTH_KEYS:
		var up := int(gains.get(k, 0)) > 0
		var value := int(before.get(k, 0)) + int(gains.get(k, 0))
		var l := _label("%s  %d%s" % [Data.display_name(k), value, "  +1" if up else ""], 17, C_GOLD if up else C_DIM)
		l.custom_minimum_size = Vector2(120, 0)
		grid.add_child(l)
	if gains.is_empty():
		var none := _label("Diesmal ist kein Wert gestiegen.", 14, C_DIM)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(none)


func hide_level_up() -> void:
	if level_panel != null:
		level_panel.queue_free()
		level_panel = null


func add_log(text: String) -> void:
	lines.append(text)
	while lines.size() > 6:
		lines.pop_front()
	log_box.text = "\n".join(lines)


## buttons: Liste aus [Text, Callable].
func _overlay(title: String, body: String, buttons: Array) -> void:
	hide_overlay()
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.65)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var p := _panel()
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(_label(title, 28, C_GOLD))
	var r := _rich(640)
	r.text = body
	r.add_theme_font_size_override("normal_font_size", 15)
	v.add_child(r)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for i in buttons.size():
		var b := _button(str(buttons[i][0]))
		b.custom_minimum_size.x = 280
		b.pressed.connect(buttons[i][1])
		row.add_child(b)
		if i == 0:
			UiKit.focus_later(b)


func show_intro(map_def: Dictionary, with_leader: bool = true) -> void:
	var t := "[i]%s[/i]\n\n" % map_def.get("beschreibung", "")
	t += "[b]Ziel:[/b] %s [b]Niederlage:[/b] %s [color=#e0485a]Gefallene Gefährten kehren nicht zurück.[/color]\n\n" % [str(map_def.get("ziel", "Besiege alle Gegner.")), ("Seldanna fällt" if with_leader else "Alle fallen (Seldanna ist in Ausbildung)") + str(map_def.get("niederlage", "")) + "."]
	var weak: Array = []
	if Game.active:
		for d in Game.fighters(bool(map_def.get("im_lager", false))):
			if not Game.penalty_for(d).is_empty():
				weak.append("%s %s" % [Game.name_of(d), Game.penalty_text(Game.penalty_for(d))])
	if not weak.is_empty():
		t += "[color=#ff9a3c]Geschwächt durch Hunger, Müdigkeit oder Blutdurst: %s[/color]\n\n" % " · ".join(weak)
	t += "[b]Initiative:[/b] Jede Einheit sammelt laufend Initiative – je höher ihr Tempo, desto schneller. Bei 100 ist sie am Zug. Bewegen [i]und[/i] handeln kostet 100, nur eines davon 80, nichts tun 60 – wer weniger tut, ist früher wieder dran. Die Leiste oben zeigt die kommenden Züge.\n\n"
	t += "[b]Steuerung:[/b] Klicke auf ein blaues Feld, um dich zu bewegen. Wähle rechts [i]Angriff[/i] oder eine Fähigkeit und klicke dann auf ein rot markiertes Ziel. Fahre mit der Maus über Einheiten, um ihre Werte zu sehen – bei Gegnern zeigen orange Felder ihre Gefahrenzone. Rechtsklick oder Esc bricht ab.\n\n"
	t += "[b]Gelände:[/b] Wald und Hügel geben Ausweichen und Verteidigung, kosten aber mehr Bewegung. Hieb ist stark gegen leichte Rüstung, Wucht gegen Platte. Schwert schlägt Axt, Axt schlägt Speer, Speer schlägt Schwert.\n\n"
	t += "[b]Erfahrung:[/b] Gefährten sammeln EXP im Kampf. Bei 100 EXP steigen sie eine Stufe auf, und jeder Wert hat eine eigene Chance, um 1 zu wachsen.\n\n"
	t += "[color=#a89a8a]Prototyp mit Platzhaltergrafik.[/color]"
	_overlay(str(map_def.get("name", "Kampf")), t, [["Kampf beginnen", func() -> void: start_pressed.emit()]])


func show_end(victory: bool, details: String, buttons: Array) -> void:
	_overlay("Sieg!" if victory else "Niederlage", details, buttons)


func hide_overlay() -> void:
	if overlay != null:
		overlay.queue_free()
		overlay = null
