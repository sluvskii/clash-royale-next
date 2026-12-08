extends Control
class_name CrownIcon

## Коронка, нарисованная векторно (без картинок).

var filled: bool = false
var tint: Color = Color(0.99, 0.80, 0.28)
var dark: Color = Color(0.22, 0.24, 0.34)

func _init() -> void:
	custom_minimum_size = Vector2(42, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_filled(v: bool) -> void:
	filled = v
	queue_redraw()

func _draw() -> void:
	var s := size
	var w := minf(s.x, s.y * 1.25)
	var h := w * 0.8
	var ox := (s.x - w) * 0.5
	var oy := (s.y - h) * 0.5
	var col := tint if filled else dark
	var pts := PackedVector2Array([
		Vector2(ox + w * 0.05, oy + h * 0.82),
		Vector2(ox + w * 0.02, oy + h * 0.22),
		Vector2(ox + w * 0.26, oy + h * 0.48),
		Vector2(ox + w * 0.50, oy + h * 0.06),
		Vector2(ox + w * 0.74, oy + h * 0.48),
		Vector2(ox + w * 0.98, oy + h * 0.22),
		Vector2(ox + w * 0.95, oy + h * 0.82),
	])
	draw_colored_polygon(pts, col)
	draw_rect(Rect2(ox + w * 0.05, oy + h * 0.8, w * 0.9, h * 0.22), col)
	if filled:
		draw_circle(Vector2(ox + w * 0.5, oy + h * 0.5), w * 0.06, Color(1, 1, 0.85, 0.85))
