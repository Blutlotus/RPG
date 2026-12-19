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
