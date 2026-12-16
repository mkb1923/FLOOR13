class_name FloorPlan
extends Control
## The original drawing found in the security room: lift on one side, a
## separate service staircase on the other.

const INK := Color(0.1, 0.16, 0.3)
const RED := Color(0.6, 0.08, 0.05)


func _init() -> void:
	custom_minimum_size = Vector2(620, 360)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 620, 360), Color(0.55, 0.6, 0.6, 0.45))
	for x in range(0, 621, 20):
		draw_line(Vector2(x, 0), Vector2(x, 360), Color(INK, 0.08))
	for y in range(0, 361, 20):
		draw_line(Vector2(0, y), Vector2(620, y), Color(INK, 0.08))
	for r: Rect2 in [Rect2(120, 150, 380, 50), Rect2(150, 50, 110, 100), Rect2(260, 50, 110, 100), Rect2(370, 50, 110, 100), Rect2(150, 200, 110, 90), Rect2(260, 200, 110, 90), Rect2(440, 200, 60, 110), Rect2(60, 140, 60, 70), Rect2(500, 130, 64, 90)]:
		draw_rect(r, INK, false, 2.5)
	draw_line(Vector2(60, 140), Vector2(120, 210), INK, 1.5)
	draw_line(Vector2(120, 140), Vector2(60, 210), INK, 1.5)
	for i in 8:
		draw_line(Vector2(500, 140 + i * 10), Vector2(564, 140 + i * 10), INK, 1.5)
	draw_line(Vector2(532, 134), Vector2(532, 216), INK, 1.5)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(30, 235), tr("PLAN_LIFT"), HORIZONTAL_ALIGNMENT_CENTER, 120, 15, INK)
	draw_string(font, Vector2(440, 258), tr("PLAN_STAIRS"), HORIZONTAL_ALIGNMENT_CENTER, 176, 13, RED)
	draw_arc(Vector2(532, 175), 58, 0.2, TAU + 0.4, 40, RED, 4.0)
