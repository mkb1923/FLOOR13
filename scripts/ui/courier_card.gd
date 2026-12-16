class_name CourierCard
extends HBoxContainer
## What was in the parcel: the courier's own card and a photograph.


static func create(shot: Texture2D) -> CourierCard:
	var c := CourierCard.new()
	c.add_theme_constant_override("separation", 26)
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.82, 0.82, 0.78)
	style.border_color = Color(0.55, 0.2, 0.05)
	style.border_width_top = 34
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	card.add_child(column)
	var face := _Portrait.new()
	face.custom_minimum_size = Vector2(150, 150)
	column.add_child(face)
	column.add_child(UiKit.label("CARD_TITLE", 20, Color(0.15, 0.12, 0.1), 1))
	column.add_child(UiKit.label("NO  0313-13", 17, Color(0.3, 0.27, 0.22), 1))
	c.add_child(card)
	var frame := PanelContainer.new()
	var white := StyleBoxFlat.new()
	white.bg_color = Color(0.88, 0.87, 0.82)
	white.set_content_margin_all(12)
	white.content_margin_bottom = 20
	frame.add_theme_stylebox_override("panel", white)
	var inner := VBoxContainer.new()
	frame.add_child(inner)
	var picture := TextureRect.new()
	picture.texture = shot
	picture.self_modulate = Color(1.5, 1.45, 1.35)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size = Vector2(380, 236)
	inner.add_child(picture)
	var writing := UiKit.label("C5_PACKAGE", 24, Color(0.4, 0.03, 0.02), 1)
	writing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(writing)
	c.add_child(frame)
	return c


## A card photo with the face worn away.
class _Portrait extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.45, 0.5, 0.52))
		draw_circle(Vector2(size.x * 0.5, size.y * 0.42), 34, Color(0.12, 0.12, 0.13))
		draw_rect(Rect2(size.x * 0.2, size.y * 0.72, size.x * 0.6, size.y * 0.28), Color(0.3, 0.1, 0.05))
		var rng := RandomNumberGenerator.new()
		rng.seed = 13
		for i in 40:
			var y := size.y * 0.42 + rng.randf_range(-34, 34)
			draw_line(Vector2(size.x * 0.5 - rng.randf_range(10, 44), y), Vector2(size.x * 0.5 + rng.randf_range(10, 44), y + rng.randf_range(-8, 8)), Color(0.8, 0.8, 0.76, 0.8), 1.5)
