extends Control
class_name TableCloth


func _resized() -> void:
	queue_redraw()


func _draw() -> void:
	var bounds := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, bounds), Color(0.02, 0.045, 0.04))
	var c := bounds / 2.0
	var outer := Vector2(bounds.x * 0.455, bounds.y * 0.435)
	_ellipse(c, outer, 72, Color(0.035, 0.20, 0.135))
	_ring(c, outer, 72, Color(0.74, 0.58, 0.22, 0.75), 5.0)
	_ellipse(c, outer - Vector2(14, 14), 72, Color(0.045, 0.26, 0.165))


func _ellipse(center: Vector2, radius: Vector2, points: int, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(points):
		var a := TAU * float(i) / float(points)
		poly.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	draw_colored_polygon(poly, col)


func _ring(center: Vector2, radius: Vector2, points: int, col: Color, width: float) -> void:
	var poly := PackedVector2Array()
	for i in range(points):
		var a := TAU * float(i) / float(points)
		poly.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	poly.append(poly[0])
	draw_polyline(poly, col, width, true)
