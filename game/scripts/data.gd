extends Node
## Lädt alle Spieldaten aus res://data (JSON-Dateien).
## Als Autoload unter dem Namen "Data" überall erreichbar.

var rules: Dictionary = {}
var weapons: Dictionary = {}
var unit_templates: Dictionary = {}
var abilities: Dictionary = {}


func _init() -> void:
	reload()


func reload() -> void:
	rules = load_json("res://data/rules.json")
	weapons = load_json("res://data/weapons.json")
	unit_templates = load_json("res://data/units.json")
	abilities = load_json("res://data/abilities.json")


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
