extends Node
## Der laufende Spielstand: Gruppe (mit Ausrüstung), gefallene Gefährten, Geld,
## Inventar, Lager, Ausbildung, Weltuhr, Proviant, Quests, Story-Flags, Ort, Position und Spielzeit. Speichern und Laden als JSON-Datei in user://saves.
## Als Autoload unter dem Namen "Game" überall erreichbar.

const SAVE_DIR := "user://saves"
const SAVE_VERSION := 8
const SLOTS := ["auto", "1", "2", "3"]

var active := false
var roster: Array = []
var fallen: Array = []
var flags: Dictionary = {}
var location := ""
var position := Vector2.ZERO
var play_time := 0.0
var pending_battle := ""
## Geld in Bronze (10 Bronze = 1 Silber, 100 Silber = 1 Gold)
var geld := 0
## Gemeinsames Inventar. Einträge: {"id", "anzahl"} oder bei Waffen {"id", "haltbarkeit"}
var inventar: Array = []
## Lager (gleiche Einträge wie das Inventar). Hier landet die Ausrüstung Gefallener.
var lager: Array = []
## Uhr der Spielwelt in Stunden seit Tag 1, 0 Uhr. Sie läuft nur beim Gehen, Kämpfen
## und Rasten weiter (advance_time), nie beim Lesen oder Herumstehen.
var weltzeit := 0.0
## Tage in Folge ohne genug Proviant
var hunger := 0
## Das Feldlager auf der Karte: {"ort", "pos": [x, y]} oder leer. Wer darin wartet, hat "platz": "lager".
var camp: Dictionary = {}
## Wer in diesem Durchlauf in der Taverne auftaucht: "liste" = kommt noch, "gaeste" = sitzt gerade dort ("" = Platz leer)
var recruits: Dictionary = {}
## Stand der Quests, siehe Quests
var quests: Dictionary = {}
## Vorübergehende Wirkungen auf die Welt: {id: Ende in Stunden der Weltuhr}
var effects: Dictionary = {}
## Neuigkeiten für das Questbuch, neueste zuletzt: {"tag", "text"}
var news: Array = []
## Gelaufene Felder seit der letzten zufälligen Begegnung
var steps_since_event := 0
## Meldungen, die die Oberwelt bei nächster Gelegenheit anzeigt.
var notices: Array = []


func _process(delta: float) -> void:
	if active:
		play_time += delta


# ---------------------------------------------------------------- Spielbeginn

func new_game() -> void:
	var c: Dictionary = Data.campaign
	roster = []
	for id in c.get("start_gruppe", []):
		roster.append(unit_data_from_template(str(id)))
	fallen = []
	flags = {}
	location = str(c.get("start_ort", ""))
	var p: Array = c.get("start_position", [0, 0])
	position = Vector2(float(p[0]), float(p[1]))
	play_time = 0.0
	pending_battle = ""
	geld = int(c.get("start_geld", 0))
	inventar = []
	lager = []
	weltzeit = float(time_rules().get("start_stunde", 8))
	hunger = 0
	camp = {}
	_draw_recruits()
	quests = {}
	effects = {}
	news = []
	steps_since_event = 0
	for e in c.get("start_inventar", []):
		add_item(str(e.id), int(e.get("anzahl", 1)))
	for id in c.get("start_quests", []):
		Quests.accept(str(id))
	notices = []
	active = true


static func unit_data_from_template(id: String) -> Dictionary:
	var tpl: Dictionary = Data.unit_templates.get(id, {})
	var werte := {}
	for k in Unit.STAT_KEYS:
		werte[k] = int(tpl.get(k, 0))
	return {"id": id, "vorlage": id, "stufe": int(tpl.get("stufe", 1)), "exp": int(tpl.get("exp", 0)), "lp": int(tpl.get("lp", 10)), "werte": werte, "ausruestung": Items.template_equipment(tpl), "waffenpunkte": WeaponRanks.from_template(tpl)}


# ---------------------------------------------------------------- Weltuhr, Proviant und Ereignisse

func time_rules() -> Dictionary:
	return Data.rules.get("zeit", {})


func day() -> int:
	return int(weltzeit / 24.0) + 1


func hour() -> int:
	return int(fmod(weltzeit, 24.0))


func is_night() -> bool:
	return hour() >= int(time_rules().get("nacht_ab", 21)) or hour() < int(time_rules().get("nacht_bis", 6))


## Dauer in Stunden als Text, z. B. "2 Tage 5 Std.".
static func duration_text(hours: float) -> String:
	var h := ceili(hours)
	var d := h / 24
	if d == 0:
		return "%d Std." % h
	var t := "1 Tag" if d == 1 else "%d Tage" % d
	return t if h % 24 == 0 else "%s %d Std." % [t, h % 24]


## Lässt Zeit vergehen. An jedem neuen Tag wird gegessen und in der Welt kann etwas geschehen.
## with_meals = false: Die Gruppe wird bewirtet (Taverne) und verbraucht keinen Proviant.
## asleep = true: Alle Anwesenden schlafen und erholen sich.
func advance_time(hours: float, with_meals: bool = true, asleep: bool = false) -> void:
	var end := weltzeit + maxf(0.0, hours)
	if not with_meals:
		hunger = 0
	while day() < int(end / 24.0) + 1:
		weltzeit = float(day()) * 24.0
		if with_meals:
			_eat()
		_pay_inn()
		if day() % maxi(1, int(recruit_rules().get("wechsel_tage", 4))) == 0:
			_change_guests()
		_world_events()
		_check_clock()
	weltzeit = end
	_tick_bodies(maxf(0.0, hours), asleep)
	_check_clock()


func _check_clock() -> void:
	for id in effects.keys():
		if float(effects[id]) <= weltzeit:
			effects.erase(id)
	check_trainings()
	Quests.check_deadlines()


## Proviant pro Tag: eine Portion für jeden in der Gruppe und im Feldlager.
func food_need() -> int:
	return roster.filter(func(d: Dictionary) -> bool: return not in_training(d) and place_of(d) != "taverne").size() * int(time_rules().get("proviant_pro_kopf", 1))


func _eat() -> void:
	var need := food_need()
	var have := mini(need, count_item("proviant"))
	remove_items("proviant", have)
	if have >= need:
		hunger = 0
	else:
		hunger += 1
		notify("Der Proviant reicht nicht. Die Gruppe hungert und kämpft schlechter.")


## Abzüge auf Werte im Kampf durch Hunger.
func hunger_penalty() -> Dictionary:
	var r := time_rules()
	var n := mini(hunger * int(r.get("hunger_malus_pro_tag", 1)), int(r.get("hunger_malus_hoechstens", 3)))
	var out := {}
	if n > 0:
		for k in r.get("hunger_werte", []):
			out[k] = n
	return out


func hours_until_morning() -> float:
	var m := float(time_rules().get("morgen", 7))
	var h := fmod(weltzeit, 24.0)
	return m - h if h < m - 1.0 else 24.0 - h + m


func inn_price() -> int:
	return present_members().size() * int(time_rules().get("taverne_preis_pro_kopf", 20))


## Wer in der Taverne wartet, kostet jeden Tag Geld. Reicht es nicht, kommen alle zurück.
func _pay_inn() -> void:
	var guests := roster.filter(func(d: Dictionary) -> bool: return place_of(d) == "taverne" and not in_training(d))
	var cost := guests.size() * int(time_rules().get("taverne_preis_pro_kopf", 20))
	if cost == 0:
		return
	if geld >= cost:
		geld -= cost
		return
	for d in guests:
		d.erase("platz")
	notify("Das Geld für die Taverne ist aufgebraucht. %s sind wieder bei der Gruppe." % names_of(guests) if guests.size() > 1 else "Das Geld für die Taverne ist aufgebraucht. %s ist wieder bei der Gruppe." % names_of(guests))


# ---------------------------------------------------------------- Energie, Aufenthalt und Kampfgruppe

static func name_of(d: Dictionary) -> String:
	return str(Data.unit_templates.get(str(d.get("vorlage", "")), {}).get("kurzname", d.get("vorlage", "?")))


static func names_of(list: Array) -> String:
	return ", ".join(list.map(func(d: Dictionary) -> String: return name_of(d)))


## Wo ein Gefährte ist: "dabei", "lager" (Feldlager) oder "taverne".
static func place_of(d: Dictionary) -> String:
	return str(d.get("platz", "dabei"))


func is_present(d: Dictionary) -> bool:
	return place_of(d) == "dabei" and not in_training(d)


func present_members() -> Array:
	return roster.filter(is_present)


func place_text(d: Dictionary) -> String:
	if in_training(d):
		return "in Ausbildung, noch %s" % duration_text(training_left(d))
	match place_of(d):
		"lager":
			return "wartet im Feldlager"
		"taverne":
			return "wartet in der Taverne"
	if str(map_leader().get("id", "")) == str(d.get("id", "")):
		return "führt die Gruppe"
	return "begleitet die Gruppe" if leader_away() else "begleitet Seldanna"


## Wie viele in einen Kampf mitkommen können. Die Zahl wächst mit der Story (kampagne.json → kampfplaetze).
func squad_limit() -> int:
	var r: Dictionary = Data.campaign.get("kampfplaetze", {})
	var n := int(r.get("anfang", 4))
	for m in r.get("mehr", []):
		if check(str(m.get("bedingung", ""))):
			n = maxi(n, int(m.get("anzahl", n)))
	return n


## Wer in diesem Kampf antritt (Einstellungen der Kampfkarte: im_lager, hauptmission).
func fighters_for(map_def: Dictionary) -> Array:
	return fighters(bool(map_def.get("im_lager", false)), bool(map_def.get("hauptmission", false)))


## Wer im nächsten Kampf antritt: alle Anwesenden, die nicht in Reserve sind, Seldanna zuerst.
## Bei einem Überfall auf das Feldlager kämpfen auch die mit, die dort warten.
## In Hauptmissionen kämpft Seldanna immer, auch aus der Reserve.
func fighters(at_camp: bool = false, main_mission: bool = false) -> Array:
	var pool := roster.filter(func(d: Dictionary) -> bool: return is_present(d) or (at_camp and place_of(d) == "lager" and not in_training(d)))
	var ready := pool.filter(func(d: Dictionary) -> bool: return not d.get("reserve", false) or (main_mission and is_leader(d)))
	var out := (ready.filter(is_leader) + ready.filter(func(d: Dictionary) -> bool: return not is_leader(d))).slice(0, squad_limit())
	# Alle in Reserve: Dann muss trotzdem jemand kämpfen.
	return out if not out.is_empty() else pool.slice(0, squad_limit())


func set_reserve(member: int, value: bool) -> void:
	if value:
		roster[member]["reserve"] = true
	else:
		roster[member].erase("reserve")


func leave_behind(member: int, where: String) -> bool:
	if member < 0 or member >= roster.size() or not is_present(roster[member]) or is_last_present(member):
		return false
	roster[member]["platz"] = where
	return true


func take_along(member: int) -> void:
	roster[member].erase("platz")


func waiting_in(where: String) -> Array:
	return roster.filter(func(d: Dictionary) -> bool: return place_of(d) == where)


## Schlägt das Feldlager auf. Wer in Reserve ist, bleibt gleich dort.
func pitch_camp(at: Vector2i) -> void:
	camp = {"ort": location, "pos": [at.x, at.y]}
	for i in roster.size():
		if roster[i].get("reserve", false):
			leave_behind(i, "lager")


## Baut das Feldlager ab; alle kommen mit.
func break_camp() -> void:
	for d in waiting_in("lager"):
		d.erase("platz")
	camp = {}


# ---------------------------------------------------------------- Gefährten anwerben

func recruit_rules() -> Dictionary:
	return Data.campaign.get("anwerben", {})


## Zieht für diesen Durchlauf, wer überhaupt auftaucht und in welcher Reihenfolge.
func _draw_recruits() -> void:
	var ids: Array = Data.recruits.keys().filter(func(id: String) -> bool:
		return not roster.any(func(d: Dictionary) -> bool: return str(d.vorlage) == id))
	ids.shuffle()
	recruits = {"liste": ids.slice(0, int(recruit_rules().get("pro_spiel", 8))), "gaeste": []}
	_seat_guests()


func _seat_guests() -> void:
	var guests: Array = []
	for i in int(recruit_rules().get("gleichzeitig", 2)):
		guests.append("" if recruits.liste.is_empty() else str(recruits.liste.pop_front()))
	recruits["gaeste"] = guests


## Neue Gäste in der Taverne. Wer nicht angeworben wurde, stellt sich hinten an und kommt später wieder.
func _change_guests() -> void:
	var before: Array = tavern_guests()
	recruits.liste.append_array(before)
	_seat_guests()
	if tavern_guests().any(func(id: String) -> bool: return not id in before):
		notify("In der Taverne von Berm sitzen neue Gesichter: %s." % " und ".join(tavern_guests().map(_template_name)))


## Wer gerade in der Taverne sitzt und Arbeit sucht.
func tavern_guests() -> Array:
	return recruits.get("gaeste", []).filter(func(id: String) -> bool: return id != "")


static func _template_name(id: String) -> String:
	return str(Data.unit_templates.get(id, {}).get("name", id))


func _guests_text() -> String:
	var names := tavern_guests().map(_template_name)
	return "Heute niemand, leider" if names.is_empty() else " und ".join(names)


## Neue Gefährten sind ungefähr so erfahren wie die Gruppe.
func recruit_level(id: String) -> int:
	var sum := 0
	for d in roster:
		sum += int(d.get("stufe", 1))
	return clampi(sum / maxi(1, roster.size()), int(Data.unit_templates[id].get("stufe", 1)), Progression.max_level())


func recruit_price(id: String) -> int:
	var base := float(Data.recruits[id].get("anwerben", {}).get("preis", 150))
	return roundi(base * (1.0 + float(recruit_rules().get("preis_pro_stufe", 0.25)) * (recruit_level(id) - 1)))


## Nimmt jemanden aus der Taverne in die Gruppe auf (bezahlt wird im Gespräch).
## Die Stufen bis zum Stand der Gruppe werden mit den Wachstumsraten ausgewürfelt.
func hire(id: String) -> bool:
	var seat: int = recruits.get("gaeste", []).find(id)
	if id == "" or seat < 0:
		return false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var target := recruit_level(id)
	var u := Unit.new()
	u.setup(0, id, Data.unit_templates[id], "spieler")
	u.apply_saved(unit_data_from_template(id))
	while u.level < target:
		Progression.roll_level_up(u, rng)
	roster.append(u.to_saved())
	u.free()
	recruits.gaeste[seat] = ""
	notify("%s gehört jetzt zur Gruppe." % _template_name(id))
	return true


func energy_rules() -> Dictionary:
	return Data.rules.get("energie", {})


static func energy_of(d: Dictionary) -> float:
	return clampf(float(d.get("energie", 100.0)), 0.0, 100.0)


## Stufe aus einer Liste wie rules.json → energie.stufen (höchste Grenze zuerst).
static func _level(steps: Array, value: float) -> Dictionary:
	for s in steps:
		if value >= float(s.get("ab", 0)):
			return s
	return steps[-1] if not steps.is_empty() else {}


func energy_level(d: Dictionary) -> Dictionary:
	return _level(energy_rules().get("stufen", []), energy_of(d))


## Energie als Text mit Farbe.
func condition_text(d: Dictionary) -> String:
	var lvl := energy_level(d)
	return "Energie: [color=#%s]%d/100 (%s)[/color]" % [lvl.get("farbe", "e8dccb"), roundi(energy_of(d)), lvl.get("name", "")]


## Alle Abzüge auf die Kampfwerte: Hunger und Müdigkeit.
func penalty_for(d: Dictionary) -> Dictionary:
	var out := hunger_penalty()
	var n := int(energy_level(d).get("malus", 0))
	if n > 0:
		for k in energy_rules().get("werte", []):
			out[k] = int(out.get(k, 0)) + n
	return out


static func penalty_text(p: Dictionary) -> String:
	var out := {}
	for k in p:
		out[k] = -int(p[k])
	return Items.bonus_text(out)


## Müdigkeit und Erholung über die Zeit.
func _tick_bodies(hours: float, asleep: bool) -> void:
	var r := energy_rules()
	for d in roster:
		if in_training(d):
			continue
		var change := -float(r.get("pro_stunde", 2))
		if asleep and is_present(d):
			change = float(r.get("schlaf_pro_stunde", 10))
		elif not is_present(d):
			change = float(r.get("warten_pro_stunde", 6))
		d["energie"] = clampf(energy_of(d) + change * hours, 0.0, 100.0)


## Regelmäßige Ereignisse in der Welt (ereignisse.json → welt).
func _world_events() -> void:
	for e in Data.events.get("welt", []):
		if day() % maxi(1, int(e.get("alle_tage", 1))) == 0 and check(str(e.get("bedingung", ""))):
			add_effect(str(e.id), float(e.get("dauer_tage", 1)))
			notify(str(e.get("meldung", "")))


func add_effect(id: String, days: float) -> void:
	effects[id] = weltzeit + days * 24.0


func has_effect(id: String) -> bool:
	return effects.has(id)


## Meldung für den Bildschirm und die Neuigkeiten im Questbuch.
func notify(text: String) -> void:
	if text == "":
		return
	notices.append(text)
	news.append({"tag": day(), "text": text})
	if news.size() > 30:
		news.pop_front()


## Setzt Platzhalter in Gesprächstexten ein, z. B. {frist:vorraete} oder {rastpreis}.
func fill_text(text: String) -> String:
	if not text.contains("{"):
		return text
	for id in Quests.ids():
		text = text.replace("{belohnung:%s}" % id, Quests.reward_text(id))
		text = text.replace("{frist:%s}" % id, duration_text(float(Quests.get_def(id).get("frist_tage", 0)) * 24.0))
	return text.replace("{rastpreis}", Items.format_money(inn_price())).replace("{bedarf}", str(food_need())).replace("{proviant}", str(count_item("proviant"))).replace("{gaeste}", _guests_text())


# ---------------------------------------------------------------- Inventar und Ausrüstung

## Legt Gegenstände ins Inventar. Waffen bekommen je einen eigenen Eintrag;
## durability < 0 = volle Haltbarkeit.
func add_item(id: String, count: int = 1, durability: int = -1) -> void:
	_add_to(inventar, id, count, durability)


func _add_to(list: Array, id: String, count: int, durability: int) -> void:
	if not Items.exists(id) or count <= 0:
		return
	if Items.stackable(id):
		for e in list:
			if str(e.id) == id:
				e.anzahl = int(e.anzahl) + count
				return
		list.append({"id": id, "anzahl": count})
	else:
		for i in count:
			list.append({"id": id, "haltbarkeit": Items.max_durability(id) if durability < 0 else durability})


## Nimmt count Stück aus dem Inventar-Eintrag mit diesem Index. Gibt den Eintrag zurück.
func take_item(index: int, count: int = 1) -> Dictionary:
	return _take_from(inventar, index, count)


func _take_from(list: Array, index: int, count: int) -> Dictionary:
	if index < 0 or index >= list.size():
		return {}
	var e: Dictionary = list[index]
	if e.has("anzahl") and int(e.anzahl) > count:
		e.anzahl = int(e.anzahl) - count
		return {"id": e.id, "anzahl": count}
	list.remove_at(index)
	return e


## Verschiebt ein Stück zwischen Inventar und Lager.
func move_item(from: Array, to: Array, index: int) -> void:
	var e := _take_from(from, index, 1)
	if not e.is_empty():
		_add_to(to, str(e.id), 1, int(e.get("haltbarkeit", -1)))


func item_index(id: String) -> int:
	for i in inventar.size():
		if str(inventar[i].id) == id:
			return i
	return -1


func count_item(id: String) -> int:
	var n := 0
	for e in inventar:
		if str(e.id) == id:
			n += int(e.get("anzahl", 1))
	return n


## Entfernt bis zu count Stück eines stapelbaren Gegenstands.
func remove_items(id: String, count: int) -> void:
	var i := item_index(id)
	if i >= 0 and count > 0:
		take_item(i, mini(count, int(inventar[i].get("anzahl", 1))))


## Verbraucht einen Gegenstand (z. B. einen Heiltrank im Kampf).
func use_item(id: String) -> bool:
	var i := item_index(id)
	if i < 0:
		return false
	take_item(i, 1)
	return true


## Passt der Gegenstand diesem Gefährten in diesen Platz? Prüft Waffenrang und
## ob eine zweihändige Waffe den Schildplatz belegt.
func can_equip(member: int, id: String, slot: String) -> bool:
	if member < 0 or member >= roster.size() or not slot in Items.slots_for(id):
		return false
	if slot == "waffe":
		return WeaponRanks.can_wield(roster[member].get("waffenpunkte", {}), id)
	return slot != "schild" or not Items.is_two_handed(str(roster[member].ausruestung.get("waffe", "")))


## Legt einem Gefährten einen Gegenstand aus dem Inventar an. Was vorher im
## Platz war, wandert ins Inventar zurück; eine zweihändige Waffe verdrängt auch
## den Schild. Ohne slot wird der erste freie passende Platz genommen.
func equip(member: int, inv_index: int, slot: String = "") -> bool:
	if member < 0 or member >= roster.size() or inv_index < 0 or inv_index >= inventar.size():
		return false
	var a: Dictionary = roster[member].ausruestung
	var id := str(inventar[inv_index].id)
	if slot == "":
		for s in Items.slots_for(id):
			if slot == "" or (str(a.get(slot, "")) != "" and str(a.get(s, "")) == ""):
				slot = s
	if not can_equip(member, id, slot):
		return false
	var e := take_item(inv_index, 1)
	unequip(member, slot)
	if slot == "waffe":
		a["haltbarkeit"] = int(e.get("haltbarkeit", Items.max_durability(id)))
		if Items.is_two_handed(id):
			unequip(member, "schild")
	a[slot] = id
	return true


## Legt einen Ausrüstungsplatz ab; der Gegenstand kommt ins Inventar.
func unequip(member: int, slot: String) -> void:
	if member < 0 or member >= roster.size():
		return
	var a: Dictionary = roster[member].get("ausruestung", {})
	var id := str(a.get(slot, ""))
	if id == "":
		return
	add_item(id, 1, int(a.get("haltbarkeit", -1)) if slot == "waffe" else -1)
	a[slot] = ""
	if slot == "waffe":
		a["haltbarkeit"] = 0
	roster[member]["ausruestung"] = a


# ---------------------------------------------------------------- Waffenlehrer

func in_training(d: Dictionary) -> bool:
	return d.has("ausbildung")


static func is_leader(d: Dictionary) -> bool:
	return bool(Data.unit_templates.get(str(d.get("vorlage", "")), {}).get("anfuehrer", false))


## Fehlt Seldanna gerade (in Ausbildung, im Feldlager oder in der Taverne)?
func leader_away() -> bool:
	return roster.any(func(d: Dictionary) -> bool: return is_leader(d) and not is_present(d))


## Wer auf der Karte läuft: Seldanna. Fehlt sie, der erste verfügbare Gefährte.
func map_leader() -> Dictionary:
	var present := present_members()
	for d in present:
		if is_leader(d):
			return d
	return present[0] if not present.is_empty() else unit_data_from_template("seldanna")


## Der Letzte, der noch dabei ist, muss bei der Gruppe bleiben.
func is_last_present(member: int) -> bool:
	return not range(roster.size()).any(func(i: int) -> bool: return i != member and is_present(roster[i]))


## Restliche Ausbildungszeit in Stunden.
func training_left(d: Dictionary) -> float:
	return maxf(0.0, float(d.get("ausbildung", {}).get("bis", 0.0)) - weltzeit)


func teacher_used(teacher_id: String) -> bool:
	return has_flag("lehrer_%s_genutzt" % teacher_id)


## Kann dieser Gefährte die Waffenart bei diesem Lehrer lernen?
func can_learn(teacher_id: String, member: int, art: String) -> bool:
	if member < 0 or member >= roster.size() or teacher_used(teacher_id) or not is_present(roster[member]) or is_last_present(member):
		return false
	var tpl: Dictionary = Data.unit_templates.get(str(roster[member].vorlage), {})
	if tpl.has("lernbar") and not art in tpl.lernbar:
		return false
	return art in Data.teachers.get(teacher_id, {}).get("waffenarten", []) and not roster[member].get("waffenpunkte", {}).has(art)


## Beginnt die Ausbildung. Der Lehrer ist danach verbraucht, der Gefährte fehlt im
## Kampf. Fehlt Seldanna, sind auch keine Hauptmissionen möglich.
func start_training(teacher_id: String, member: int, art: String) -> bool:
	if not can_learn(teacher_id, member, art):
		return false
	var d: Dictionary = roster[member]
	var hours := float(Data.teachers[teacher_id].get("dauer_tage", 3)) * 24.0
	set_flag("lehrer_%s_genutzt" % teacher_id)
	d["ausbildung"] = {"art": art, "bis": weltzeit + hours}
	return true


## Schließt abgelaufene Ausbildungen ab.
func check_trainings() -> void:
	for d in roster:
		if in_training(d) and training_left(d) <= 0.0:
			var art := str(d.ausbildung.art)
			d.erase("ausbildung")
			d["energie"] = 100.0
			d["waffenpunkte"][art] = maxi(int(d.waffenpunkte.get(art, 0)), WeaponRanks.threshold("E"))
			notify("%s hat die Ausbildung beendet: %s" % [Data.unit_templates.get(str(d.vorlage), {}).get("kurzname", d.vorlage), Data.display_name(art)])


## Beute nach einem gewonnenen Kampf.
func add_spoils(money: int, items: Array) -> void:
	geld += money
	for id in items:
		add_item(str(id))


func has_flag(name: String) -> bool:
	return bool(flags.get(name, false))


func set_flag(name: String, value: bool = true) -> void:
	flags[name] = value


## Prüft Bedingungen wie "goblins_besiegt" oder "!goblins_besiegt" (= nicht gesetzt).
## Quests: "quest_offen:id" (annehmbar), "quest_aktiv:id", "quest_bereit:id" (Ziel erfüllt),
## "quest_erledigt:id", "quest_verpasst:id" (gescheitert oder nie angenommen). "wirkung:id" = läuft gerade.
## "nacht" und "tag" nach der Weltuhr.
## "seldanna_dabei" gilt, solange sie bei der Gruppe ist (nötig für Hauptmissionen); "dabei:id" für Gefährten.
func check(condition: String) -> bool:
	if condition == "":
		return true
	if condition.begins_with("!"):
		return not check(condition.substr(1))
	if condition == "seldanna_dabei":
		return not leader_away()
	if condition == "nacht" or condition == "tag":
		return is_night() == (condition == "nacht")
	if condition.contains(":"):
		var what := condition.get_slice(":", 0)
		var id := condition.get_slice(":", 1)
		match what:
			"quest_offen":
				return Quests.can_accept(id)
			"quest_aktiv":
				return Quests.is_active(id)
			"quest_bereit":
				return Quests.is_ready(id)
			"quest_erledigt":
				return Quests.status(id) == "erledigt"
			"quest_verpasst":
				return Quests.status(id) in ["gescheitert", "verpasst"]
			"wirkung":
				return has_effect(id)
			"dabei":
				return present_members().any(func(d: Dictionary) -> bool: return str(d.vorlage) == id)
		push_warning("Unbekannte Bedingung: %s" % condition)
		return false
	return has_flag(condition)


# ---------------------------------------------------------------- Szenenwechsel

func start_battle(battle_id: String) -> void:
	pending_battle = battle_id
	save_game("auto")
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


## Wechselt in ein anderes Overworld-Gebiet (z. B. durch ein Stadttor).
func change_location(place: String, at: Vector2) -> void:
	location = place
	position = at
	save_game("auto")
	get_tree().change_scene_to_file("res://scenes/overworld.tscn")


func return_to_overworld() -> void:
	pending_battle = ""
	get_tree().change_scene_to_file("res://scenes/overworld.tscn")


func to_main_menu() -> void:
	active = false
	pending_battle = ""
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


## Überträgt das Kampfergebnis in den Spielstand (nur bei Sieg).
func finish_battle(units: Array, victory_flag: String) -> void:
	var by_id := {}
	for u in units:
		if u.team == "spieler" and u.roster_id != "":
			by_id[u.roster_id] = u
	var new_roster: Array = []
	for d in roster:
		var u = by_id.get(str(d.get("id", "")), null)
		if u == null:
			new_roster.append(d)
		elif u.alive:
			d.merge(u.to_saved(), true)
			d["energie"] = clampf(energy_of(d) - float(energy_rules().get("pro_kampf", 25)), 0.0, 100.0)
			new_roster.append(d)
		else:
			fallen.append(u.display_name)
			# Die Ausrüstung der Gefallenen landet im Lager.
			var gear: Dictionary = u.to_saved().ausruestung
			for slot in Items.SLOTS:
				_add_to(lager, str(gear.get(slot, "")), 1, int(gear.haltbarkeit) if slot == "waffe" else -1)
	roster = new_roster
	if victory_flag != "":
		set_flag(victory_flag)
	steps_since_event = 0
	advance_time(float(time_rules().get("kampf_stunden", 2)))


# ---------------------------------------------------------------- Speichern / Laden

func slot_path(slot: String) -> String:
	return "%s/spielstand_%s.json" % [SAVE_DIR, slot]


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"gespeichert": int(Time.get_unix_time_from_system()),
		"spielzeit": play_time,
		"ort": location,
		"position": [position.x, position.y],
		"gruppe": roster,
		"gefallen": fallen,
		"flags": flags,
		"geld": geld,
		"inventar": inventar,
		"lager": lager,
		"weltzeit": weltzeit,
		"hunger": hunger,
		"feldlager": camp,
		"anwerben": recruits,
		"quests": quests,
		"wirkungen": effects,
		"neuigkeiten": news,
		"seit_begegnung": steps_since_event,
	}


func from_dict(d: Dictionary) -> void:
	roster = d.get("gruppe", [])
	fallen = d.get("gefallen", [])
	flags = d.get("flags", {})
	location = str(d.get("ort", Data.campaign.get("start_ort", "")))
	var p: Array = d.get("position", [0, 0])
	position = Vector2(float(p[0]), float(p[1]))
	play_time = float(d.get("spielzeit", 0.0))
	pending_battle = ""
	geld = int(d.get("geld", 0))
	inventar = _entries_from(d.get("inventar", []))
	lager = _entries_from(d.get("lager", []))
	weltzeit = float(d.get("weltzeit", play_time))
	hunger = int(d.get("hunger", 0))
	camp = d.get("feldlager", {})
	quests = d.get("quests", {})
	effects = d.get("wirkungen", {})
	news = d.get("neuigkeiten", [])
	steps_since_event = int(d.get("seit_begegnung", 0))
	recruits = d.get("anwerben", {})
	if recruits.is_empty():
		_draw_recruits()
	notices = []
	_migrate(int(d.get("version", 1)))


## JSON kennt nur Kommazahlen; Anzahlen wieder als ganze Zahlen.
func _entries_from(list: Array) -> Array:
	var out: Array = []
	for e in list:
		var n := {"id": str(e.id)}
		for k in ["anzahl", "haltbarkeit"]:
			if e.has(k):
				n[k] = int(e[k])
		out.append(n)
	return out


## Ältere Spielstände an die aktuelle Welt anpassen.
func _migrate(version: int) -> void:
	if version < 2:
		# Version 2: Umland und Stadt Berm sind eine gemeinsame Karte.
		var start: Array = Data.campaign.get("start_position", [0, 0])
		if location == "berm_umland":
			location = "berm"
			position = Vector2(float(start[0]), float(start[1]))
		elif location == "berm":
			position.y += 28.0
	if version < 3:
		# Version 3: Geld, Inventar und Ausrüstung
		geld = int(Data.campaign.get("start_geld", 0))
		inventar = []
		for e in Data.campaign.get("start_inventar", []):
			add_item(str(e.id), int(e.get("anzahl", 1)))
	if version < 6:
		_migrate_names()
	for m in roster:
		var tpl: Dictionary = Data.unit_templates.get(str(m.get("vorlage", "")), {})
		if not m.has("ausruestung"):
			m["ausruestung"] = Items.template_equipment(tpl)
		if version < 4:
			_migrate_gear(m, tpl)
		if version < 5:
			_migrate_ranks(m, tpl)
		if version < 6 and str(m.vorlage) == "ernst":
			_migrate_ernst(m)
	if version < 7:
		_migrate_time()
	if version < 8:
		# Version 8: Seldanna ist ein Mensch ohne Magie, dafür etwas zäher.
		for m in roster:
			if str(m.vorlage) == "seldanna" and m.has("werte"):
				var change := {"magie": -6, "resistenz": -2, "verteidigung": 1}
				for k in change:
					if m.werte.has(k):
						m.werte[k] = maxi(1, int(m.werte[k]) + int(change[k]))
	if not FileAccess.file_exists("res://data/orte/%s.json" % location):
		location = str(Data.campaign.get("start_ort", ""))
		var sp: Array = Data.campaign.get("start_position", [0, 0])
		position = Vector2(float(sp[0]), float(sp[1]))


## Version 4: zehn Ausrüstungsplätze statt drei.
func _migrate_gear(m: Dictionary, tpl: Dictionary) -> void:
	var a: Dictionary = m.ausruestung
	var start := Items.template_equipment(tpl)
	for old in ["ruestung", "schmuck"]:
		if a.has(old):
			for slot in Items.slots_for(str(a[old])).slice(0, 1):
				a[slot] = str(a[old])
			a.erase(old)
			start["oberteil"] = ""
	for slot in Items.SLOTS:
		if not a.has(slot):
			a[slot] = start[slot]


## Version 5: neue Punktgrenzen, Rang E beginnt bei 1. Wer schon eine bessere Waffe
## trägt, bekommt den nötigen Rang.
func _migrate_ranks(m: Dictionary, tpl: Dictionary) -> void:
	var points: Dictionary = m.get("waffenpunkte", WeaponRanks.from_template(tpl))
	var w: Dictionary = Data.weapons.get(str(m.ausruestung.waffe), {})
	if not w.is_empty():
		points[w.klasse] = maxi(int(points.get(w.klasse, 0)), WeaponRanks.threshold(str(w.get("rang", "E"))))
	for art in points:
		points[art] = maxi(int(points[art]), WeaponRanks.threshold("E"))
	m["waffenpunkte"] = points


## Version 6: Aus den namenlosen Platzhaltern werden Ernst, Inira und Kert (mit
## Stufe und Werten). Ist ein Platzhalter gefallen, ist die Figur trotzdem dabei.
func _migrate_names() -> void:
	var names := {"speertraeger": ["ernst", "Speerträger"], "bogenschuetzin": ["inira", "Bogenschützin"], "axtkaempfer": ["kert", "Axtkämpfer"]}
	for m in roster:
		if names.has(str(m.vorlage)):
			m["id"] = names[m.vorlage][0]
			m["vorlage"] = m["id"]
	for old in names:
		if fallen.has(names[old][1]):
			fallen.erase(names[old][1])
			roster.append(unit_data_from_template(names[old][0]))


## Der Speerträger wird zu Ernst: Schwert und Schild statt Speer.
func _migrate_ernst(m: Dictionary) -> void:
	var points: Dictionary = m.waffenpunkte
	if points.has("speer"):
		points["schwert"] = maxi(int(points.get("schwert", 0)), int(points.speer))
		points.erase("speer")
	var a: Dictionary = m.ausruestung
	if str(Data.weapons.get(str(a.waffe), {}).get("klasse", "")) != "speer":
		return
	add_item(str(a.waffe), 1, int(a.haltbarkeit))
	a["waffe"] = "eisenschwert"
	a["haltbarkeit"] = Items.max_durability("eisenschwert")
	if str(a.get("schild", "")) == "":
		a["schild"] = "holzschild"


## Version 7: Die Weltuhr zählt Stunden und Tage statt Sekunden. Laufende Ausbildungen
## werden umgerechnet (früher 10 Minuten, jetzt 3 Tage), Aufträge kommen ins Questbuch.
func _migrate_time() -> void:
	var old := weltzeit
	weltzeit = float(time_rules().get("start_stunde", 8))
	for m in roster:
		if in_training(m):
			m.ausbildung["bis"] = weltzeit + clampf((float(m.ausbildung.bis) - old) / 600.0, 0.0, 1.0) * 72.0
	if count_item("proviant") == 0:
		for e in Data.campaign.get("start_inventar", []):
			if str(e.id) == "proviant":
				add_item("proviant", int(e.get("anzahl", 1)))
	for id in Data.campaign.get("start_quests", []):
		if not quests.has(id):
			quests[id] = {"status": "aktiv", "seit": weltzeit}
	if has_flag("auftrag_wegelagerer"):
		Quests.accept("vorraete")


func save_game(slot: String) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null:
		push_warning("Speichern fehlgeschlagen: %s" % slot_path(slot))
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	return true


func read_slot(slot: String) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func load_game(slot: String) -> bool:
	var d := read_slot(slot)
	if d.is_empty():
		return false
	from_dict(d)
	active = true
	return true


func delete_slot(slot: String) -> void:
	if FileAccess.file_exists(slot_path(slot)):
		DirAccess.remove_absolute(slot_path(slot))


## Der zuletzt gespeicherte Platz (für „Fortsetzen“), oder "" wenn keiner existiert.
func latest_slot() -> String:
	var best := ""
	var best_t := -1
	for s in SLOTS:
		var d := read_slot(s)
		if not d.is_empty() and int(d.get("gespeichert", 0)) > best_t:
			best_t = int(d.get("gespeichert", 0))
			best = s
	return best


static func slot_label(slot: String) -> String:
	return "Automatisch" if slot == "auto" else "Platz %s" % slot


## Kurzbeschreibung eines Spielstands für die Menüs.
func slot_summary(slot: String) -> String:
	var d := read_slot(slot)
	if d.is_empty():
		return "%s – leer" % slot_label(slot)
	var leader := "?"
	for u in d.get("gruppe", []):
		if str(u.get("vorlage", "")) == "seldanna":
			leader = "Seldanna Stufe %d" % int(u.get("stufe", 1))
	var place := str(Data.location(str(d.get("ort", ""))).get("name", d.get("ort", "")))
	var t := int(d.get("gespeichert", 0)) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var dt := Time.get_datetime_dict_from_unix_time(t)
	var when := "%02d.%02d.%d %02d:%02d" % [dt.day, dt.month, dt.year, dt.hour, dt.minute]
	var day_text := ("Tag %d · " % (int(float(d.get("weltzeit", 0.0)) / 24.0) + 1)) if int(d.get("version", 1)) >= 7 else ""
	return "%s – %s · %s · %s%s · %s" % [slot_label(slot), leader, place, day_text, UiKit.format_time(float(d.get("spielzeit", 0))), when]
