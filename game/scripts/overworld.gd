extends Node2D
## Frei begehbare Overworld. Seldanna läuft per Klick (mit Wegfindung) oder
## mit WASD/Pfeiltasten, die Gefährten folgen ihr. Figuren lassen sich ansprechen,
## Auslöser-Bereiche starten Dialoge, Dialoge können Kämpfe starten.

const MapView := preload("res://scripts/map_view.gd")
const Prop := preload("res://scripts/prop.gd")
const OwHud := preload("res://scripts/overworld_hud.gd")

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
var followers: Array = []
var trail: Array = []
var figures: Array = []
var solid := {}
var inside := {}
var last_outside := Vector2.ZERO
var astar := AStarGrid2D.new()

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
	map_view = MapView.new()
	map_view.battle = self
	add_child(map_view)
	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)
	_spawn_props()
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
	pos = Game.position
	if not can_stand(pos):
		pos = _nearest_free(Vector2i(roundi(pos.x), roundi(pos.y)))
	last_outside = pos
	for t in loc.get("ausloeser", []):
		inside[t.id] = _in_area(t, _cell_of(pos))
	_place_party(true)
	camera.position = player.position
	camera.reset_smoothing()


# ---------------------------------------------------------------- Karte

func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < width and c.y < height


func tile_char(c: Vector2i) -> String:
	return str(tiles[c.y])[c.x]


func terrain(c: Vector2i) -> Dictionary:
	var ch := tile_char(c)
	var over: Dictionary = loc.get("gelaende", {})
	if over.has(ch):
		return over[ch]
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
	var kinds := {"f": "tree", "r": "rock", "B": "wall", "G": "gate", "H": "house"}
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


func _spawn_figures() -> void:
	for f in loc.get("figuren", []):
		if f.has("versteckt_wenn") and Game.check(str(f.versteckt_wenn)):
			continue
		var c := Vector2i(int(f.pos[0]), int(f.pos[1]))
		var node: Node2D
		if f.has("objekt"):
			if str(f.objekt) == "schild":
				var p := Prop.new()
				p.kind = "sign"
				node = p
		else:
			var u := Unit.new()
			var tpl := {"name": f.get("name", ""), "aussehen": f.get("aussehen", {}), "waffe": f.get("waffe", "")}
			u.setup(-1, str(f.id), tpl, "gegner" if f.get("feind", false) else "npc")
			u.show_status = false
			node = u
		if node != null:
			node.position = cell_pos(c)
			entities.add_child(node)
		if not f.has("objekt") or str(f.objekt) == "schild":
			solid[c] = true
		figures.append({"data": f, "cell": c})


func _spawn_party() -> void:
	for i in Game.roster.size():
		var d: Dictionary = Game.roster[i]
		var tpl_id := str(d.get("vorlage", ""))
		var u := Unit.new()
		u.setup(i, tpl_id, Data.unit_templates.get(tpl_id, {}), "spieler")
		u.apply_saved(d)
		u.show_status = false
		entities.add_child(u)
		if i == 0:
			player = u
		else:
			followers.append(u)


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
	if hud.dialog_open or hud.menu_is_open():
		return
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
	_update_prompt()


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
	return false


func _place_party(snap: bool) -> void:
	player.position = world_pos(pos)
	if trail.is_empty() or trail[-1].distance_to(pos) > 0.15:
		trail.append(pos)
		if trail.size() > 120:
			trail.pop_front()
	for i in followers.size():
		var idx := trail.size() - 1 - (i + 1) * 6
		var target: Vector2 = trail[maxi(0, idx)] if not snap else pos + Vector2(0.5 * (i + 1), 0.5 * (i + 1))
		if snap and not can_stand(target):
			target = pos
		followers[i].position = world_pos(target)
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
		if hud.menu_is_open():
			hud.close_menu()
		elif not hud.dialog_open:
			hud.open_menu()
		get_viewport().set_input_as_handled()
		return
	if hud.dialog_open or hud.menu_is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_SPACE, KEY_ENTER]:
		var f := _nearest_figure()
		if not f.is_empty():
			_interact(f)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := map_pos(map_view.get_local_mouse_position())
		var c := _cell_of(mp)
		# Klick auf eine Figur (auch auf ihre obere Hälfte, die ein Feld höher gezeichnet wird)
		var fig := _figure_at(c)
		if fig.is_empty():
			fig = _figure_at(c + Vector2i(1, 1))
		if not fig.is_empty():
			if Vector2(fig.cell).distance_to(pos) <= INTERACT_RANGE:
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
		if f.cell == c:
			return f
	return {}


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
		var d := Vector2(f.cell).distance_to(pos)
		if d <= best_d:
			best_d = d
			best = f
	return best


func _update_prompt() -> void:
	var f := _nearest_figure()
	if f.is_empty():
		hud.show_prompt("")
	else:
		var verb := "Ansehen" if f.data.has("objekt") else "Sprechen mit"
		hud.show_prompt("E / Klick: %s %s" % [verb, f.data.get("name", "")])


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
			_start_dialog(t.get("dialog"))
			return
		inside[t.id] = now
	if not any_inside:
		last_outside = pos


# ---------------------------------------------------------------- Dialoge

func _interact(f: Dictionary) -> void:
	path.clear()
	_start_dialog(f.data.get("dialog"))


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
		for k in ["weiter", "setze", "kampf", "zurueck"]:
			if dialog_node.has(k):
				implicit[k] = dialog_node[k]
		if not dialog_node.has("weiter"):
			implicit["ende"] = true
		dialog_opts.append(implicit)
	var texts: Array = dialog_opts.map(func(o: Dictionary) -> String: return str(o.text))
	hud.show_dialog(str(dialog_node.get("sprecher", "")), str(dialog_node.get("text", "")), texts)


func _on_option(i: int) -> void:
	if i < 0 or i >= dialog_opts.size():
		return
	var o: Dictionary = dialog_opts[i]
	if o.has("setze"):
		var fl: Variant = o.setze
		for name in (fl if fl is Array else [fl]):
			Game.set_flag(str(name))
	if o.get("zurueck", false):
		pos = last_outside
		Game.position = pos
		trail.clear()
		_place_party(true)
		for t in loc.get("ausloeser", []):
			inside[t.id] = _in_area(t, _cell_of(pos))
	if o.has("kampf"):
		hud.hide_dialog()
		Game.start_battle.call_deferred(str(o.kampf))
		return
	if o.has("weiter"):
		_show_node(str(o.weiter))
	else:
		hud.hide_dialog()
