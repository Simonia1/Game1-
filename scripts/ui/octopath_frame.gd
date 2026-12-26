extends Control
class_name OctopathFrame

## Classical Octopath Traveler sharp-cornered dark parchment/ink panel
## with antique brass hairline border and 45-degree corner diamond finials.

@export var fill_color: Color = Color(0.06, 0.055, 0.05, 0.80)
@export var border_color: Color = Color(0.68, 0.58, 0.38, 0.88)
@export var inner_border_color: Color = Color(0.68, 0.58, 0.38, 0.28)
@export var show_diamonds: bool = true


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if r.size.x < 8 or r.size.y < 8:
		return

	# Translucent dark charcoal-sepia ink backdrop (sharp corners, zero rounded AI look!)
	draw_rect(r, fill_color, true)

	# Crisp outer antique brass hairline
	draw_rect(r.grow(-1.0), border_color, false, 1.0)
	# Subtle inset filigree rule
	draw_rect(r.grow(-4.0), inner_border_color, false, 1.0)

	if show_diamonds:
		var corners := [
			Vector2(4.0, 4.0),
			Vector2(size.x - 4.0, 4.0),
			Vector2(4.0, size.y - 4.0),
			Vector2(size.x - 4.0, size.y - 4.0),
		]
		for c in corners:
			var d := 2.8
			var pts := PackedVector2Array([
				c + Vector2(0, -d),
				c + Vector2(d, 0),
				c + Vector2(0, d),
				c + Vector2(-d, 0),
			])
			draw_colored_polygon(pts, border_color)
