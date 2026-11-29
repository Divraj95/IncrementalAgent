extends Control
## Resolution-independent pictograms drawn on a 24-unit optical grid.
## The crest uses the same clover that is minted on the club's purse tokens.

var mark := "crest"
var ink := Color("#eac37d")

static func make(parent: Control, symbol: String, side: float, color: Color):
	var icon = new()
	icon.mark = symbol
	icon.ink = color
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.size_flags_horizontal = SIZE_SHRINK_CENTER
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	return icon

func path(points: Array, width := 1.6) -> void:
	draw_polyline(PackedVector2Array(points), ink, width, true)

func ring(center: Vector2, radius: float, width := 1.4) -> void:
	draw_arc(center, radius, 0, TAU, 48, ink, width, true)

func clover(center: Vector2, s: float) -> void:
	for point in [Vector2(-1.6, -0.8), Vector2(-0.5, -2.5), Vector2(1.3, -2.3), Vector2(2, -0.5)]:
		draw_circle(center + point * s, 1.55 * s, ink, true, -1, true)
	path([center, center + Vector2(-0.5,2) * s, center + Vector2(-2,3.1) * s], 1.05 * s)

func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_set_transform((size - Vector2.ONE * side) / 2, 0, Vector2.ONE * side / 24)
	match mark:
		"crest":
			path([Vector2(4,4),Vector2(8,5),Vector2(12,3),Vector2(16,5),Vector2(20,4),Vector2(19,14),Vector2(17,17.5),Vector2(12,21),Vector2(7,17.5),Vector2(5,14),Vector2(4,4)], 0.85)
			path([Vector2(6,7),Vector2(6.8,14),Vector2(9,17),Vector2(12,19),Vector2(15,17),Vector2(17,14),Vector2(18,7)], 0.4)
			clover(Vector2(12.1,12.6), 1.4)
			for flip in [false, true]:
				var x := 22.0 if flip else 2.0
				var sign_x := -1.0 if flip else 1.0
				for i in 4:
					var base := Vector2(x + i * 0.5 * sign_x, 15 + i * 1.65)
					draw_line(base, base + Vector2(-1.4, -2) * Vector2(sign_x,1), ink, 0.65, true)
				path([Vector2(x,13), Vector2(x+0.5*sign_x,17), Vector2(x+2*sign_x,20), Vector2(x+5*sign_x,22)], 0.5)
		"flag":
			path([Vector2(5,21),Vector2(5,4),Vector2(10,3),Vector2(14,5),Vector2(20,4),Vector2(20,13),Vector2(15,14),Vector2(10,12),Vector2(5,13)])
			draw_rect(Rect2(7,5.3,3,3),ink)
			draw_rect(Rect2(10,8,3,3),ink)
		"stable":
			path([Vector2(3,10),Vector2(12,3),Vector2(21,10)])
			path([Vector2(5,9),Vector2(5,20),Vector2(19,20),Vector2(19,9)])
			path([Vector2(8,20),Vector2(8,12),Vector2(16,12),Vector2(16,20)])
			path([Vector2(8,13),Vector2(16,20)])
		"ledger":
			draw_rect(Rect2(5,3,14,18),ink,false,1.7,true)
			path([Vector2(8,3),Vector2(8,21)])
			for y in [8,12,16]:
				path([Vector2(11,y),Vector2(16,y)],1.2)
		"cup":
			path([Vector2(6,4),Vector2(18,4),Vector2(17,11),Vector2(15,14),Vector2(12,15),Vector2(9,14),Vector2(7,11),Vector2(6,4)])
			path([Vector2(6,6),Vector2(3,6),Vector2(3,9),Vector2(5,11),Vector2(8,11)])
			path([Vector2(18,6),Vector2(21,6),Vector2(21,9),Vector2(19,11),Vector2(16,11)])
			path([Vector2(12,15),Vector2(12,19),Vector2(8,20),Vector2(16,20)])
		"coin":
			ring(Vector2(12,12),9,1.7)
			ring(Vector2(12,12),6.5,0.8)
			clover(Vector2(12,12.8),0.9)
		"sound", "mute":
			path([Vector2(3,9),Vector2(7,9),Vector2(12,5),Vector2(12,19),Vector2(7,15),Vector2(3,15),Vector2(3,9)])
			if mark == "sound":
				draw_arc(Vector2(11,12),5,-0.85,0.85,12,ink,1.7,true)
				draw_arc(Vector2(11,12),9,-0.85,0.85,18,ink,1.7,true)
			else:
				path([Vector2(16,9),Vector2(22,15)])
				path([Vector2(22,9),Vector2(16,15)])
		"help":
			ring(Vector2(12,12),9)
			path([Vector2(9,9),Vector2(10,7),Vector2(13,7),Vector2(15,9),Vector2(14,11),Vector2(12,12.4),Vector2(12,14)])
			draw_circle(Vector2(12,17),1,ink,true,-1,true)
		"ticket":
			path([Vector2(3,6),Vector2(21,6),Vector2(21,10),Vector2(19,11),Vector2(19,13),Vector2(21,14),Vector2(21,18),Vector2(3,18),Vector2(3,14),Vector2(5,13),Vector2(5,11),Vector2(3,10),Vector2(3,6)])
			for y in [8,11.5,15]:
				draw_line(Vector2(14,y),Vector2(14,y+1.5),ink,1.5,true)
		"sun":
			ring(Vector2(12,12),4,1.5)
			for i in 8:
				var direction := Vector2.UP.rotated(i * TAU / 8)
				draw_line(Vector2(12,12)+direction*6,Vector2(12,12)+direction*9,ink,1.5,true)
		_:
			clover(Vector2(12,13),2.4)
