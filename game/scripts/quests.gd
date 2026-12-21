class_name Quests
extends RefCounted
## Quests aus data/quests.json: annehmen, Ziel prüfen, abgeben, Fristen.
## Der Stand liegt in Game.quests: {id: {"status": "aktiv|erledigt|gescheitert", "seit", "bis"?}}.
## Zeiten sind Stunden der Weltuhr (Game.weltzeit).


static func ids() -> Array:
	return Data.quests.keys().filter(func(id: String) -> bool: return not id.begins_with("_"))


static func get_def(id: String) -> Dictionary:
	return Data.quests.get(id, {})


static func status(id: String) -> String:
	return str(Game.quests.get(id, {}).get("status", ""))


static func is_active(id: String) -> bool:
	return status(id) == "aktiv"


## Ist das Ziel erfüllt (Merker gesetzt oder genug Gegenstände dabei)?
static func goal_met(id: String) -> bool:
	var z: Dictionary = get_def(id).get("ziel", {})
	if z.has("gegenstand"):
		return Game.count_item(str(z.gegenstand)) >= int(z.get("anzahl", 1))
	return Game.has_flag(str(z.get("flag", "")))


## Kann die Quest gerade angenommen werden?
static func can_accept(id: String) -> bool:
	var d := get_def(id)
	if d.is_empty():
		return false
	var s := status(id)
	if s != "":
		if s == "aktiv" or not d.get("wiederholbar", false):
			return false
		if Game.weltzeit < float(Game.quests[id].get("seit", 0.0)) + float(d.get("pause_tage", 0)) * 24.0:
			return false
	elif d.get("ziel", {}).has("flag") and goal_met(id):
		return false
	var a: Dictionary = d.get("angebot", {})
	return Game.day() >= int(a.get("ab_tag", 1)) and Game.day() <= int(a.get("bis_tag", 999999))


static func accept(id: String) -> bool:
	if not can_accept(id):
		return false
	var q := {"status": "aktiv", "seit": Game.weltzeit}
	if get_def(id).has("frist_tage"):
		q["bis"] = Game.weltzeit + float(get_def(id).frist_tage) * 24.0
	Game.quests[id] = q
	Game.notify("Neue Quest: %s" % get_def(id).get("titel", id))
	return true


## Bereit zur Abgabe? Wer eine Sache schon erledigt hat, bevor er gefragt wurde, bekommt den Lohn auch.
static func is_ready(id: String) -> bool:
	if get_def(id).is_empty() or not goal_met(id):
		return false
	return is_active(id) or (status(id) == "" and get_def(id).get("ziel", {}).has("flag"))


## Gibt die Quest ab und zahlt die Belohnung aus.
static func complete(id: String) -> bool:
	if not is_ready(id):
		return false
	var d := get_def(id)
	var z: Dictionary = d.get("ziel", {})
	if z.has("gegenstand"):
		Game.remove_items(str(z.gegenstand), int(z.get("anzahl", 1)))
	Game.quests[id] = {"status": "erledigt", "seit": Game.weltzeit}
	var r: Dictionary = d.get("belohnung", {})
	Game.geld += int(r.get("geld", 0))
	for e in r.get("gegenstaende", []):
		Game.add_item(str(e.id), int(e.get("anzahl", 1)))
	Game.notify("Quest erledigt: %s (%s)" % [d.get("titel", id), reward_text(id)])
	return true


static func fail(id: String) -> void:
	var known := is_active(id)
	Game.quests[id] = {"status": "gescheitert" if known else "verpasst", "seit": Game.weltzeit}
	var s: Dictionary = get_def(id).get("scheitern", {})
	if known:
		Game.notify("Quest gescheitert: %s" % get_def(id).get("titel", id))
	if s.has("meldung"):
		Game.notify(str(s.meldung))
	for flag in s.get("setze", []):
		Game.set_flag(str(flag))
	if s.has("wirkung"):
		Game.add_effect(str(s.wirkung.id), float(s.wirkung.get("tage", 1)))


## Lässt Quests scheitern, deren Frist um ist oder deren Angebot verstrichen ist.
## Wer das Ziel rechtzeitig erreicht hat, darf sich mit der Abgabe Zeit lassen.
static func check_deadlines() -> void:
	for id in ids():
		var met: bool = get_def(id).get("ziel", {}).has("flag") and goal_met(id)
		if met:
			continue
		if is_active(id) and Game.quests[id].has("bis") and hours_left(id) <= 0.0:
			fail(id)
		elif status(id) == "" and Game.day() > int(get_def(id).get("angebot", {}).get("bis_tag", 999999)):
			fail(id)


## Stunden bis zum Fristende; -1 = keine Frist (mehr).
static func hours_left(id: String) -> float:
	var q: Dictionary = Game.quests.get(id, {})
	if not q.has("bis"):
		return -1.0
	return maxf(0.0, float(q.bis) - Game.weltzeit)


static func reward_text(id: String) -> String:
	var r: Dictionary = get_def(id).get("belohnung", {})
	var parts: Array = []
	if int(r.get("geld", 0)) > 0:
		parts.append(Items.format_money(int(r.geld)))
	for e in r.get("gegenstaende", []):
		parts.append("%d× %s" % [int(e.get("anzahl", 1)), Items.name_of(str(e.id))])
	return ", ".join(parts) if not parts.is_empty() else "keine Belohnung"


## Was als Nächstes zu tun ist, z. B. "Goblinohren sammeln (2/6)".
static func goal_text(id: String) -> String:
	var z: Dictionary = get_def(id).get("ziel", {})
	if goal_met(id):
		return str(get_def(id).get("abgabe", "Holt Euch die Belohnung ab."))
	var t := str(z.get("text", ""))
	if z.has("gegenstand"):
		t += " (%d/%d)" % [Game.count_item(str(z.gegenstand)), int(z.get("anzahl", 1))]
	return t


static func time_text(id: String) -> String:
	if hours_left(id) < 0.0 or (get_def(id).get("ziel", {}).has("flag") and goal_met(id)):
		return ""
	return "noch %s" % Game.duration_text(hours_left(id))


## Aktive Quests: Hauptquests zuerst, dann nach Dringlichkeit.
static func active_ids() -> Array:
	var out := ids().filter(func(id: String) -> bool: return is_active(id))
	var key := func(id: String) -> float:
		if str(get_def(id).get("art", "")) == "haupt":
			return -1.0
		return hours_left(id) if hours_left(id) >= 0.0 else 1.0e9
	out.sort_custom(func(a: String, b: String) -> bool: return key.call(a) < key.call(b))
	return out
