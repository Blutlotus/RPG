extends PanelContainer
## Questbuch (Taste Q): laufende Quests mit Ziel, Frist und Belohnung, Neuigkeiten
## aus der Welt sowie erledigte und gescheiterte Quests.

signal closed

var tab := "aktiv"
var _content: VBoxContainer


func _init() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.C_BG
	sb.border_color = UiKit.C_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(14)
	add_theme_stylebox_override("panel", sb)


func _ready() -> void:
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	add_child(_content)
	_refresh()


func _refresh() -> void:
	for c in _content.get_children():
		c.queue_free()
	var head := HBoxContainer.new()
	_content.add_child(head)
	head.add_child(UiKit.label("Questbuch", 24, UiKit.C_GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UiKit.label("Tag %d, %d Uhr" % [Game.day(), Game.hour()], 16, UiKit.C_GOLD))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_content.add_child(tabs)
	for t in [["aktiv", "Offen"], ["neues", "Neuigkeiten"], ["fertig", "Abgeschlossen"]]:
		var b := UiKit.button(t[1], 160)
		UiKit.mark_selected(b, t[0] == tab)
		var id: String = t[0]
		b.pressed.connect(func() -> void:
			tab = id
			_refresh())
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	var texts: Array = []
	match tab:
		"aktiv":
			texts = Quests.active_ids().map(_quest_text)
			_fill(list, texts, "Zurzeit keine offenen Quests. Fragt in Berm nach Arbeit.")
		"neues":
			for n in Game.news:
				texts.push_front("[color=#d9b26a]Tag %d[/color]  %s" % [int(n.tag), n.text])
			_fill(list, texts, "Noch nichts Neues.")
		"fertig":
			for id in Quests.ids():
				var s := Quests.status(id)
				if s == "erledigt":
					texts.append("[b]%s[/b]  [color=#7fbf4d]erledigt[/color]" % Quests.get_def(id).get("titel", id))
				elif s == "gescheitert":
					texts.append("[b]%s[/b]  [color=#e0485a]gescheitert[/color]" % Quests.get_def(id).get("titel", id))
			_fill(list, texts, "Noch keine abgeschlossenen Quests.")
	var foot := HBoxContainer.new()
	_content.add_child(foot)
	foot.add_child(UiKit.label("Q oder Esc: schließen · Ziele stehen auch auf der Karte (M)", 12, UiKit.C_DIM))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	var done := UiKit.button("Schließen", 200)
	done.pressed.connect(func() -> void: closed.emit())
	foot.add_child(done)
	UiKit.focus_later(done)


func _fill(list: VBoxContainer, texts: Array, empty: String) -> void:
	if texts.is_empty():
		list.add_child(UiKit.label(empty, 15, UiKit.C_DIM))
	for t in texts:
		var r := UiKit.rich(830)
		r.text = t
		list.add_child(r)


func _quest_text(id: String) -> String:
	var d := Quests.get_def(id)
	var t := "[b][color=#d9b26a]%s[/color][/b]  [color=#a89a8a]%s · von: %s[/color]\n" % [d.get("titel", id), "Hauptquest" if str(d.get("art", "")) == "haupt" else "Nebenquest", d.get("von", "?")]
	t += "[i]%s[/i]\n" % d.get("beschreibung", "")
	t += "Ziel: [b]%s[/b]\n" % Quests.goal_text(id)
	var time := Quests.time_text(id)
	if time != "":
		t += "Zeit: [color=#%s]%s[/color] · " % ["e0485a" if Quests.hours_left(id) < 24.0 else "ff9a3c", time]
	return t + "Belohnung: %s" % Quests.reward_text(id)
