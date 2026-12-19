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
