extends PanelContainer
## Waffenlehrer aus data/lehrer.json: Genau ein Gefährte lernt genau eine neue
## Waffenart, danach unterrichtet dieser Lehrer niemanden mehr.

signal closed

var teacher_id := ""
## Gewählter Gefährte und Waffenart, solange noch bestätigt werden muss
var _member := -1
var _art := ""
var _content: VBoxContainer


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
	_content.add_theme_constant_override("separation", 10)
	add_child(_content)
	_refresh()


func _refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var teacher: Dictionary = Data.teachers.get(teacher_id, {})
	_content.add_child(UiKit.label(str(teacher.get("name", "Lehrer")), 24, UiKit.C_GOLD))
	if _member >= 0:
		_confirm(int(teacher.get("dauer_tage", 3)))
		return
	var r := UiKit.rich(760)
	r.text = "Wer soll was lernen? [color=#ff9a3c]Nur ein Gefährte und nur eine Waffenart[/color], danach nimmt dieser Lehrer niemanden mehr an."
	_content.add_child(r)
	var rows := UiKit.scroll_list(_content, Game.roster.size(), 48)
	for i in Game.roster.size():
		var d: Dictionary = Game.roster[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		rows.add_child(h)
		var who := UiKit.rich(330)
		var note := WeaponRanks.summary(d.waffenpunkte)
		if not Game.is_present(d):
			note = Game.place_text(d)
		elif Game.is_last_present(i):
			note = "muss bei der Gruppe bleiben"
		who.text = "[b]%s[/b]\n[color=#a89a8a]%s[/color]" % [_name_of(i), note]
		h.add_child(who)
		for art in teacher.get("waffenarten", []):
			var b := UiKit.button("lernt " + Data.display_name(str(art)), 135)
			b.disabled = not Game.can_learn(teacher_id, i, str(art))
			var a := str(art)
			b.pressed.connect(func() -> void:
				_member = i
				_art = a
				_refresh())
			h.add_child(b)
	var back := UiKit.button("Noch nicht", 200)
	back.pressed.connect(func() -> void: closed.emit())
	_content.add_child(back)
	UiKit.focus_later(back)


func _confirm(days: int) -> void:
	var r := UiKit.rich(760)
	r.text = "[b]%s lernt: %s (Rang E).[/b]\n%s\n[color=#ff9a3c]Diese Wahl ist endgültig.[/color]" % [_name_of(_member), Data.display_name(_art), ("Seldanna fehlt %d Tage. Solange kämpft die Gruppe ohne sie, und Hauptmissionen sind nicht möglich." if Game.is_leader(Game.roster[_member]) else "Wegen der Ausbildung fehlt dieser Gefährte %d Tage lang im Kampf. Die Fristen eurer Quests laufen weiter.") % days]
	_content.add_child(r)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_content.add_child(row)
	var yes := UiKit.button("Ausbildung beginnen", 240)
	yes.pressed.connect(func() -> void:
		Game.start_training(teacher_id, _member, _art)
		closed.emit())
	row.add_child(yes)
	var no := UiKit.button("Zurück", 160)
	no.pressed.connect(func() -> void:
		_member = -1
		_refresh())
	row.add_child(no)
	UiKit.focus_later(no)


func _name_of(i: int) -> String:
	return str(Data.unit_templates.get(str(Game.roster[i].vorlage), {}).get("kurzname", Game.roster[i].vorlage))
