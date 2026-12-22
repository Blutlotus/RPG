extends Control
## Übersichtskarte des aktuellen Gebiets (Taste M). Zeigt Gelände, Gebäude mit
## Namen, Stadtviertel, Ausgänge, wichtige Personen, Questziele und Seldannas Position.

const MapView := preload("res://scripts/map_view.gd")

var ow
var a := 7.0


func _ready() -> void:
	a = clampf(820.0 / float(ow.width + ow.height), 4.0, 13.0)
	custom_minimum_size = Vector2((ow.width + ow.height) * a, (ow.width + ow.height) * a / 2.0 + 4.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _p(x: float, y: float) -> Vector2:
	return Vector2((x - y) * a + ow.height * a, (x + y) * a / 2.0 + a / 2.0 + 2.0)


func _diamond(x: float, y: float, k: float = 1.0) -> PackedVector2Array:
	var c := _p(x, y)
	return PackedVector2Array([c + Vector2(0, -a / 2.0 * k), c + Vector2(a * k, 0), c + Vector2(0, a / 2.0 * k), c + Vector2(-a * k, 0)])


func _text(at: Vector2, text: String, size: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w / 2.0, -size / 3.0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, 0.9))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw() -> void:
	if ow == null:
		return
	for y in ow.height:
		for x in ow.width:
			var ch: String = ow.tile_char(Vector2i(x, y))
			var col := Color(MapView.TILE_COLORS.get(ch, "4a5631"))
			if ch in ["f", "t"]:
				col = col.darkened(0.25)
			elif ch in ["B", "F", "T", "G"]:
				col = Color("8a8378")
			draw_colored_polygon(_diamond(x, y, 1.02), col)
	for b in ow.buildings:
		var poly := PackedVector2Array([_p(b.x1 - 0.5, b.y1 - 0.5), _p(b.x2 + 0.5, b.y1 - 0.5), _p(b.x2 + 0.5, b.y2 + 0.5), _p(b.x1 - 0.5, b.y2 + 0.5)])
		draw_colored_polygon(poly, b.roof_col)
		poly.append(poly[0])
		draw_polyline(poly, b.roof_col.darkened(0.5), 1.0)
		for d in b.doors:
			if b.doors[d]:
				draw_colored_polygon(_diamond(d.x, d.y, 0.6), Color("c8a15a"))
	for z in ow.loc.get("bezirke", []):
		if str(z.name) == "" or not z.get("karte", true):
			continue
		var r: Array = z.bereich
		_text(_p((float(r[0]) + float(r[2])) / 2.0, (float(r[1]) + float(r[3])) / 2.0), str(z.name), 15, Color(UiKit.C_GOLD, 0.75))
	for b in ow.buildings:
		if b.def.has("name"):
			_text(_p((b.x1 + b.x2) / 2.0, (b.y1 + b.y2) / 2.0) + Vector2(0, -2), str(b.def.name), 11, UiKit.C_TEXT)
	for t in ow.loc.get("ausloeser", []):
		var label := ""
		if t.has("wechsel"):
			label = str(Data.location(str(t.wechsel.ort)).get("name", ""))
		elif t.has("karte"):
			label = str(t.karte)
		if label != "":
			var r: Array = t.bereich
			var c := _p((float(r[0]) + float(r[2])) / 2.0, (float(r[1]) + float(r[3])) / 2.0)
			draw_circle(c, a * 0.6, Color("c8a15a"))
			_text(c + Vector2(0, -a * 1.6), "nach " + label, 12, UiKit.C_GOLD)
	for f in ow.figures:
		if f.data.has("dialog") and not f.data.has("objekt"):
			draw_circle(_p(f.p.x, f.p.y), a * 0.35, Color("e0c27a"))
	for id in Quests.active_ids():
		var d := Quests.get_def(id)
		if d.has("ort") and not Quests.is_ready(id):
			var q := _p(float(d.ort[0]), float(d.ort[1]))
			draw_colored_polygon(PackedVector2Array([q + Vector2(0, -9), q + Vector2(7, 0), q + Vector2(0, 9), q + Vector2(-7, 0)]), Color("ffd34d"))
			_text(q + Vector2(0, 16), str(d.titel), 12, Color("ffd34d"))
	if str(Game.camp.get("ort", "")) == Game.location:
		var cp := _p(float(Game.camp.pos[0]), float(Game.camp.pos[1]))
		draw_colored_polygon(PackedVector2Array([cp + Vector2(-8, 5), cp + Vector2(0, -9), cp + Vector2(8, 5)]), Color("e07a2a"))
		_text(cp + Vector2(0, 16), "Feldlager", 12, Color("ffb070"))
	var me := _p(ow.pos.x, ow.pos.y)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
	draw_circle(me, a * (0.9 + 0.3 * pulse), Color(0.8, 0.1, 0.15, 0.35))
	draw_circle(me, a * 0.55, Color("d0303a"))
	_text(me + Vector2(0, -a * 1.8), str(Data.unit_templates.get(str(Game.map_leader().vorlage), {}).get("kurzname", "")), 12, Color("ff8a8a"))
