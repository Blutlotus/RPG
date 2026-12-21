class_name WeaponRanks
extends RefCounted
## Waffenränge: Jeder Gefährte hat pro erlernter Waffenart Punkte, aus denen sich
## der Rang ergibt (rules.json: waffenraenge). Eine Waffenart, die in den Punkten
## fehlt, beherrscht er nicht.


static func _steps() -> Dictionary:
	return Data.rules.get("waffenraenge", {}).get("stufen", {"E": 1})


static func threshold(rank: String) -> int:
	return int(_steps().get(rank, 0))


static func rank_for(points: int) -> String:
	var best := ""
	for r in _steps():
		if best == "" or points >= threshold(r):
			best = r
	return best


## Punkte, ab denen der nächste Rang erreicht ist; -1 = höchster Rang.
static func next_threshold(points: int) -> int:
	for r in _steps():
		if threshold(r) > points:
			return threshold(r)
	return -1


static func max_points() -> int:
	return int(_steps().values().max())


## Startpunkte aus der Vorlage ("waffenraenge": {"schwert": "E"}).
static func from_template(tpl: Dictionary) -> Dictionary:
	var out := {}
	var ranks: Dictionary = tpl.get("waffenraenge", {})
	for art in ranks:
		out[art] = threshold(str(ranks[art]))
	return out


## Reichen die Punkte für diese Waffe? Prüft Waffenart und Mindestrang.
static func can_wield(points: Dictionary, weapon_id: String) -> bool:
	var w: Dictionary = Data.weapons.get(weapon_id, {})
	var art := str(w.get("klasse", ""))
	return points.has(art) and int(points[art]) >= threshold(str(w.get("rang", "E")))


## Text für die Übersicht, z. B. "Schwert E (3/31), Bogen E (1/31)".
static func summary(points: Dictionary) -> String:
	var parts: Array = []
	for art in points:
		var p := int(points[art])
		var next := next_threshold(p)
		parts.append("%s [b]%s[/b]%s" % [Data.display_name(art), rank_for(p), (" (%d/%d)" % [p, next]) if next > 0 else ""])
	return ", ".join(parts)
