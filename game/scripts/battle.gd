extends Node2D
## Steuert einen Kampf: Initiative (Zugreihenfolge nach Tempo), Eingaben,
## Bewegung, Angriffe, Gegner-KI sowie Sieg und Niederlage.

const MapView := preload("res://scripts/map_view.gd")
const Prop := preload("res://scripts/prop.gd")
const Hud := preload("res://scripts/hud.gd")

const TW := 80.0
const TH := 40.0
const HEIGHT_PX := 12.0
const DEFAULT_BATTLE := "hinterhalt"
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

const C_MOVE := Color(0.35, 0.6, 0.95, 0.35)
const C_RANGE := Color(0.85, 0.2, 0.2, 0.18)
const C_TARGET := Color(0.95, 0.15, 0.15, 0.55)

var map_def: Dictionary = {}
var width := 0
var height := 0
var tiles: Array = []
var units: Array = []
var current: Unit = null
var state := "idle"
var reach: Dictionary = {}
var target_cells: Array = []
var highlights: Dictionary = {}
var preview_path: Array = []
var danger: Dictionary = {}
var danger_unit: Unit = null
var hover_cell := Vector2i(-1, -1)
var moved := false
var acted := false
var start_cell := Vector2i.ZERO
var ability: Dictionary = {}
var rng := RandomNumberGenerator.new()
var autoplay := false
var fast := false
var turns := 0
var finished := false
var fallen: Array = []
var level_ups: Array = []
## Beute aus besiegten Gegnern (wird nur bei einem Sieg gutgeschrieben)
var spoils_money := 0
var spoils_items: Array = []
var busy := false
var campaign := false

var map_view: Node2D
var entities: Node2D
var fx: Node2D
var hud
## Blut, das Seldanna in diesem Kampf getrunken hat
var blood_gained := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	autoplay = "--autoplay" in args
	fast = autoplay
	campaign = Game.active and Game.pending_battle != ""
	rng.randomize()
	for a in args:
		if a.begins_with("--seed="):
			rng.seed = int(a.substr(7))
	_load_map()
	map_view = MapView.new()
	map_view.battle = self
	add_child(map_view)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	fx = Node2D.new()
	fx.z_index = 50
	add_child(fx)
	hud = Hud.new()
	add_child(hud)
	hud.action_chosen.connect(_on_action)
	hud.start_pressed.connect(_begin)
	_spawn_props()
	_spawn_units()
	_layout()
	get_viewport().size_changed.connect(_layout)
	hud.show_unit(units[0], terrain(units[0].cell))
	hud.show_turn_order(_predict_order(10))
	if autoplay:
		_begin()
	else:
		hud.show_intro(map_def, units.any(func(u: Unit) -> bool: return u.is_leader and u.team == "spieler"))


# ---------------------------------------------------------------- Karte

func _load_map() -> void:
	var id := Game.pending_battle if campaign else DEFAULT_BATTLE
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kampf="):
			id = a.substr(8)
	map_def = Data.load_json("res://data/maps/%s.json" % id)
	tiles = map_def.get("karte", [])
	height = tiles.size()
	width = str(tiles[0]).length() if height > 0 else 0


func _layout() -> void:
	var vp := get_viewport_rect().size
	var map_h := (width + height) * TH / 2.0 + 20.0
	var origin := Vector2(vp.x / 2.0, maxf(100.0, (vp.y - map_h) / 2.0 + 40.0))
	map_view.position = origin
	entities.position = origin
	fx.position = origin


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func tile_char(c: Vector2i) -> String:
	return str(tiles[c.y])[c.x]


func terrain(c: Vector2i) -> Dictionary:
	return Data.terrain(tile_char(c))


func passable(c: Vector2i) -> bool:
	return in_bounds(c) and bool(terrain(c).get("begehbar", false))


func cell_ground(c: Vector2i) -> Vector2:
	return Vector2((c.x - c.y) * TW / 2.0, (c.x + c.y) * TH / 2.0)


func cell_pos(c: Vector2i) -> Vector2:
	return cell_ground(c) - Vector2(0, float(terrain(c).get("hoehe", 0)) * HEIGHT_PX)


func cell_at(local: Vector2) -> Vector2i:
	var a := local.x / (TW / 2.0)
	var b := local.y / (TH / 2.0)
	return Vector2i(roundi((a + b) / 2.0), roundi((b - a) / 2.0))


func _spawn_props() -> void:
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			var ch := tile_char(c)
			if ch == "f" or ch == "r":
				var p := Prop.new()
				p.kind = "tree" if ch == "f" else "rock"
				p.variant = (x * 3 + y * 5) % 7
				p.tile_w = TW
				p.tile_h = TH
				p.position = cell_pos(c) - Vector2(0, 1)
				entities.add_child(p)


func _spawn_units() -> void:
	var entries: Array = map_def.get("einheiten", []).duplicate()
	if campaign:
		# Die Spieler-Einträge der Karte sind Startfelder für die eigene Gruppe.
		# Schützlinge ("schutz") gehören nicht dazu und bleiben, wo sie sind.
		var is_slot := func(e: Dictionary) -> bool: return str(e.seite) == "spieler" and not e.get("schutz", false)
		var slots: Array = entries.filter(is_slot)
		entries = entries.filter(func(e: Dictionary) -> bool: return not is_slot.call(e))
		var free: Array = slots.duplicate()
		var placed: Array = []
		# Wer lernt, wartet oder in Reserve ist, fehlt im Kampf.
		var fighters: Array = Game.fighters(bool(map_def.get("im_lager", false)))
		for d in fighters:
			var slot: Variant = null
			for s in free:
				if str(s.vorlage) == str(d.vorlage):
					slot = s
					break
			if slot != null:
				free.erase(slot)
				placed.append([d, slot])
		for d in fighters:
			if placed.any(func(p: Array) -> bool: return p[0] == d):
				continue
			if free.is_empty():
				# Mehr Kämpfer als Startfelder: daneben aufstellen
				var spot := _free_spot(slots, entries + placed.map(func(p: Array) -> Dictionary: return p[1]))
				if spot.is_empty():
					continue
				free.append(spot)
			placed.append([d, free.pop_front()])
		var own: Array = []
		for p in placed:
			var e: Dictionary = p[1].duplicate()
			e["vorlage"] = p[0].vorlage
			e["_kader"] = Game.roster.find(p[0])
			own.append(e)
		own.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a._kader) < int(b._kader))
		entries = own + entries
	entries += _random_foes()
	var counts := {}
	for e in entries:
		counts[e.vorlage] = int(counts.get(e.vorlage, 0)) + 1
	var seen := {}
	var id := 0
	for e in entries:
		var tpl_id := str(e.vorlage)
		var tpl: Dictionary = Data.unit_templates.get(tpl_id, {})
		if tpl.is_empty():
			push_error("Unbekannte Einheit: %s" % tpl_id)
			continue
		var u := Unit.new()
		u.setup(id, tpl_id, tpl, str(e.seite))
		u.guest = bool(e.get("schutz", false))
		id += 1
		if int(counts[tpl_id]) > 1:
			seen[tpl_id] = int(seen.get(tpl_id, 0)) + 1
			var letter := "ABCDEFGH"[int(seen[tpl_id]) - 1]
			u.display_name += " " + letter
			u.short_name += " " + letter
		if e.has("stufe"):
			while u.level < mini(int(e.stufe), Progression.max_level()):
				Progression.roll_level_up(u, rng)
		if e.has("_kader"):
			u.apply_saved(Game.roster[int(e._kader)])
			u.penalty = Game.penalty_for(Game.roster[int(e._kader)])
		u.cell = Vector2i(int(e.pos[0]), int(e.pos[1]))
		u.position = cell_pos(u.cell)
		entities.add_child(u)
		units.append(u)


## Ein freies Startfeld nahe bei den vorgesehenen Startfeldern.
func _free_spot(slots: Array, taken: Array) -> Dictionary:
	var used := taken.map(func(e: Dictionary) -> Vector2i: return Vector2i(int(e.pos[0]), int(e.pos[1])))
	for f in map_def.get("gegner_zufall", {}).get("felder", []):
		used.append(Vector2i(int(f[0]), int(f[1])))
	for dist in range(1, 4):
		for s in slots:
			for y in height:
				for x in width:
					var c := Vector2i(x, y)
					if CombatRules.distance(c, Vector2i(int(s.pos[0]), int(s.pos[1]))) == dist and passable(c) and not c in used:
						return {"vorlage": "", "seite": "spieler", "pos": [x, y]}
	return {}


## Würfelt eine Gegnergruppe aus (Karte → gegner_zufall: gruppen, felder, stufe).
## Die Gegner wachsen mit der Gruppe: Durchschnittsstufe der Gefährten plus "stufe".
func _random_foes() -> Array:
	var z: Dictionary = map_def.get("gegner_zufall", {})
	if z.is_empty():
		return []
	var level := 1
	if campaign and not Game.roster.is_empty():
		var sum := 0
		for d in Game.roster:
			sum += int(d.get("stufe", 1))
		level = roundi(float(sum) / Game.roster.size())
	level = maxi(1, level + int(z.get("stufe", 0)))
	var group: Array = z.gruppen[rng.randi() % z.gruppen.size()]
	var cells: Array = z.felder.duplicate()
	var out: Array = []
	for id in group:
		var i := rng.randi() % cells.size()
		out.append({"vorlage": str(id), "seite": "gegner", "pos": cells[i], "stufe": level})
		cells.remove_at(i)
	return out


# ---------------------------------------------------------------- Abfragen

func alive_units() -> Array:
	return units.filter(func(u: Unit) -> bool: return u.alive)


func foes_of(u: Unit) -> Array:
	return units.filter(func(o: Unit) -> bool: return o.alive and o.team != u.team)


func unit_at(c: Vector2i) -> Unit:
	for u in units:
		if u.alive and u.cell == c:
			return u
	return null


## Alle Felder, die eine Einheit in diesem Zug erreichen kann.
func compute_reach(u: Unit) -> Dictionary:
	var dist := {u.cell: 0}
	var prev := {}
	var open: Array = [u.cell]
	var mov := u.stat("bewegung")
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if dist[open[i]] < dist[open[bi]]:
				bi = i
		var c: Vector2i = open[bi]
		open.remove_at(bi)
		for d in DIRS:
			var n: Vector2i = c + d
			if not passable(n):
				continue
			var occ := unit_at(n)
			if occ != null and occ.team != u.team:
				continue
			var nc: int = dist[c] + int(terrain(n).get("bewegungskosten", 1))
			if nc > mov:
				continue
			if not dist.has(n) or nc < dist[n]:
				dist[n] = nc
				prev[n] = c
				open.append(n)
	var cells: Array = []
	for c in dist:
		if c == u.cell or unit_at(c) == null:
			cells.append(c)
	return {"dist": dist, "prev": prev, "cells": cells}


func path_to(r: Dictionary, target: Vector2i) -> Array:
	var path: Array = []
	var c := target
	while r.prev.has(c):
		path.push_front(c)
		c = r.prev[c]
	return path


## Laufentfernung (ohne Einheiten) von allen Feldern zu den Quellfeldern.
func distance_map(sources: Array) -> Dictionary:
	var dist := {}
	var open: Array = []
	for s in sources:
		dist[s] = 0
		open.append(s)
	while not open.is_empty():
		var bi := 0
		for i in open.size():
			if dist[open[i]] < dist[open[bi]]:
				bi = i
		var c: Vector2i = open[bi]
		open.remove_at(bi)
		for d in DIRS:
			var n: Vector2i = c + d
			if not passable(n):
				continue
			var nc: int = dist[c] + int(terrain(n).get("bewegungskosten", 1))
			if not dist.has(n) or nc < dist[n]:
				dist[n] = nc
				open.append(n)
	return dist


func source_for(u: Unit, ab: Dictionary) -> Dictionary:
	return ab if not ab.is_empty() else u.weapon


func targets_from(u: Unit, from: Vector2i, ab: Dictionary) -> Array:
	var src := source_for(u, ab)
	var out: Array = []
	for f in foes_of(u):
		if CombatRules.in_range(src, CombatRules.distance(from, f.cell)):
			out.append(f)
	return out


## Alle Felder, die eine Einheit im nächsten Zug angreifen kann
## (Bewegung plus Reichweite von Waffe und Fähigkeiten).
func danger_zone(u: Unit) -> Dictionary:
	var sources: Array = [u.weapon]
	for ab_id in u.abilities:
		sources.append(Data.abilities.get(ab_id, {}))
	var zone := {}
	for c in compute_reach(u).cells:
		for y in height:
			for x in width:
				var t := Vector2i(x, y)
				if zone.has(t):
					continue
				var dist := CombatRules.distance(c, t)
				for src in sources:
					if CombatRules.in_range(src, dist):
						zone[t] = true
						break
	return zone


func make_forecast(att: Unit, def: Unit, ab: Dictionary) -> Dictionary:
	return CombatRules.forecast(att, terrain(att.cell), def, terrain(def.cell), ab, CombatRules.distance(att.cell, def.cell))


# ---------------------------------------------------------------- Initiative

func _ct_rules() -> Dictionary:
	return Data.rules.get("initiative", {})


func _sort_ready(list: Array, cts: Dictionary) -> void:
	list.sort_custom(func(a: Unit, b: Unit) -> bool:
		if cts[a] != cts[b]:
			return cts[a] > cts[b]
		if a.team != b.team:
			return a.team == "spieler"
		return a.uid < b.uid)


func _pick_next() -> Unit:
	var threshold := int(_ct_rules().get("schwelle", 100))
	var alive := alive_units()
	while true:
		var cts := {}
		var ready: Array = []
		for u in alive:
			cts[u] = u.ct
			if u.ct >= threshold:
				ready.append(u)
		if not ready.is_empty():
			_sort_ready(ready, cts)
			return ready[0]
		for u in alive:
			u.ct += maxi(1, u.stat("tempo"))
	return null


## Sagt die nächsten Züge voraus (unter der Annahme, dass jeder voll handelt).
func _predict_order(n: int) -> Array:
	var threshold := int(_ct_rules().get("schwelle", 100))
	var cost := int(_ct_rules().get("kosten_bewegen_und_handeln", 100))
	var alive := alive_units()
	var cts := {}
	for u in alive:
		cts[u] = u.ct
	var out: Array = []
	var guard := 0
	while out.size() < n and guard < 100000 and not alive.is_empty():
		guard += 1
		var ready: Array = alive.filter(func(u: Unit) -> bool: return cts[u] >= threshold)
		if not ready.is_empty():
			_sort_ready(ready, cts)
			out.append(ready[0])
			cts[ready[0]] -= cost
			continue
		for u in alive:
			cts[u] += maxi(1, u.stat("tempo"))
	return out


# ---------------------------------------------------------------- Ablauf

func _begin() -> void:
	hud.hide_overlay()
	hud.add_log("[color=#d9b26a]Der Kampf beginnt.[/color]")
	_next_turn.call_deferred()


func _next_turn() -> void:
	if finished or _check_end():
		return
	current = _pick_next()
	current.active = true
	moved = false
	acted = false
	start_cell = current.cell
	turns += 1
	hud.show_turn_order(_predict_order(10))
	hud.set_goal(goal_text())
	hud.show_unit(current, terrain(current.cell))
	hud.hide_forecast()
	map_view.queue_redraw()
	if current.team == "spieler" and not autoplay and not current.guest:
		_enter_move()
	else:
		hud.set_actions([], "%s ist am Zug …" % current.display_name)
		await _ai_turn(current)
		if not finished:
			_end_turn()


func _end_turn() -> void:
	var r := _ct_rules()
	var cost: int
	if moved and acted:
		cost = int(r.get("kosten_bewegen_und_handeln", 100))
	elif moved or acted:
		cost = int(r.get("kosten_nur_eins", 80))
	else:
		cost = int(r.get("kosten_nichts", 60))
	if current != null:
		current.ct -= cost
		current.active = false
	state = "idle"
	_clear_marks()
	hud.set_actions([], "")
	if turns > 400:
		_finish(false, "Der Kampf dauerte zu lange.")
		return
	_next_turn.call_deferred()


func _check_end() -> bool:
	if finished:
		return true
	var enemies := units.filter(func(u: Unit) -> bool: return u.alive and u.team == "gegner")
	var own := units.filter(func(u: Unit) -> bool: return u.team == "spieler" and not u.guest)
	# Seldanna kann wegen einer Ausbildung fehlen; dann zählt nur, ob noch jemand steht.
	var leader_fallen := own.any(func(u: Unit) -> bool: return u.is_leader and not u.alive)
	if not leader_fallen and own.any(func(u: Unit) -> bool: return u.alive):
		for u in units:
			if u.guest and not u.alive:
				_finish(false, "%s ist gefallen." % u.display_name)
				return true
		if enemies.is_empty():
			_finish(true, "Alle Gegner sind besiegt.")
			return true
		if victory_type() == "anfuehrer" and not enemies.any(func(u: Unit) -> bool: return u.is_boss):
			_finish(true, "Der Anführer ist besiegt. Die übrigen Gegner fliehen.")
			return true
		if victory_type() == "ueberleben" and turns_left() <= 0:
			_finish(true, "Ihr habt durchgehalten. Die Angreifer ziehen sich zurück.")
			return true
	if leader_fallen:
		_finish(false, "Seldanna Blutblüte ist gefallen.")
		return true
	if not own.any(func(u: Unit) -> bool: return u.alive):
		_finish(false, "Alle Gefährten sind gefallen.")
		return true
	return false


## Siegbedingung der Karte (sieg.art): alle, anfuehrer oder ueberleben. Gäste mit
## "schutz": true müssen außerdem immer am Leben bleiben.
func victory_type() -> String:
	return str(map_def.get("sieg", {}).get("art", "alle"))


func turns_left() -> int:
	return int(map_def.get("sieg", {}).get("zuege", 0)) - turns


## Kurzer Stand der Siegbedingung für die Anzeige im Kampf.
func goal_text() -> String:
	var foes := units.filter(func(u: Unit) -> bool: return u.alive and u.team == "gegner").size()
	var t := "Besiegt alle Gegner (noch %d)" % foes
	match victory_type():
		"anfuehrer":
			for u in units:
				if u.is_boss and u.alive:
					t = "Besiegt den Anführer: %s" % u.display_name
		"ueberleben":
			t = "Haltet durch: noch %d Züge" % (turns_left() + 1)
	for u in units:
		if u.guest:
			t += " · Beschützt: %s (%d/%d LP)" % [u.short_name, u.hp, u.max_hp]
	return t


func _finish(victory: bool, reason: String) -> void:
	finished = true
	state = "idle"
	_clear_marks()
	hud.set_actions([], "")
	var lost := "keine" if fallen.is_empty() else ", ".join(fallen)
	var t := "%s\n\nZüge: %d\nGefallene Gefährten: %s" % [reason, turns, lost]
	if not level_ups.is_empty():
		t += "\nAufstiege: %s" % ", ".join(level_ups)
	if victory and campaign:
		t += "\n[color=#d9b26a]Beute: %s[/color]" % _spoils_text()
	if autoplay:
		if campaign and victory:
			Game.finish_battle(units, str(map_def.get("sieg_flag", "")))
			Game.add_spoils(spoils_money, spoils_items)
			Game.drink(blood_gained)
			print("BEUTE: %s | Geld jetzt %s | Inventar: %s" % [_spoils_text(), Items.format_money(Game.geld), Game.inventar])
			print("LAGER: %s" % [Game.lager])
			var info: Array = Game.roster.map(func(d: Dictionary) -> String: return "%s St.%d EXP %d" % [d.vorlage, int(d.stufe), int(d.exp)])
			print("GRUPPE: %s | Flags: %s | Gefallen: %s" % [", ".join(info), Game.flags.keys(), Game.fallen])
		for u in units:
			if u.guest:
				print("SCHÜTZLING: %s %d/%d LP" % [u.display_name, u.hp, u.max_hp])
		print("ERGEBNIS: %s | Züge %d | Gefallen: %s | Aufstiege: %s" % ["SIEG" if victory else "NIEDERLAGE", turns, lost, ", ".join(level_ups)])
		get_tree().quit()
		return
	if campaign:
		if victory:
			Game.finish_battle(units, str(map_def.get("sieg_flag", "")))
			Game.add_spoils(spoils_money, spoils_items)
			Game.drink(blood_gained)
			if not fallen.is_empty():
				t += "\n\n[color=#e0485a]Die Gefallenen kehren nicht zurück.[/color] Ihre Ausrüstung liegt jetzt im Lager."
			hud.show_end(true, t, [["Weiter", func() -> void: Game.return_to_overworld()]])
		else:
			hud.show_end(false, t, [["Automatischen Spielstand laden", _load_auto], ["Hauptmenü", _to_menu]])
	else:
		hud.show_end(victory, t, [["Nochmal kämpfen", func() -> void: get_tree().reload_current_scene()]])


func _spoils_text() -> String:
	var parts: Array = []
	if spoils_money > 0:
		parts.append(Items.format_money(spoils_money))
	var counts := {}
	for id in spoils_items:
		counts[id] = int(counts.get(id, 0)) + 1
	for id in counts:
		parts.append(("%s ×%d" % [Items.name_of(id), counts[id]]) if int(counts[id]) > 1 else Items.name_of(id))
	return "nichts" if parts.is_empty() else ", ".join(parts)


func _load_auto() -> void:
	if Game.load_game("auto"):
		Game.return_to_overworld()


func _to_menu() -> void:
	Game.to_main_menu()


# ---------------------------------------------------------------- Spielerzug

func _player_actions() -> Array:
	var acts: Array = []
	acts.append({"id": "move", "label": "Bewegen", "enabled": not moved})
	var wname := str(current.weapon.get("name", "Waffe"))
	if current.weapon_broken():
		wname += " – %s stumpf" % Items.name_of(current.weapon_id)
	elif current.durability > 0:
		wname += " %d/%d" % [current.durability, Items.max_durability(current.weapon_id)]
	acts.append({"id": "attack", "label": "Angriff (%s)" % wname, "enabled": not acted and not targets_from(current, current.cell, {}).is_empty()})
	for ab_id in current.abilities:
		var ab: Dictionary = Data.abilities.get(ab_id, {}).duplicate()
		ab["id"] = ab_id
		var cost := int(ab.get("lp_kosten", 0))
		var label := str(ab.get("name", ab_id))
		if cost > 0:
			label += " (−%d LP)" % cost
		var ok: bool = not acted and current.hp > cost and not targets_from(current, current.cell, ab).is_empty()
		acts.append({"id": "ability:" + ab_id, "label": label, "enabled": ok, "tooltip": str(ab.get("beschreibung", ""))})
	if campaign:
		for e in Game.inventar:
			if Items.typ(str(e.id)) != "verbrauch":
				continue
			var heal := int(Items.get_def(str(e.id)).get("heilung", 0))
			acts.append({"id": "item:" + str(e.id), "label": "%s ×%d (+%d LP)" % [Items.name_of(str(e.id)), int(e.get("anzahl", 1)), heal], "enabled": not acted and current.hp < current.max_hp, "tooltip": str(Items.get_def(str(e.id)).get("beschreibung", ""))})
	if moved and not acted:
		acts.append({"id": "undo", "label": "Bewegung zurücknehmen", "enabled": true})
	acts.append({"id": "wait", "label": "Zug beenden", "enabled": true})
	return acts


func _refresh_actions(hint_text: String) -> void:
	hud.set_actions(_player_actions(), hint_text)


func _clear_marks() -> void:
	highlights.clear()
	danger.clear()
	danger_unit = null
	preview_path.clear()
	target_cells.clear()
	map_view.queue_redraw()


func _enter_move() -> void:
	state = "move"
	_clear_marks()
	reach = compute_reach(current)
	for c in reach.cells:
		if c != current.cell:
			highlights[c] = C_MOVE
	_refresh_actions("[%s] Klicke auf ein blaues Feld, um dich zu bewegen – oder wähle eine Aktion." % current.display_name)


func _enter_menu() -> void:
	state = "menu"
	_clear_marks()
	_refresh_actions("[%s] Greife an, setze eine Fähigkeit ein oder beende den Zug." % current.display_name)


func _enter_target(ab: Dictionary) -> void:
	state = "target"
	ability = ab
	_clear_marks()
	var src := source_for(current, ab)
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			if CombatRules.in_range(src, CombatRules.distance(current.cell, c)):
				highlights[c] = C_RANGE
	for f in targets_from(current, current.cell, ab):
		highlights[f.cell] = C_TARGET
		target_cells.append(f.cell)
	_refresh_actions("[%s] Wähle ein rot markiertes Ziel. Rechtsklick: zurück." % current.display_name)
	_on_hover()


func _on_action(id: String) -> void:
	if busy or finished or current == null or current.team != "spieler" or autoplay:
		return
	if id == "move" and not moved:
		_enter_move()
	elif id == "attack" and not acted:
		_enter_target({})
	elif id.begins_with("ability:") and not acted:
		var ab_id := id.substr(8)
		var ab: Dictionary = Data.abilities.get(ab_id, {}).duplicate()
		ab["id"] = ab_id
		_enter_target(ab)
	elif id.begins_with("item:") and not acted:
		_use_item(current, id.substr(5))
	elif id == "undo" and moved and not acted:
		current.cell = start_cell
		current.position = cell_pos(start_cell)
		moved = false
		_enter_move()
	elif id == "wait":
		_end_turn()


## Verbraucht einen Gegenstand aus dem gemeinsamen Inventar (z. B. einen Heiltrank).
func _use_item(u: Unit, item_id: String) -> void:
	var heal := int(Items.get_def(item_id).get("heilung", 0))
	if heal <= 0 or not Game.use_item(item_id):
		return
	var before := u.hp
	u.hp = mini(u.max_hp, u.hp + heal)
	u.queue_redraw()
	_float(u, "+%d LP" % (u.hp - before), Color("7fbf4d"))
	hud.add_log("%s benutzt %s und heilt %d LP." % [_name(u), Items.name_of(item_id), u.hp - before])
	hud.show_unit(u, terrain(u.cell))
	acted = true
	_clear_marks()
	_after_step()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var c := cell_at(map_view.get_local_mouse_position())
		if c != hover_cell:
			hover_cell = c
			_on_hover()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			hover_cell = cell_at(map_view.get_local_mouse_position())
			_on_hover()
			_on_click(hover_cell)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_on_cancel()
	elif event.is_action_pressed("ui_cancel"):
		_on_cancel()


func _on_hover() -> void:
	if hud == null:
		return
	var u: Unit = unit_at(hover_cell) if in_bounds(hover_cell) else null
	if u != null:
		hud.show_unit(u, terrain(u.cell))
	elif current != null:
		hud.show_unit(current, terrain(current.cell))
	preview_path.clear()
	_update_danger(u)
	if state == "target" and u != null and u.team != current.team and target_cells.has(u.cell):
		hud.show_forecast(current, u, make_forecast(current, u, ability), ability)
	else:
		hud.hide_forecast()
	if state == "move" and reach.has("cells") and reach.cells.has(hover_cell):
		preview_path = path_to(reach, hover_cell)
	map_view.queue_redraw()


func _update_danger(u: Unit) -> void:
	var show: bool = u != null and u.team == "gegner" and state != "target"
	if not show:
		danger.clear()
		danger_unit = null
		return
	if u != danger_unit:
		danger = danger_zone(u)
		danger_unit = u


func _on_click(c: Vector2i) -> void:
	if busy or finished or current == null or current.team != "spieler" or autoplay:
		return
	if state == "move" and reach.cells.has(c) and c != current.cell:
		_clear_marks()
		await _move_unit(current, path_to(reach, c))
		moved = true
		_after_step()
	elif state == "target" and target_cells.has(c):
		var target := unit_at(c)
		_clear_marks()
		hud.hide_forecast()
		await _perform_attack(current, target, ability)
		acted = true
		_after_step()


func _on_cancel() -> void:
	if busy or current == null or current.team != "spieler":
		return
	if state == "target":
		if moved:
			_enter_menu()
		else:
			_enter_move()
		hud.hide_forecast()


func _after_step() -> void:
	if finished or _check_end():
		return
	if moved and acted:
		_end_turn()
	elif acted:
		_enter_move()
		hud.set_actions(_player_actions(), "[%s] Du kannst dich noch bewegen – oder den Zug beenden." % current.display_name)
	else:
		_enter_menu()


# ---------------------------------------------------------------- KI-Zug

func _ai_turn(u: Unit) -> void:
	await _wait(0.35)
	if u.ai_mode == "passiv":
		return
	var p := EnemyAI.plan(self, u)
	if p.cell != u.cell:
		await _move_unit(u, path_to(p.reach, p.cell))
		moved = true
	if p.target != null and p.target.alive:
		await _wait(0.2)
		await _perform_attack(u, p.target, p.ability)
		acted = true
	await _wait(0.3)


# ---------------------------------------------------------------- Aktionen

func _wait(t: float) -> void:
	if fast:
		return
	await get_tree().create_timer(t).timeout


func _move_unit(u: Unit, path: Array) -> void:
	if path.is_empty():
		return
	busy = true
	u.cell = path[-1]
	if fast:
		u.position = cell_pos(u.cell)
	else:
		var tw := create_tween()
		for c in path:
			tw.tween_property(u, "position", cell_pos(c), 0.09)
		await tw.finished
	busy = false
	hud.show_unit(u, terrain(u.cell))


func _perform_attack(att: Unit, def: Unit, ab: Dictionary) -> void:
	busy = true
	var f := make_forecast(att, def, ab)
	var line: String
	if not ab.is_empty():
		var cost := int(ab.get("lp_kosten", 0))
		line = "%s setzt [color=#e0485a]%s[/color] gegen %s ein" % [_name(att), ab.get("name", ""), _name(def)]
		if cost > 0:
			att.hp = maxi(1, att.hp - cost)
			att.queue_redraw()
			_float(att, "−%d LP" % cost, Color("e0485a"))
			line += " (−%d LP)" % cost
			await _wait(0.4)
	else:
		line = "%s greift %s an" % [_name(att), _name(def)]
	var r1: Dictionary = await _strikes(att, def, f.atk)
	line += ": " + ", ".join(r1.texts)
	var worn: Array = []
	if ab.is_empty() and att.team == "spieler":
		if r1.hit:
			_practice(att)
		if att.wear_weapon():
			worn.append(att)
	var r2 := {"texts": [], "damage": 0, "killed": false}
	if def.alive and att.alive and f.def.get("can_counter", false):
		r2 = await _strikes(def, att, f.def)
		line += " · Gegenangriff: " + ", ".join(r2.texts)
		if def.team == "spieler":
			if r2.hit:
				_practice(def)
			if def.wear_weapon():
				worn.append(def)
	hud.add_log(line + ".")
	for u in worn:
		hud.add_log("[color=#ff9a3c]%s ist stumpf geworden – %s kämpft jetzt mit bloßen Fäusten.[/color]" % [Items.name_of(u.weapon_id), u.display_name])
		_float(u, "Waffe stumpf!", Color("ff9a3c"))
	for u in [def, att]:
		if not u.alive:
			if u.team == "spieler" and not u.guest:
				hud.add_log("[color=#e0485a]%s ist gefallen – für immer.[/color]" % u.display_name)
			else:
				hud.add_log("%s ist besiegt." % _name(u))
	# Erfahrung für beteiligte Spielereinheiten
	if att.team == "spieler" and att.alive:
		await _grant_exp(att, Progression.exp_for(att, def, int(r1.damage) > 0, bool(r1.killed)))
	if def.team == "spieler" and def.alive:
		await _grant_exp(def, Progression.exp_for(def, att, int(r2.damage) > 0, bool(r2.killed)))
	busy = false


func _grant_exp(u: Unit, amount: int) -> void:
	if u.guest or u.level >= Progression.max_level():
		return
	u.exp_points += amount
	_float(u, "+%d EXP" % amount, Color("9fd0ff"))
	await _wait(0.5)
	while u.exp_points >= Progression.exp_needed() and u.level < Progression.max_level():
		u.exp_points -= Progression.exp_needed()
		var before := {}
		for k in Progression.GROWTH_KEYS:
			before[k] = u.max_hp if k == "lp" else u.stat(k)
		var gains := Progression.roll_level_up(u, rng)
		level_ups.append("%s: Stufe %d" % [u.display_name, u.level])
		var up: Array = []
		for k in gains:
			up.append("%s +1" % Data.display_name(k))
		hud.add_log("[color=#d9b26a]%s erreicht Stufe %d![/color] %s" % [u.display_name, u.level, ", ".join(up) if not up.is_empty() else "Keine Werte gestiegen."])
		if not fast:
			hud.show_level_up(u, before, gains)
			await _wait(2.8)
			hud.hide_level_up()
	if u.level >= Progression.max_level():
		u.exp_points = 0
	hud.show_unit(u, terrain(u.cell))


## Führt die Schläge eines Angriffs aus und gibt die Ergebnisse als Text zurück.
func _strikes(a: Unit, d: Unit, s: Dictionary) -> Dictionary:
	var results := {"texts": [], "damage": 0, "killed": false, "hit": false}
	for i in int(s.hits):
		if not (a.alive and d.alive):
			return results
		await _lunge(a, d)
		if rng.randi_range(1, 100) <= int(s.hit):
			results.hit = true
			var dmg := int(s.damage)
			var crit := rng.randi_range(1, 100) <= int(s.crit)
			if crit:
				dmg = int(dmg * float(Data.rules.get("kritisch_multiplikator", 2.0)))
			d.hp = maxi(0, d.hp - dmg)
			d.queue_redraw()
			_float(d, ("Kritisch! −%d" if crit else "−%d") % dmg, Color("ffd34d") if crit else Color.WHITE)
			results.texts.append(("[color=#ffd34d]kritisch %d[/color]" if crit else "%d Schaden") % dmg)
			results.damage += dmg
			if float(s.get("drain", 0.0)) > 0.0 and dmg > 0:
				var heal := maxi(1, int(dmg * float(s.drain)))
				a.hp = mini(a.max_hp, a.hp + heal)
				a.queue_redraw()
				_float(a, "+%d" % heal, Color("7fbf4d"))
				if a.is_leader and a.team == "spieler":
					blood_gained += float(Data.rules.get("blutdurst", {}).get("pro_biss_im_kampf", 20))
			if d.hp <= 0:
				await _wait(0.3)
				_kill(d)
				results.killed = true
				return results
		else:
			_float(d, "Verfehlt", Color("a89a8a"))
			results.texts.append("verfehlt")
		await _wait(0.4)
	return results


func _lunge(a: Unit, d: Unit) -> void:
	if fast:
		return
	var home := cell_pos(a.cell)
	var toward := home.lerp(cell_pos(d.cell), 0.3)
	var tw := create_tween()
	tw.tween_property(a, "position", toward, 0.08)
	tw.tween_property(a, "position", home, 0.12)
	await tw.finished


func _kill(u: Unit) -> void:
	u.alive = false
	u.active = false
	if u.guest:
		pass
	elif u.team == "spieler":
		fallen.append(u.display_name)
	else:
		_roll_loot(u)
	if fast:
		u.visible = false
	else:
		var tw := create_tween()
		tw.tween_property(u, "modulate:a", 0.0, 0.5)
		tw.tween_callback(func() -> void: u.visible = false)


## Jeder Angriff, der trifft, übt die Waffenart (ein Punkt, auch bei mehreren Schlägen); meldet einen neuen Waffenrang.
func _practice(u: Unit) -> void:
	var art := Data.display_name(str(u.weapon.get("klasse", "")))
	var rank := u.train_weapon()
	if rank != "":
		level_ups.append("%s: %s Rang %s" % [u.display_name, art, rank])
		hud.add_log("[color=#d9b26a]%s erreicht den Waffenrang %s mit: %s[/color]" % [u.display_name, rank, art])
		_float(u, "%s Rang %s!" % [art, rank], Color("d9b26a"))


## Würfelt Geld und Beute eines besiegten Gegners aus (units.json: geld, beute).
func _roll_loot(u: Unit) -> void:
	var tpl: Dictionary = Data.unit_templates.get(u.template_id, {})
	var g: Array = tpl.get("geld", [0, 0])
	var money := rng.randi_range(int(g[0]), int(g[1])) if g.size() >= 2 else 0
	spoils_money += money
	var got: Array = []
	for b in tpl.get("beute", []):
		if rng.randi_range(1, 100) <= int(b.get("chance", 0)) and Items.exists(str(b.id)):
			spoils_items.append(str(b.id))
			got.append(Items.name_of(str(b.id)))
	if money > 0 or not got.is_empty():
		var parts: Array = [Items.format_money(money)] if money > 0 else []
		hud.add_log("[color=#d9b26a]Beute: %s[/color]" % ", ".join(parts + got))


func _name(u: Unit) -> String:
	var col := "6fa8dc" if u.team == "spieler" else "d0453a"
	return "[color=#%s]%s[/color]" % [col, u.display_name]


func _float(u: Unit, text: String, color: Color) -> void:
	if fast:
		return
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	l.position = u.position + Vector2(-30, -92)
	fx.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 30.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)
