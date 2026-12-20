extends PanelContainer
## Übersicht über das Gefolge (Taste G): Werte mit Boni, Ausrüstung anlegen und
## ablegen, gemeinsames Inventar, Geld und die Gefallenen.

signal closed

const STAT_ORDER := ["staerke", "magie", "geschick", "tempo", "glueck", "verteidigung", "resistenz", "bewegung"]

var member := 0
var tab := "gefolge"
## Ausrüstungsplatz, für den gerade ein Gegenstand gewählt wird ("" = keiner)
var choosing := ""
var _content: VBoxContainer
var _focus_first := true


func _init() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.C_BG
	sb.border_color = UiKit.C_GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(980, 560)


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
	head.add_child(UiKit.label("Gefolge", 24, UiKit.C_GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UiKit.label("Geld: %s" % Items.format_money(Game.geld), 18, UiKit.C_GOLD))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_content.add_child(tabs)
	for t in [["gefolge", "Gefährten"], ["inventar", "Inventar"]]:
		var b := UiKit.button(t[1], 160)
		UiKit.mark_selected(b, tab == t[0])
		var id: String = t[0]
		b.pressed.connect(func() -> void:
			tab = id
			choosing = ""
			_refresh())
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(940, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(scroll)
	if tab == "gefolge":
		scroll.add_child(_members_view())
	else:
		scroll.add_child(_inventory_view())
	if not Game.fallen.is_empty():
		_content.add_child(UiKit.label("Gefallen: " + ", ".join(Game.fallen), 14, UiKit.C_ENEMY))
	var foot := HBoxContainer.new()
	_content.add_child(foot)
	foot.add_child(UiKit.label("G oder Esc: schließen", 12, UiKit.C_DIM))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp2)
	var back := UiKit.button("Schließen", 200)
	back.pressed.connect(func() -> void: closed.emit())
	foot.add_child(back)
	if _focus_first:
		_focus_first = false
		UiKit.focus_later(back)


func _members_view() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	row.add_child(list)
	member = clampi(member, 0, maxi(0, Game.roster.size() - 1))
	for i in Game.roster.size():
		var d: Dictionary = Game.roster[i]
		var tpl: Dictionary = Data.unit_templates.get(str(d.get("vorlage", "")), {})
		var b := UiKit.button("%s  · St. %d" % [tpl.get("kurzname", tpl.get("name", "?")), int(d.get("stufe", 1))], 230)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiKit.mark_selected(b, i == member)
		var idx := i
		b.pressed.connect(func() -> void:
			member = idx
			choosing = ""
			_refresh())
		list.add_child(b)
	if Game.roster.is_empty():
		return row
	row.add_child(_detail(member))
	return row


func _detail(i: int) -> Control:
	var d: Dictionary = Game.roster[i]
	var tpl_id := str(d.get("vorlage", ""))
	var tpl: Dictionary = Data.unit_templates.get(tpl_id, {})
	var gear: Dictionary = d.get("ausruestung", {})
	var bonus := Items.gear_bonus(str(gear.get("ruestung", "")), str(gear.get("schmuck", "")))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var r := UiKit.rich(680)
	var t := "[b][color=#6fa8dc]%s[/color][/b]  [color=#a89a8a]%s[/color]\n" % [tpl.get("name", "?"), tpl.get("klasse", "")]
	t += "Stufe [b]%d[/b] · EXP %d / %d · LP %d\n" % [int(d.get("stufe", 1)), int(d.get("exp", 0)), Progression.exp_needed(), int(d.get("lp", 0))]
	var w: Dictionary = d.get("werte", {})
	var cells: Array = []
	for k in STAT_ORDER:
		var base := int(w.get(k, 0))
		var b := int(bonus.get(k, 0))
		var cell := "%s [b]%d[/b]" % [Data.display_name(k), maxi(0, base + b)]
		if b > 0:
			cell += " [color=#7fbf4d](+%d)[/color]" % b
		elif b < 0:
			cell += " [color=#e0485a](−%d)[/color]" % -b
		cells.append(cell)
	t += " · ".join(cells.slice(0, 4)) + "\n" + " · ".join(cells.slice(4)) + "\n"
	var arts: Array = tpl.get("waffenarten", [])
	if not arts.is_empty():
		t += "[color=#a89a8a]Führt: %s[/color]" % ", ".join(arts.map(func(a: String) -> String: return Data.display_name(a)))
	r.text = t
	v.add_child(r)
	v.add_child(UiKit.label("Ausrüstung", 17, UiKit.C_GOLD))
	for slot in Items.SLOTS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		var id := str(gear.get(slot, ""))
		var line := UiKit.rich(440)
		var lt := "[color=#a89a8a]%s:[/color] " % Data.display_name(slot)
		if id == "":
			lt += "–"
		else:
			lt += "[b]%s[/b]" % Items.name_of(id)
			if slot == "waffe":
				var hb := int(gear.get("haltbarkeit", 0))
				lt += " · " + ("[color=#ff9a3c]stumpf[/color]" if hb <= 0 else "Haltbarkeit %d/%d" % [hb, Items.max_durability(id)])
			lt += "\n[color=#a89a8a][font_size=12]%s[/font_size][/color]" % Items.info_text(id)
		line.text = lt
		h.add_child(line)
		var change := UiKit.button("Wechseln", 110)
		change.disabled = _candidates(tpl_id, slot).is_empty()
		var sl: String = slot
		change.pressed.connect(func() -> void:
			choosing = sl
			_refresh())
		h.add_child(change)
		var off := UiKit.button("Ablegen", 100)
		off.disabled = id == ""
		off.pressed.connect(func() -> void:
			Game.unequip(i, sl)
			_refresh())
		h.add_child(off)
	if choosing != "":
		v.add_child(UiKit.label("%s wählen:" % Data.display_name(choosing), 15, UiKit.C_GOLD))
		var first := true
		for inv_index in _candidates(tpl_id, choosing):
			var e: Dictionary = Game.inventar[inv_index]
			var label := Items.name_of(str(e.id))
			if e.has("haltbarkeit"):
				label += " (%s)" % ("stumpf" if int(e.haltbarkeit) <= 0 else "%d/%d" % [int(e.haltbarkeit), Items.max_durability(str(e.id))])
			label += " – " + Items.info_text(str(e.id))
			var b := UiKit.button(label, 680)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var ii: int = inv_index
			b.pressed.connect(func() -> void:
				Game.equip(i, ii)
				choosing = ""
				_refresh())
			v.add_child(b)
			if first:
				first = false
				UiKit.focus_later(b)
		var cancel := UiKit.button("Abbrechen", 160)
		cancel.pressed.connect(func() -> void:
			choosing = ""
			_refresh())
		v.add_child(cancel)
	return v


## Inventar-Indizes, die in diesen Platz passen.
func _candidates(tpl_id: String, slot: String) -> Array:
	var out: Array = []
	for i in Game.inventar.size():
		var id := str(Game.inventar[i].id)
		if Items.slot_of(id) == slot and (slot != "waffe" or Items.can_wield(tpl_id, id)):
			out.append(i)
	return out


func _inventory_view() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	if Game.inventar.is_empty():
		v.add_child(UiKit.label("Das Inventar ist leer.", 15, UiKit.C_DIM))
		return v
	var order := ["waffe", "ruestung", "schmuck", "verbrauch", "beute"]
	var entries: Array = Game.inventar.duplicate()
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta := order.find(Items.typ(str(a.id)))
		var tb := order.find(Items.typ(str(b.id)))
		return ta < tb if ta != tb else Items.name_of(str(a.id)) < Items.name_of(str(b.id)))
	var last := ""
	for e in entries:
		var id := str(e.id)
		var ty := Items.typ(id)
		if ty != last:
			last = ty
			v.add_child(UiKit.label(Data.display_name(ty), 16, UiKit.C_GOLD))
		var r := UiKit.rich(920)
		var t := "[b]%s[/b]" % Items.name_of(id)
		if e.has("anzahl") and int(e.anzahl) > 1:
			t += " ×%d" % int(e.anzahl)
		if e.has("haltbarkeit"):
			t += " · " + ("[color=#ff9a3c]stumpf[/color]" if int(e.haltbarkeit) <= 0 else "Haltbarkeit %d/%d" % [int(e.haltbarkeit), Items.max_durability(id)])
		t += "  [color=#a89a8a]%s · Wert %s[/color]" % [Items.info_text(id), Items.format_money(Items.price(id))]
		r.text = t
		v.add_child(r)
	return v
