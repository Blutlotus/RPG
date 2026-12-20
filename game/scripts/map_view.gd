extends Node2D
## Zeichnet den Boden des isometrischen Schlachtfelds und alle Markierungen
## (Bewegungsreichweite, Ziele, Mauszeiger, Pfad).

const TILE_COLORS := {
	".": "4a5631", "p": "75634a", "f": "36462b", "h": "6a5f3e",
	"b": "203d4e", "r": "4a4842", "w": "1d3a4b",
	"c": "8a7a3a", "B": "4b4640", "G": "5b5650", "H": "4a5631",
	"s": "5b5650", "g": "3f3524", "k": "6b5238", "i": "5e4630", "j": "57524c",
	"d": "5c4a36", "t": "4a5631", "T": "4b4640", "F": "4b4640",
}
const EARTH := Color("3a2e24")
const EDGE_DEPTH := 18.0

var battle


func _diamond(c: Vector2, k: float = 1.0) -> PackedVector2Array:
	var hw: float = battle.TW / 2.0 * k
	var hh: float = battle.TH / 2.0 * k
	return PackedVector2Array([c + Vector2(0, -hh), c + Vector2(hw, 0), c + Vector2(0, hh), c + Vector2(-hw, 0)])


func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	q.append(p[0])
	return q


func _draw() -> void:
	var b = battle
	var hw: float = b.TW / 2.0
	var hh: float = b.TH / 2.0
	# Von hinten nach vorne zeichnen, damit erhöhte Felder richtig überlappen.
	for s in range(b.width + b.height - 1):
		for x in range(b.width):
			var y := s - x
			if y < 0 or y >= b.height:
				continue
			var c := Vector2i(x, y)
			var ch: String = b.tile_char(c)
			var top: Vector2 = b.cell_pos(c)
			var raise: float = b.cell_ground(c).y - top.y
			var n := float(((x * 7919) ^ (y * 104729)) % 7) / 7.0
			var base := Color(TILE_COLORS.get(ch, "4a5631")).lightened(n * 0.05)
			# Seitenflächen: erhöhte Felder und die vordere Kante der Karte
			var dl := raise + (EDGE_DEPTH if y == b.height - 1 else 0.0)
			var dr := raise + (EDGE_DEPTH if x == b.width - 1 else 0.0)
			if dl > 0.0:
				draw_colored_polygon(PackedVector2Array([top + Vector2(-hw, 0), top + Vector2(0, hh), top + Vector2(0, hh + dl), top + Vector2(-hw, dl)]), EARTH.darkened(0.15))
			if dr > 0.0:
				draw_colored_polygon(PackedVector2Array([top + Vector2(0, hh), top + Vector2(hw, 0), top + Vector2(hw, dr), top + Vector2(0, hh + dr)]), EARTH.darkened(0.4))
			draw_colored_polygon(_diamond(top), base)
			match ch:
				"w":
					draw_line(top + Vector2(-14, -3), top + Vector2(-2, -3), Color("356a82"), 1.5)
					draw_line(top + Vector2(4, 5), top + Vector2(16, 5), Color("356a82"), 1.5)
				"b":
					draw_colored_polygon(_diamond(top, 0.8), Color("6b4a2b"))
					for i in range(-2, 3):
						var o := Vector2(i * 6.0, i * 3.0)
						draw_line(top + o + Vector2(-10, 5), top + o + Vector2(10, -5), Color("4a3220"), 1.0)
				".":
					if n > 0.55:
						draw_line(top + Vector2(-8, 2), top + Vector2(-7, -3), Color("5f6e3d"), 1.0)
						draw_line(top + Vector2(9, -4), top + Vector2(10, -9), Color("5f6e3d"), 1.0)
				"p":
					draw_circle(top + Vector2(-6, 2), 1.5, Color("8a7658"))
					draw_circle(top + Vector2(8, -3), 1.2, Color("8a7658"))
				"s", "G":
					var dc := base.darkened(0.18)
					for o in [Vector2(-16, 0), Vector2(0, -8), Vector2(0, 8), Vector2(16, 0)]:
						draw_polyline(_closed(_diamond(top + o * 0.9, 0.36)), dc, 1.0)
				"j":
					draw_line(top + Vector2(-hw * 0.5, -hh * 0.5), top + Vector2(hw * 0.5, hh * 0.5), base.darkened(0.2), 1.0)
					draw_line(top + Vector2(hw * 0.5, -hh * 0.5), top + Vector2(-hw * 0.5, hh * 0.5), base.darkened(0.2), 1.0)
				"k", "i":
					for i in range(-3, 4):
						var o := Vector2(i * 5.0, i * 2.5)
						draw_line(top + o + Vector2(-12, 6), top + o + Vector2(12, -6), base.darkened(0.25), 1.0)
				"g":
					for i in range(-1, 2):
						var o := Vector2(i * 13.0, i * 6.5)
						draw_line(top + o + Vector2(-14, -7), top + o + Vector2(14, 7), Color("2f2618"), 2.0)
						for j in range(-1, 2):
							var q := top + o + Vector2(j * 9.0, j * 4.5) + Vector2(0, -3)
							draw_circle(q, 3.0, Color("3d5a2a").lightened(n * 0.2))
							if (x + y + i + j) % 3 == 0:
								draw_circle(q + Vector2(0, -2), 1.5, [Color("9a6ac0"), Color("e0c050"), Color("e8e0d8")][(x * 3 + y + i) % 3])
				"d":
					draw_circle(top + Vector2(-9, 3), 1.2, base.darkened(0.3))
					draw_circle(top + Vector2(7, -4), 1.0, base.darkened(0.3))
				"c":
					for i in range(-2, 3):
						var o := Vector2(i * 7.0, i * 3.5)
						draw_line(top + o + Vector2(-9, -4.5), top + o + Vector2(9, 4.5), Color("a8954a"), 1.0)
			draw_polyline(_closed(_diamond(top)), Color(0, 0, 0, 0.22), 1.0)
	# Markierungen (nur im Kampf vorhanden)
	if not ("highlights" in b):
		return
	for c in b.highlights:
		var col: Color = b.highlights[c]
		var p := _diamond(b.cell_pos(c), 0.9)
		draw_colored_polygon(p, col)
		draw_polyline(_closed(p), Color(col.r, col.g, col.b, 0.9), 1.5)
	# Gefahrenzone des Gegners unter der Maus
	for c in b.danger:
		var p := _diamond(b.cell_pos(c), 0.8)
		draw_colored_polygon(p, Color(1.0, 0.5, 0.1, 0.2))
		draw_polyline(_closed(p), Color(1.0, 0.55, 0.15, 0.75), 1.0)
	for i in b.preview_path.size():
		draw_circle(b.cell_pos(b.preview_path[i]), 3.5, Color(1, 1, 1, 0.75))
	if b.current != null and b.current.alive:
		draw_polyline(_closed(_diamond(b.cell_pos(b.current.cell), 0.95)), Color("e0b04a"), 2.5)
	if b.in_bounds(b.hover_cell):
		draw_polyline(_closed(_diamond(b.cell_pos(b.hover_cell), 0.98)), Color(1, 1, 1, 0.85), 2.0)
