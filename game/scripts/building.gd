extends Node2D
## Ein begehbares Gebäude der Overworld (Platzhaltergrafik).
##
## Die Wände bestehen aus einzelnen Stücken pro Feld, damit Figuren richtig
## davor oder dahinter gezeichnet werden. Dieser Knoten selbst zeichnet das Dach.
## Betritt Seldanna das Gebäude, verschwindet das Dach und die vorderen Wände
## werden niedrig, damit man hineinsehen kann. Steht sie hinter dem Gebäude,
## wird es durchscheinend.

const TW := 80.0
const TH := 40.0
const STUB := 9.0
const DOOR_H := 46.0
const PITCH := 30.0


class WallPiece:
	extends Node2D
	var b
	var cell := Vector2i.ZERO
	var door := false
	var closed_door := false
	var front := false

	func _draw() -> void:
		b.draw_piece(self)


var def: Dictionary = {}
var x1 := 0
var y1 := 0
var x2 := 0
var y2 := 0
var wall_h := 54.0
var wall_col := Color("8a7560")
var inner_col := Color("6f6150")
var roof_col := Color("6e2f22")
var timber := false
var doors := {}
var pieces: Array = []
var cut := 0.0
var fade := 1.0
var _cut_target := 0.0
var _fade_target := 1.0
var silhouette := PackedVector2Array()
var _origin := Vector2.ZERO


## d: Eintrag aus der Ortsdatei, owner: die Overworld (für Bildschirmpositionen),
## layer: die sortierte Ebene, in die die Wandstücke kommen.
func setup(d: Dictionary, layer: Node2D) -> void:
	def = d
	var r: Array = d.bereich
	x1 = int(r[0])
	y1 = int(r[1])
	x2 = int(r[2])
	y2 = int(r[3])
	wall_h = float(d.get("hoehe", 54))
	wall_col = Color(str(d.get("wand", "#8a7560")))
	inner_col = Color(str(d.get("innenwand", "#6f6150")))
	roof_col = Color(str(d.get("dach", "#6e2f22")))
	timber = bool(d.get("fachwerk", false))
	for t in d.get("tueren", []):
		doors[Vector2i(int(t[0]), int(t[1]))] = not bool(d.get("verschlossen", false))
	_origin = _ground(x2, y2) + Vector2(0, TH / 2.0 - 1.0)
	position = _origin
	for y in range(y1, y2 + 1):
		for x in range(x1, x2 + 1):
			if x != x1 and x != x2 and y != y1 and y != y2:
				continue
			var p := WallPiece.new()
			p.b = self
			p.cell = Vector2i(x, y)
			p.front = x == x2 or y == y2
			if doors.has(p.cell):
				p.door = doors[p.cell]
				p.closed_door = not doors[p.cell]
			p.position = _ground(x, y) - Vector2(0, 1.0 if p.door else 0.0)
			layer.add_child(p)
			pieces.append(p)
	silhouette = Geometry2D.convex_hull(_outline_points())
	if d.get("schornstein", false):
		_add_smoke()


func contains(c: Vector2i) -> bool:
	return c.x >= x1 and c.x <= x2 and c.y >= y1 and c.y <= y2


func is_interior(c: Vector2i) -> bool:
	return c.x > x1 and c.x < x2 and c.y > y1 and c.y < y2


## Felder, auf denen man nicht stehen kann (Wände und verschlossene Türen).
func solid_cells() -> Array:
	var out: Array = []
	for p in pieces:
		if not p.door:
			out.append(p.cell)
	return out


## Wird jedes Bild von der Overworld aufgerufen.
func update_view(player_inside: bool, player_hidden: bool, delta: float) -> void:
	_cut_target = 1.0 if player_inside else 0.0
	_fade_target = 0.3 if (player_hidden and not player_inside) else 1.0
	var k := minf(1.0, delta * 8.0)
	if absf(cut - _cut_target) > 0.001:
		cut = lerpf(cut, _cut_target, k) if absf(cut - _cut_target) > 0.01 else _cut_target
		for p in pieces:
			if p.front:
				p.queue_redraw()
	if absf(fade - _fade_target) > 0.001:
		fade = lerpf(fade, _fade_target, k) if absf(fade - _fade_target) > 0.01 else _fade_target
		for p in pieces:
			p.modulate.a = fade
	modulate.a = fade * (1.0 - cut)


## Liegt ein Bildschirmpunkt (in Weltkoordinaten) im Umriss des Gebäudes?
func covers(screen_point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(screen_point - _origin, silhouette)


# ---------------------------------------------------------------- Geometrie

func _ground(x: float, y: float) -> Vector2:
	return Vector2((x - y) * TW / 2.0, (x + y) * TH / 2.0)


## Punkt auf dem Gitter (gx, gy) in Höhe h, relativ zu diesem Knoten.
func _pt(gx: float, gy: float, h: float) -> Vector2:
	return _ground(gx, gy) - Vector2(0, h) - _origin


func _roof_shape() -> Dictionary:
	var ax := x1 - 0.5
	var ay := y1 - 0.5
	var bx := x2 + 0.5
	var by := y2 + 0.5
	var ex := bx - ax
	var ey := by - ay
	var half := minf(ex, ey) / 2.0
	var rise := minf(half * PITCH, 95.0)
	var r1: Vector2
	var r2: Vector2
	if ex >= ey:
		var ym := (ay + by) / 2.0
		r1 = Vector2(ax + half, ym)
		r2 = Vector2(bx - half, ym)
	else:
		var xm := (ax + bx) / 2.0
		r1 = Vector2(xm, ay + half)
		r2 = Vector2(xm, by - half)
	return {"a": Vector2(ax, ay), "b": Vector2(bx, ay), "c": Vector2(bx, by), "d": Vector2(ax, by), "r1": r1, "r2": r2, "rise": rise, "along_x": ex >= ey}


func _outline_points() -> PackedVector2Array:
	var s := _roof_shape()
	var out := PackedVector2Array()
	for k in ["a", "b", "c", "d"]:
		out.append(_pt(s[k].x, s[k].y, 0.0))
		out.append(_pt(s[k].x, s[k].y, wall_h))
	out.append(_pt(s.r1.x, s.r1.y, wall_h + s.rise))
	out.append(_pt(s.r2.x, s.r2.y, wall_h + s.rise))
	return out


# ---------------------------------------------------------------- Zeichnen: Dach

func _draw() -> void:
	var s := _roof_shape()
	var h: float = wall_h
	var top: float = wall_h + s.rise
	var A := _pt(s.a.x, s.a.y, h)
	var B := _pt(s.b.x, s.b.y, h)
	var C := _pt(s.c.x, s.c.y, h)
	var D := _pt(s.d.x, s.d.y, h)
	var R1 := _pt(s.r1.x, s.r1.y, top)
	var R2 := _pt(s.r2.x, s.r2.y, top)
	var lit := roof_col.lightened(0.12)
	var mid := roof_col
	var shade := roof_col.darkened(0.3)
	if s.along_x:
		_face([A, B, R2, R1], lit)
		_face([A, D, R1], roof_col.lightened(0.05))
		_face([D, C, R2, R1], mid, [D, C], [R1, R2])
		_face([B, C, R2], shade, [C, B], [R2, R2])
	else:
		_face([A, D, R2, R1], roof_col.lightened(0.05))
		_face([A, B, R1], lit)
		_face([B, C, R2, R1], shade, [C, B], [R2, R1])
		_face([D, C, R2], mid, [D, C], [R2, R2])
	draw_line(R1, R2, roof_col.darkened(0.45), 2.0)
	if def.get("schornstein", false):
		var base := R1.lerp(D, 0.35)
		draw_rect(Rect2(base.x - 6, base.y - 22, 12, 22), Color("5b524a"))
		draw_rect(Rect2(base.x - 7, base.y - 24, 14, 4), Color("4a433d"))


func _face(pts: Array, col: Color, eave: Array = [], ridge: Array = []) -> void:
	draw_colored_polygon(PackedVector2Array(pts), col)
	# Dachziegel-Reihen parallel zur Traufe
	if eave.size() == 2 and ridge.size() == 2:
		for i in range(1, 5):
			var t := float(i) / 5.0
			draw_line(eave[0].lerp(ridge[0], t), eave[1].lerp(ridge[1], t), col.darkened(0.18), 1.0)


func _add_smoke() -> void:
	var s := _roof_shape()
	var R1 := _pt(s.r1.x, s.r1.y, wall_h + s.rise)
	var D := _pt(s.d.x, s.d.y, wall_h)
	var p := CPUParticles2D.new()
	p.position = R1.lerp(D, 0.35) + Vector2(0, -26)
	p.amount = 10
	p.lifetime = 3.2
	p.direction = Vector2(0.3, -1)
	p.spread = 12.0
	p.gravity = Vector2(4, -6)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 14.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.53, 0.5, 0.45))
	grad.set_color(1, Color(0.4, 0.4, 0.4, 0.0))
	p.color_ramp = grad
	add_child(p)


# ---------------------------------------------------------------- Zeichnen: Wände

func draw_piece(p: WallPiece) -> void:
	var hw := TW / 2.0
	var hh := TH / 2.0
	var h := wall_h
	if p.front:
		h = lerpf(wall_h, STUB, cut)
	var left_out: bool = p.cell.y == y2
	var right_out: bool = p.cell.x == x2
	var lcol := (wall_col.darkened(0.12) if left_out else inner_col.lightened(0.05))
	var rcol := (wall_col.darkened(0.38) if right_out else inner_col.darkened(0.15))
	var top_col := wall_col.darkened(0.5)
	var lo := 0.0
	if p.door:
		lo = DOOR_H
		if h <= lo:
			return
	# linke Fläche (zeigt nach Südwesten), rechte Fläche (nach Südosten), Oberseite
	p.draw_colored_polygon(_quad(Vector2(-hw, 0), Vector2(0, hh), lo, h), lcol)
	p.draw_colored_polygon(_quad(Vector2(0, hh), Vector2(hw, 0), lo, h), rcol)
	var t := Vector2(0, -h)
	p.draw_colored_polygon(PackedVector2Array([t + Vector2(0, -hh), t + Vector2(hw, 0), t + Vector2(0, hh), t + Vector2(-hw, 0)]), top_col)
	if p.door:
		# Türrahmen
		p.draw_line(Vector2(-hw, -lo), Vector2(0, hh - lo), wall_col.darkened(0.6), 3.0)
		return
	if h < 20.0:
		return
	if left_out:
		_details(p, Vector2(-hw, 0), Vector2(0, hh), h, wall_col.darkened(0.12))
	if right_out:
		_details(p, Vector2(0, hh), Vector2(hw, 0), h, wall_col.darkened(0.38))


func _quad(a: Vector2, b: Vector2, lo: float, hi: float) -> PackedVector2Array:
	return PackedVector2Array([a - Vector2(0, lo), b - Vector2(0, lo), b - Vector2(0, hi), a - Vector2(0, hi)])


## Punkt auf einer Wandfläche: u = entlang der Wand (0..1), v = Höhe in Pixeln.
func _on(a: Vector2, b: Vector2, u: float, v: float) -> Vector2:
	return a.lerp(b, u) - Vector2(0, v)


func _details(p: WallPiece, a: Vector2, b: Vector2, h: float, base: Color) -> void:
	# Sockel
	p.draw_colored_polygon(_quad(a, b, 0.0, 6.0), base.darkened(0.25))
	if timber:
		var beam := Color("3a2a1c")
		p.draw_line(_on(a, b, 0.0, 0.0), _on(a, b, 0.0, h), beam, 2.0)
		p.draw_line(_on(a, b, 0.0, h * 0.5), _on(a, b, 1.0, h * 0.5), beam, 2.0)
		p.draw_line(_on(a, b, 0.0, h - 1.0), _on(a, b, 1.0, h - 1.0), beam, 2.0)
	if p.closed_door:
		var door := PackedVector2Array([_on(a, b, 0.3, 0.0), _on(a, b, 0.7, 0.0), _on(a, b, 0.7, 36.0), _on(a, b, 0.3, 36.0)])
		p.draw_colored_polygon(door, Color("4a3220"))
		p.draw_polyline(door, Color("2a1c12"), 1.5)
		p.draw_circle(_on(a, b, 0.62, 18.0), 1.5, Color("c8a15a"))
		return
	var rows := 1 if h < 75.0 else 2
	for r in rows:
		if (p.cell.x + p.cell.y + r) % 2 != 0:
			continue
		var v0 := 22.0 + r * 34.0
		var win := PackedVector2Array([_on(a, b, 0.32, v0), _on(a, b, 0.68, v0), _on(a, b, 0.68, v0 + 14.0), _on(a, b, 0.32, v0 + 14.0)])
		var lit_win := (p.cell.x * 3 + p.cell.y * 5 + r) % 3 == 0
		p.draw_colored_polygon(win, Color("e0a050", 0.85) if lit_win else Color("231a14"))
		p.draw_polyline(win, Color("2a1c12"), 1.5)
