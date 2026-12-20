extends Node
## Der laufende Spielstand: Gruppe (mit Ausrüstung), gefallene Gefährten, Geld,
## Inventar, Story-Flags, Ort, Position und Spielzeit. Speichern und Laden als JSON-Datei in user://saves.
## Als Autoload unter dem Namen "Game" überall erreichbar.

const SAVE_DIR := "user://saves"
const SAVE_VERSION := 3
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
	for e in c.get("start_inventar", []):
		add_item(str(e.id), int(e.get("anzahl", 1)))
	active = true


static func unit_data_from_template(id: String) -> Dictionary:
	var tpl: Dictionary = Data.unit_templates.get(id, {})
	var werte := {}
	for k in Unit.STAT_KEYS:
		werte[k] = int(tpl.get(k, 0))
	return {"id": id, "vorlage": id, "stufe": int(tpl.get("stufe", 1)), "exp": int(tpl.get("exp", 0)), "lp": int(tpl.get("lp", 10)), "werte": werte, "ausruestung": Items.default_equipment(id)}


# ---------------------------------------------------------------- Inventar und Ausrüstung

## Legt Gegenstände ins Inventar. Waffen bekommen je einen eigenen Eintrag;
## durability < 0 = volle Haltbarkeit.
func add_item(id: String, count: int = 1, durability: int = -1) -> void:
	if not Items.exists(id) or count <= 0:
		return
	if Items.stackable(id):
		for e in inventar:
			if str(e.id) == id:
				e.anzahl = int(e.anzahl) + count
				return
		inventar.append({"id": id, "anzahl": count})
	else:
		for i in count:
			inventar.append({"id": id, "haltbarkeit": Items.max_durability(id) if durability < 0 else durability})


## Nimmt count Stück aus dem Inventar-Eintrag mit diesem Index. Gibt den Eintrag zurück.
func take_item(index: int, count: int = 1) -> Dictionary:
	if index < 0 or index >= inventar.size():
		return {}
	var e: Dictionary = inventar[index]
	if e.has("anzahl") and int(e.anzahl) > count:
		e.anzahl = int(e.anzahl) - count
		return {"id": e.id, "anzahl": count}
	inventar.remove_at(index)
	return e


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


## Verbraucht einen Gegenstand (z. B. einen Heiltrank im Kampf).
func use_item(id: String) -> bool:
	var i := item_index(id)
	if i < 0:
		return false
	take_item(i, 1)
	return true


## Legt einem Gefährten einen Gegenstand aus dem Inventar an. Was vorher im
## Platz war, wandert ins Inventar zurück.
func equip(member: int, inv_index: int) -> bool:
	if member < 0 or member >= roster.size() or inv_index < 0 or inv_index >= inventar.size():
		return false
	var d: Dictionary = roster[member]
	var id := str(inventar[inv_index].id)
	var slot := Items.slot_of(id)
	if slot == "" or (slot == "waffe" and not Items.can_wield(str(d.vorlage), id)):
		return false
	var e := take_item(inv_index, 1)
	unequip(member, slot)
	var a: Dictionary = d.get("ausruestung", {})
	a[slot] = id
	if slot == "waffe":
		a["haltbarkeit"] = int(e.get("haltbarkeit", Items.max_durability(id)))
	d["ausruestung"] = a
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
func check(condition: String) -> bool:
	if condition == "":
		return true
	if condition.begins_with("!"):
		return not has_flag(condition.substr(1))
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
			new_roster.append(u.to_saved())
		else:
			fallen.append(u.display_name)
			# Die Ausrüstung der Gefallenen wird geborgen.
			var gear: Dictionary = u.to_saved().ausruestung
			add_item(str(gear.waffe), 1, int(gear.haltbarkeit))
			add_item(str(gear.ruestung))
			add_item(str(gear.schmuck))
	roster = new_roster
	if victory_flag != "":
		set_flag(victory_flag)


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
	inventar = []
	for e in d.get("inventar", []):
		# JSON kennt nur Kommazahlen; Anzahlen wieder als ganze Zahlen
		var n := {"id": str(e.id)}
		for k in ["anzahl", "haltbarkeit"]:
			if e.has(k):
				n[k] = int(e[k])
		inventar.append(n)
	_migrate(int(d.get("version", 1)))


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
	for m in roster:
		if not m.has("ausruestung"):
			m["ausruestung"] = Items.default_equipment(str(m.get("vorlage", "")))
	if not FileAccess.file_exists("res://data/orte/%s.json" % location):
		location = str(Data.campaign.get("start_ort", ""))
		var sp: Array = Data.campaign.get("start_position", [0, 0])
		position = Vector2(float(sp[0]), float(sp[1]))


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
	return "%s – %s · %s · %s · %s" % [slot_label(slot), leader, place, UiKit.format_time(float(d.get("spielzeit", 0))), when]
