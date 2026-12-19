class_name CombatRules
extends RefCounted
## Alle Kampfformeln an einem Ort. Die Zahlen kommen aus data/rules.json,
## data/weapons.json und data/abilities.json.


## +1 = Angreifer im Vorteil, -1 = im Nachteil, 0 = neutral.
static func triangle(attacker_class: String, defender_class: String) -> int:
	var tri: Dictionary = Data.rules.get("waffendreieck", {})
	if tri.get(attacker_class, "") == defender_class:
		return 1
	if tri.get(defender_class, "") == attacker_class:
		return -1
	return 0


static func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## Prüft, ob eine Distanz in der Reichweite einer Waffe oder Fähigkeit liegt.
static func in_range(source: Dictionary, dist: int) -> bool:
	return dist >= int(source.get("reichweite_min", 1)) and dist <= int(source.get("reichweite_max", 1))


## Ausweichen = Tempo × 2 + Glück + Gelände
static func avoid(unit: Unit, terrain: Dictionary) -> int:
	return unit.stat("tempo") * 2 + unit.stat("glueck") + int(terrain.get("ausweichen", 0))


## Treffer-Grundwert = Geschick × 2 + Glück / 2
static func accuracy(unit: Unit) -> int:
	return unit.stat("geschick") * 2 + int(unit.stat("glueck") / 2)


## Berechnet einen Angriff (Schaden pro Schlag, Treffer- und Kritchance).
## ability leer = normaler Waffenangriff.
static func strike(attacker: Unit, defender: Unit, defender_terrain: Dictionary, ability: Dictionary = {}) -> Dictionary:
	var crit_base: int
	var result := {"triangle": 0, "factor": 1.0, "magic": false, "drain": 0.0}
	if not ability.is_empty():
		result.magic = true
		result.damage = maxi(0, attacker.stat("magie") + int(ability.get("macht", 0)) - defender.stat("resistenz"))
		result.hit = clampi(int(ability.get("treffer", 80)) + accuracy(attacker) - avoid(defender, defender_terrain), 0, 100)
		crit_base = int(ability.get("krit", 0))
		result.hits = int(ability.get("schlaege", 1))
		result.drain = float(ability.get("lebensraub", 0.0))
	else:
		var w := attacker.weapon
		var tri := triangle(str(w.get("klasse", "")), str(defender.weapon.get("klasse", "")))
		var bonus: Dictionary = Data.rules.get("dreieck_bonus", {})
		var factors: Dictionary = Data.rules.get("ruestungsfaktoren", {}).get(str(w.get("schadensart", "")), {})
		var factor := float(factors.get(defender.armor, 1.0))
		var raw := attacker.stat("staerke") + int(w.get("macht", 0)) + tri * int(bonus.get("schaden", 0))
		result.triangle = tri
		result.factor = factor
		result.damage = maxi(0, int(floor(raw * factor)) - defender.stat("verteidigung") - int(defender_terrain.get("verteidigung", 0)))
		result.hit = clampi(int(w.get("treffer", 80)) + accuracy(attacker) + tri * int(bonus.get("treffer", 0)) - avoid(defender, defender_terrain), 0, 100)
		crit_base = int(w.get("krit", 0))
		result.hits = int(w.get("schlaege", 1))
	# Krit = Waffe + Geschick / 2 – Glück des Verteidigers
	result.crit = clampi(crit_base + int(attacker.stat("geschick") / 2) - defender.stat("glueck"), 0, 100)
	return result


## Vollständige Kampfvorschau: Angriff und möglicher Gegenangriff.
static func forecast(attacker: Unit, attacker_terrain: Dictionary, defender: Unit, defender_terrain: Dictionary, ability: Dictionary, dist: int) -> Dictionary:
	var res := {
		"atk": strike(attacker, defender, defender_terrain, ability),
		"def": {"can_counter": false},
	}
	if in_range(defender.weapon, dist):
		var d := strike(defender, attacker, attacker_terrain, {})
		d.can_counter = true
		res.def = d
	return res
