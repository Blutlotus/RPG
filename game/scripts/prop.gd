extends Node2D
## Gelände-Deko, Stadtdeko und Möbel (Platzhaltergrafik). Sitzt in derselben
## Ebene wie die Figuren, damit beide korrekt voreinander bzw. hintereinander
## gezeichnet werden.

## Arten mit flackerndem Licht (werden laufend neu gezeichnet)
const ANIMATED := ["laterne", "esse", "kamin", "altar", "kerzen", "lagerfeuer"]

var kind := "tree"
var variant := 0
var tile_w := 80.0
var tile_h := 40.0
var color := Color("7a1f2b")
var _t := 0.0


func _ready() -> void:
	set_process(kind in ANIMATED)
	_t = float(variant) * 0.7


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _flicker() -> float:
	return 0.85 + 0.1 * sin(_t * 7.3) + 0.05 * sin(_t * 13.1)


func _draw() -> void:
	if _draw_town():
		return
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


# ---------------------------------------------------------------- Stadt und Möbel

## Quader über einen Teil des Feldes: k = Anteil der Feldgröße, lift = Höhe.
func _box(k: float, lift: float, col: Color, off := Vector2.ZERO) -> void:
	var hw := tile_w * 0.5 * k
	var hh := tile_h * 0.5 * k
	var top := off + Vector2(0, -lift)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-hw, 0), top + Vector2(0, hh), off + Vector2(0, hh), off + Vector2(-hw, 0)]), col.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([top + Vector2(0, hh), top + Vector2(hw, 0), off + Vector2(hw, 0), off + Vector2(0, hh)]), col.darkened(0.45))
	draw_colored_polygon(PackedVector2Array([top + Vector2(0, -hh), top + Vector2(hw, 0), top + Vector2(0, hh), top + Vector2(-hw, 0)]), col)


func _glow(p: Vector2, r: float, col: Color) -> void:
	var f := _flicker()
	for i in 4:
		draw_circle(p, r * (1.0 + i * 0.6) * f, Color(col.r, col.g, col.b, 0.16 - i * 0.035))
	draw_circle(p, r * 0.45, col.lightened(0.4))


func _barrel(off: Vector2, s: float) -> void:
	var w := 11.0 * s
	var h := 24.0 * s
	draw_rect(Rect2(off.x - w, off.y - h, w * 2.0, h), Color("6b4a2b"))
	draw_rect(Rect2(off.x - w, off.y - h * 0.75, w * 2.0, 2.0), Color("3a2a1c"))
	draw_rect(Rect2(off.x - w, off.y - h * 0.3, w * 2.0, 2.0), Color("3a2a1c"))
	draw_set_transform(off + Vector2(0, -h), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, w, Color("7d5a37"))
	draw_set_transform(off, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, w, 0.0, PI, 12, Color("4a3322"), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Zeichnet Stadt-Deko und Möbel. Gibt false zurück, wenn die Art unbekannt ist.
func _draw_town() -> bool:
	var wood := Color("6b4a2b")
	var dark := Color("3a2a1c")
	var stone := Color("77716a")
	match kind:
		"baum":
			draw_rect(Rect2(-3, -26, 6, 26), Color("3b2a1d"))
			var g := Color("2f4426").lightened(float(variant % 3) * 0.04)
			draw_circle(Vector2(-9, -34), 13.0, g.darkened(0.15))
			draw_circle(Vector2(9, -36), 13.0, g.darkened(0.25))
			draw_circle(Vector2(0, -46), 15.0, g)
			draw_circle(Vector2(-4, -50), 6.0, g.lightened(0.1))
		"fass":
			_barrel(Vector2.ZERO, 1.0)
		"faesser":
			_barrel(Vector2(-10, -4), 0.85)
			_barrel(Vector2(10, -2), 0.85)
			_barrel(Vector2(0, 7), 0.85)
		"kiste":
			_box(0.55, 20.0, Color("7d5a37"))
			draw_line(Vector2(-22, -10), Vector2(0, 1), dark, 1.5)
			draw_line(Vector2(-22, 1), Vector2(0, -10), dark, 1.5)
		"kisten":
			_box(0.45, 17.0, Color("7d5a37"), Vector2(-10, 3))
			_box(0.4, 15.0, Color("8a6440"), Vector2(12, 2))
			_box(0.38, 14.0, Color("735031"), Vector2(-6, -15))
		"tisch":
			for o in [Vector2(-14, 0), Vector2(14, 0), Vector2(0, 7), Vector2(0, -7)]:
				draw_line(o, o + Vector2(0, -15), dark, 2.0)
			_box(0.62, 0.0, wood, Vector2(0, -15))
			if variant % 2 == 0:
				draw_rect(Rect2(-4, -24, 6, 7), Color("a08a6a"))
			else:
				draw_circle(Vector2(5, -19), 3.5, Color("c9ccd1"))
		"bank":
			_box(0.7, 9.0, wood)
		"stuhl":
			_box(0.3, 10.0, wood)
			draw_rect(Rect2(-6, -26, 3, 16), wood)
		"bett":
			_box(0.75, 12.0, wood)
			_box(0.62, 2.0, color, Vector2(2, -12))
			draw_set_transform(Vector2(-12, -18), 0.0, Vector2(1.0, 0.55))
			draw_circle(Vector2.ZERO, 7.0, Color("d8cfc0"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"theke":
			_box(0.9, 24.0, Color("5a3d24"))
			for i in 3:
				var bx := -10.0 + i * 9.0
				draw_rect(Rect2(bx, -36, 4, 10), [Color("3d5a2a"), Color("6a2a1f"), Color("8a7a3a")][(i + variant) % 3])
		"regal":
			_box(0.7, 46.0, Color("5a3d24"))
			for i in 4:
				var y := -8.0 - i * 10.0
				draw_line(Vector2(-28, y - 0), Vector2(0, y + 14), dark, 2.0)
				draw_rect(Rect2(-22 + i * 2, y - 6, 5, 6), color.lightened(i * 0.1))
				draw_rect(Rect2(-12 + i * 2, y - 2, 5, 6), color.darkened(0.2))
		"amboss":
			draw_rect(Rect2(-6, -12, 12, 12), Color("3c3a38"))
			draw_colored_polygon(PackedVector2Array([Vector2(-16, -18), Vector2(12, -18), Vector2(20, -14), Vector2(12, -11), Vector2(-14, -11)]), Color("55524e"))
		"esse":
			_box(0.8, 26.0, Color("5b524a"))
			_glow(Vector2(0, -27), 7.0, Color("ff7a1a"))
			draw_rect(Rect2(-8, -70, 16, 44), Color("4a433d"))
		"kamin":
			_box(0.8, 34.0, Color("5b524a"))
			draw_rect(Rect2(-12, -24, 16, 16), Color("1a1412"))
			_glow(Vector2(-4, -12), 5.0, Color("ff8a2a"))
		"altar":
			_box(0.7, 20.0, Color("8a847a"))
			_box(0.56, 2.0, color, Vector2(0, -20))
			_glow(Vector2(-12, -32), 2.5, Color("ffd27a"))
			_glow(Vector2(12, -32), 2.5, Color("ffd27a"))
		"kerzen":
			for o in [Vector2(-6, 0), Vector2(4, 3), Vector2(8, -4)]:
				draw_rect(Rect2(o.x - 1.5, o.y - 10, 3, 10), Color("e8dcc0"))
				_glow(o + Vector2(0, -12), 1.8, Color("ffd27a"))
		"thron":
			_box(0.5, 14.0, Color("5a3d24"))
			draw_rect(Rect2(-14, -52, 24, 40), Color("4a2a1c"))
			draw_rect(Rect2(-11, -48, 18, 32), color)
			draw_circle(Vector2(-2, -54), 4.0, Color("c8a15a"))
		"teppich":
			var hw := tile_w * 0.48
			var hh := tile_h * 0.48
			draw_colored_polygon(PackedVector2Array([Vector2(0, -hh), Vector2(hw, 0), Vector2(0, hh), Vector2(-hw, 0)]), color)
			draw_polyline(PackedVector2Array([Vector2(0, -hh * 0.7), Vector2(hw * 0.7, 0), Vector2(0, hh * 0.7), Vector2(-hw * 0.7, 0), Vector2(0, -hh * 0.7)]), Color("c8a15a"), 1.5)
		"brunnen":
			draw_set_transform(Vector2(0, -6), 0.0, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, 26.0, stone.darkened(0.3))
			draw_circle(Vector2.ZERO, 20.0, Color("1d3a4b"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_rect(Rect2(-26, -10, 52, 8), stone)
			draw_line(Vector2(-20, -10), Vector2(-20, -50), wood, 3.0)
			draw_line(Vector2(20, -10), Vector2(20, -50), wood, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-28, -46), Vector2(0, -62), Vector2(28, -46)]), Color("6e2f22"))
			draw_line(Vector2(0, -50), Vector2(0, -28), Color("a08a6a"), 1.0)
			draw_rect(Rect2(-4, -30, 8, 7), wood)
		"marktstand":
			draw_rect(Rect2(-26, -18, 52, 16), wood)
			for i in 4:
				draw_circle(Vector2(-18 + i * 12, -21), 4.5, [Color("a83a2a"), Color("c8a13a"), Color("5a7a2a"), Color("8a4a7a")][(i + variant) % 4])
			draw_line(Vector2(-24, -2), Vector2(-24, -48), dark, 2.0)
			draw_line(Vector2(24, -2), Vector2(24, -48), dark, 2.0)
			for i in 4:
				var x0 := -30.0 + i * 15.0
				var c := color if i % 2 == 0 else Color("d8cfc0")
				draw_colored_polygon(PackedVector2Array([Vector2(x0, -48), Vector2(x0 + 15, -48), Vector2(x0 + 15, -40), Vector2(x0, -40)]), c)
				draw_colored_polygon(PackedVector2Array([Vector2(x0 + 4, -58), Vector2(x0 + 19, -58), Vector2(x0 + 15, -48), Vector2(x0, -48)]), c.darkened(0.15))
		"karren":
			_box(0.6, 12.0, wood, Vector2(0, -8))
			draw_circle(Vector2(-16, -2), 8.0, dark)
			draw_circle(Vector2(-16, -2), 5.0, wood)
			draw_circle(Vector2(14, 6), 8.0, dark)
			draw_circle(Vector2(14, 6), 5.0, wood)
			draw_line(Vector2(18, -12), Vector2(36, -2), wood, 2.5)
			_box(0.35, 8.0, Color("8a7a3a"), Vector2(-2, -20))
		"laterne":
			draw_line(Vector2(0, 0), Vector2(0, -58), Color("2a2622"), 3.0)
			draw_line(Vector2(0, -56), Vector2(9, -56), Color("2a2622"), 2.0)
			draw_rect(Rect2(5, -54, 8, 10), Color("2a2622"))
			_glow(Vector2(9, -49), 3.5, Color("ffb347"))
		"boot":
			draw_colored_polygon(PackedVector2Array([Vector2(-34, -8), Vector2(30, -8), Vector2(20, 6), Vector2(-26, 6)]), Color("5a3d24"))
			draw_colored_polygon(PackedVector2Array([Vector2(-30, -8), Vector2(26, -8), Vector2(20, -2), Vector2(-24, -2)]), Color("3a2a1c"))
			draw_line(Vector2(-2, -8), Vector2(-2, -60), wood, 2.5)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -58), Vector2(22, -18), Vector2(0, -16)]), Color("c8bca8"))
		"statue":
			_box(0.55, 22.0, stone)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -22), Vector2(8, -22), Vector2(6, -56), Vector2(-6, -56)]), Color("8f8a82"))
			draw_circle(Vector2(0, -62), 6.0, Color("9a958c"))
			draw_line(Vector2(6, -48), Vector2(16, -74), Color("8f8a82"), 3.0)
		"puppe":
			draw_line(Vector2(0, 0), Vector2(0, -44), wood, 3.0)
			draw_line(Vector2(-14, -34), Vector2(14, -34), wood, 3.0)
			draw_rect(Rect2(-8, -42, 16, 20), Color("a08a5a"))
			draw_circle(Vector2(0, -48), 6.0, Color("a08a5a"))
		"waffenstaender":
			draw_rect(Rect2(-18, -30, 36, 4), wood)
			for i in 4:
				var x := -14.0 + i * 9.0
				draw_line(Vector2(x, -2), Vector2(x + 2, -50), Color("c9ccd1") if i % 2 == 0 else wood, 2.0)
		"blumen":
			for i in 5:
				var o := Vector2(-14 + i * 7, -2 + (i % 2) * 4)
				draw_line(o, o + Vector2(0, -8), Color("3d5a2a"), 1.5)
				draw_circle(o + Vector2(0, -9), 2.5, color.lightened(0.1 * (i % 3)))
		"lagerfeuer":
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
			for i in 7:
				draw_circle(Vector2(16, 0).rotated(i * TAU / 7.0), 4.5, Color("5a5550"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_line(Vector2(-12, -2), Vector2(12, 3), Color("4a3220"), 4.0)
			draw_line(Vector2(-10, 4), Vector2(10, -4), Color("3a2a1c"), 4.0)
			var fl := _flicker()
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -2), Vector2(0, -22 * fl), Vector2(8, -2)]), Color("e07a2a"))
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -2), Vector2(0, -13 * fl), Vector2(4, -2)]), Color("ffd27a"))
			_glow(Vector2(0, -8), 6.0, Color("ff8a2a"))
		"zelt":
			draw_colored_polygon(PackedVector2Array([Vector2(-32, 2), Vector2(-2, -44), Vector2(0, 18)]), color.darkened(0.1))
			draw_colored_polygon(PackedVector2Array([Vector2(0, 18), Vector2(-2, -44), Vector2(30, 0)]), color.darkened(0.4))
			draw_colored_polygon(PackedVector2Array([Vector2(-6, 14), Vector2(-2, -12), Vector2(4, 12)]), Color("1a1412"))
		"heu":
			_box(0.6, 16.0, Color("b09a4a"))
			draw_line(Vector2(-18, -10), Vector2(2, 0), Color("8a7a3a"), 1.0)
		"festungsmauer":
			_block(58.0, Color("5e5850"), true)
		"turm":
			_block(76.0, Color("6b645a"), true)
			draw_rect(Rect2(-6, -62, 5, 9), Color("1a1412"))
		_:
			return false
	return true
