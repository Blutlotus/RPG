class_name Items
extends RefCounted
## Hilfen rund um Gegenstände, Ausrüstung und Geld.
## Waffen stehen in data/weapons.json, alle anderen Gegenstände in data/items.json,
## Händler in data/haendler.json. Geld wird immer als ganze Zahl in Bronze gezählt.

## Ausrüstungsplätze. Der Typ eines Gegenstands nennt seinen Platz; Ringe passen in zwei.
const SLOTS := ["waffe", "schild", "hut", "oberteil", "hose", "schuhe", "ring_1", "ring_2", "halskette", "amulett"]


## Beschreibung eines Gegenstands. Waffen bekommen typ "waffe".
static func get_def(id: String) -> Dictionary:
	if id == "" or id.begins_with("_"):
		return {}
	if Data.weapons.has(id):
		var w: Dictionary = Data.weapons[id].duplicate()
		w["typ"] = "waffe"
		return w
	return Data.items.get(id, {})


static func exists(id: String) -> bool:
	return not get_def(id).is_empty()


static func name_of(id: String) -> String:
	return str(get_def(id).get("name", id))


static func typ(id: String) -> String:
	return str(get_def(id).get("typ", ""))


static func price(id: String) -> int:
	return int(get_def(id).get("preis", 0))


static func max_durability(id: String) -> int:
	return int(get_def(id).get("haltbarkeit", 0))


## Waffen liegen einzeln im Inventar (jede hat ihre eigene Haltbarkeit), alles andere gestapelt.
static func stackable(id: String) -> bool:
	return typ(id) != "waffe"


## In welche Ausrüstungsplätze passt der Gegenstand? Leer = nicht ausrüstbar.
static func slots_for(id: String) -> Array:
	var t := typ(id)
	if t == "ring":
		return ["ring_1", "ring_2"]
	return [t] if t in SLOTS else []


## Zweihändige Waffen belegen auch den Schildplatz.
static func is_two_handed(id: String) -> bool:
	return bool(get_def(id).get("zweihaendig", false))


## Geldbetrag in Bronze als Text, z. B. "1 G 23 S 4 B".
static func format_money(bronze: int) -> String:
	var w: Dictionary = Data.rules.get("waehrung", {})
	var per_s := int(w.get("bronze_pro_silber", 10))
	var per_g := per_s * int(w.get("silber_pro_gold", 100))
	var k: Dictionary = w.get("kuerzel", {"gold": "G", "silber": "S", "bronze": "B"})
	var neg := bronze < 0
	var b := absi(bronze)
	var parts: Array = []
	if b >= per_g:
		parts.append("%d %s" % [b / per_g, k.get("gold", "G")])
	if (b % per_g) / per_s > 0:
		parts.append("%d %s" % [(b % per_g) / per_s, k.get("silber", "S")])
	if b % per_s > 0 or parts.is_empty():
		parts.append("%d %s" % [b % per_s, k.get("bronze", "B")])
	return ("−" if neg else "") + " ".join(parts)


## Wertänderungen als Text, z. B. "VER +1, TEM −1".
static func bonus_text(boni: Dictionary) -> String:
	var parts: Array = []
	for k in boni:
		var v := int(boni[k])
		if v != 0:
			parts.append("%s %s%d" % [Data.display_name(k), "+" if v > 0 else "−", absi(v)])
	return ", ".join(parts)


## Kurze Beschreibung für Listen (Händler, Inventar, Ausrüstung).
static func info_text(id: String) -> String:
	var d := get_def(id)
	match str(d.get("typ", "")):
		"waffe":
			var t := "%s, Rang %s%s · Macht %d · Treffer %d · Krit %d · Reichweite %s" % [Data.display_name(str(d.get("klasse", ""))), d.get("rang", "E"), ", zweihändig" if is_two_handed(id) else "", int(d.get("macht", 0)), int(d.get("treffer", 0)), int(d.get("krit", 0)), range_text(d)]
			if int(d.get("schlaege", 1)) > 1:
				t += " · %d Schläge" % int(d.get("schlaege", 1))
			return t
		"verbrauch":
			return "Heilt %d LP" % int(d.get("heilung", 0))
		"beute", "nahrung":
			return str(d.get("beschreibung", ""))
	var parts: Array = [Data.display_name(typ(id))]
	if d.has("ruestungsart"):
		parts.append(Data.display_name(str(d.ruestungsart)))
	var b := bonus_text(d.get("boni", {}))
	if b != "":
		parts.append(b)
	return " · ".join(parts)


static func range_text(src: Dictionary) -> String:
	var a := int(src.get("reichweite_min", 1))
	var b := int(src.get("reichweite_max", 1))
	return str(a) if a == b else "%d–%d" % [a, b]


## Kaufpreis beim Händler. Wirkungen in der Welt (haendler.json → _preise) machen Waren teurer oder billiger.
static func buy_price(id: String) -> int:
	var p := float(price(id))
	var rules: Dictionary = Data.traders.get("_preise", {})
	for effect in rules:
		var r: Dictionary = rules[effect]
		if (Game.check(effect) if effect.contains(":") else Game.has_effect(effect)) and (not r.has("nur") or id in r.nur):
			p *= float(r.get("faktor", 1.0))
	return maxi(1, roundi(p))


## Was ein Händler für einen Gegenstand zahlt. Stumpfe Waffen bringen weniger.
static func sell_price(id: String, durability: int, factor: float) -> int:
	var p := float(price(id)) * factor
	if typ(id) == "waffe" and max_durability(id) > 0:
		p *= 0.5 + 0.5 * float(maxi(durability, 0)) / float(max_durability(id))
	return maxi(1, int(round(p))) if price(id) > 0 else 0


## Was das Schärfen einer Waffe beim Schmied kostet.
static func repair_cost(id: String, durability: int, factor: float) -> int:
	var m := max_durability(id)
	if m <= 0 or durability >= m:
		return 0
	return maxi(1, int(ceil(float(price(id)) * factor * float(m - maxi(durability, 0)) / float(m))))


## Summe der Wertänderungen durch die ganze Ausrüstung (Platz -> Gegenstand).
static func gear_bonus(gear: Dictionary) -> Dictionary:
	var bonus := {}
	for slot in SLOTS:
		var boni: Dictionary = get_def(str(gear.get(slot, ""))).get("boni", {})
		for k in boni:
			bonus[k] = int(bonus.get(k, 0)) + int(boni[k])
	return bonus


## Startausrüstung aus einer Einheiten-Vorlage (für neue Gefährten und alte Spielstände).
static func template_equipment(tpl: Dictionary) -> Dictionary:
	var gear := {}
	for slot in SLOTS:
		gear[slot] = ""
	var start: Dictionary = tpl.get("ausruestung", {})
	for slot in start:
		if exists(str(start[slot])):
			gear[slot] = str(start[slot])
	var w := str(tpl.get("waffe", ""))
	if Data.weapons.has(w):
		gear["waffe"] = w
	gear["haltbarkeit"] = max_durability(w)
	return gear
