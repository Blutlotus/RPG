extends PanelContainer
## Übersicht über das Gefolge (Taste G): Werte mit Boni, Waffenränge, Ausrüstung
## anlegen und ablegen, Inventar, Lager, Geld und die Gefallenen.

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
	for t in [["gefolge", "Gefährten"], ["inventar", "Inventar"], ["lager", "Lager"]]:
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
	elif tab == "lager":
		scroll.add_child(_storage_view())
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
		var b := UiKit.button("%s  · %s" % [tpl.get("kurzname", tpl.get("name", "?")), _short_state(d)], 200)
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


## Kurzer Hinweis hinter dem Namen: wo jemand ist oder wie es ihm geht.
func _short_state(d: Dictionary) -> String:
	if Game.in_training(d):
		return "lernt"
	if Game.place_of(d) != "dabei":
		return "Feldlager" if Game.place_of(d) == "lager" else "Taverne"
	if not d in Game.fighters():
		return "Reserve"
	if int(Game.energy_level(d).get("malus", 0)) > 0:
		return str(Game.energy_level(d).name)
	return "St. %d" % int(d.get("stufe", 1))


func _detail(i: int) -> Control:
	var d: Dictionary = Game.roster[i]
	var tpl: Dictionary = Data.unit_templates.get(str(d.get("vorlage", "")), {})
	var gear: Dictionary = d.ausruestung
	var bonus := Items.gear_bonus(gear)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var r := UiKit.rich(700)
	var t := "[b][color=#6fa8dc]%s[/color][/b]  [color=#a89a8a]%s[/color]\n" % [tpl.get("name", "?"), tpl.get("klasse", "")]
	if tpl.has("beschreibung"):
		t += "[i]%s[/i]\n" % tpl.beschreibung
	if Game.in_training(d):
		t += "[color=#ff9a3c]In Ausbildung (%s), fehlt noch %s.[/color]\n" % [Data.display_name(str(d.ausbildung.art)), Game.duration_text(Game.training_left(d))]
	else:
		t += "%s · [color=#a89a8a]%s[/color]\n" % [Game.condition_text(d), Game.place_text(d)]
		if not Game.penalty_for(d).is_empty():
			t += "[color=#ff9a3c]Geschwächt, im Kampf: %s[/color]\n" % Game.penalty_text(Game.penalty_for(d))
	t += "Stufe [b]%d[/b] · EXP %d / %d · LP %d\n" % [int(d.get("stufe", 1)), int(d.get("exp", 0)), Progression.exp_needed(), int(d.get("lp", 0))]
	var w: Dictionary = d.get("werte", {})
	var cells: Array = []
	for k in STAT_ORDER:
		var b := int(bonus.get(k, 0))
		var cell := "%s [b]%d[/b]" % [Data.display_name(k), maxi(0, int(w.get(k, 0)) + b)]
		if b > 0:
			cell += " [color=#7fbf4d](+%d)[/color]" % b
		elif b < 0:
			cell += " [color=#e0485a](−%d)[/color]" % -b
		cells.append(cell)
	t += " · ".join(cells.slice(0, 4)) + "\n" + " · ".join(cells.slice(4)) + "\n"
	t += "[color=#a89a8a]Waffenränge:[/color] " + WeaponRanks.summary(d.get("waffenpunkte", {}))
	r.text = t
	v.add_child(r)
	if choosing != "":
		_chooser(v, i)
		return v
	if Game.is_present(d):
		var in_fight: bool = d in Game.fighters()
		var full: bool = Game.fighters().size() >= Game.squad_limit()
		var b2 := UiKit.button("In Reserve schicken" if in_fight else ("Kampfgruppe ist voll" if full else "In die Kampfgruppe holen"), 260)
		b2.tooltip_text = "In einen Kampf können zurzeit %d mitkommen." % Game.squad_limit() + (" In Hauptmissionen kämpft Seldanna immer mit." if Game.is_leader(d) else "")
		b2.disabled = (not in_fight and full) or (in_fight and Game.fighters().size() == 1)
		b2.pressed.connect(func() -> void:
			Game.set_reserve(i, in_fight)
			_refresh())
		v.add_child(b2)
	v.add_child(UiKit.label("Ausrüstung (Platz anklicken zum Wechseln)", 15, UiKit.C_GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for slot in Items.SLOTS:
		var id := str(gear.get(slot, ""))
		var text := "%s: %s" % [Data.display_name(slot), Items.name_of(id) if id != "" else "–"]
		if slot == "waffe" and id != "":
			text += " (%s)" % _wear_text(id, int(gear.get("haltbarkeit", 0)))
		var blocked: bool = slot == "schild" and Items.is_two_handed(str(gear.get("waffe", "")))
		if blocked:
			text = "Schild: belegt (Zweihandwaffe)"
		var b := UiKit.button(text, 346)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.disabled = blocked or (id == "" and _candidates(i, slot).is_empty())
		if id != "":
			b.tooltip_text = Items.info_text(id)
		var sl: String = slot
		b.pressed.connect(func() -> void:
			choosing = sl
			_refresh())
		grid.add_child(b)
	return v


## Auswahl für einen Platz: passende Gegenstände, Ablegen, Abbrechen.
func _chooser(v: VBoxContainer, i: int) -> void:
	var gear: Dictionary = Game.roster[i].ausruestung
	var worn := str(gear.get(choosing, ""))
	v.add_child(UiKit.label("%s wählen" % Data.display_name(choosing), 16, UiKit.C_GOLD))
	if worn != "":
		v.add_child(UiKit.label("Angelegt: %s (%s)" % [Items.name_of(worn), Items.info_text(worn)], 13, UiKit.C_DIM))
	var options: Array = _candidates(i, choosing)
	for inv_index in options:
		var e: Dictionary = Game.inventar[inv_index]
		var id := str(e.id)
		var text := Items.name_of(id)
		if e.has("haltbarkeit"):
			text += " (%s)" % _wear_text(id, int(e.haltbarkeit))
		var b := UiKit.button("%s – %s" % [text, Items.info_text(id)], 700)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var ii: int = inv_index
		b.pressed.connect(func() -> void:
			Game.equip(i, ii, choosing)
			choosing = ""
			_refresh())
		v.add_child(b)
	if options.is_empty():
		v.add_child(UiKit.label("Im Inventar liegt nichts anderes, das hier passt.", 13, UiKit.C_DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var off := UiKit.button("Ablegen", 160)
	off.disabled = worn == ""
	off.pressed.connect(func() -> void:
		Game.unequip(i, choosing)
		choosing = ""
		_refresh())
	row.add_child(off)
	var cancel := UiKit.button("Abbrechen", 160)
	cancel.pressed.connect(func() -> void:
		choosing = ""
		_refresh())
	row.add_child(cancel)
	UiKit.focus_later(cancel)


static func _wear_text(id: String, durability: int) -> String:
	return "stumpf" if durability <= 0 else "%d/%d" % [durability, Items.max_durability(id)]


## Inventar-Indizes, die dieser Gefährte in diesem Platz tragen kann.
func _candidates(member_index: int, slot: String) -> Array:
	return range(Game.inventar.size()).filter(func(i: int) -> bool: return Game.can_equip(member_index, str(Game.inventar[i].id), slot))


## Lager: Hier landet die Ausrüstung Gefallener. Stücke lassen sich hin- und herräumen.
func _storage_view() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	for part in [["Im Lager", Game.lager, Game.inventar, "Nehmen"], ["Im Inventar", Game.inventar, Game.lager, "Einlagern"]]:
		var from: Array = part[1]
		var to: Array = part[2]
		v.add_child(UiKit.label(part[0], 16, UiKit.C_GOLD))
		if from.is_empty():
			v.add_child(UiKit.label("Leer.", 14, UiKit.C_DIM))
		for i in from.size():
			var h := HBoxContainer.new()
			v.add_child(h)
			var r := UiKit.rich(760)
			r.text = _entry_text(from[i])
			h.add_child(r)
			var b := UiKit.button(part[3], 130)
			var idx := i
			b.pressed.connect(func() -> void:
				Game.move_item(from, to, idx)
				_refresh())
			h.add_child(b)
	return v


func _entry_text(e: Dictionary) -> String:
	var id := str(e.id)
	var t := "[b]%s[/b]" % Items.name_of(id)
	if int(e.get("anzahl", 1)) > 1:
		t += " ×%d" % int(e.anzahl)
	if e.has("haltbarkeit"):
		t += " · " + ("[color=#ff9a3c]stumpf[/color]" if int(e.haltbarkeit) <= 0 else "Haltbarkeit %d/%d" % [int(e.haltbarkeit), Items.max_durability(id)])
	return t + "  [color=#a89a8a]%s[/color]" % Items.info_text(id)


func _inventory_view() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	if Game.inventar.is_empty():
		v.add_child(UiKit.label("Das Inventar ist leer.", 15, UiKit.C_DIM))
		return v
	var order := ["waffe", "schild", "hut", "oberteil", "hose", "schuhe", "ring", "halskette", "amulett", "verbrauch", "nahrung", "beute"]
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
		r.text = _entry_text(e) + "[color=#a89a8a] · Wert %s[/color]" % Items.format_money(Items.price(id))
		v.add_child(r)
	return v
