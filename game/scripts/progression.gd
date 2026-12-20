class_name Progression
extends RefCounted
## Erfahrung und Stufenaufstiege (wie bei Fire Emblem).
## Die Zahlen stehen in data/rules.json → erfahrung, die Wachstumsraten in data/units.json.

const GROWTH_KEYS := ["lp", "staerke", "magie", "geschick", "tempo", "glueck", "verteidigung", "resistenz"]


static func _cfg() -> Dictionary:
	return Data.rules.get("erfahrung", {})


## EXP, die `unit` für einen Kampf gegen `foe` erhält.
static func exp_for(unit: Unit, foe: Unit, dealt_damage: bool, killed: bool) -> int:
	var c := _cfg()
	var diff := foe.level - unit.level
	var amount: int
	if killed:
		amount = int(c.get("besiegt_basis", 30)) + diff * int(c.get("besiegt_pro_stufe", 3))
		if foe.is_boss:
			amount += int(c.get("boss_bonus", 40))
	elif dealt_damage:
		amount = int(c.get("schaden_basis", 10)) + diff * int(c.get("schaden_pro_stufe", 1))
	else:
		amount = int(c.get("ohne_schaden", 1))
	return clampi(amount, int(c.get("minimum", 1)), 100)


static func exp_needed() -> int:
	return int(_cfg().get("fuer_stufenaufstieg", 100))


static func max_level() -> int:
	return int(_cfg().get("hoechste_stufe", 20))


## Würfelt für jeden Wert gegen seine Wachstumsrate. Gibt die Zuwächse zurück.
static func roll_level_up(unit: Unit, rng: RandomNumberGenerator) -> Dictionary:
	var gains := {}
	for key in GROWTH_KEYS:
		var rate := int(unit.growth.get(key, 0))
		if rng.randi_range(1, 100) <= rate:
			gains[key] = 1
	apply_gains(unit, gains)
	return gains


static func apply_gains(unit: Unit, gains: Dictionary) -> void:
	unit.level += 1
	for key in gains:
		if key == "lp":
			unit.max_hp += int(gains[key])
			unit.hp += int(gains[key])
		else:
			unit.stats[key] = int(unit.stats.get(key, 0)) + int(gains[key])
	unit.queue_redraw()
