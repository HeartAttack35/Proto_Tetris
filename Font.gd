extends Label
@export var ui_font : Font

draw_string(ui_font, PANEL_OFFSET + Vector2(20,40), "SCORE")
draw_string(ui_font, PANEL_OFFSET + Vector2(20,70), str(score))

draw_string(ui_font, PANEL_OFFSET + Vector2(20,130), "HIGH SCORE")
draw_string(ui_font, PANEL_OFFSET + Vector2(20,160), str(high_score))

draw_string(ui_font, PANEL_OFFSET + Vector2(20,220), "NEXT")

var preview_origin = PANEL_OFFSET + Vector2(60, 240)

for cell in tetriminos[next_piece_type]:
	draw_rect(
		Rect2(
			preview_origin + Vector2(cell) * CELL_SIZE,
			Vector2.ONE * CELL_SIZE
		),
		Color.ORANGE
	)

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
