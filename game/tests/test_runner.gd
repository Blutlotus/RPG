extends Node
## Automatische Tests der Kampfregeln.
## Start: godot --headless --path game res://tests/tests.tscn

var failures := 0
var checks := 0


func _ready() -> void:
	_test_data()
	_test_triangle()
	_test_damage()
	_test_terrain_and_range()
	_test_abilities()
	_test_map()
	_test_progression()
	_test_save_load()
	_test_items()
	_test_migration_v3()
	_test_world_data()
	_test_locations()
	print("TESTS: %d Prüfungen, %d Fehler" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("FEHLER: " + what)


func eq(actual: Variant, expected: Variant, what: String) -> void:
	check(actual == expected, "%s – erwartet %s, erhalten %s" % [what, expected, actual])


func make(tpl_id: String, team: String = "spieler") -> Unit:
	var u := Unit.new()
	u.setup(0, tpl_id, Data.unit_templates[tpl_id], team)
	return u


func _test_data() -> void:
	check(Data.weapons.has("doppelklingen"), "Waffen geladen")
	check(Data.unit_templates.has("seldanna"), "Einheiten geladen")
	check(Data.abilities.has("blutdorn"), "Fähigkeiten geladen")
	for id in Data.unit_templates:
		if id.begins_with("_"):
			continue
		var w := str(Data.unit_templates[id].get("waffe", ""))
		check(Data.weapons.has(w), "Waffe '%s' von '%s' existiert" % [w, id])
		for ab in Data.unit_templates[id].get("faehigkeiten", []):
			check(Data.abilities.has(ab), "Fähigkeit '%s' existiert" % ab)


func _test_triangle() -> void:
	eq(CombatRules.triangle("schwert", "axt"), 1, "Schwert schlägt Axt")
	eq(CombatRules.triangle("axt", "schwert"), -1, "Axt verliert gegen Schwert")
	eq(CombatRules.triangle("speer", "schwert"), 1, "Speer schlägt Schwert")
	eq(CombatRules.triangle("bogen", "axt"), 0, "Bogen ist neutral")


func _test_damage() -> void:
	var s := make("seldanna")
	var k := make("goblin_krieger", "gegner")
	var grass := Data.terrain(".")
	# Seldanna (Schwertklasse) gegen Speer: Nachteil.
	# (8 + 4 - 1) * 1.1 (Hieb gegen Leder) = 12, minus Verteidigung 4 = 8
	var a := CombatRules.strike(s, k, grass)
	eq(a.damage, 8, "Seldanna gegen Goblin-Krieger: Schaden")
	eq(a.hits, 2, "Doppelklingen schlagen zweimal")
	eq(a.triangle, -1, "Seldanna im Waffennachteil gegen Speer")
	# 85 + (11*2 + 6/2) - 15 - (7*2 + 2) = 79
	eq(a.hit, 79, "Seldanna gegen Goblin-Krieger: Treffer")
	# 10 + 11/2 - Glück 2 = 13
	eq(a.crit, 13, "Seldanna gegen Goblin-Krieger: Krit")
	# Goblin-Krieger: (6 + 5 + 1) * 1.1 = 13, minus 5 = 8; Treffer 75 + (10 + 1) + 15 - (20 + 6) = 75
	var d := CombatRules.strike(k, s, grass)
	eq(d.damage, 8, "Goblin-Krieger gegen Seldanna: Schaden")
	eq(d.hit, 75, "Goblin-Krieger gegen Seldanna: Treffer")
	# Wucht ist effektiv gegen Platte: (10 + 8) * 1.25 = 22, minus 8 = 14
	var h := make("goblin_haeuptling", "gegner")
	var ax := make("axtkaempfer")
	eq(CombatRules.strike(h, ax, grass).damage, 14, "Stachelkeule gegen Plattenrüstung")
	# Hieb ist schwach gegen Platte: (8 + 7 + 0) * 0.7 = 10, minus 8 = 2
	var sch := make("goblin_schlaeger", "gegner")
	eq(CombatRules.strike(sch, ax, grass).damage, 2, "Schartige Axt gegen Plattenrüstung")


func _test_terrain_and_range() -> void:
	var s := make("seldanna")
	var k := make("goblin_krieger", "gegner")
	var forest := Data.terrain("f")
	var a := CombatRules.strike(s, k, forest)
	eq(a.damage, 7, "Wald gibt +1 Verteidigung")
	eq(a.hit, 59, "Wald gibt +20 Ausweichen")
	var bow := make("bogenschuetzin")
	var fc := CombatRules.forecast(k, Data.terrain("."), bow, Data.terrain("."), {}, 1)
	check(not fc.def.can_counter, "Bogen kann im Nahkampf nicht zurückschlagen")
	var fc2 := CombatRules.forecast(bow, Data.terrain("."), k, Data.terrain("."), {}, 2)
	check(not fc2.def.can_counter, "Speer kann auf Distanz 2 nicht zurückschlagen")
	var fc3 := CombatRules.forecast(s, Data.terrain("."), k, Data.terrain("."), {}, 1)
	check(fc3.def.can_counter, "Nahkampf-Gegenangriff möglich")


func _test_abilities() -> void:
	var s := make("seldanna")
	var k := make("goblin_krieger", "gegner")
	var dorn: Dictionary = Data.abilities["blutdorn"]
	var a := CombatRules.strike(s, k, Data.terrain("."), dorn)
	eq(a.damage, 14, "Blutdorn: Magie 7 + Macht 7 - Resistenz 0")
	check(a.magic, "Blutdorn ist Magie")
	var ader: Dictionary = Data.abilities["aderlass"]
	var b := CombatRules.strike(s, k, Data.terrain("."), ader)
	eq(b.drain, 0.5, "Aderlass heilt die Hälfte")


func _test_map() -> void:
	var m := Data.load_json("res://data/maps/hinterhalt.json")
	var rows: Array = m.karte
	var w := str(rows[0]).length()
	for r in rows:
		eq(str(r).length(), w, "Alle Kartenzeilen gleich lang")
		for ch in str(r):
			check(Data.rules.gelaende.has(ch), "Geländezeichen '%s' bekannt" % ch)
	var used := {}
	for e in m.einheiten:
		var c := Vector2i(int(e.pos[0]), int(e.pos[1]))
		check(not used.has(c), "Startfeld %s nur einmal belegt" % c)
		used[c] = true
		var ch := str(rows[c.y])[c.x]
		check(bool(Data.terrain(ch).get("begehbar", false)), "Startfeld %s ist begehbar" % c)
		check(Data.unit_templates.has(e.vorlage), "Vorlage '%s' existiert" % e.vorlage)


func _test_progression() -> void:
	var s := make("seldanna")
	var k := make("goblin_krieger", "gegner")
	var h := make("goblin_haeuptling", "gegner")
	eq(s.level, 1, "Seldanna startet auf Stufe 1")
	eq(k.level, 2, "Goblin-Krieger ist Stufe 2")
	eq(Progression.exp_for(s, k, true, false), 11, "EXP für Schaden gegen höhere Stufe")
	eq(Progression.exp_for(s, k, true, true), 33, "EXP für Besiegen")
	eq(Progression.exp_for(s, k, false, false), 1, "EXP ohne Schaden")
	eq(Progression.exp_for(s, h, true, true), 82, "EXP für Boss (30 + 4*3 + 40)")
	check(s.growth.size() == 8, "Seldanna hat 8 Wachstumsraten")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	# Wachstum 100 %: alles steigt
	var a := make("speertraeger")
	for key in Progression.GROWTH_KEYS:
		a.growth[key] = 100
	var hp_before := a.max_hp
	var str_before := a.stat("staerke")
	var gains := Progression.roll_level_up(a, rng)
	eq(gains.size(), 8, "Bei 100 % steigen alle Werte")
	eq(a.level, 2, "Stufe steigt")
	eq(a.max_hp, hp_before + 1, "LP steigen um 1")
	eq(a.hp, a.max_hp, "Aktuelle LP steigen mit")
	eq(a.stat("staerke"), str_before + 1, "Stärke steigt um 1")
	# Wachstum 0 %: nichts steigt
	var b := make("axtkaempfer")
	for key in Progression.GROWTH_KEYS:
		b.growth[key] = 0
	eq(Progression.roll_level_up(b, rng).size(), 0, "Bei 0 % steigt nichts")
	eq(b.level, 2, "Stufe steigt trotzdem")
	# Statistik: Seldannas Tempo (65 %) steigt über viele Würfe etwa in 65 % der Fälle
	var hits := 0
	for i in 2000:
		var t := make("seldanna")
		if Progression.roll_level_up(t, rng).has("tempo"):
			hits += 1
		t.free()
	check(hits > 1200 and hits < 1400, "Tempo-Wachstum etwa 65 %% (%d von 2000)" % hits)


func _test_save_load() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	eq(Game.roster.size(), 4, "Neues Spiel: vier Gruppenmitglieder")
	eq(str(Game.roster[0].vorlage), "seldanna", "Seldanna führt die Gruppe an")
	# Kampfergebnis übernehmen: Seldanna steigt auf, der Speerträger fällt
	var s := make("seldanna")
	s.apply_saved(Game.roster[0])
	Progression.apply_gains(s, {"tempo": 1})
	s.exp_points = 42
	var sp := make("speertraeger")
	sp.apply_saved(Game.roster[1])
	sp.alive = false
	Game.finish_battle([s, sp], "test_sieg")
	eq(Game.roster.size(), 3, "Gefallener Gefährte verlässt die Gruppe")
	eq(int(Game.roster[0].stufe), 2, "Stufe wird übernommen")
	eq(int(Game.roster[0].exp), 42, "EXP werden übernommen")
	eq(int(Game.roster[0].werte.tempo), 11, "Gestiegene Werte werden übernommen")
	check(Game.fallen.has("Speerträger"), "Gefallene werden vermerkt")
	check(Game.has_flag("test_sieg"), "Sieg-Flag wird gesetzt")
	check(Game.check("test_sieg") and Game.check("!gibt_es_nicht"), "Bedingungen mit und ohne !")
	# Speichern und wieder laden
	Game.position = Vector2(12.5, 7.25)
	Game.play_time = 99.0
	check(Game.save_game("test"), "Speichern klappt")
	Game.new_game()
	check(Game.load_game("test"), "Laden klappt")
	eq(Game.roster.size(), 3, "Gruppe nach dem Laden")
	eq(int(Game.roster[0].stufe), 2, "Stufe nach dem Laden")
	eq(Game.position, Vector2(12.5, 7.25), "Position nach dem Laden")
	check(Game.has_flag("test_sieg"), "Flags nach dem Laden")
	check(Game.fallen.has("Speerträger"), "Gefallene nach dem Laden")
	var u := make("seldanna")
	u.apply_saved(Game.roster[0])
	eq(u.stat("tempo"), 11, "Gespeicherte Werte gelten für die Einheit")
	eq(u.hp, u.max_hp, "Lebenspunkte sind nach dem Kampf wieder voll")
	Game.delete_slot("test")
	check(Game.read_slot("test").is_empty(), "Spielstand löschen")
	Game.from_dict(saved_state)
	Game.active = false


func _test_items() -> void:
	# Geld: 10 Bronze = 1 Silber, 100 Silber = 1 Gold
	eq(Items.format_money(0), "0 B", "Geld: nichts")
	eq(Items.format_money(7), "7 B", "Geld: Bronze")
	eq(Items.format_money(10), "1 S", "Geld: 10 Bronze = 1 Silber")
	eq(Items.format_money(1000), "1 G", "Geld: 100 Silber = 1 Gold")
	eq(Items.format_money(1234), "1 G 23 S 4 B", "Geld: gemischt")
	# Daten vollständig
	for id in Data.weapons:
		if not id.begins_with("_"):
			check(int(Data.weapons[id].get("preis", 0)) > 0 and int(Data.weapons[id].get("haltbarkeit", 0)) > 0, "Waffe '%s' hat Preis und Haltbarkeit" % id)
	for id in Data.items:
		if not id.begins_with("_"):
			check(Data.items[id].get("typ", "") in ["ruestung", "schmuck", "verbrauch", "beute"], "Gegenstand '%s' hat einen gültigen Typ" % id)
			check(not Data.weapons.has(id), "Gegenstand '%s' heißt nicht wie eine Waffe" % id)
	for id in Data.unit_templates:
		if id.begins_with("_"):
			continue
		var tpl: Dictionary = Data.unit_templates[id]
		check(Items.typ(str(tpl.get("ruestung", ""))) == "ruestung", "Rüstung von '%s' existiert" % id)
		for b in tpl.get("beute", []):
			check(Items.exists(str(b.id)), "Beute '%s' von '%s' existiert" % [b.id, id])
		if tpl.has("waffenarten"):
			check(Items.can_wield(id, str(tpl.waffe)), "'%s' kann die eigene Startwaffe führen" % id)
	for tid in Data.traders:
		if tid.begins_with("_"):
			continue
		for w in Data.traders[tid].get("waren", []):
			check(Items.exists(str(w)) and Items.price(str(w)) > 0, "Händler '%s': Ware '%s' existiert mit Preis" % [tid, w])
	# Boni der Ausrüstung
	var s := make("seldanna")
	var base := s.stat("verteidigung")
	s.armor_id = "beschlagenes_leder"
	s.trinket_id = "glueckstaler"
	s.refresh_gear()
	eq(s.stat("verteidigung"), base + 1, "Rüstung erhöht die Verteidigung")
	eq(s.stat("glueck"), s.base_stat("glueck") + 2, "Schmuck erhöht das Glück")
	eq(s.armor, "leder", "Rüstungsklasse kommt aus der Rüstung")
	eq(int(s.to_saved().werte.verteidigung), base, "Gespeichert werden die Grundwerte ohne Boni")
	Progression.apply_gains(s, {"verteidigung": 1})
	eq(s.base_stat("verteidigung"), base + 1, "Stufenaufstieg erhöht den Grundwert, nicht den Bonus")
	# Haltbarkeit
	eq(s.durability, Items.max_durability("doppelklingen"), "Neue Waffe hat volle Haltbarkeit")
	s.durability = 2
	check(not s.wear_weapon(), "Waffe nutzt sich ab")
	eq(s.durability, 1, "Haltbarkeit sinkt um 1")
	check(s.wear_weapon(), "Waffe wird stumpf")
	check(s.weapon_broken(), "Stumpfe Waffe erkannt")
	eq(str(s.weapon.get("name", "")), str(Data.rules.unbewaffnet.name), "Mit stumpfer Waffe wird unbewaffnet gekämpft")
	var g := make("goblin_krieger", "gegner")
	eq(g.durability, -1, "Gegnerwaffen nutzen sich nicht ab")
	check(not g.wear_weapon() and not g.weapon_broken(), "Gegnerwaffe bleibt heil")
	# Preise
	eq(Items.repair_cost("eisenschwert", Items.max_durability("eisenschwert"), 0.4), 0, "Scharfe Waffe kostet nichts")
	check(Items.repair_cost("eisenschwert", 0, 0.4) > Items.repair_cost("eisenschwert", 20, 0.4), "Stumpfe Waffe kostet mehr")
	check(Items.sell_price("eisenschwert", 0, 0.5) < Items.sell_price("eisenschwert", 40, 0.5), "Stumpfe Waffe bringt weniger")
	# Inventar und Ausrüsten
	var saved_state := Game.to_dict()
	Game.new_game()
	eq(Game.geld, int(Data.campaign.start_geld), "Startgeld")
	eq(Game.count_item("heiltrank"), 3, "Start-Heiltränke")
	eq(str(Game.roster[0].ausruestung.waffe), "doppelklingen", "Seldanna trägt ihre Doppelklingen")
	Game.add_item("heiltrank", 2)
	eq(Game.count_item("heiltrank"), 5, "Gleiche Gegenstände werden gestapelt")
	Game.add_item("eisenschwert", 2)
	eq(Game.count_item("eisenschwert"), 2, "Waffen liegen einzeln im Inventar")
	check(Game.use_item("heiltrank"), "Heiltrank verbrauchen")
	eq(Game.count_item("heiltrank"), 4, "Ein Heiltrank weniger")
	Game.add_item("beschlagenes_leder")
	check(Game.equip(0, Game.item_index("beschlagenes_leder")), "Rüstung anlegen")
	eq(str(Game.roster[0].ausruestung.ruestung), "beschlagenes_leder", "Neue Rüstung angelegt")
	eq(Game.count_item("lederwams"), 1, "Alte Rüstung liegt im Inventar")
	check(not Game.equip(1, Game.item_index("eisenschwert")), "Speerträger kann kein Schwert führen")
	Game.roster[0].ausruestung.haltbarkeit = 7
	check(Game.equip(0, Game.item_index("eisenschwert")), "Seldanna nimmt das Eisenschwert")
	var di := Game.item_index("doppelklingen")
	check(di >= 0 and int(Game.inventar[di].haltbarkeit) == 7, "Abgelegte Waffe behält ihre Haltbarkeit")
	Game.unequip(0, "schmuck")
	Game.unequip(0, "waffe")
	eq(str(Game.roster[0].ausruestung.waffe), "", "Waffe abgelegt")
	var u := make("seldanna")
	u.apply_saved(Game.roster[0])
	check(u.weapon.get("name", "") == Data.rules.unbewaffnet.name, "Ohne Waffe wird unbewaffnet gekämpft")
	eq(u.stat("verteidigung"), u.base_stat("verteidigung") + 1, "Rüstungsbonus gilt nach dem Laden")
	# Gefallene: Ausrüstung wird geborgen
	var sp := make("speertraeger")
	sp.apply_saved(Game.roster[1])
	sp.alive = false
	Game.finish_battle([sp], "")
	eq(Game.count_item("speer"), 1, "Waffe eines Gefallenen wird geborgen")
	Game.add_spoils(25, ["goblinohr", "goblinohr"])
	eq(Game.count_item("goblinohr"), 2, "Beute landet im Inventar")
	var money := Game.geld
	check(Game.save_game("test"), "Speichern mit Inventar")
	Game.new_game()
	check(Game.load_game("test"), "Laden mit Inventar")
	eq(Game.geld, money, "Geld nach dem Laden")
	eq(Game.count_item("goblinohr"), 2, "Inventar nach dem Laden")
	eq(Game.count_item("eisenschwert"), 2, "Waffen nach dem Laden (eines war abgelegt)")
	eq(str(Game.roster[0].ausruestung.ruestung), "beschlagenes_leder", "Ausrüstung nach dem Laden")
	check(typeof(Game.inventar[0].get("anzahl", Game.inventar[0].get("haltbarkeit"))) == TYPE_INT, "Anzahlen bleiben ganze Zahlen")
	Game.delete_slot("test")
	Game.from_dict(saved_state)
	Game.active = false


func _test_migration_v3() -> void:
	var saved_state := Game.to_dict()
	var old := {"version": 2, "ort": "berm", "position": [25, 40], "gruppe": [{"id": "seldanna", "vorlage": "seldanna", "stufe": 3, "exp": 5, "lp": 30, "werte": {"tempo": 12}}], "gefallen": [], "flags": {}}
	Game.from_dict(old)
	eq(str(Game.roster[0].ausruestung.waffe), "doppelklingen", "Alter Spielstand: Startausrüstung ergänzt")
	eq(Game.geld, int(Data.campaign.start_geld), "Alter Spielstand: Startgeld ergänzt")
	eq(Game.count_item("heiltrank"), 3, "Alter Spielstand: Startinventar ergänzt")
	Game.from_dict(saved_state)
	Game.active = false


func _test_world_data() -> void:
	var c := Data.campaign
	check(Data.location(str(c.start_ort)).has("karte"), "Startort existiert")
	for id in c.start_gruppe:
		check(Data.unit_templates.has(id), "Startgruppe: '%s' existiert" % id)
	var loc := Data.location(str(c.start_ort))
	var rows: Array = loc.karte
	var over: Dictionary = loc.get("gelaende", {})
	var walk := func(x: int, y: int) -> bool:
		var ch := str(rows[y])[x]
		var t: Dictionary = over[ch] if over.has(ch) else Data.terrain(ch)
		return bool(t.get("begehbar", false))
	check(walk.call(int(c.start_position[0]), int(c.start_position[1])), "Startposition ist begehbar")
	var used_dialogs: Array = []
	for f in loc.figuren:
		if not f.has("dialog"):
			continue
		var d: Variant = f.dialog
		if d is Array:
			for e in d:
				used_dialogs.append(str(e.id))
		else:
			used_dialogs.append(str(d))
	for t in loc.ausloeser:
		if not t.has("dialog"):
			continue
		var d: Variant = t.dialog
		if d is Array:
			for e in d:
				used_dialogs.append(str(e.id))
		else:
			used_dialogs.append(str(d))
	for id in used_dialogs:
		check(Data.dialogues.has(id), "Dialog '%s' existiert" % id)
	for id in Data.dialogues:
		if id.begins_with("_"):
			continue
		var dlg: Dictionary = Data.dialogues[id]
		check(dlg.has("start"), "Dialog '%s' hat einen Start" % id)
		for node_id in dlg:
			var node: Dictionary = dlg[node_id]
			var opts: Array = node.get("optionen", [])
			var targets: Array = []
			if node.has("weiter"):
				targets.append(node.weiter)
			for o in opts:
				if o.has("weiter"):
					targets.append(o.weiter)
				if o.has("kampf"):
					check(FileAccess.file_exists("res://data/maps/%s.json" % o.kampf), "Kampf '%s' existiert" % o.kampf)
				if o.has("handel"):
					check(Data.traders.has(str(o.handel)), "Händler '%s' existiert" % o.handel)
			for tgt in targets:
				check(dlg.has(tgt), "Dialog '%s': Knoten '%s' existiert" % [id, tgt])
	for f in loc.figuren:
		if not f.has("objekt"):
			check(walk.call(int(f.pos[0]), int(f.pos[1])), "Figur '%s' steht auf begehbarem Feld" % f.id)
	for m in ["hinterhalt", "wegelagerer"]:
		var md := Data.load_json("res://data/maps/%s.json" % m)
		check(md.has("sieg_flag"), "Kampf '%s' setzt ein Sieg-Flag" % m)
		for e in md.einheiten:
			var ch := str(md.karte[int(e.pos[1])])[int(e.pos[0])]
			check(bool(Data.terrain(ch).get("begehbar", false)), "Kampf '%s': Startfeld %s begehbar" % [m, e.pos])
			check(Data.unit_templates.has(e.vorlage), "Kampf '%s': Vorlage '%s' existiert" % [m, e.vorlage])


## Lädt jedes Overworld-Gebiet wirklich und prüft, ob alles erreichbar ist.
func _test_locations() -> void:
	var saved := Game.to_dict()
	var scene: PackedScene = load("res://scenes/overworld.tscn")
	var ids: Array = []
	for f in DirAccess.get_files_at("res://data/orte"):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	check(ids.size() >= 1, "Mindestens ein Gebiet vorhanden")
	for id in ids:
		Game.new_game()
		var loc := Data.location(id)
		Game.location = id
		var entry := Vector2.ZERO
		for other in ids:
			for t in Data.location(other).get("ausloeser", []):
				if t.has("wechsel") and str(t.wechsel.ort) == id:
					entry = Vector2(float(t.wechsel.pos[0]), float(t.wechsel.pos[1]))
		if id == str(Data.campaign.start_ort):
			var sp: Array = Data.campaign.start_position
			entry = Vector2(float(sp[0]), float(sp[1]))
		Game.position = entry
		var ow: Node = scene.instantiate()
		add_child(ow)
		var start := Vector2i(entry)
		check(ow.passable(start), "%s: Ankunftsfeld %s ist begehbar" % [id, start])
		var reach := func(c: Vector2i) -> bool:
			return c == start or not ow.astar.get_id_path(start, c).is_empty()
		for f in ow.figures:
			var d: Dictionary = f.data
			if f.moving:
				check(ow.passable(f.cell) and reach.call(f.cell), "%s: Figur '%s' steht erreichbar" % [id, d.id])
				for wp in d.get("route", []):
					var c := Vector2i(int(wp[0]), int(wp[1]))
					check(ow.passable(c) and reach.call(c), "%s: Wegpunkt %s von '%s' erreichbar" % [id, c, d.id])
			elif d.has("dialog") or d.has("spruch"):
				var near := false
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var n: Vector2i = f.cell + Vector2i(dx, dy)
						if (dx != 0 or dy != 0) and ow.passable(n) and reach.call(n):
							near = true
				check(near, "%s: '%s' ist ansprechbar" % [id, d.id])
			var dl: Variant = d.get("dialog", "")
			for e in (dl if dl is Array else ([{"id": dl}] if str(dl) != "" else [])):
				check(Data.dialogues.has(str(e.id)), "%s: Dialog '%s' existiert" % [id, e.id])
		for b in ow.buildings:
			for door in b.doors:
				if b.doors[door]:
					check(reach.call(door), "%s: Tür von '%s' erreichbar" % [id, b.def.id])
			for m in b.def.get("moebel", []):
				check(b.is_interior(Vector2i(int(m.pos[0]), int(m.pos[1]))), "%s: Möbel in '%s' steht innen" % [id, b.def.id])
		for t in loc.get("ausloeser", []):
			var a: Array = t.bereich
			check(reach.call(Vector2i(int(a[0]), int(a[1]))), "%s: Auslöser '%s' erreichbar" % [id, t.id])
			if t.has("wechsel"):
				check(ids.has(str(t.wechsel.ort)), "%s: Ziel '%s' existiert" % [id, t.wechsel.ort])
		ow.free()
	# alte Spielstände (vor der gemeinsamen Karte) werden umgezogen
	Game.from_dict({"version": 1, "ort": "berm_umland", "position": [8, 22], "gruppe": [], "flags": {}})
	eq(Game.location, "berm", "Alter Spielstand im Umland landet in Berm")
	Game.from_dict({"version": 1, "ort": "berm", "position": [24, 4], "gruppe": [], "flags": {}})
	eq(Game.position, Vector2(24, 32), "Alter Spielstand in der Stadt wird verschoben")
	Game.from_dict(saved)
