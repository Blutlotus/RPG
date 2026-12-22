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
	_test_slots()
	_test_training()
	_test_migration_v3()
	_test_migration_names()
	_test_time_and_food()
	_test_quests()
	_test_energy_and_camp()
	_test_recruits()
	_test_world_data()
	_test_event_data()
	_test_locations()
	_test_overworld_events()
	_test_victory_conditions()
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
		check(Data.weapons.has(w) or (w == "" and Data.unit_templates[id].get("ki", "") == "passiv"), "Waffe '%s' von '%s' existiert" % [w, id])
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
	# Goblin-Krieger: (6 + 5 + 1) * 1.1 = 13, minus 6 = 7; Treffer 75 + (10 + 1) + 15 - (20 + 6) = 75
	var d := CombatRules.strike(k, s, grass)
	eq(d.damage, 7, "Goblin-Krieger gegen Seldanna: Schaden")
	eq(d.hit, 75, "Goblin-Krieger gegen Seldanna: Treffer")
	# Wucht ist effektiv gegen Platte: (10 + 8) * 1.25 = 22, minus 8 (7 + Schild 1) = 14
	var h := make("goblin_haeuptling", "gegner")
	var ax := make("ernst")
	eq(CombatRules.strike(h, ax, grass).damage, 14, "Stachelkeule gegen Plattenrüstung")
	# Hieb ist schwach gegen Platte, Axt im Nachteil gegen Schwert: (8 + 7 - 1) * 0.7 = 9, minus 8 = 1
	var sch := make("goblin_schlaeger", "gegner")
	eq(CombatRules.strike(sch, ax, grass).damage, 1, "Schartige Axt gegen Plattenrüstung")


func _test_terrain_and_range() -> void:
	var s := make("seldanna")
	var k := make("goblin_krieger", "gegner")
	var forest := Data.terrain("f")
	var a := CombatRules.strike(s, k, forest)
	eq(a.damage, 7, "Wald gibt +1 Verteidigung")
	eq(a.hit, 59, "Wald gibt +20 Ausweichen")
	var bow := make("inira")
	var fc := CombatRules.forecast(k, Data.terrain("."), bow, Data.terrain("."), {}, 1)
	check(not fc.def.can_counter, "Bogen kann im Nahkampf nicht zurückschlagen")
	var fc2 := CombatRules.forecast(bow, Data.terrain("."), k, Data.terrain("."), {}, 2)
	check(not fc2.def.can_counter, "Speer kann auf Distanz 2 nicht zurückschlagen")
	var fc3 := CombatRules.forecast(s, Data.terrain("."), k, Data.terrain("."), {}, 1)
	check(fc3.def.can_counter, "Nahkampf-Gegenangriff möglich")


func _test_abilities() -> void:
	var s := make("seldanna")
	check(s.abilities.is_empty(), "Seldanna hat keine besonderen Fähigkeiten")
	eq(int(s.weapon.schlaege), 2, "Doppelklingen schlagen zweimal zu")
	s.stats["magie"] = 7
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
	var a := make("ernst")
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
	var b := make("kert")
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
	# Kampfergebnis übernehmen: Seldanna steigt auf, der Ernst fällt
	var s := make("seldanna")
	s.apply_saved(Game.roster[0])
	Progression.apply_gains(s, {"tempo": 1})
	s.exp_points = 42
	var sp := make("ernst")
	sp.apply_saved(Game.roster[1])
	sp.alive = false
	Game.finish_battle([s, sp], "test_sieg")
	eq(Game.roster.size(), 3, "Gefallener Gefährte verlässt die Gruppe")
	eq(int(Game.roster[0].stufe), 2, "Stufe wird übernommen")
	eq(int(Game.roster[0].exp), 42, "EXP werden übernommen")
	eq(int(Game.roster[0].werte.tempo), 11, "Gestiegene Werte werden übernommen")
	check(Game.fallen.has("Ernst"), "Gefallene werden vermerkt")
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
	check(Game.fallen.has("Ernst"), "Gefallene nach dem Laden")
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
			check(Data.items[id].get("typ", "") in ["schild", "hut", "oberteil", "hose", "schuhe", "ring", "halskette", "amulett", "verbrauch", "nahrung", "beute"], "Gegenstand '%s' hat einen gültigen Typ" % id)
			check(not Data.weapons.has(id), "Gegenstand '%s' heißt nicht wie eine Waffe" % id)
	for id in Data.unit_templates:
		if id.begins_with("_"):
			continue
		var tpl: Dictionary = Data.unit_templates[id]
		for slot in tpl.get("ausruestung", {}):
			check(slot in Items.slots_for(str(tpl.ausruestung[slot])), "Startausrüstung '%s' von '%s' passt" % [slot, id])
		for b in tpl.get("beute", []):
			check(Items.exists(str(b.id)), "Beute '%s' von '%s' existiert" % [b.id, id])
		if tpl.has("waffenraenge"):
			check(WeaponRanks.can_wield(WeaponRanks.from_template(tpl), str(tpl.waffe)), "'%s' kann die eigene Startwaffe führen" % id)
	for tid in Data.traders:
		if tid.begins_with("_"):
			continue
		for w in Data.traders[tid].get("waren", []):
			check(Items.exists(str(w)) and Items.price(str(w)) > 0, "Händler '%s': Ware '%s' existiert mit Preis" % [tid, w])
	# Boni der Ausrüstung
	var s := make("seldanna")
	var base := s.stat("verteidigung")
	s.gear["oberteil"] = "beschlagenes_leder"
	s.gear["amulett"] = "glueckstaler"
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
	eq(str(Game.roster[0].ausruestung.oberteil), "beschlagenes_leder", "Neue Rüstung angelegt")
	eq(Game.count_item("lederwams"), 1, "Alte Rüstung liegt im Inventar")
	Game.add_item("speer")
	check(not Game.equip(1, Game.item_index("speer")), "Ernst kann keinen Speer führen")
	Game.roster[0].ausruestung.haltbarkeit = 7
	check(Game.equip(0, Game.item_index("eisenschwert")), "Seldanna nimmt das Eisenschwert")
	var di := Game.item_index("doppelklingen")
	check(di >= 0 and int(Game.inventar[di].haltbarkeit) == 7, "Abgelegte Waffe behält ihre Haltbarkeit")
	Game.unequip(0, "amulett")
	Game.unequip(0, "waffe")
	eq(str(Game.roster[0].ausruestung.waffe), "", "Waffe abgelegt")
	var u := make("seldanna")
	u.apply_saved(Game.roster[0])
	check(u.weapon.get("name", "") == Data.rules.unbewaffnet.name, "Ohne Waffe wird unbewaffnet gekämpft")
	eq(u.stat("verteidigung"), u.base_stat("verteidigung") + 1, "Rüstungsbonus gilt nach dem Laden")
	# Gefallene: Ausrüstung wird geborgen
	var sp := make("ernst")
	sp.apply_saved(Game.roster[1])
	sp.alive = false
	Game.finish_battle([sp], "")
	eq(Game.count_item("holzschild"), 0, "Ausrüstung eines Gefallenen liegt nicht im Inventar")
	check(Game.lager.any(func(e: Dictionary) -> bool: return e.id == "eisenschwert") and Game.lager.any(func(e: Dictionary) -> bool: return e.id == "holzschild"), "Ausrüstung eines Gefallenen liegt im Lager")
	var in_store := Game.lager.size()
	Game.move_item(Game.lager, Game.inventar, 0)
	eq(Game.lager.size(), in_store - 1, "Aus dem Lager nehmen")
	Game.add_spoils(25, ["goblinohr", "goblinohr"])
	eq(Game.count_item("goblinohr"), 2, "Beute landet im Inventar")
	in_store = Game.lager.size()
	var money := Game.geld
	check(Game.save_game("test"), "Speichern mit Inventar")
	Game.new_game()
	check(Game.load_game("test"), "Laden mit Inventar")
	eq(Game.geld, money, "Geld nach dem Laden")
	eq(Game.lager.size(), in_store, "Lager nach dem Laden")
	eq(Game.count_item("goblinohr"), 2, "Inventar nach dem Laden")
	eq(Game.count_item("eisenschwert"), 3, "Waffen nach dem Laden (eines abgelegt, eines von Ernst)")
	eq(str(Game.roster[0].ausruestung.oberteil), "beschlagenes_leder", "Ausrüstung nach dem Laden")
	check(typeof(Game.inventar[0].get("anzahl", Game.inventar[0].get("haltbarkeit"))) == TYPE_INT, "Anzahlen bleiben ganze Zahlen")
	Game.delete_slot("test")
	Game.from_dict(saved_state)
	Game.active = false


func _test_slots() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	for id in ["holzschild", "eisenschwert", "doppelklingen", "jaspisring", "jaspisring", "rubinring", "stahlschwert"]:
		Game.add_item(id)
	var a: Dictionary = Game.roster[0].ausruestung
	check(not Game.equip(0, Game.item_index("holzschild")), "Kein Schild mit zweihändiger Waffe")
	check(Game.equip(0, Game.item_index("eisenschwert")), "Einhandschwert anlegen")
	check(Game.equip(0, Game.item_index("holzschild")), "Schild mit Einhandwaffe")
	check(Game.equip(0, Game.item_index("doppelklingen")), "Zurück zur Zweihandwaffe")
	eq(str(a.schild), "", "Zweihandwaffe verdrängt den Schild")
	eq(Game.count_item("holzschild"), 1, "Verdrängter Schild liegt im Inventar")
	Game.equip(0, Game.item_index("jaspisring"))
	Game.equip(0, Game.item_index("jaspisring"))
	eq([str(a.ring_1), str(a.ring_2)], ["jaspisring", "jaspisring"], "Zwei Ringe gleichzeitig")
	eq(int(Items.gear_bonus(a).resistenz), 4, "Boni beider Ringe zählen")
	Game.equip(0, Game.item_index("rubinring"), "ring_2")
	eq([str(a.ring_1), str(a.ring_2)], ["jaspisring", "rubinring"], "Bestimmten Ringplatz tauschen")
	# Waffenränge
	for pair in [[1, "E"], [30, "E"], [31, "D"], [71, "C"], [121, "B"], [181, "A"], [250, "A"], [251, "S"]]:
		eq(WeaponRanks.rank_for(pair[0]), pair[1], "Waffenrang bei %d Punkten" % pair[0])
	check(not Game.equip(0, Game.item_index("stahlschwert")), "Stahlschwert braucht Rang D")
	var u := make("seldanna")
	u.weapon_points["schwert"] = WeaponRanks.threshold("D") - 1
	eq(u.train_weapon(), "D", "Übung hebt den Waffenrang")
	eq(u.train_weapon(), "", "Rang wird nur einmal gemeldet")
	u.weapon_points["schwert"] = WeaponRanks.max_points()
	u.train_weapon()
	eq(int(u.weapon_points["schwert"]), 251, "Bei Rang S ist Schluss")
	Game.roster[0].waffenpunkte.schwert = WeaponRanks.threshold("D")
	check(Game.equip(0, Game.item_index("stahlschwert")), "Mit Rang D geht das Stahlschwert")
	Game.from_dict(saved_state)
	Game.active = false


func _test_training() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	for id in Data.teachers:
		if not id.begins_with("_"):
			check(not Data.teachers[id].waffenarten.is_empty(), "Lehrer '%s' lehrt etwas" % id)
	check(not Game.can_learn("veteran", 0, "schwert"), "Bekannte Waffenart lernt man nicht noch einmal")
	check(not Game.can_learn("veteran", 1, "bogen"), "Der Veteran lehrt kein Bogenschießen")
	check(Game.start_training("veteran", 1, "axt"), "Ernst lernt Äxte")
	check(Game.in_training(Game.roster[1]), "Ernst ist in Ausbildung")
	check(not Game.start_training("veteran", 2, "schwert"), "Ein Lehrer unterrichtet nur einmal")
	check(not Game.can_learn("jaegerin", 1, "bogen"), "Wer lernt, kann nichts Zweites anfangen")
	check(Game.save_game("test") and Game.load_game("test"), "Speichern während der Ausbildung")
	check(Game.in_training(Game.roster[1]), "Ausbildung nach dem Laden")
	Game.delete_slot("test")
	Game.finish_battle([], "")
	eq(Game.roster.size(), 4, "Wer in Ausbildung ist, bleibt nach einem Kampf in der Gruppe")
	Game.weltzeit += 73.0
	Game.check_trainings()
	check(not Game.in_training(Game.roster[1]) and Game.roster[1].waffenpunkte.has("axt"), "Ausbildung beendet")
	Game.add_item("handaxt")
	check(Game.equip(1, Game.item_index("handaxt")), "Ernst führt jetzt eine Axt")
	eq(int(Game.roster[1].waffenpunkte.axt), 1, "Neue Waffenart beginnt mit 1 Punkt")
	check(Game.check("seldanna_dabei") and str(Game.map_leader().id) == "seldanna", "Seldanna führt die Gruppe auf der Karte")
	check(Game.start_training("jaegerin", 0, "bogen"), "Seldanna lernt Bogen")
	check(Game.in_training(Game.roster[0]) and Game.check("!seldanna_dabei"), "Seldanna ist in Ausbildung")
	eq(str(Game.map_leader().id), "ernst", "Ein Gefährte läuft an ihrer Stelle auf der Karte")
	Game.flags.clear()
	check(not Game.can_learn("veteran", 2, "axt"), "Inira kann keine Äxte lernen (lernbar)")
	for i in [1, 2]:
		Game.roster[i]["ausbildung"] = {"art": "axt", "bis": Game.weltzeit + 100.0}
	check(not Game.can_learn("veteran", 3, "schwert"), "Der Letzte muss bei der Gruppe bleiben")
	Game.weltzeit += 73.0
	Game.check_trainings()
	eq(str(Game.map_leader().id), "seldanna", "Nach der Ausbildung führt Seldanna wieder")
	Game.from_dict(saved_state)
	Game.active = false


func _test_migration_v3() -> void:
	var v3_state := Game.to_dict()
	Game.from_dict({"version": 3, "ort": "berm", "position": [25, 40], "geld": 5, "inventar": [], "gruppe": [{"id": "seldanna", "vorlage": "seldanna", "stufe": 1, "exp": 0, "lp": 28, "werte": {}, "ausruestung": {"waffe": "stahlschwert", "haltbarkeit": 9.0, "ruestung": "beschlagenes_leder", "schmuck": "jaspisring"}}]})
	var g: Dictionary = Game.roster[0].ausruestung
	eq([str(g.oberteil), str(g.ring_1), str(g.waffe), int(g.haltbarkeit)], ["beschlagenes_leder", "jaspisring", "stahlschwert", 9], "Stand v3: Ausrüstung in neue Plätze übernommen")
	check(not g.has("ruestung") and not g.has("schmuck"), "Stand v3: alte Plätze entfernt")
	check(WeaponRanks.can_wield(Game.roster[0].waffenpunkte, "stahlschwert"), "Stand v3: getragene Waffe bleibt erlaubt")
	Game.from_dict(v3_state)
	var saved_state := Game.to_dict()
	# Version 7: Seldanna war noch ein Vampir mit Blutmagie
	Game.from_dict({"version": 7, "ort": "berm", "position": [25, 40], "weltzeit": 50.0, "blut": 5.0, "verdacht": 80.0, "gruppe": [{"id": "seldanna", "vorlage": "seldanna", "stufe": 2, "exp": 0, "lp": 29, "werte": {"magie": 8, "resistenz": 6, "verteidigung": 5}, "ausruestung": Items.template_equipment(Data.unit_templates.seldanna), "waffenpunkte": {"schwert": 3}}]})
	eq([int(Game.roster[0].werte.magie), int(Game.roster[0].werte.verteidigung), Game.energy_of(Game.roster[0])], [2, 6, 100.0], "Alter Spielstand: Seldanna wird zum Menschen")
	var old := {"version": 2, "ort": "berm", "position": [25, 40], "gruppe": [{"id": "seldanna", "vorlage": "seldanna", "stufe": 3, "exp": 5, "lp": 30, "werte": {"tempo": 12}}], "gefallen": [], "flags": {}}
	Game.from_dict(old)
	eq(str(Game.roster[0].ausruestung.waffe), "doppelklingen", "Alter Spielstand: Startausrüstung ergänzt")
	eq(Game.geld, int(Data.campaign.start_geld), "Alter Spielstand: Startgeld ergänzt")
	eq(Game.count_item("heiltrank"), 3, "Alter Spielstand: Startinventar ergänzt")
	Game.from_dict(saved_state)
	Game.active = false


func _test_migration_names() -> void:
	var saved_state := Game.to_dict()
	var spear := {"waffe": "stahlspeer", "haltbarkeit": 12.0, "schild": "", "oberteil": "kettenhemd"}
	Game.from_dict({"version": 5, "ort": "berm", "position": [25, 40], "gefallen": ["Axtkämpfer"], "gruppe": [
		{"id": "seldanna", "vorlage": "seldanna", "ausruestung": {"waffe": "doppelklingen", "haltbarkeit": 40.0}, "waffenpunkte": {"schwert": 5.0}},
		{"id": "speertraeger", "vorlage": "speertraeger", "stufe": 4, "ausruestung": spear, "waffenpunkte": {"speer": 40.0}, "ausbildung": {"art": "schwert", "bis": 0.0}}]})
	eq(Game.roster.map(func(d: Dictionary) -> String: return str(d.id)), ["seldanna", "ernst", "kert"], "Platzhalter werden zu Ernst und Kert")
	check(Game.fallen.is_empty(), "Gefallener Platzhalter zählt nicht für Kert")
	var e: Dictionary = Game.roster[1]
	eq([int(e.stufe), str(e.ausruestung.waffe), str(e.ausruestung.schild)], [4, "eisenschwert", "holzschild"], "Ernst behält die Stufe und trägt Schwert und Schild")
	Game.check_trainings()
	eq(int(e.waffenpunkte.schwert), 40, "Ernst behält die Waffenpunkte")
	check(Game.count_item("stahlspeer") == 1, "Der alte Speer liegt im Inventar")
	Game.from_dict(saved_state)
	Game.active = false


func _test_time_and_food() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	eq([Game.day(), Game.hour()], [1, 8], "Das Spiel beginnt an Tag 1 um 8 Uhr")
	eq(Game.duration_text(53.0), "2 Tage 5 Std.", "Dauer als Text")
	var food := Game.count_item("proviant")
	Game.advance_time(5.0)
	eq(Game.count_item("proviant"), food, "Am selben Tag wird nichts verbraucht")
	Game.advance_time(12.0)
	eq([Game.day(), Game.count_item("proviant")], [2, food - 4], "Ein neuer Tag kostet Proviant für vier")
	Game.start_training("veteran", 1, "axt")
	Game.remove_items("proviant", 99)
	Game.add_item("proviant", 3)
	Game.advance_time(24.0)
	eq([Game.count_item("proviant"), Game.hunger], [0, 0], "Wer in Ausbildung ist, isst nicht mit")
	Game.advance_time(24.0)
	eq(Game.hunger, 1, "Ohne Proviant hungert die Gruppe")
	var u := make("kert")
	var before := u.stat("staerke")
	u.penalty = Game.hunger_penalty()
	eq(u.stat("staerke"), before - 1, "Hunger schwächt im Kampf")
	eq(int(u.to_saved().werte.staerke), before, "Hunger verändert die gespeicherten Werte nicht")
	Game.advance_time(24.0 * 9)
	eq(int(Game.hunger_penalty().tempo), 3, "Der Abzug durch Hunger ist begrenzt")
	check(not Game.in_training(Game.roster[1]), "Die Ausbildung endet nach drei Tagen")
	Game.advance_time(Game.hours_until_morning(), false)
	eq([Game.hour(), Game.hunger], [7, 0], "Die Nacht in der Taverne macht satt und endet morgens")
	# Spielstand v6: Sekunden werden zu Tagen
	Game.from_dict({"version": 6, "ort": "berm", "position": [25, 40], "weltzeit": 1000.0, "flags": {"auftrag_wegelagerer": true}, "gruppe": [{"id": "ernst", "vorlage": "ernst", "ausruestung": {"waffe": ""}, "waffenpunkte": {"schwert": 1.0}, "ausbildung": {"art": "axt", "bis": 1300.0}}]})
	eq(roundi(Game.training_left(Game.roster[0])), 36, "Stand v6: halbe Ausbildung dauert noch anderthalb Tage")
	check(Quests.is_active("vorraete") and Quests.is_active("kortum"), "Stand v6: Aufträge stehen im Questbuch")
	check(Game.count_item("proviant") > 0, "Stand v6: Proviant ergänzt")
	Game.from_dict(saved_state)
	Game.active = false


func _test_quests() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	Game.add_item("proviant", 200)
	eq(Quests.active_ids(), ["kortum"], "Die Hauptquest läuft von Anfang an")
	check(Game.check("quest_offen:vorraete") and not Quests.can_accept("haendlerwagen"), "Angebote richten sich nach dem Tag")
	check(Quests.accept("vorraete") and not Quests.accept("vorraete"), "Eine Quest nimmt man nur einmal an")
	check(Game.save_game("test") and Game.load_game("test"), "Speichern mit Quests")
	Game.delete_slot("test")
	eq(roundi(Quests.hours_left("vorraete")), 96, "Frist nach dem Laden")
	# rechtzeitig erledigt: Die Abgabe hat Zeit
	Game.set_flag("wegelagerer_besiegt")
	Game.advance_time(24.0 * 5)
	check(Game.check("quest_bereit:vorraete"), "Erfüllte Quest verfällt nicht")
	var money := Game.geld
	check(Quests.complete("vorraete") and not Quests.complete("vorraete"), "Belohnung gibt es nur einmal")
	eq(Game.geld, money + 40, "Belohnung ausgezahlt")
	# Sammelquest, wiederholbar
	check(Quests.accept("goblinohren"), "Sammelquest annehmen")
	Game.add_item("goblinohr", 7)
	check(Quests.complete("goblinohren"), "Sammelquest abgeben")
	eq(Game.count_item("goblinohr"), 2, "Abgegebene Gegenstände sind weg")
	check(not Quests.can_accept("goblinohren"), "Wiederholbare Quest braucht eine Pause")
	Game.advance_time(49.0)
	check(Quests.can_accept("goblinohren"), "Danach gibt es sie wieder")
	# zu spät
	Game.new_game()
	Game.add_item("proviant", 200)
	var bread := Items.buy_price("proviant")
	Quests.accept("vorraete")
	Game.advance_time(24.0 * 4 + 1)
	eq(Quests.status("vorraete"), "gescheitert", "Nach der Frist ist die Quest gescheitert")
	check(Game.has_flag("vorraete_verloren") and Items.buy_price("proviant") == bread * 2, "Scheitern hat Folgen: Essen wird teurer")
	Game.advance_time(24.0 * 3)
	eq(Quests.status("haendlerwagen"), "verpasst", "Ein nie angenommenes Angebot verstreicht")
	check(Quests.is_active("kortum"), "Hauptquests laufen nie ab")
	Game.advance_time(24.0 * 12)
	eq(Items.buy_price("proviant"), bread, "Die Folgen gehen vorbei")
	Game.advance_time(24.0 * float(7 - Game.day() % 7))
	check(Game.has_effect("markttag") and Items.buy_price("heiltrank") < Items.price("heiltrank"), "Am Markttag ist es günstiger")
	Game.from_dict(saved_state)
	Game.active = false


func _test_energy_and_camp() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	Game.add_item("proviant", 100)
	eq(Game.squad_limit(), 4, "Am Anfang kommen vier mit in den Kampf")
	Game.set_flag("goblins_besiegt")
	eq(Game.squad_limit(), 5, "Mit der Story kommen mehr mit")
	Game.flags.clear()
	# Müdigkeit durch Kämpfe, nur für Beteiligte
	Game.set_reserve(3, true)
	eq(Game.fighters().size(), 3, "Wer in Reserve ist, kämpft nicht")
	var team: Array = []
	for i in 3:
		var u := make(str(Game.roster[i].vorlage))
		u.apply_saved(Game.roster[i])
		team.append(u)
	for i in 3:
		Game.finish_battle(team, "")
	check(Game.energy_of(Game.roster[1]) < 20.0 and Game.energy_of(Game.roster[3]) > 80.0, "Kämpfen macht müde, Reserve schont")
	check(Game.energy_of(Game.roster[0]) < 20.0 and int(Game.penalty_for(Game.roster[0]).tempo) == 3, "Auch Seldanna wird müde")
	eq(int(Game.penalty_for(Game.roster[1]).tempo), 3, "Erschöpfte kämpfen schlechter")
	check(int(Game.roster[3].exp) == 0, "Wer pausiert, bekommt keine EXP")
	# Feldlager
	Game.camp = {"ort": "berm", "pos": [20, 11]}
	# Seldanna setzt aus wie alle anderen
	Game.set_reserve(0, true)
	check(not Game.roster[0] in Game.fighters() and Game.fighters(false, true)[0] == Game.roster[0], "Seldanna darf in Reserve, in Hauptmissionen kämpft sie trotzdem")
	check(Game.check("seldanna_dabei"), "In Reserve ist Seldanna noch dabei")
	Game.set_reserve(0, false)
	check(Game.leave_behind(0, "lager") and not Game.check("seldanna_dabei"), "Bleibt Seldanna im Lager, fehlt sie für Hauptmissionen")
	eq([str(Game.map_leader().vorlage), Game.place_text(Game.roster[1])], ["ernst", "führt die Gruppe"], "Ohne Seldanna führt Ernst die Gruppe")
	check(Game.check("dabei:ernst") and not Game.check("dabei:seldanna"), "Bedingung dabei:id")
	Game.take_along(0)
	check(Game.leave_behind(1, "lager") and not Game.is_present(Game.roster[1]), "Ernst bleibt im Feldlager")
	eq([Game.fighters().size(), Game.fighters(true).size()], [2, 3], "Beim Überfall aufs Lager kämpfen auch die dort Wartenden")
	check(not Game.can_learn("veteran", 1, "axt"), "Wer im Lager wartet, kann nicht zum Lehrer")
	Game.advance_time(10.0)
	check(Game.energy_of(Game.roster[1]) > 60.0, "Warten im Lager erholt")
	eq(Game.food_need(), 4, "Auch im Lager wird Proviant gegessen")
	check(Game.save_game("test") and Game.load_game("test"), "Speichern mit Feldlager")
	Game.delete_slot("test")
	eq([Game.place_of(Game.roster[1]), int(Game.camp.pos[0])], ["lager", 20], "Feldlager nach dem Laden")
	Game.break_camp()
	Game.advance_time(8.0, true, true)
	check(Game.energy_of(Game.roster[2]) >= 80.0, "Eine Nacht Schlaf macht auch Erschöpfte wieder frisch")
	# Taverne
	Game.geld = 30
	Game.leave_behind(1, "taverne")
	eq(Game.food_need(), 3, "In der Taverne ist das Essen dabei")
	Game.advance_time(24.0)
	eq([Game.geld, Game.place_of(Game.roster[1])], [10, "taverne"], "Die Taverne kostet jeden Tag Geld")
	Game.advance_time(24.0)
	eq([Game.geld, Game.place_of(Game.roster[1])], [10, "dabei"], "Ohne Geld kommt er zurück")
	Game.weltzeit = 24.0 * 7 + 23.0
	check(Game.check("nacht") and not Game.check("tag"), "Bedingung für Tag und Nacht")
	# Mehr Kämpfer als Startfelder
	for i in 2:
		var extra := Game.unit_data_from_template("kert")
		extra.id = "kert_%d" % i
		Game.roster.append(extra)
	Game.set_reserve(3, false)
	Game.set_flag("goblins_besiegt")
	for id in ["wegelagerer", "nachtlager", "haendlerwagen"]:
		Game.pending_battle = id
		var b: Node = load("res://scenes/battle.tscn").instantiate()
		add_child(b)
		var cells := {}
		for u in b.units:
			cells[u.cell] = true
			check(b.passable(u.cell), "%s: Startfeld begehbar" % id)
		var own: Array = b.units.filter(func(u: Unit) -> bool: return u.team == "spieler" and not u.guest)
		eq([own.size(), cells.size()], [5, b.units.size()], "%s: Fünf Kämpfer, jeder auf eigenem Feld" % id)
		b.free()
	Game.pending_battle = ""
	Game.from_dict(saved_state)
	Game.active = false


func _test_recruits() -> void:
	var saved_state := Game.to_dict()
	check(Data.recruits.size() >= 12, "Genug Leute zum Anwerben")
	for id in Data.recruits:
		var t: Dictionary = Data.recruits[id]
		for k in ["preis", "vorstellung", "ueber", "augen", "zusage"]:
			check(t.anwerben.has(k), "%s: %s vorhanden" % [id, k])
		check(t.wachstum.size() == 8 and str(t.beschreibung) != "" and t.has("lernbar"), "%s ist vollständig" % id)
	var runs := {}
	for i in 12:
		Game.new_game()
		eq([Game.tavern_guests().size(), Game.recruits.liste.size()], [2, 6], "Acht Leute pro Durchlauf, zwei davon sofort")
		runs[str(Game.tavern_guests() + Game.recruits.liste)] = true
	check(runs.size() > 6, "Jeder Durchlauf ist anders")
	Game.add_item("proviant", 200)
	var first: Array = Game.tavern_guests()
	check(not Game.hire("ernst") and not Game.hire(""), "Nur Gäste der Taverne lassen sich anwerben")
	for d in Game.roster:
		d["stufe"] = 4
	var id := str(first[0])
	check(Game.recruit_level(id) == 4 and Game.recruit_price(id) > int(Data.recruits[id].anwerben.preis), "Erfahrene Gruppen bekommen erfahrene (und teurere) Leute")
	check(Game.hire(id) and not Game.hire(id), "Jeder lässt sich nur einmal anwerben")
	var d: Dictionary = Game.roster[-1]
	eq([Game.roster.size(), str(d.id), int(d.stufe), int(d.exp), Game.tavern_guests().size()], [5, id, 4, 0, 1], "Angeworben und auf Stufe der Gruppe")
	check(int(d.lp) >= int(Data.recruits[id].lp), "Stufenaufstiege wurden ausgewürfelt")
	check(not d in Game.fighters() and Game.is_present(d), "Der Fünfte wartet in Reserve")
	Game.advance_time(24.0 * 4)
	check(Game.tavern_guests().size() == 2 and not first[1] in Game.tavern_guests() and first[1] in Game.recruits.liste, "Nach vier Tagen sitzen andere in der Taverne")
	check(Game.save_game("test"), "Speichern mit Angeworbenen")
	var guests: Array = Game.tavern_guests()
	Game.new_game()
	check(Game.load_game("test") and Game.tavern_guests() == guests and str(Game.roster[-1].id) == id, "Laden: gleiche Gäste, gleicher Gefährte")
	Game.delete_slot("test")
	Game.advance_time(24.0 * 40)
	check(not id in Game.tavern_guests() + Game.recruits.liste, "Angeworbene tauchen nicht noch einmal auf")
	Game.from_dict(saved_state)
	Game.active = false


func _test_event_data() -> void:
	for e in Data.events.begegnungen:
		check(Data.dialogues.has(str(e.dialog)), "Begegnung '%s': Gespräch existiert" % e.id)
	check(Data.dialogues.has(str(Data.events.rast.dialog)), "Überfall beim Rasten: Gespräch existiert")
	for id in Quests.ids():
		var z: Dictionary = Data.quests[id].ziel
		check(z.has("flag") or Items.exists(str(z.get("gegenstand", ""))), "Quest '%s' hat ein Ziel" % id)
		for e in Data.quests[id].get("belohnung", {}).get("gegenstaende", []):
			check(Items.exists(str(e.id)), "Quest '%s': Belohnung existiert" % id)
	for effect in Data.traders._preise:
		var known: bool = Data.events.welt.any(func(e: Dictionary) -> bool: return e.id == effect)
		for id in Quests.ids():
			known = known or Data.quests[id].get("scheitern", {}).get("wirkung", {}).get("id", "") == effect
		check(known, "Preiswirkung '%s' wird irgendwo ausgelöst" % effect)


## Begegnungen, Rasten und erscheinende Figuren in der echten Oberwelt.
func _test_overworld_events() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	Game.position = Vector2(20, 11)
	var ow: Node = load("res://scenes/overworld.tscn").instantiate()
	add_child(ow)
	check(ow.in_the_wild(Vector2i(20, 11)) and not ow.in_the_wild(Vector2i(20, 45)), "Begegnungen gibt es nur draußen")
	var seen := {}
	for i in 60:
		ow._start_encounter()
		seen[ow.dialog_def] = true
		ow.hud.hide_dialog()
	check(seen.size() >= 4, "Verschiedene Begegnungen kommen vor")
	ow._start_dialog("beg_reisende")
	Game.remove_items("proviant", 99)
	check(not ow._affordable(ow.dialog_opts[0]), "Ohne Proviant kann man keinen verschenken")
	Game.add_item("proviant", 5)
	ow._on_option(0)
	ow._on_option(0)
	eq([Game.count_item("proviant"), Game.count_item("glitzerstein")], [3, 1], "Tausch mit den Reisenden")
	var t := Game.weltzeit
	ow._start_dialog("beg_goblins")
	ow._on_option(1)
	eq(Game.weltzeit, t + 3.0, "Ein Umweg kostet Zeit")
	ow._start_dialog("wirt")
	var room: int = ow.dialog_opts.find_custom(func(o: Dictionary) -> bool: return o.has("unterkunft"))
	var money := Game.geld
	ow._on_option(room)
	eq(ow.hud.menu_kind, "lager", "Der Wirt öffnet das Fenster für Zimmer")
	ow.hud.close_menu()
	ow._rest(Game.hours_until_morning(), "taverne")
	eq([Game.day(), Game.hour(), Game.geld, Game.count_item("proviant")], [2, 7, money - 80, 3], "Übernachten in der Taverne")
	var has := func(id: String) -> bool: return ow.figures.any(func(f: Dictionary) -> bool: return f.data.id == id)
	check(not has.call("kaufmann") and has.call("wegelagerer_2"), "Der Kaufmann ist noch nicht da")
	Quests.accept("haendlerwagen")
	ow._sync_figures()
	check(has.call("kaufmann") and not ow.passable(Vector2i(45, 11)), "Mit der Quest erscheint der Kaufmann")
	check(ow.astar.get_id_path(Vector2i(20, 11), Vector2i(44, 11)).size() > 0, "Der Kaufmann ist erreichbar")
	Game.set_flag("vorraete_verloren")
	Game.advance_time(24.0 * 3)
	ow._sync_figures()
	check(not has.call("wegelagerer_2") and not has.call("kaufmann") and ow.passable(Vector2i(45, 11)), "Nach der Frist sind sie verschwunden")
	# Anwerben im Gespräch
	Game.geld = 1000
	var guest: Dictionary = ow.figures[ow.figures.find_custom(func(f: Dictionary) -> bool: return f.data.has("anwerben"))]
	ow.dialog_def = ow._recruit_dialog(str(guest.data.anwerben))
	ow._show_node("start")
	var cost := Game.recruit_price(str(guest.data.anwerben))
	var size := Game.roster.size()
	ow._on_option(ow.dialog_opts.find_custom(func(o: Dictionary) -> bool: return o.has("anwerben")))
	eq([Game.roster.size(), Game.geld], [size + 1, 1000 - cost], "Anwerben kostet Handgeld")
	ow._sync_figures()
	check(not ow.figures.has(guest), "Danach sitzt niemand mehr auf dem Platz")
	for seat in ow.loc.anwerbe_plaetze:
		check(ow._best_neighbor(Vector2i(int(seat[0]), int(seat[1]))) != Vector2i(-1, -1), "Platz in der Taverne erreichbar")
	Game.roster.pop_back()
	ow.hud.hide_dialog()
	# Seldanna bleibt zurück: Jemand anderes läuft auf der Karte
	Game.leave_behind(0, "taverne")
	ow._check_leader()
	eq(ow.player.roster_id, "ernst", "Ohne Seldanna läuft Ernst auf der Karte")
	Game.take_along(0)
	ow._check_leader()
	eq(ow.player.roster_id, "seldanna", "Seldanna läuft wieder selbst")
	# Feldlager auf der Karte
	Game.add_item("proviant", 50)
	Game.set_reserve(3, true)
	ow._pitch_camp()
	eq(Game.place_of(Game.roster[3]), "lager", "Wer in Reserve ist, bleibt im neuen Feldlager")
	check(ow.figures.any(func(f: Dictionary) -> bool: return f.data.has("feldlager")) and ow.hud.menu_kind == "lager", "Das Feldlager steht auf der Karte")
	ow.hud.close_menu()
	Game.break_camp()
	ow._sync_figures()
	check(not ow.figures.any(func(f: Dictionary) -> bool: return f.data.has("feldlager")) and Game.is_present(Game.roster[3]), "Lager abgebaut, alle kommen mit")
	ow.free()
	Game.delete_slot("auto")
	Game.from_dict(saved_state)
	Game.active = false


## Startet echte Kämpfe und prüft die Siegbedingungen (ohne sie auszuspielen).
func _test_victory_conditions() -> void:
	var saved_state := Game.to_dict()
	Game.new_game()
	for d in Game.roster:
		d.stufe = 5
	var start := func(id: String) -> Node:
		Game.pending_battle = id
		var b: Node = load("res://scenes/battle.tscn").instantiate()
		add_child(b)
		return b
	var foes := func(b: Node) -> Array: return b.units.filter(func(u: Unit) -> bool: return u.team == "gegner")
	var b: Node = start.call("haendlerwagen")
	var guests: Array = b.units.filter(func(u: Unit) -> bool: return u.guest)
	eq([guests.size(), b.units.size()], [1, 9], "Der Kaufmann steht neben der ganzen Gruppe auf dem Feld")
	check(foes.call(b).all(func(u: Unit) -> bool: return u.level == 5), "Zufällige Gegner haben die Stufe der Gruppe")
	check(b.goal_text().contains("Beschützt"), "Das Ziel nennt den Schützling")
	check(not b._check_end(), "Der Kampf läuft")
	b._kill(guests[0])
	check(b._check_end() and b.finished and b.fallen.is_empty(), "Stirbt der Schützling, ist der Kampf verloren")
	b.free()
	b = start.call("wegelagerer")
	check(not b._check_end(), "Der Kampf gegen den Anführer läuft")
	for u in foes.call(b):
		if u.is_boss:
			u.alive = false
	check(b._check_end() and Game.has_flag("wegelagerer_besiegt"), "Fällt der Anführer, ist der Kampf gewonnen")
	b.free()
	b = start.call("nachtlager")
	b.turns = 27
	check(not b._check_end(), "Durchhalten: noch nicht geschafft")
	b.turns = 28
	check(b._check_end(), "Durchhalten: nach 28 Zügen gewonnen")
	b.free()
	Game.pending_battle = ""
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
					if bool(Data.load_json("res://data/maps/%s.json" % o.kampf).get("hauptmission", false)):
						eq(str(o.get("bedingung", "")), "seldanna_dabei", "Hauptmission '%s' nur mit Seldanna" % o.kampf)
				if o.has("lehrer"):
					check(Data.teachers.has(str(o.lehrer)), "Lehrer '%s' existiert" % o.lehrer)
				for key in ["annehmen", "abgeben"]:
					if o.has(key):
						check(Data.quests.has(str(o[key])), "Quest '%s' existiert" % o[key])
				for cond in [str(o.get("bedingung", ""))]:
					if cond.contains("quest_"):
						check(Data.quests.has(cond.get_slice(":", 1)), "Bedingung '%s' nennt eine Quest" % cond)
				if o.has("handel"):
					check(Data.traders.has(str(o.handel)), "Händler '%s' existiert" % o.handel)
			for tgt in targets:
				check(dlg.has(tgt), "Dialog '%s': Knoten '%s' existiert" % [id, tgt])
	for f in loc.figuren:
		if not f.has("objekt"):
			check(walk.call(int(f.pos[0]), int(f.pos[1])), "Figur '%s' steht auf begehbarem Feld" % f.id)
	for m in ["hinterhalt", "wegelagerer", "haendlerwagen", "nachtlager", "begegnung_goblins", "begegnung_banditen"]:
		var md := Data.load_json("res://data/maps/%s.json" % m)
		check(md.has("sieg_flag") or m.begins_with("begegnung") or m == "nachtlager", "Kampf '%s' setzt ein Sieg-Flag" % m)
		var foes: Dictionary = md.get("gegner_zufall", {})
		for cell in foes.get("felder", []):
			check(bool(Data.terrain(str(md.karte[int(cell[1])])[int(cell[0])]).get("begehbar", false)), "Kampf '%s': Gegnerfeld %s begehbar" % [m, cell])
		for group in foes.get("gruppen", []):
			check(group.size() <= foes.felder.size(), "Kampf '%s': genug Felder für die Gruppe" % m)
			for id in group:
				check(Data.unit_templates.has(id), "Kampf '%s': Vorlage '%s' existiert" % [m, id])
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
