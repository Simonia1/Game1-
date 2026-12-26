extends NinePatchRect
class_name OctopathFrame

## Authentic 100% OPAQUE pixel-art 9-slice JRPG frame (hammered brass & walnut/obsidian/parchment).
## Zero translucent glass, zero thin CSS vector lines!

enum Variant { BRASS, PARCHMENT, BOSS, PORTRAIT, KEYCAP }

@export var variant: Variant = Variant.BRASS


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_variant(variant)


func apply_variant(v: Variant) -> void:
	variant = v
	match v:
		Variant.BRASS:
			texture = load("res://assets/ui/panel_brass.png")
			_set_margins(18)
		Variant.PARCHMENT:
			texture = load("res://assets/ui/panel_parchment.png")
			_set_margins(14)
		Variant.BOSS:
			texture = load("res://assets/ui/panel_boss.png")
			_set_margins(18)
		Variant.PORTRAIT:
			texture = load("res://assets/ui/portrait_frame.png")
			_set_margins(12)
		Variant.KEYCAP:
			texture = load("res://assets/ui/keycap_frame.png")
			_set_margins(10)
	axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE


func _set_margins(m: int) -> void:
	patch_margin_left = m
	patch_margin_right = m
	patch_margin_top = m
	patch_margin_bottom = m
