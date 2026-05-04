extends Node2D

var board_width = 10
var boardh_height = 20

var board = []

var current_piece_type
var current_piece_cells = []
var current_position = Vector2i(5,0)

var fall_timer = 0.0
var fall_interval = 0.5
var score = 0
var high_score = 0
var is_game_over = false

# GUI Constantes
const CELL_SIZE = 32
const BOARD_OFFSET = Vector2(40, 40)
const PANEL_OFFSET = Vector2(420, 40)
const PANEL_WIDTH = 180

var next_piece_type = "O"

const tetriminos = {
	"I": [
		Vector2i(-1,0),
		Vector2i(0,0),
		Vector2i(1,0),
		Vector2i(2,0)
	],
	"O": [
		Vector2i(0,0),
		Vector2i(1,0),
		Vector2i(0,1),
		Vector2i(1,1)
	]
}

func _ready() -> void:
	# 1. Inicializar la matriz bidimensional con valores nulos
	for y in range(boardh_height):
		var row = []
		for x in range(board_width):
			row.append(null)
		board.append(row)
		
	load_high_score()
	spawn_piece()

func spawn_piece():
	current_piece_type = next_piece_type
	next_piece_type = tetriminos.keys().pick_random()

	current_piece_cells = tetriminos[current_piece_type].duplicate()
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
	for cell in current_piece_cells:
		var x = current_position.x + cell.x
		var y = current_position.y + cell.y
		if y >= 0: # Evitar errores si la pieza se bloquea por encima del tablero
			board[y][x] = current_piece_type
	
	clear_lines()
	spawn_piece()

func clear_lines():
	var lines_cleared = 0
	var y = boardh_height - 1 # Empezamos desde abajo
	
	while y >= 0:
		if not board[y].has(null): # Si la fila está llena
			board.remove_at(y)
			
			# Crear fila vacía arriba
			var new_row = []
			for x in range(board_width):
				new_row.append(null)
			board.insert(0, new_row)
			
			lines_cleared += 1
			# ¡OJO AQUI! NO restamos 'y' porque la fila de arriba acaba de caer a esta misma posición 'y'. 
			# Tenemos que volver a revisarla.
		else:
			# Solo pasamos a la siguiente fila de arriba si esta no estaba llena
			y -= 1 
			
	if lines_cleared > 0:
		score += 100 * lines_cleared

func rotate_piece():
	var rotated = []
	for cell in current_piece_cells:
		rotated.append(Vector2i(-cell.y, cell.x))
	
	if is_valid_position(current_position, rotated):
		current_piece_cells = rotated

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

	# Controles
	if Input.is_action_just_pressed("left"):
		move_piece(Vector2i(-1,0))
	elif Input.is_action_just_pressed("right"):
		move_piece(Vector2i(1,0))	
	elif Input.is_action_just_pressed("up"):
		rotate_piece()
	elif Input.is_action_just_pressed("down"):
		move_piece(Vector2i(0,1))
		fall_timer = 0 # Reiniciar para no hacer doble movimiento
	elif Input.is_action_just_pressed("space"):
		hard_drop()
	
	# Caída por tiempo
	if fall_timer >= fall_interval:
		fall_timer = 0
		move_piece(Vector2i(0,1))

	# Pedirle a Godot que vuelva a ejecutar _draw() este frame
	queue_redraw()

func move_piece(direction: Vector2i):
	var new_position = current_position + direction
	
	if is_valid_position(new_position, current_piece_cells):
		current_position = new_position
	elif direction == Vector2i(0,1):
		lock_piece()

func _draw():
	# 1. Fondo del tablero principal
	draw_rect(
		Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE),
		Color(0.08, 0.08, 0.08)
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

	# 3. Dibujar piezas bloqueadas en la matriz
	for y in range(boardh_height):
		for x in range(board_width):
			if board[y][x] != null:
				draw_rect(
					Rect2(
						BOARD_OFFSET + Vector2(x, y) * CELL_SIZE, # Se añadió BOARD_OFFSET
						Vector2.ONE * CELL_SIZE
					),
					Color.BLUE # Aquí después puedes cambiar el color según el tipo de pieza
				)

	# 4. Dibujar la "Sombra" (Ghost Piece)
	if current_piece_cells.size() > 0:
		var ghost_pos = get_ghost_position()
		for cell in current_piece_cells:
			draw_rect(
				Rect2(
					BOARD_OFFSET + Vector2(ghost_pos + cell) * CELL_SIZE,
					Vector2.ONE * CELL_SIZE
				),
				Color(1, 1, 1, 0.20)
			)

	# 5. Dibujar pieza activa
	for cell in current_piece_cells:
		draw_rect(
			Rect2(
				BOARD_OFFSET + Vector2(current_position + cell) * CELL_SIZE, # Se añadió BOARD_OFFSET
				Vector2.ONE * CELL_SIZE
			),
			Color.CYAN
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

	# 7. Textos de Score y High Score (Usando la fuente por defecto de Godot)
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
			Color.ORANGE
		)
	# 9. Pantalla de Game Over
	if is_game_over:
		
		# Fondo semitransparente para oscurecer el tablero
		draw_rect(Rect2(BOARD_OFFSET, Vector2(board_width, boardh_height) * CELL_SIZE), Color(0, 0, 0, 0.7))
		
		# Textos
		draw_string(font, BOARD_OFFSET + Vector2(20, 300), "GAME OVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 45, Color.RED)
		draw_string(font, BOARD_OFFSET + Vector2(45, 340), "Presiona ESPACIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)

func game_over():
	if score > high_score:
		high_score = score
		save_high_score()
	
	is_game_over = true
	queue_redraw() # Le pedimos a Godot que dibuje la pantalla una vez más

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
