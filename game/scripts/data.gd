extends Node
## Lädt alle Spieldaten aus res://data (JSON-Dateien).
## Als Autoload unter dem Namen "Data" überall erreichbar.

var rules: Dictionary = {}
var weapons: Dictionary = {}
var unit_templates: Dictionary = {}
## Gefährten, die man in Tavernen anwerben kann (auch in unit_templates enthalten)
var recruits: Dictionary = {}
var abilities: Dictionary = {}
var campaign: Dictionary = {}
var dialogues: Dictionary = {}
var items: Dictionary = {}
var traders: Dictionary = {}
var teachers: Dictionary = {}
var quests: Dictionary = {}
var events: Dictionary = {}
var _locations: Dictionary = {}


func _init() -> void:
	reload()


func reload() -> void:
	rules = load_json("res://data/rules.json")
	weapons = load_json("res://data/weapons.json")
	unit_templates = load_json("res://data/units.json")
	recruits = load_json("res://data/gefaehrten.json")
	recruits.erase("_hinweis")
	unit_templates.merge(recruits)
	abilities = load_json("res://data/abilities.json")
	campaign = load_json("res://data/kampagne.json")
	dialogues = load_json("res://data/dialoge.json")
	items = load_json("res://data/items.json")
	traders = load_json("res://data/haendler.json")
	teachers = load_json("res://data/lehrer.json")
	quests = load_json("res://data/quests.json")
	events = load_json("res://data/ereignisse.json")
	_locations.clear()


## Lädt die Daten eines Overworld-Orts aus data/orte/<id>.json.
func location(id: String) -> Dictionary:
	if id == "":
		return {}
	if not _locations.has(id):
		_locations[id] = load_json("res://data/orte/%s.json" % id)
	return _locations[id]


func terrain(symbol: String) -> Dictionary:
	return rules.get("gelaende", {}).get(symbol, {})


func display_name(key: String) -> String:
	return str(rules.get("anzeigenamen", {}).get(key, key))


static func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Datei nicht gefunden: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Ungültiges JSON: %s" % path)
		return {}
	return parsed
