class_name Unit
extends Node2D
## Eine Einheit auf dem Schlachtfeld (Gefährte oder Gegner).
## Werte kommen aus data/units.json, gezeichnet wird mit Platzhalter-Formen.

const STAT_KEYS := ["staerke", "magie", "geschick", "tempo", "glueck", "verteidigung", "resistenz", "bewegung"]

var uid := 0
var template_id := ""
var display_name := ""
var short_name := ""
var class_label := ""
var team := "spieler"
var max_hp := 1
var hp := 1
var stats: Dictionary = {}
var level := 1
var exp_points := 0
var growth: Dictionary = {}
var roster_id := ""
var show_status := true
## Nur Umriss ohne Schatten (durchscheinende Kopie über Mauern in der Overworld)
var ghost := false
## Anheben beim Laufen (kleines Wippen), in Pixeln
var lift := 0.0:
	set(value):
		if absf(value - lift) > 0.05:
			lift = value
			queue_redraw()
## Rüstungsklasse (stoff, leder, kette, platte) für die Effektivität der Schadensarten
var armor := "leder"
## Aktuelle Kampfwerte der Waffe (bei stumpfer Waffe: unbewaffnet)
var weapon: Dictionary = {}
## Ausrüstung: IDs aus weapons.json / items.json
var weapon_id := ""
## Haltbarkeit der Waffe; -1 = nutzt sich nicht ab (Gegner)
var durability := -1
## Alle übrigen Plätze (Platz -> Gegenstand), siehe Items.SLOTS
var gear: Dictionary = {}
## Waffenpunkte je erlernter Waffenart, siehe WeaponRanks
var weapon_points: Dictionary = {}
## Wertänderungen durch die Ausrüstung
var bonus: Dictionary = {}
## Vorübergehende Abzüge (z. B. Hunger)
var penalty: Dictionary = {}
## Kämpft nicht selbst und gehört nicht zur Gruppe (z. B. ein Händler, der beschützt wird)
var guest := false
var abilities: Array = []
var ai_mode := "angriff"
var is_leader := false
var is_boss := false
var look: Dictionary = {}
var cell := Vector2i.ZERO
var ct := 0
var alive := true
var active := false:
	set(value):
		active = value
		queue_redraw()
var _t := 0.0


func setup(id: int, tpl_id: String, tpl: Dictionary, team_name: String) -> void:
	uid = id
	template_id = tpl_id
	team = team_name
	display_name = str(tpl.get("name", tpl_id))
	short_name = str(tpl.get("kurzname", display_name))
	class_label = str(tpl.get("klasse", ""))
	for k in STAT_KEYS:
		stats[k] = int(tpl.get(k, 0))
	max_hp = int(tpl.get("lp", 10))
	level = int(tpl.get("stufe", 1))
	exp_points = int(tpl.get("exp", 0))
	growth = tpl.get("wachstum", {}).duplicate()
	hp = max_hp
	weapon_id = str(tpl.get("waffe", ""))
	durability = -1 if team_name == "gegner" else Items.max_durability(weapon_id)
	gear = Items.template_equipment(tpl)
	weapon_points = WeaponRanks.from_template(tpl)
	refresh_gear()
	abilities = tpl.get("faehigkeiten", []).duplicate()
	ai_mode = str(tpl.get("ki", "angriff"))
	is_leader = bool(tpl.get("anfuehrer", false))
	is_boss = bool(tpl.get("boss", false))
	look = tpl.get("aussehen", {})


## Übernimmt gespeicherte Werte (Stufe, EXP, LP, Werte, Ausrüstung) aus dem Spielstand.
## Die Lebenspunkte sind danach wieder voll.
func apply_saved(d: Dictionary) -> void:
	roster_id = str(d.get("id", template_id))
	level = int(d.get("stufe", level))
	exp_points = int(d.get("exp", 0))
	max_hp = int(d.get("lp", max_hp))
	hp = max_hp
	var werte: Dictionary = d.get("werte", {})
	for k in werte:
		stats[k] = int(werte[k])
	if d.has("ausruestung"):
		var a: Dictionary = d.ausruestung
		weapon_id = str(a.get("waffe", ""))
		durability = int(a.get("haltbarkeit", Items.max_durability(weapon_id)))
		gear = a.duplicate()
	if d.has("waffenpunkte"):
		weapon_points = d.waffenpunkte.duplicate()
	refresh_gear()


## Gespeichert werden die Grundwerte (ohne Boni der Ausrüstung) und die Ausrüstung.
func to_saved() -> Dictionary:
	var werte := {}
	for k in STAT_KEYS:
		werte[k] = base_stat(k)
	var a := gear.duplicate()
	a["waffe"] = weapon_id
	a["haltbarkeit"] = maxi(durability, 0)
	return {"id": roster_id, "vorlage": template_id, "stufe": level, "exp": exp_points, "lp": max_hp, "werte": werte, "ausruestung": a, "waffenpunkte": weapon_points.duplicate()}


## Wert inklusive Boni durch die Ausrüstung
func stat(key: String) -> int:
	return maxi(0, int(stats.get(key, 0)) + int(bonus.get(key, 0)) - int(penalty.get(key, 0)))


func base_stat(key: String) -> int:
	return int(stats.get(key, 0))


## Berechnet Waffe, Rüstungsklasse und Boni aus der Ausrüstung neu.
func refresh_gear() -> void:
	if weapon_id != "" and Data.weapons.has(weapon_id) and durability != 0:
		weapon = Data.weapons[weapon_id].duplicate()
	else:
		weapon = Data.rules.get("unbewaffnet", {"name": "Fäuste", "macht": 0, "treffer": 70, "reichweite_min": 1, "reichweite_max": 1, "schlaege": 1, "schadensart": "wucht"}).duplicate()
	bonus = Items.gear_bonus(gear)
	armor = str(Items.get_def(str(gear.get("oberteil", ""))).get("ruestungsart", "stoff"))


## Ein Treffer mit der aktuellen Waffe übt die Waffenart. Gibt den neuen Rang zurück, wenn er steigt, sonst "".
func train_weapon() -> String:
	var art := str(weapon.get("klasse", ""))
	if weapon_broken() or not weapon_points.has(art):
		return ""
	var before := int(weapon_points[art])
	weapon_points[art] = mini(WeaponRanks.max_points(), before + int(Data.rules.get("waffenraenge", {}).get("punkte_pro_treffer", 1)))
	var rank := WeaponRanks.rank_for(int(weapon_points[art]))
	return rank if rank != WeaponRanks.rank_for(before) else ""


## Ist die Waffe stumpf (Haltbarkeit 0)?
func weapon_broken() -> bool:
	return weapon_id != "" and durability == 0


## Ein Angriff nutzt die Waffe ab. Gibt true zurück, wenn sie dadurch stumpf wird.
func wear_weapon() -> bool:
	if durability <= 0 or weapon_id == "":
		return false
	durability = maxi(0, durability - int(Data.rules.get("haltbarkeit", {}).get("pro_angriff", 1)))
	if durability == 0:
		refresh_gear()
		return true
	return false


func _process(delta: float) -> void:
	if active:
		_t += delta
		queue_redraw()


func _col(key: String, fallback: String) -> Color:
	return Color(str(look.get(key, fallback)))


func _draw() -> void:
	var ring := Color("6fa8dc") if team == "spieler" else Color("d0453a")
	if not show_status:
		ring = Color("d0453a") if team == "gegner" else Color(0, 0, 0, 0)
	var ring_w := 2.0
	if active:
		ring = ring.lerp(Color.WHITE, 0.25 + 0.25 * sin(_t * 5.0))
		ring_w = 4.0
	# Schatten und Teamring als flache Ellipse
	if not ghost:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.4))
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 40, ring, ring_w, true)
	var s := float(look.get("groesse", 1.0))
	draw_set_transform(Vector2(0, -lift), 0.0, Vector2(s, s))
	var body := _col("koerper", "#3a3a40")
	var accent := _col("akzent", "#7a1f2b")
	var skin := _col("haut", "#e0c8b0")
	# Beine, Rumpf, Schärpe
	draw_rect(Rect2(-7, -12, 5, 12), body.darkened(0.4))
	draw_rect(Rect2(2, -12, 5, 12), body.darkened(0.4))
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -10), Vector2(11, -10), Vector2(8, -32), Vector2(-8, -32)]), body)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -32), Vector2(-3, -32), Vector2(6, -10), Vector2(1, -10)]), accent)
	if look.get("rock", false):
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -20), Vector2(10, -20), Vector2(13, -1), Vector2(-13, -1)]), body.darkened(0.1))
	if look.has("schuerze"):
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(8, -6), Vector2(-8, -6)]), _col("schuerze", "#d8cfc0"))
	# Kopf
	var head := Vector2(0, -40)
	if look.has("haar"):
		draw_colored_polygon(PackedVector2Array([head + Vector2(-9, -2), head + Vector2(0, -11), head + Vector2(9, -2), head + Vector2(10, 18), head + Vector2(-10, 18)]), _col("haar", "#000000"))
	if str(look.get("kopf", "mensch")) == "goblin":
		draw_colored_polygon(PackedVector2Array([head + Vector2(-6, -3), head + Vector2(-19, -9), head + Vector2(-6, 3)]), skin)
		draw_colored_polygon(PackedVector2Array([head + Vector2(6, -3), head + Vector2(6, 3), head + Vector2(19, -9)]), skin)
	draw_circle(head, 8.0, skin)
	if look.has("haar"):
		draw_colored_polygon(PackedVector2Array([head + Vector2(-9, -1), head + Vector2(-6, -9), head + Vector2(0, -11), head + Vector2(6, -9), head + Vector2(9, -1), head + Vector2(2, -5), head + Vector2(-4, -4)]), _col("haar", "#000000"))
	if look.has("hut"):
		var hc := _col("hut", "#3a2a1c")
		draw_rect(Rect2(head.x - 12, head.y - 8, 24, 3), hc)
		draw_rect(Rect2(head.x - 7, head.y - 17, 14, 10), hc)
	if look.has("kapuze"):
		var kc := _col("kapuze", "#3a3a40")
		draw_colored_polygon(PackedVector2Array([head + Vector2(-10, 6), head + Vector2(-10, -4), head + Vector2(0, -13), head + Vector2(10, -4), head + Vector2(10, 6), head + Vector2(7, 6), head + Vector2(6, -3), head + Vector2(0, -7), head + Vector2(-6, -3), head + Vector2(-7, 6)]), kc)
	if look.has("augen"):
		draw_circle(head + Vector2(-3, 0), 1.4, _col("augen", "#ffffff"))
		draw_circle(head + Vector2(3, 0), 1.4, _col("augen", "#ffffff"))
	_draw_weapon()
	if str(gear.get("schild", "")) != "":
		_draw_shield()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not show_status:
		return
	# Lebensbalken
	var top := -58.0 * s
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(-18, top, 36, 6), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(-17, top + 1, 34.0 * ratio, 4), Color("c0392b").lerp(Color("7fbf4d"), ratio))
	if is_boss:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, top - 2), Vector2(-7, top - 10), Vector2(-3, top - 6), Vector2(0, top - 12), Vector2(3, top - 6), Vector2(7, top - 10), Vector2(7, top - 2)]), Color("c8a15a"))
	if is_leader:
		draw_colored_polygon(PackedVector2Array([Vector2(0, top - 11), Vector2(5, top - 6), Vector2(0, top - 1), Vector2(-5, top - 6)]), Color("b3122a"))


func _draw_shield() -> void:
	var outer := PackedVector2Array([Vector2(-21, -30), Vector2(-5, -30), Vector2(-5, -17), Vector2(-13, -7), Vector2(-21, -17)])
	var inner := PackedVector2Array([Vector2(-19, -28), Vector2(-7, -28), Vector2(-7, -18), Vector2(-13, -10), Vector2(-19, -18)])
	draw_colored_polygon(outer, Color("8a8f96"))
	draw_colored_polygon(inner, _col("akzent", "#7a1f2b"))


func _draw_weapon() -> void:
	var steel := Color("c9ccd1")
	var wood := Color("6b4a2b")
	var hilt := Color("8a6d3b")
	match str(weapon.get("klasse", "")):
		"schwert":
			draw_line(Vector2(11, -20), Vector2(19, -46), steel, 2.5)
			draw_line(Vector2(7, -23), Vector2(15, -20), hilt, 2.0)
			if int(weapon.get("schlaege", 1)) >= 2:
				draw_line(Vector2(-11, -20), Vector2(-19, -46), steel, 2.5)
				draw_line(Vector2(-7, -23), Vector2(-15, -20), hilt, 2.0)
		"speer":
			draw_line(Vector2(13, -4), Vector2(15, -60), wood, 2.5)
			draw_colored_polygon(PackedVector2Array([Vector2(12, -58), Vector2(18, -58), Vector2(15.5, -69)]), steel)
		"bogen":
			var c := Vector2(10, -26)
			draw_arc(c, 16.0, -1.25, 1.25, 16, wood, 2.5)
			draw_line(c + Vector2(cos(-1.25), sin(-1.25)) * 16.0, c + Vector2(cos(1.25), sin(1.25)) * 16.0, Color(0.85, 0.85, 0.8, 0.8), 1.0)
		"axt":
			draw_line(Vector2(12, -8), Vector2(15, -48), wood, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(15, -46), Vector2(26, -52), Vector2(27, -36), Vector2(15, -39)]), steel)
		"keule":
			draw_line(Vector2(12, -8), Vector2(15, -40), wood, 3.5)
			var h := Vector2(15.5, -45)
			for a in 6:
				var d := Vector2.RIGHT.rotated(a * TAU / 6.0)
				draw_line(h + d * 5.0, h + d * 9.0, steel, 2.0)
			draw_circle(h, 6.0, Color("5a5048"))
