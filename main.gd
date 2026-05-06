extends Node2D

var board_width = 10
var boardh_height = 20

var board = []
var piece_bag = []
var clearing_lines = []
var clear_animation_timer = 0.0
var clear_animation_duration = 0.15

var current_piece_type
var current_piece_cells = []
var current_position = Vector2i(5,0)

var fall_timer = 0.0
var fall_interval = 0.5
var lock_delay_timer = 0.0
var lock_delay_duration = 0.5
var piece_grounded = false

var score = 0
var high_score = 0
var is_game_over = false

var das_delay = 0.15
var arr_speed = 0.05

var horizontal_hold_timer = 0.0
var horizontal_repeat_timer = 0.0
var held_direction = 0

# GUI Constantes
const CELL_SIZE = 32
const BOARD_OFFSET = Vector2(40, 40)
const PANEL_OFFSET = Vector2(420, 40)
const PANEL_WIDTH = 180

var next_piece_type = "O"

const tetriminos = {
	"I": [
		Vector2i(-1,0), Vector2i(0,0), Vector2i(1,0), Vector2i(2,0)
	],
	"O": [
		Vector2i(0,0), Vector2i(1,0), Vector2i(0,1), Vector2i(1,1)
	],
	"T": [
		Vector2i(-1,0), Vector2i(0,0), Vector2i(1,0), Vector2i(0,1)
	],
	"L": [
		Vector2i(-1,0), Vector2i(0,0), Vector2i(1,0), Vector2i(1,1)
	],
	"J": [
		Vector2i(-1,1), Vector2i(-1,0), Vector2i(0,0), Vector2i(1,0)
	],
	"S": [
		Vector2i(0,0), Vector2i(1,0), Vector2i(-1,1), Vector2i(0,1)
	],
	"Z": [
		Vector2i(-1,0), Vector2i(0,0), Vector2i(0,1), Vector2i(1,1)
	]
}

const tetrimino_colors = {
	"I": Color.CYAN,
	"L": Color.DARK_ORANGE,
	"J": Color.ROYAL_BLUE,
	"O": Color.YELLOW,
	"S": Color.GREEN,
	"Z": Color.RED,
	"T": Color.WEB_PURPLE
}

func _ready():
	for y in range(boardh_height):
		var row = []
		for x in range(board_width):
			row.append(null)
		board.append(row)

	load_high_score()

	refill_bag()
	next_piece_type = piece_bag.pop_front()
	spawn_piece()

func spawn_piece():
	if piece_bag.is_empty():
		refill_bag()
	
	current_piece_type = next_piece_type
	
	if piece_bag.is_empty():
		refill_bag()
	
	next_piece_type = piece_bag.pop_front()
	
	current_piece_cells = tetriminos[current_piece_type]
	current_position = Vector2i(5,0)
	
	if not is_valid_position(current_position, current_piece_cells):
		game_over()

func is_valid_position(pos: Vector2i, cells: Array) -> bool:
	for cell in cells:
		var x = pos.x + cell.x
		var y = pos.y + cell.y
		
		# Revisar límites
		if x < 0 or x >= board_width:
			return false
		if y >= boardh_height:
			return false
		# Revisar colisión con otras piezas (solo si y >= 0 para piezas que nacen arriba)
		if y >= 0 and board[y][x] != null:
			return false
	
	return true

func lock_piece():
	clearing_lines.clear()

	for cell in current_piece_cells:
		var x = current_position.x + cell.x
		var y = current_position.y + cell.y

		if y >= 0:
			board[y][x] = current_piece_type

	clear_lines()

	if clearing_lines.is_empty():
		spawn_piece()

func clear_lines():
	clearing_lines.clear()

	for y in range(boardh_height - 1, -1, -1):
		if not board[y].has(null):
			clearing_lines.append(y)

	if clearing_lines.size() > 0:
		clear_animation_timer = clear_animation_duration
		score += 100 * clearing_lines.size()

func rotate_piece():
	var rotated = []
	if piece_grounded:
		lock_delay_timer = 0

	for cell in current_piece_cells:
		rotated.append(Vector2i(-cell.y, cell.x))

	# Intento normal
	if is_valid_position(current_position, rotated):
		current_piece_cells = rotated
		return

	# Wall Kick izquierda
	if is_valid_position(current_position + Vector2i(-1,0), rotated):
		current_position += Vector2i(-1,0)
		current_piece_cells = rotated
		return

	# Wall Kick derecha
	if is_valid_position(current_position + Vector2i(1,0), rotated):
		current_position += Vector2i(1,0)
		current_piece_cells = rotated
		return

func apply_line_clear():
	clearing_lines.sort()
	clearing_lines.reverse()

	for y in clearing_lines:
		board.remove_at(y)

	for i in range(clearing_lines.size()):
		var new_row = []
		for x in range(board_width):
			new_row.append(null)
		board.insert(0, new_row)

	clearing_lines.clear()
	spawn_piece()

func get_ghost_position() -> Vector2i:
	# Partimos de la posición actual y bajamos hasta que no sea válido
	var ghost_pos = current_position
	while is_valid_position(ghost_pos + Vector2i(0,1), current_piece_cells):
		ghost_pos += Vector2i(0,1)
	return ghost_pos

func hard_drop():
	current_position = get_ghost_position()
	lock_piece()
	fall_timer = 0 # Reiniciar timer para que no caiga la siguiente pieza de golpe

func _process(delta):
	# Si el juego terminó, dejamos de procesar
	if not is_processing(): return
	if is_game_over:
		if Input.is_action_just_pressed("space"):
			restart_game()
		return # Este return cancela el resto del _process, así las piezas no caen
		
	fall_timer += delta

	if clear_animation_timer > 0:
		clear_animation_timer -= delta

		if clear_animation_timer <= 0:
			apply_line_clear()

		queue_redraw()
		return

	# Controles
	handle_horizontal_input(delta)
	if Input.is_action_just_pressed("up"):
		hard_drop()
	elif Input.is_action_just_pressed("down"):
		move_piece(Vector2i(0,1))
		fall_timer = 0 # Reiniciar para no hacer doble movimiento
	elif Input.is_action_just_pressed("space"):
		rotate_piece()
	
	# Caída por tiempo
	if fall_timer >= fall_interval:
		fall_timer = 0

		if not piece_grounded:
			move_piece(Vector2i(0,1))

	if piece_grounded:
		lock_delay_timer += delta

		if lock_delay_timer >= lock_delay_duration:
			lock_piece()
			lock_delay_timer = 0
			piece_grounded = false

	queue_redraw()

func handle_horizontal_input(delta):
	var direction = 0

	if Input.is_action_pressed("left"):
		direction = -1
	elif Input.is_action_pressed("right"):
		direction = 1

	if direction == 0:
		held_direction = 0
		horizontal_hold_timer = 0
		horizontal_repeat_timer = 0
		return

	if direction != held_direction:
		held_direction = direction
		horizontal_hold_timer = 0
		horizontal_repeat_timer = 0
		move_piece(Vector2i(direction,0))
		return

	horizontal_hold_timer += delta

	if horizontal_hold_timer >= das_delay:
		horizontal_repeat_timer += delta

		if horizontal_repeat_timer >= arr_speed:
			horizontal_repeat_timer = 0
			move_piece(Vector2i(direction,0))

func move_piece(direction: Vector2i):
	var new_position = current_position + direction

	if is_valid_position(new_position, current_piece_cells):
		current_position = new_position

		if is_valid_position(current_position + Vector2i(0,1), current_piece_cells):
			piece_grounded = false
		else:
			piece_grounded = true

		lock_delay_timer = 0.0

	elif direction == Vector2i(0,1):
		piece_grounded = true

func _draw():
	# 1. Fondo del tablero principal
	draw_rect(
		Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE),
		Color(0.08, 0.08, 0.08) # Un gris oscuro muy elegante
	)
	
	# 2. Tu Grid incorporado
	for x in range(board_width + 1):
		draw_line(
			BOARD_OFFSET + Vector2(x * CELL_SIZE, 0),
			BOARD_OFFSET + Vector2(x * CELL_SIZE, boardh_height * CELL_SIZE),
			Color(1,1,1,0.05)
		)

	for y in range(boardh_height + 1):
		draw_line(
			BOARD_OFFSET + Vector2(0, y * CELL_SIZE),
			BOARD_OFFSET + Vector2(board_width * CELL_SIZE, y * CELL_SIZE),
			Color(1,1,1,0.05)
		)

	# Borde del tablero principal
	draw_rect(
		Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE),
		Color.WHITE, false, 2.0
	)

	# 3. Dibujar piezas bloqueadas en la matriz (¡CON LA ANIMACIÓN BLANCA INTEGRADA!)
	for y in range(boardh_height):
		for x in range(board_width):
			if board[y][x] != null:
				var bloque_rect = Rect2(BOARD_OFFSET + Vector2(x, y) * CELL_SIZE, Vector2.ONE * CELL_SIZE)
				
				# Si esta línea se está borrando, la pintamos blanca
				if y in clearing_lines:
					draw_rect(bloque_rect, Color.WHITE)
				else:
					# Si no, la pintamos de su color normal
					draw_rect(bloque_rect, tetrimino_colors[board[y][x]])

	# 4. Dibujar la "Sombra" (Ghost Piece)
	if current_piece_cells.size() > 0:
		var ghost_pos = get_ghost_position()
		
		# Hacemos que la sombra sea del mismo color de la pieza, pero semitransparente
		var ghost_color = tetrimino_colors[current_piece_type]
		ghost_color.a = 0.2 
		
		for cell in current_piece_cells:
			draw_rect(
				Rect2(
					BOARD_OFFSET + Vector2(ghost_pos + cell) * CELL_SIZE,
					Vector2.ONE * CELL_SIZE
				),
				ghost_color 
			)

	# 5. Dibujar pieza activa
	for cell in current_piece_cells:
		draw_rect(
			Rect2(
				BOARD_OFFSET + Vector2(current_position + cell) * CELL_SIZE, 
				Vector2.ONE * CELL_SIZE
			),
			tetrimino_colors[current_piece_type]
		)

	# 6. Panel lateral (Score y Next)
	draw_rect(
		Rect2(PANEL_OFFSET, Vector2(PANEL_WIDTH, 360)), 
		Color(0.12, 0.12, 0.12)
	)
	draw_rect(
		Rect2(PANEL_OFFSET, Vector2(PANEL_WIDTH, 360)),
		Color.WHITE, false, 2.0
	)

	# 7. Textos de Score y High Score
	var font = ThemeDB.fallback_font
	draw_string(font, PANEL_OFFSET + Vector2(20, 40), "SCORE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(font, PANEL_OFFSET + Vector2(20, 70), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.YELLOW)
	
	draw_string(font, PANEL_OFFSET + Vector2(20, 120), "HIGH SCORE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(font, PANEL_OFFSET + Vector2(20, 150), str(high_score), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.YELLOW)
	
	draw_string(font, PANEL_OFFSET + Vector2(20, 210), "NEXT PIECE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

	# 8. Preview de la siguiente pieza incorporado
	var preview_origin = PANEL_OFFSET + Vector2(60, 240)
	for cell in tetriminos[next_piece_type]:
		draw_rect(
			Rect2(
				preview_origin + Vector2(cell) * CELL_SIZE,
				Vector2.ONE * CELL_SIZE
			),
			tetrimino_colors[next_piece_type] # También usa el diccionario de colores
		)
	
	# 9. Pantalla de Game Over
	if is_game_over:
		# Fondo semitransparente para oscurecer el tablero
		draw_rect(Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE), Color(0, 0, 0, 0.7))
		
		# Textos
		draw_string(font, BOARD_OFFSET + Vector2(20, 300), "GAME OVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 45, Color.RED)
		draw_string(font, BOARD_OFFSET + Vector2(45, 340), "Presiona ESPACIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	# 1. Fondo del tablero principal
	draw_rect(
		Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE),
		Color(0.08, 0.08, 0.08) # Un gris oscuro muy elegante
	)
	
	# 2. Tu Grid incorporado
	for x in range(board_width + 1):
		draw_line(
			BOARD_OFFSET + Vector2(x * CELL_SIZE, 0),
			BOARD_OFFSET + Vector2(x * CELL_SIZE, boardh_height * CELL_SIZE),
			Color(1,1,1,0.05)
		)

	for y in range(boardh_height + 1):
		draw_line(
			BOARD_OFFSET + Vector2(0, y * CELL_SIZE),
			BOARD_OFFSET + Vector2(board_width * CELL_SIZE, y * CELL_SIZE),
			Color(1,1,1,0.05)
		)

	# Borde del tablero principal
	draw_rect(
		Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE),
		Color.WHITE, false, 2.0
	)

	# 3. Dibujar piezas bloqueadas en la matriz (¡CON LA ANIMACIÓN BLANCA INTEGRADA!)
	for y in range(boardh_height):
		for x in range(board_width):
			if board[y][x] != null:
				var bloque_rect = Rect2(BOARD_OFFSET + Vector2(x, y) * CELL_SIZE, Vector2.ONE * CELL_SIZE)
				
				# Si esta línea se está borrando, la pintamos blanca
				if y in clearing_lines:
					draw_rect(bloque_rect, Color.WHITE)
				else:
					# Si no, la pintamos de su color normal
					draw_rect(bloque_rect, tetrimino_colors[board[y][x]])

	# 4. Dibujar la "Sombra" (Ghost Piece)
	if current_piece_cells.size() > 0:
		var ghost_pos = get_ghost_position()
		for cell in current_piece_cells:
			draw_rect(
				Rect2(
					BOARD_OFFSET + Vector2(ghost_pos + cell) * CELL_SIZE,
					Vector2.ONE * CELL_SIZE
				),
				Color(1, 1, 1, 0.2) # La sombra suele ser blanca semitransparente
			)

	# 5. Dibujar pieza activa
	for cell in current_piece_cells:
		draw_rect(
			Rect2(
				BOARD_OFFSET + Vector2(current_position + cell) * CELL_SIZE, 
				Vector2.ONE * CELL_SIZE
			),
			tetrimino_colors[current_piece_type]
		)

	# 6. Panel lateral (Score y Next)
	draw_rect(
		Rect2(PANEL_OFFSET, Vector2(PANEL_WIDTH, 360)), 
		Color(0.12, 0.12, 0.12)
	)
	draw_rect(
		Rect2(PANEL_OFFSET, Vector2(PANEL_WIDTH, 360)),
		Color.WHITE, false, 2.0
	)

	# 7. Textos de Score y High Score
	draw_string(font, PANEL_OFFSET + Vector2(20, 40), "SCORE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(font, PANEL_OFFSET + Vector2(20, 70), str(score), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.YELLOW)
	
	draw_string(font, PANEL_OFFSET + Vector2(20, 120), "HIGH SCORE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(font, PANEL_OFFSET + Vector2(20, 150), str(high_score), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.YELLOW)
	
	draw_string(font, PANEL_OFFSET + Vector2(20, 210), "NEXT PIECE:", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)

	# 8. Preview de la siguiente pieza incorporado
	for cell in tetriminos[next_piece_type]:
		draw_rect(
			Rect2(
				preview_origin + Vector2(cell) * CELL_SIZE,
				Vector2.ONE * CELL_SIZE
			),
			tetrimino_colors[next_piece_type] # También usa el diccionario de colores
		)
	
	# 9. Pantalla de Game Over
	if is_game_over:
		# Fondo semitransparente para oscurecer el tablero
		draw_rect(Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE), Color(0, 0, 0, 0.7))
		
		# Textos
		draw_string(font, BOARD_OFFSET + Vector2(20, 300), "GAME OVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 45, Color.RED)
		draw_string(font, BOARD_OFFSET + Vector2(45, 340), "Presiona ESPACIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)

func refill_bag():
	piece_bag = tetriminos.keys()
	piece_bag.shuffle()

func game_over():
	var new_record = false

	if score > high_score:
		high_score = score
		save_high_score()
		new_record = true

	if new_record:
		print("GAME OVER - NEW HIGH SCORE!")
	else:
		print("GAME OVER")

	# 1. Encendemos la señal de Game Over para que _draw() muestre el texto
	is_game_over = true 
	
	# 2. Le decimos a Godot que actualice la pantalla para que aparezcan las letras
	queue_redraw()

func restart_game():
	score = 0
	is_game_over = false
	
	# Vaciar la matriz lógica
	for y in range(boardh_height):
		for x in range(board_width):
			board[y][x] = null
			
	spawn_piece()

func save_high_score():
	var file = FileAccess.open("user://save.dat", FileAccess.WRITE)
	if file:
		file.store_32(high_score)

func load_high_score():
	if FileAccess.file_exists("user://save.dat"):
		var file = FileAccess.open("user://save.dat", FileAccess.READ)
		if file:
			high_score = file.get_32()
