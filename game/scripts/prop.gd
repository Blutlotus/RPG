extends Node2D
## Gelände-Deko (Bäume, Felsen). Sitzt in derselben Ebene wie die Einheiten,
## damit beide korrekt voreinander bzw. hintereinander gezeichnet werden.

var kind := "tree"
var variant := 0
var tile_w := 80.0
var tile_h := 40.0


func _draw() -> void:
	if kind == "tree":
		var spots := [Vector2(-17, -5), Vector2(15, -4), Vector2(-1, -12)]
		for i in spots.size():
			_tree(spots[i], 0.8 + 0.12 * float((variant + i) % 3))
	elif kind == "rock":
		_rock()
	elif kind == "wall":
		_block(34.0, Color("6b645a"), true)
	elif kind == "gate":
		_block(34.0, Color("6b645a"), true)
		var hw := tile_w * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(hw * 0.15, -8), Vector2(hw * 0.75, -20), Vector2(hw * 0.75, -40), Vector2(hw * 0.45, -48), Vector2(hw * 0.15, -36)]), Color("1a1412"))
		draw_circle(Vector2(hw * 0.1, -42), 3.0, Color("ffb347"))
		draw_circle(Vector2(hw * 0.85, -52), 3.0, Color("ffb347"))
	elif kind == "house":
		_block(22.0, Color("8a7560"), false)
		var hw := tile_w * 0.5
		var hh := tile_h * 0.5
		var t := Vector2(0, -22)
		draw_colored_polygon(PackedVector2Array([t + Vector2(-hw, 0), t + Vector2(0, -hh - 18), t + Vector2(0, hh - 18), t + Vector2(0, hh)]), Color("6e2f22"))
		draw_colored_polygon(PackedVector2Array([t + Vector2(0, hh), t + Vector2(0, hh - 18), t + Vector2(0, -hh - 18), t + Vector2(hw, 0)]), Color("4f2018"))
	elif kind == "sign":
		draw_line(Vector2(0, 0), Vector2(0, -34), Color("5a3d24"), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-2, -34), Vector2(20, -38), Vector2(24, -33), Vector2(20, -28), Vector2(-2, -26)]), Color("8a6a44"))
		draw_colored_polygon(PackedVector2Array([Vector2(2, -24), Vector2(-20, -20), Vector2(-24, -15), Vector2(-20, -10), Vector2(2, -14)]), Color("7a5c3a"))


func _tree(p: Vector2, s: float) -> void:
	draw_rect(Rect2(p.x - 2.0 * s, p.y - 8.0 * s, 4.0 * s, 8.0 * s), Color("3b2a1d"))
	for j in 3:
		var w := (14.0 - j * 3.5) * s
		var y0 := p.y - 6.0 * s - j * 9.0 * s
		var col := Color("2c3f23") if j % 2 == 0 else Color("1f2e1a")
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - w, y0), Vector2(p.x + w, y0), Vector2(p.x, y0 - 17.0 * s)]), col)


func _rock() -> void:
	var hw := tile_w * 0.38
	var hh := tile_h * 0.38
	var lift := 22.0 + float(variant % 3) * 4.0
	var top := Vector2(0, -lift)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-hw, 0), top + Vector2(0, hh), Vector2(0, hh), Vector2(-hw, 0)]), Color("3f3d3a"))
	draw_colored_polygon(PackedVector2Array([top + Vector2(0, hh), top + Vector2(hw, 0), Vector2(hw, 0), Vector2(0, hh)]), Color("2f2d2b"))
	draw_colored_polygon(PackedVector2Array([top + Vector2(0, -hh), top + Vector2(hw, 0), top + Vector2(0, hh), top + Vector2(-hw, 0)]), Color("5d5a55"))
	draw_line(top + Vector2(-hw * 0.4, -hh * 0.2), top + Vector2(hw * 0.2, hh * 0.3), Color("47443f"), 1.5)


## Ein Block über das ganze Feld (Mauer, Haus). crenels = Zinnen obendrauf.
func _block(lift: float, col: Color, crenels: bool) -> void:
	var hw := tile_w * 0.5
	var hh := tile_h * 0.5
	var top := Vector2(0, -lift)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-hw, 0), top + Vector2(0, hh), Vector2(0, hh), Vector2(-hw, 0)]), col.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([top + Vector2(0, hh), top + Vector2(hw, 0), Vector2(hw, 0), Vector2(0, hh)]), col.darkened(0.5))
	draw_colored_polygon(PackedVector2Array([top + Vector2(0, -hh), top + Vector2(hw, 0), top + Vector2(0, hh), top + Vector2(-hw, 0)]), col)
	if crenels:
		for i in range(-1, 2):
			var c := top + Vector2(i * hw * 0.45, i * hh * 0.45) + Vector2(-hw * 0.5, hh * 0.5) * 0.9
			draw_rect(Rect2(c.x - 4, c.y - 8, 8, 8), col.lightened(0.1))
