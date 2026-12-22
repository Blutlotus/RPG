extends Node2D
## Frei begehbare Overworld. Seldanna läuft per Klick (mit Wegfindung) oder
## mit WASD/Pfeiltasten; ihr Gefolge sieht man in der Übersicht (Taste G). Figuren lassen sich ansprechen,
## Auslöser-Bereiche starten Dialoge oder führen in ein anderes Gebiet, Dialoge
## können Kämpfe starten. Gebäude sind begehbar, Stadtbewohner laufen umher.

const MapView := preload("res://scripts/map_view.gd")
const Prop := preload("res://scripts/prop.gd")
const OwHud := preload("res://scripts/overworld_hud.gd")
const Building := preload("res://scripts/building.gd")
const AreaMap := preload("res://scripts/area_map.gd")

## Deko, auf der man stehen kann
const WALKABLE_DEKO := ["teppich"]
const FLOOR := {"name": "Boden", "begehbar": true}
## Farben für Stadtbewohner ohne eigenes Aussehen
const PALETTE_BODY := ["#5a4a3a", "#3d4a5a", "#6b3a2a", "#4a5a3a", "#5a3a4a", "#6a6050", "#3a3a40", "#7a6a4a"]
const PALETTE_SKIN := ["#e2c2a2", "#d6b394", "#c9a184", "#a87a5a", "#e8cdb4"]
const PALETTE_HAIR := ["#2b1d14", "#5a3a1e", "#8a5a2b", "#c8b89a", "#1a1412", "#6a4a2a", "#9a9088"]

const TW := 80.0
const TH := 40.0
const HEIGHT_PX := 12.0
const SPEED := 4.2
const INTERACT_RANGE := 1.7
const RADIUS := 0.28

var loc: Dictionary = {}
var width := 0
var height := 0
var tiles: Array = []
var hover_cell := Vector2i(-1, -1)

var pos := Vector2.ZERO
var path: Array = []
var pending_interact: Dictionary = {}
var player: Unit
var figures: Array = []
var solid := {}
var inside := {}
var last_outside := Vector2.ZERO
var astar := AStarGrid2D.new()
var buildings: Array = []
var floor_over := {}
var district := ""
var ghost: Unit
var rng := RandomNumberGenerator.new()
var bark_t := 4.0
var leaving := false
var walk_phase := 0.0
var area_map: Control
var tint: CanvasModulate
var last_cell := Vector2i(-1, -1)
var sync_t := 0.0
var drink_target: Dictionary = {}
var drink_info: Dictionary = {}

var map_view: Node2D
var entities: Node2D
var camera: Camera2D
var hud

var dialog_id := ""
var dialog_node: Dictionary = {}
var dialog_opts: Array = []


func _ready() -> void:
	if not Game.active:
		Game.new_game()
	loc = Data.location(Game.location)
	tiles = loc.get("karte", [])
	height = tiles.size()
	width = str(tiles[0]).length()
	rng.randomize()
	for g in loc.get("gebaeude", []):
		var r: Array = g.bereich
		for y in range(int(r[1]), int(r[3]) + 1):
			for x in range(int(r[0]), int(r[2]) + 1):
				floor_over[Vector2i(x, y)] = str(g.get("boden", "i"))
	tint = CanvasModulate.new()
	add_child(tint)
	_update_daylight()
	map_view = MapView.new()
	map_view.battle = self
	add_child(map_view)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_spawn_props()
	_spawn_buildings()
	_spawn_deko()
	_spawn_figures()
	_spawn_party()
	_setup_astar()
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	add_child(camera)
	hud = OwHud.new()
	add_child(hud)
	hud.set_place(str(loc.get("name", "")))
	hud.option_chosen.connect(_on_option)
	hud.rest_requested.connect(ask_rest)
	hud.rest_chosen.connect(_rest)
	area_map = AreaMap.new()
	area_map.ow = self
	hud.set_area_map(area_map)
	pos = Game.position
	if not can_stand(pos):
		pos = _nearest_free(Vector2i(roundi(pos.x), roundi(pos.y)))
	last_outside = pos
	for t in loc.get("ausloeser", []):
		inside[t.id] = _in_area(t, _cell_of(pos))
	last_cell = _cell_of(pos)
	_place_party(true)
	camera.position = player.position
	camera.reset_smoothing()
	_check_district(true)


# ---------------------------------------------------------------- Karte

func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func tile_char(c: Vector2i) -> String:
	if floor_over.has(c):
		return floor_over[c]
	return str(tiles[c.y])[c.x]


func terrain(c: Vector2i) -> Dictionary:
	var ch := tile_char(c)
	var over: Dictionary = loc.get("gelaende", {})
	if over.has(ch):
		return over[ch]
	if floor_over.has(c):
		return FLOOR
	return Data.terrain(ch)


func passable(c: Vector2i) -> bool:
	return in_bounds(c) and bool(terrain(c).get("begehbar", false)) and not solid.has(c)


func cell_ground(c: Vector2i) -> Vector2:
	return Vector2((c.x - c.y) * TW / 2.0, (c.x + c.y) * TH / 2.0)


func cell_pos(c: Vector2i) -> Vector2:
	return cell_ground(c) - Vector2(0, float(terrain(c).get("hoehe", 0)) * HEIGHT_PX)


## Bildschirmposition für eine stufenlose Kartenposition.
func world_pos(p: Vector2) -> Vector2:
	var c := _cell_of(p)
	var lift := float(terrain(c).get("hoehe", 0)) * HEIGHT_PX if in_bounds(c) else 0.0
	return Vector2((p.x - p.y) * TW / 2.0, (p.x + p.y) * TH / 2.0) - Vector2(0, lift)


func map_pos(screen: Vector2) -> Vector2:
	var a := screen.x / (TW / 2.0)
	var b := screen.y / (TH / 2.0)
	return Vector2((a + b) / 2.0, (b - a) / 2.0)


func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(roundi(p.x), roundi(p.y))


func can_stand(p: Vector2) -> bool:
	for o in [Vector2.ZERO, Vector2(RADIUS, 0), Vector2(-RADIUS, 0), Vector2(0, RADIUS), Vector2(0, -RADIUS)]:
		if not passable(_cell_of(p + o)):
			return false
	return true


func _nearest_free(c: Vector2i) -> Vector2:
	for r in range(0, 6):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if passable(n):
					return Vector2(n)
	return Vector2(c)


func _spawn_props() -> void:
	var kinds := {"f": "tree", "r": "rock", "B": "wall", "H": "house", "t": "baum", "T": "turm", "F": "festungsmauer"}
	if not loc.get("tor_offen", false):
		kinds["G"] = "gate"
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			var ch := tile_char(c)
			if kinds.has(ch):
				var p := Prop.new()
				p.kind = kinds[ch]
				p.variant = (x * 3 + y * 5) % 7
				p.tile_w = TW
				p.tile_h = TH
				p.position = cell_pos(c) - Vector2(0, 1)
				entities.add_child(p)


func _spawn_buildings() -> void:
	for g in loc.get("gebaeude", []):
		var b := Building.new()
		entities.add_child(b)
		b.setup(g, entities)
		for c in b.solid_cells():
			solid[c] = true
		buildings.append(b)
		for m in g.get("moebel", []):
			_add_deko(m)


func _spawn_deko() -> void:
	for d in loc.get("deko", []):
		_add_deko(d)


func _add_deko(d: Dictionary) -> void:
	var c := Vector2i(int(d.pos[0]), int(d.pos[1]))
	var p := Prop.new()
	p.kind = str(d.art)
	p.variant = (c.x * 3 + c.y * 5) % 7
	p.tile_w = TW
	p.tile_h = TH
	if d.has("farbe"):
		p.color = Color(str(d.farbe))
	var flat: bool = str(d.art) in WALKABLE_DEKO
	p.position = cell_pos(c) - Vector2(0, TH * 0.45 if flat else 1.0)
	entities.add_child(p)
	if not flat and not d.get("begehbar", false):
		solid[c] = true


## Alle Figuren des Gebiets und, falls es hier steht, das eigene Feldlager.
func _figure_defs() -> Array:
	var defs: Array = loc.get("figuren", []).duplicate()
	if str(Game.camp.get("ort", "")) == Game.location:
		defs.append({"id": "_feldlager_%d_%d" % [int(Game.camp.pos[0]), int(Game.camp.pos[1])], "name": "Feldlager", "objekt": "zelt", "pos": Game.camp.pos, "feldlager": true})
	return defs


func _spawn_figures() -> void:
	for f in _figure_defs():
		if _figure_visible(f):
			_spawn_figure(f)


## versteckt_wenn kann eine Bedingung oder eine Liste sein (eine davon genügt).
func _figure_visible(f: Dictionary) -> bool:
	if f.has("feldlager"):
		return str(Game.camp.get("ort", "")) == Game.location and int(Game.camp.pos[0]) == int(f.pos[0]) and int(Game.camp.pos[1]) == int(f.pos[1])
	var hide: Variant = f.get("versteckt_wenn", [])
	for cond in (hide if hide is Array else [hide]):
		if Game.check(str(cond)):
			return false
	return Game.check(str(f.get("nur_wenn", "")))


func _spawn_figure(f: Dictionary) -> void:
	var c := Vector2i(int(f.pos[0]), int(f.pos[1]))
	var node: Node2D
	if f.has("objekt"):
		if str(f.objekt) in ["schild", "karren", "zelt"]:
			var p := Prop.new()
			p.kind = "sign" if str(f.objekt) == "schild" else str(f.objekt)
			p.tile_w = TW
			p.tile_h = TH
			node = p
	else:
		var u := Unit.new()
		var look: Dictionary = f.get("aussehen", {})
		if look.is_empty() or look.has("zufall"):
			look = _random_look(str(f.id), look)
		var tpl := {"name": f.get("name", ""), "aussehen": look, "waffe": f.get("waffe", "")}
		u.setup(-1, str(f.id), tpl, "gegner" if f.get("feind", false) else "npc")
		u.show_status = false
		node = u
	var moving: bool = f.has("wandern") or f.has("route")
	if node != null:
		node.position = cell_pos(c)
		entities.add_child(node)
	var blocks := not moving and node != null
	if blocks:
		solid[c] = true
	var pause: Array = f.get("pause", [1.5, 5.0])
	figures.append({"data": f, "cell": c, "p": Vector2(c), "node": node, "moving": moving, "blocks": blocks,
		"path": [], "wait": rng.randf_range(0.0, 2.0), "route_i": 0, "phase": rng.randf() * TAU,
		"speed": float(f.get("tempo", 1.5)), "pause": pause, "bubble": null})


## Lässt Figuren erscheinen oder verschwinden, wenn sich ihre Bedingungen geändert
## haben (Quest angenommen, Frist verstrichen …).
func _sync_figures() -> void:
	var here := {}
	for f in figures.duplicate():
		if _figure_visible(f.data):
			here[f.data.id] = true
			continue
		figures.erase(f)
		if f.blocks:
			solid.erase(f.cell)
			astar.set_point_solid(f.cell, not passable(f.cell))
		if f.node != null:
			f.node.queue_free()
		if pending_interact == f:
			pending_interact = {}
	for f in _figure_defs():
		var c := Vector2i(int(f.pos[0]), int(f.pos[1]))
		if here.has(f.id) or not _figure_visible(f) or Vector2(c).distance_to(pos) < (0.9 if f.has("feldlager") else 1.5):
			continue
		_spawn_figure(f)
		astar.set_point_solid(c, not passable(c))


## Zufälliges, aber für jede Figur gleichbleibendes Aussehen.
func _random_look(id: String, extra: Dictionary) -> Dictionary:
	var h := absi(id.hash())
	var look := {
		"koerper": PALETTE_BODY[h % PALETTE_BODY.size()],
		"akzent": PALETTE_BODY[(h / 7) % PALETTE_BODY.size()],
		"haut": PALETTE_SKIN[(h / 13) % PALETTE_SKIN.size()],
		"haar": PALETTE_HAIR[(h / 17) % PALETTE_HAIR.size()],
	}
	if (h / 5) % 3 == 0:
		look["rock"] = true
	for k in extra:
		if k != "zufall":
			look[k] = extra[k]
	return look


## Auf der Karte läuft nur Seldanna; das Gefolge zeigt die Übersicht. Während ihrer
## Ausbildung läuft an ihrer Stelle ein Gefährte.
func _spawn_party() -> void:
	var lead := Game.map_leader()
	var tpl_id := str(lead.get("vorlage", "seldanna"))
	player = Unit.new()
	player.setup(0, tpl_id, Data.unit_templates.get(tpl_id, {}), "spieler")
	player.apply_saved(lead)
	player.show_status = false
	entities.add_child(player)
	# durchscheinende Kopie, damit Seldanna hinter Mauern sichtbar bleibt
	ghost = Unit.new()
	ghost.setup(-1, tpl_id, Data.unit_templates.get(tpl_id, {}), "spieler")
	ghost.show_status = false
	ghost.ghost = true
	ghost.modulate.a = 0.32
	ghost.z_index = 2
	add_child(ghost)


## Wechselt die Spielfigur, wenn Seldannas Ausbildung beginnt oder endet.
func _check_leader() -> void:
	if str(Game.map_leader().get("id", "")) == player.roster_id:
		return
	player.queue_free()
	ghost.queue_free()
	_spawn_party()
	_place_party(true)


func _setup_astar() -> void:
	astar.region = Rect2i(0, 0, width, height)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for y in height:
		for x in width:
			var c := Vector2i(x, y)
			astar.set_point_solid(c, not passable(c))


# ---------------------------------------------------------------- Bewegung

func _process(delta: float) -> void:
	_update_buildings(delta)
	if leaving or hud.dialog_open or hud.menu_is_open() or hud.map_is_open():
		player.lift = 0.0
		ghost.lift = 0.0
		return
	_check_leader()
	if not Game.notices.is_empty():
		hud.show_toast("\n".join(Game.notices))
		Game.notices.clear()
	sync_t -= delta
	if sync_t <= 0.0:
		sync_t = 0.4
		_sync_figures()
		_update_daylight()
		hud.refresh_status()
	_update_npcs(delta)
	_update_barks(delta)
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A):
		input.x -= 1
	if Input.is_key_pressed(KEY_D):
		input.x += 1
	if Input.is_key_pressed(KEY_W):
		input.y -= 1
	if Input.is_key_pressed(KEY_S):
		input.y += 1
	var moved := false
	if input.length() > 0.1:
		path.clear()
		pending_interact = {}
		var dir := Vector2(input.x + input.y, input.y - input.x).normalized()
		moved = _step(dir * SPEED * delta)
	elif not path.is_empty():
		var target: Vector2 = path[0]
		var to := target - pos
		var step := SPEED * delta
		if to.length() <= step:
			pos = target
			path.pop_front()
			moved = true
		else:
			moved = _step(to.normalized() * step)
			if not moved:
				path.clear()
		if path.is_empty():
			if not pending_interact.is_empty():
				var f := pending_interact
				pending_interact = {}
				_interact(f)
	if moved:
		Game.position = pos
		_place_party(false)
		_check_triggers()
		_check_district(false)
		var c := _cell_of(pos)
		if c != last_cell:
			last_cell = c
			_on_new_cell(c)
		walk_phase += delta * 10.0
	else:
		walk_phase = 0.0
	player.lift = absf(sin(walk_phase)) * 2.5
	ghost.lift = player.lift
	_update_prompt()


## Jedes gelaufene Feld kostet Zeit; im Freien kann dabei etwas geschehen.
func _on_new_cell(c: Vector2i) -> void:
	Game.advance_time(float(Game.time_rules().get("stunden_pro_feld", 0.0)))
	if leaving or hud.dialog_open or not in_the_wild(c):
		return
	Game.steps_since_event += 1
	var r: Dictionary = Data.events.get("unterwegs", {})
	if Game.steps_since_event < int(r.get("mindestabstand", 45)):
		return
	var chance := float(r.get("chance", 0.0)) * (float(r.get("nacht_faktor", 1.0)) if Game.is_night() else 1.0)
	if rng.randf() * 100.0 < chance:
		_start_encounter()


func in_the_wild(c: Vector2i) -> bool:
	for a in loc.get("begegnungszonen", []):
		if c.x >= int(a[0]) and c.y >= int(a[1]) and c.x <= int(a[2]) and c.y <= int(a[3]):
			return true
	return false


func _start_encounter() -> void:
	var pool: Array = []
	var sum := 0
	for e in Data.events.get("begegnungen", []):
		var time := str(e.get("zeit", ""))
		if (time == "tag" and Game.is_night()) or (time == "nacht" and not Game.is_night()) or not Game.check(str(e.get("bedingung", ""))):
			continue
		pool.append(e)
		sum += int(e.get("gewicht", 1))
	if sum <= 0:
		return
	Game.steps_since_event = 0
	var roll := rng.randi() % sum
	for e in pool:
		roll -= int(e.get("gewicht", 1))
		if roll < 0:
			path.clear()
			pending_interact = {}
			_start_dialog(str(e.dialog))
			return


## Feldlager (Taste R): betreten, wenn es in der Nähe steht, sonst aufschlagen.
## In der Stadt vermietet der Wirt Zimmer.
func ask_rest() -> void:
	path.clear()
	if str(Game.camp.get("ort", "")) == Game.location:
		if Vector2(float(Game.camp.pos[0]), float(Game.camp.pos[1])).distance_to(pos) <= 3.0:
			hud.open_camp("lager")
			return
		var waiting := Game.waiting_in("lager")
		if not waiting.is_empty():
			hud.show_toast("Euer Feldlager steht schon, dort warten: %s. Es ist auf der Karte (M) markiert." % Game.names_of(waiting))
			return
	if in_the_wild(_cell_of(pos)):
		_start_dialog("rast_lager")
	else:
		hud.show_toast("In der Stadt könnt ihr in der Taverne übernachten.")


func _pitch_camp() -> void:
	var c := _best_neighbor(_cell_of(pos))
	if c == Vector2i(-1, -1):
		hud.show_toast("Hier ist kein Platz für ein Lager.")
		return
	Game.pitch_camp(c)
	_sync_figures()
	hud.open_camp("lager")


func _rest(hours: float, kind: String) -> void:
	if kind == "taverne":
		if Game.geld < Game.inn_price():
			return
		Game.geld -= Game.inn_price()
	var until_morning := hours == Game.hours_until_morning()
	var night := Game.is_night() or until_morning
	Game.advance_time(hours, kind != "taverne", true)
	_update_daylight()
	hud.refresh_status()
	var r: Dictionary = Data.events.get("rast", {})
	var chance := float(r.get("ueberfall_chance", 0)) * (1.0 if until_morning else 0.5)
	if kind == "lager" and night and rng.randf() * 100.0 < chance:
		_start_dialog(str(r.dialog))
		return
	Game.notices.push_front("Tag %d. Ein neuer Morgen." % Game.day() if until_morning else "Ihr habt euch %d Stunden ausgeruht." % roundi(hours))
	Game.save_game("auto")


# ---------------------------------------------------------------- Blutdurst

func _drink_rules() -> Dictionary:
	return Data.rules.get("blutdurst", {})


## Von wem Seldanna trinken könnte: gewöhnliche Leute, keine Kinder und niemand mit einer wichtigen Rolle.
func _can_drink_from(f: Dictionary) -> bool:
	return not f.is_empty() and not Game.leader_away() and f.data.has("spruch") and not f.data.has("dialog") and not f.data.has("objekt") \
			and not f.data.get("feind", false) and not f.data.get("nicht_trinken", false) and not Game.has_effect("gebissen_%s" % f.data.id)


## Wer es sehen könnte: alle Leute in der Nähe, die im selben Haus oder ebenfalls draußen sind.
func _witnesses(victim: Dictionary) -> Array:
	var reach := float(Data.rules.get("verdacht", {}).get("umkreis", 7))
	return figures.filter(func(f: Dictionary) -> bool:
		return f != victim and not f.data.has("objekt") and f.p.distance_to(victim.p) <= reach and _building_of(f.cell) == _building_of(victim.cell))


func _sight_chance() -> int:
	var v: Dictionary = Data.rules.get("verdacht", {})
	return int(v.get("chance_pro_zeuge_nachts" if Game.is_night() else "chance_pro_zeuge", 25))


func _ask_drink() -> void:
	var f := _nearest_figure()
	if not _can_drink_from(f):
		hud.show_toast("Hier ist niemand, von dem Seldanna trinken könnte.")
		return
	path.clear()
	f.wait = maxf(f.wait, 6.0)
	drink_target = f
	var n := _witnesses(f).size()
	var risk := 100.0 * (1.0 - pow(1.0 - _sight_chance() / 100.0, n))
	drink_info = {"{opfer}": str(f.data.name), "{zeugen}": "Niemand ist in der Nähe." if n == 0 else ("Eine Person könnte" if n == 1 else "%d Leute könnten" % n) + " etwas bemerken.", "{risiko}": "%d %%" % roundi(risk)}
	var clueless := Game.present_members().filter(func(d: Dictionary) -> bool: return not Game.is_leader(d) and not Data.unit_templates.get(str(d.vorlage), {}).get("kennt_geheimnis", false))
	drink_info["{gefolge}"] = "" if clueless.is_empty() else "Unter einem Vorwand schickt sie vorher fort: %s. " % Game.names_of(clueless)
	_start_dialog("trinken")


## Seldanna trinkt. Wird sie gesehen, wächst der Verdacht stark und die Leute reagieren.
func _drink() -> void:
	var f := drink_target
	var v: Dictionary = Data.rules.get("verdacht", {})
	var seen := _witnesses(f).filter(func(_w: Dictionary) -> bool: return rng.randi_range(1, 100) <= _sight_chance())
	Game.drink(float(_drink_rules().get("pro_opfer", 50)))
	Game.add_effect("gebissen_%s" % f.data.id, float(_drink_rules().get("opfer_erholung_tage", 5)))
	Game.advance_time(float(_drink_rules().get("dauer_stunden", 0.5)))
	Game.add_suspicion(float(v.get("gesehen" if not seen.is_empty() else "unbemerkt", 5)))
	if seen.is_empty():
		Game.notices.push_front("Niemand hat etwas bemerkt.")
	else:
		Game.notices.push_front("Jemand hat etwas gesehen!")
		var lines: Array = Data.events.get("zeugen_sprueche", ["!"])
		for w in seen.slice(0, 3):
			_say(w, str(lines[rng.randi() % lines.size()]))
	hud.refresh_status()


## Licht je nach Tageszeit, auf die Grundstimmung des Gebiets gelegt.
func _update_daylight() -> void:
	var h := fmod(Game.weltzeit, 24.0)
	var night := Color(0.45, 0.5, 0.78)
	var dusk := Color(1.0, 0.76, 0.6)
	var col := Color.WHITE
	if h < 5.0 or h >= 21.5:
		col = night
	elif h < 6.5:
		col = night.lerp(dusk, (h - 5.0) / 1.5)
	elif h < 8.0:
		col = dusk.lerp(Color.WHITE, (h - 6.5) / 1.5)
	elif h >= 20.0:
		col = dusk.lerp(night, (h - 20.0) / 1.5)
	elif h >= 18.0:
		col = Color.WHITE.lerp(dusk, (h - 18.0) / 2.0)
	tint.color = Color(str(loc.get("stimmung", "#ffffff"))) * col


func _step(v: Vector2) -> bool:
	var np := pos + v
	if can_stand(np):
		pos = np
		return true
	# an Hindernissen entlanggleiten
	var nx := pos + Vector2(v.x, 0)
	if absf(v.x) > 0.0001 and can_stand(nx):
		pos = nx
		return true
	var ny := pos + Vector2(0, v.y)
	if absf(v.y) > 0.0001 and can_stand(ny):
		pos = ny
		return true
	# an kleinen Hindernissen (Laternen, Ecken) seitlich vorbeischieben
	var side := Vector2(-v.y, v.x).normalized()
	for k in [0.15, 0.3, 0.45]:
		for sgn in [1.0, -1.0]:
			var off: Vector2 = side * k * sgn
			if can_stand(pos + off) and can_stand(pos + off + v):
				var mv := off.normalized() * minf(v.length(), off.length())
				if can_stand(pos + mv):
					pos += mv
					return true
	return false


func _place_party(_snap: bool) -> void:
	player.position = world_pos(pos)
	if ghost != null:
		ghost.position = player.position
	if camera != null:
		camera.position = player.position


func _walk_to(target: Vector2i) -> bool:
	var from := _cell_of(pos)
	if not passable(target):
		return false
	var ids := astar.get_id_path(from, target)
	if ids.is_empty():
		return false
	path.clear()
	for i in range(1, ids.size()):
		path.append(Vector2(ids[i]))
	if path.is_empty():
		path.append(Vector2(target))
	return true


# ---------------------------------------------------------------- Eingaben

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if hud.map_is_open():
			hud.toggle_map()
		elif hud.menu_is_open():
			hud.close_menu()
		elif not hud.dialog_open:
			hud.open_menu()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_G, KEY_I]:
		if hud.menu_kind == "gefolge":
			hud.close_menu()
		elif not hud.dialog_open and not hud.menu_is_open() and not hud.map_is_open():
			hud.open_party()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		if hud.menu_kind == "quests":
			hud.close_menu()
		elif not hud.dialog_open and not hud.menu_is_open() and not hud.map_is_open():
			hud.open_quests()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_M, KEY_TAB]:
		if not hud.dialog_open and not hud.menu_is_open():
			hud.toggle_map()
		get_viewport().set_input_as_handled()
		return
	if hud.dialog_open or hud.menu_is_open() or hud.map_is_open() or leaving:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		ask_rest()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_T:
		_ask_drink()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		var f := _nearest_figure()
		var exit := _nearby_exit()
		if not exit.is_empty() and (f.is_empty() or _exit_distance(exit) <= f.p.distance_to(pos) + 0.05):
			_leave(exit)
		elif not f.is_empty():
			_interact(f)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := map_pos(map_view.get_local_mouse_position())
		var c := _cell_of(mp)
		# Klick auf eine Figur (auch auf ihre obere Hälfte, die ein Feld höher gezeichnet wird)
		var fig := _figure_at(c)
		if fig.is_empty():
			fig = _figure_at(c + Vector2i(1, 1))
		if not fig.is_empty():
			if fig.p.distance_to(pos) <= INTERACT_RANGE:
				_interact(fig)
			else:
				var best := _best_neighbor(fig.cell)
				if best != Vector2i(-1, -1) and _walk_to(best):
					pending_interact = fig
		elif passable(c):
			pending_interact = {}
			_walk_to(c)


func _figure_at(c: Vector2i) -> Dictionary:
	for f in figures:
		if f.cell == c and _talkable(f):
			return f
	return {}


func _talkable(f: Dictionary) -> bool:
	return f.data.has("dialog") or f.data.has("spruch") or f.data.has("feldlager")


func _best_neighbor(c: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := 1.0e9
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		var n: Vector2i = c + d
		if passable(n) and Vector2(n).distance_to(pos) < best_d:
			best_d = Vector2(n).distance_to(pos)
			best = n
	return best


func _nearest_figure() -> Dictionary:
	var best := {}
	var best_d := INTERACT_RANGE
	for f in figures:
		if not _talkable(f):
			continue
		var d: float = f.p.distance_to(pos)
		if d <= best_d:
			best_d = d
			best = f
	return best


func _update_prompt() -> void:
	var f := _nearest_figure()
	var exit := _nearby_exit()
	if not exit.is_empty() and (f.is_empty() or _exit_distance(exit) <= f.p.distance_to(pos) + 0.05):
		hud.show_prompt("E / Klick aufs Tor: Weiter nach %s" % Data.location(str(exit.wechsel.ort)).get("name", ""))
	elif f.is_empty():
		hud.show_prompt("")
	else:
		var verb := "Ansehen" if f.data.has("objekt") else ("Sprechen mit" if f.data.has("dialog") else "Ansprechen")
		if f.data.has("feldlager"):
			verb = "Betreten:"
		hud.show_prompt("E / Klick: %s %s%s" % [verb, f.data.get("name", ""), " · T: Trinken" if _can_drink_from(f) else ""])


func _leave(t: Dictionary) -> void:
	if leaving:
		return
	leaving = true
	path.clear()
	var w: Dictionary = t.wechsel
	Game.change_location.call_deferred(str(w.ort), Vector2(float(w.pos[0]), float(w.pos[1])))


func _nearby_exit() -> Dictionary:
	for t in loc.get("ausloeser", []):
		if t.has("wechsel") and _exit_distance(t) <= 1.6:
			return t
	return {}


func _exit_distance(t: Dictionary) -> float:
	var a: Array = t.bereich
	var cx := clampf(pos.x, float(a[0]), float(a[2]))
	var cy := clampf(pos.y, float(a[1]), float(a[3]))
	return Vector2(cx, cy).distance_to(pos)


# ---------------------------------------------------------------- Auslöser

func _in_area(t: Dictionary, c: Vector2i) -> bool:
	var a: Array = t.bereich
	return c.x >= int(a[0]) and c.y >= int(a[1]) and c.x <= int(a[2]) and c.y <= int(a[3])


func _check_triggers() -> void:
	var c := _cell_of(pos)
	var any_inside := false
	for t in loc.get("ausloeser", []):
		var now := _in_area(t, c)
		var active := Game.check(str(t.get("bedingung", "")))
		if now and active:
			any_inside = true
		if now and not inside.get(t.id, false) and active:
			inside[t.id] = true
			path.clear()
			if t.has("wechsel"):
				_leave(t)
				return
			_start_dialog(t.get("dialog"))
			return
		inside[t.id] = now
	if not any_inside:
		last_outside = pos


# ---------------------------------------------------------------- Dialoge

func _interact(f: Dictionary) -> void:
	path.clear()
	if f.p.distance_to(pos) > INTERACT_RANGE + 0.8:
		return
	if f.moving:
		f.wait = maxf(f.wait, 4.0)
	if f.data.has("feldlager"):
		hud.open_camp("lager")
	elif f.data.has("dialog"):
		_start_dialog(f.data.get("dialog"))
	elif f.data.has("spruch"):
		var lines: Array = f.data.spruch
		_say(f, str(lines[rng.randi() % lines.size()]))


## dialog kann eine ID sein oder eine Liste [{"wenn": flag, "id": ...}, ...].
func _start_dialog(dialog: Variant) -> void:
	var id := ""
	if dialog is Array:
		for entry in dialog:
			if Game.check(str(entry.get("wenn", ""))):
				id = str(entry.id)
				break
	else:
		id = str(dialog)
	if not Data.dialogues.has(id):
		push_warning("Dialog fehlt: %s" % id)
		return
	dialog_id = id
	_show_node("start")


func _show_node(node_id: String) -> void:
	dialog_node = Data.dialogues[dialog_id].get(node_id, {})
	dialog_opts = []
	for o in dialog_node.get("optionen", []):
		if Game.check(str(o.get("bedingung", ""))):
			dialog_opts.append(o)
	if dialog_opts.is_empty():
		var implicit := {"text": "Weiter" if dialog_node.has("weiter") else "Ende"}
		for k in ["weiter", "setze", "kampf", "zurueck", "handel", "lehrer", "annehmen", "abgeben", "gib", "nimm", "zeit", "unterkunft", "trinken"]:
			if dialog_node.has(k):
				implicit[k] = dialog_node[k]
		if not dialog_node.has("weiter"):
			implicit["ende"] = true
		dialog_opts.append(implicit)
	var texts: Array = dialog_opts.map(func(o: Dictionary) -> String: return Game.fill_text(str(o.text)))
	var allowed: Array = dialog_opts.map(_affordable)
	var body := Game.fill_text(str(dialog_node.get("text", "")))
	for k in drink_info:
		body = body.replace(k, drink_info[k])
	hud.show_dialog(str(dialog_node.get("sprecher", "")), body, texts, allowed)


## Kann sich die Gruppe diese Antwort leisten (Geld, Gegenstände, Zimmerpreis)?
func _affordable(o: Dictionary) -> bool:
	var n: Dictionary = o.get("nimm", {})
	if Game.geld < int(n.get("geld", 0)):
		return false
	for e in n.get("gegenstaende", []):
		if Game.count_item(str(e.id)) < int(e.get("anzahl", 1)):
			return false
	return true


## Führt Quests, Geschenke, Kosten und vergehende Zeit einer Antwort aus.
func _apply_option(o: Dictionary) -> void:
	if o.has("annehmen"):
		Quests.accept(str(o.annehmen))
	if o.has("abgeben"):
		Quests.complete(str(o.abgeben))
	var n: Dictionary = o.get("nimm", {})
	Game.geld -= int(n.get("geld", 0))
	for e in n.get("gegenstaende", []):
		Game.remove_items(str(e.id), int(e.get("anzahl", 1)))
	var g: Dictionary = o.get("gib", {})
	Game.geld += int(g.get("geld", 0))
	var got: Array = [Items.format_money(int(g.geld))] if g.has("geld") else []
	for e in g.get("gegenstaende", []):
		Game.add_item(str(e.id), int(e.get("anzahl", 1)))
		got.append("%d× %s" % [int(e.get("anzahl", 1)), Items.name_of(str(e.id))])
	if not got.is_empty():
		Game.notices.append("Erhalten: %s" % ", ".join(got))
	if o.has("zeit"):
		Game.advance_time(float(o.zeit))
	hud.refresh_money()


func _on_option(i: int) -> void:
	if i < 0 or i >= dialog_opts.size():
		return
	var o: Dictionary = dialog_opts[i]
	if not _affordable(o):
		return
	_apply_option(o)
	if o.has("setze"):
		var fl: Variant = o.setze
		for name in (fl if fl is Array else [fl]):
			Game.set_flag(str(name))
	if o.get("zurueck", false):
		pos = last_outside
		Game.position = pos
		_place_party(true)
		for t in loc.get("ausloeser", []):
			inside[t.id] = _in_area(t, _cell_of(pos))
	if o.has("kampf"):
		hud.hide_dialog()
		Game.start_battle.call_deferred(str(o.kampf))
		return
	if o.has("unterkunft"):
		hud.hide_dialog()
		if str(o.unterkunft) == "lager":
			_pitch_camp()
		else:
			hud.open_camp(str(o.unterkunft))
		return
	if o.has("trinken"):
		hud.hide_dialog()
		_drink()
		return
	if o.has("handel"):
		hud.hide_dialog()
		hud.open_shop(str(o.handel))
		return
	if o.has("lehrer"):
		hud.hide_dialog()
		hud.open_teacher(str(o.lehrer))
		return
	if o.has("weiter"):
		_show_node(str(o.weiter))
	else:
		hud.hide_dialog()


# ---------------------------------------------------------------- Stadtleben

func _update_npcs(delta: float) -> void:
	for f in figures:
		if not f.moving or f.node == null:
			continue
		if f.wait > 0.0:
			f.wait -= delta
			f.node.lift = 0.0
			continue
		if f.path.is_empty():
			_pick_target(f)
			if f.path.is_empty():
				f.wait = rng.randf_range(1.0, 3.0)
				continue
		var target: Vector2 = f.path[0]
		if target.distance_to(pos) < 0.8:
			f.wait = 0.5
			continue
		var to: Vector2 = target - f.p
		var step: float = f.speed * delta
		if to.length() <= step:
			f.p = target
			f.path.pop_front()
			if f.path.is_empty():
				f.wait = rng.randf_range(float(f.pause[0]), float(f.pause[1]))
		else:
			f.p += to.normalized() * step
		f.cell = _cell_of(f.p)
		f.phase += delta * 9.0
		f.node.position = world_pos(f.p)
		f.node.lift = absf(sin(f.phase)) * 2.2


func _pick_target(f: Dictionary) -> void:
	var target := Vector2i(-1, -1)
	var d: Dictionary = f.data
	if d.has("route"):
		var route: Array = d.route
		f.route_i = (int(f.route_i) + 1) % route.size()
		target = Vector2i(int(route[f.route_i][0]), int(route[f.route_i][1]))
	else:
		var a: Array = d.wandern
		for i in 12:
			var c := Vector2i(rng.randi_range(int(a[0]), int(a[2])), rng.randi_range(int(a[1]), int(a[3])))
			if passable(c) and c != f.cell:
				target = c
				break
	if target == Vector2i(-1, -1) or not passable(target) or not passable(f.cell):
		return
	var ids := astar.get_id_path(f.cell, target)
	f.path = []
	for i in range(1, ids.size()):
		f.path.append(Vector2(ids[i]))


func _update_barks(delta: float) -> void:
	bark_t -= delta
	if bark_t > 0.0:
		return
	bark_t = rng.randf_range(4.0, 8.0)
	var pool: Array = []
	for f in figures:
		if f.data.has("spruch") and not f.data.has("objekt") and f.p.distance_to(pos) < 8.0 and not is_instance_valid(f.bubble) \
				and _building_of(f.cell) == _building_of(_cell_of(pos)):
			pool.append(f)
	if pool.is_empty():
		return
	var f: Dictionary = pool[rng.randi() % pool.size()]
	var lines: Array = f.data.spruch
	# Bei Verdacht wird in der Stadt getuschelt.
	if Game.check("verdacht:25") and rng.randf() < 0.4:
		lines = Data.events.get("geruechte", lines)
	_say(f, str(lines[rng.randi() % lines.size()]))


## Sprechblase über einer Figur.
func _say(f: Dictionary, text: String) -> void:
	if f.node == null:
		return
	if is_instance_valid(f.bubble):
		f.bubble.queue_free()
	var bubble := UiKit.panel(UiKit.C_GOLD)
	bubble.z_index = 100
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := UiKit.label(text, 13, UiKit.C_TEXT)
	var w := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	if w > 240.0:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(240, 0)
	bubble.add_child(lbl)
	f.node.add_child(bubble)
	var place := func() -> void:
		bubble.position = Vector2(-bubble.size.x / 2.0, -72.0 - bubble.size.y)
	bubble.resized.connect(place)
	place.call()
	f.bubble = bubble
	var tw := bubble.create_tween()
	tw.tween_interval(3.0 + text.length() * 0.03)
	tw.tween_property(bubble, "modulate:a", 0.0, 0.4)
	tw.tween_callback(bubble.queue_free)


func _update_buildings(delta: float) -> void:
	if buildings.is_empty() or player == null:
		return
	var c := _cell_of(pos)
	var head := player.position + Vector2(0, -28)
	for b in buildings:
		var inside_b: bool = b.contains(c)
		# verdeckt nur, wenn Seldanna nördlich/westlich davon steht (also dahinter)
		var hidden: bool = not inside_b and pos.x < b.x2 + 0.5 and pos.y < b.y2 + 0.5 and b.covers(head)
		b.update_view(inside_b, hidden, delta)


func _check_district(first: bool) -> void:
	var c := _cell_of(pos)
	var name := ""
	for z in loc.get("bezirke", []):
		var a: Array = z.bereich
		if c.x >= int(a[0]) and c.y >= int(a[1]) and c.x <= int(a[2]) and c.y <= int(a[3]):
			name = str(z.name)
			break
	for b in buildings:
		if b.is_interior(c) and b.def.has("name"):
			name = str(b.def.name)
			break
	if name == district and not first:
		return
	district = name
	var place := str(loc.get("name", ""))
	hud.set_place(place + ("  ·  " + name if name != "" else ""))
	if first:
		hud.show_toast(place)
	elif name != "":
		hud.show_toast(name)


func _building_of(c: Vector2i) -> int:
	for i in buildings.size():
		if buildings[i].contains(c):
			return i
	return -1
