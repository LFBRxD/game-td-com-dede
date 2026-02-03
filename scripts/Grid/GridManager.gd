extends Node3D
class_name GridManager

## Gerenciador do grid do mapa
## Define células onde torres podem ser posicionadas

signal cell_selected(cell_position: Vector3)
signal cell_clicked_for_tower(cell: GridCell, world_position: Vector3)
signal tower_placed(cell_position: Vector3, tower: Node)

@export var grid_size: Vector2i = Vector2i(10, 10)
@export var cell_size: float = 2.0
@export var grid_offset: Vector3 = Vector3.ZERO

# Caminho no grid - células que os inimigos percorrem
@export var path_start_cell: Vector2i = Vector2i(0, 5)  # Célula inicial
@export var path_end_cell: Vector2i = Vector2i(9, 5)     # Célula final
@export var path_cells: Array[Vector2i] = []  # Células do caminho (preenchido automaticamente)

var grid_cells: Dictionary = {}  # Vector2i -> GridCell
var occupied_cells: Dictionary = {}  # Vector2i -> Node
var path_cells_set: Dictionary = {}  # Vector2i -> bool (para busca rápida)

@onready var grid_cell_scene: PackedScene = preload("res://scenes/Grid/GridCell.tscn")

func _ready():
	# Ajustar offset para centralizar o grid no chão
	# Grid de 10x10 com células de 2.0 = 20x20 unidades
	# Chão também é 20x20, então centralizamos começando em -9 (para que o centro da primeira célula seja em -8)
	# Fórmula: -(grid_size * cell_size) / 2 + cell_size / 2
	var total_width = grid_size.x * cell_size
	var total_depth = grid_size.y * cell_size
	grid_offset = Vector3(-total_width / 2.0 + cell_size / 2.0, 0.0, -total_depth / 2.0 + cell_size / 2.0)
	
	# Criar caminho automático se não estiver definido
	if path_cells.is_empty():
		create_default_path()
	
	create_grid()
	mark_path_cells()
	
	# Conectar com TowerManager para posicionamento
	var tower_manager = get_node_or_null("/root/Main/TowerManager")
	if tower_manager:
		cell_selected.connect(_on_cell_selected_for_tower)
	
	# Notificar PathManager sobre o caminho (após um frame)
	call_deferred("update_path_manager")

func _on_cell_selected_for_tower(cell_position: Vector3):
	var tower_manager = get_node_or_null("/root/Main/TowerManager")
	if tower_manager and tower_manager.selected_tower_type and not tower_manager.is_dragging:
		var grid_pos = world_to_grid(cell_position)
		if can_place_tower(grid_pos):
			var tower = tower_manager.create_tower(tower_manager.selected_tower_type)
			if tower:
				var game_manager = get_node_or_null("/root/Main/GameManager")
				if game_manager and game_manager.spend_currency(tower.cost):
					place_tower(grid_pos, tower)
					tower_manager.tower_placed.emit(tower)
					tower_manager.selected_tower_type = ""

func create_default_path():
	# Criar caminho padrão: linha reta do início ao fim
	path_cells.clear()
	
	var current = path_start_cell
	var end = path_end_cell
	
	# Algoritmo simples: mover em X primeiro, depois em Z
	while current != end:
		path_cells.append(current)
		
		if current.x < end.x:
			current = Vector2i(current.x + 1, current.y)
		elif current.x > end.x:
			current = Vector2i(current.x - 1, current.y)
		elif current.y < end.y:
			current = Vector2i(current.x, current.y + 1)
		elif current.y > end.y:
			current = Vector2i(current.x, current.y - 1)
	
	# Adicionar célula final
	path_cells.append(end)
	
	# Criar set para busca rápida
	path_cells_set.clear()
	for cell in path_cells:
		path_cells_set[cell] = true

func create_grid():
	for x in range(grid_size.x):
		for z in range(grid_size.y):
			var cell_pos_2d = Vector2i(x, z)
			# Células em Y=0.05 para ficarem ligeiramente acima do chão (Y=-0.5)
			var cell_pos_3d = grid_offset + Vector3(x * cell_size, 0.05, z * cell_size)
			
			var cell = grid_cell_scene.instantiate()
			cell.position = cell_pos_3d
			cell.cell_coordinates = cell_pos_2d
			cell.cell_size = cell_size
			add_child(cell)
			
			grid_cells[cell_pos_2d] = cell
			cell.cell_clicked.connect(_on_cell_clicked)

func mark_path_cells():
	# Marcar células do caminho com cores diferentes
	for i in range(path_cells.size()):
		var cell_pos = path_cells[i]
		if not grid_cells.has(cell_pos):
			continue
		
		var cell = grid_cells[cell_pos]
		
		if i == 0:
			# Célula inicial - cor verde
			cell.set_path_cell_type(GridCell.PathCellType.START)
		elif i == path_cells.size() - 1:
			# Célula final - cor vermelha
			cell.set_path_cell_type(GridCell.PathCellType.END)
		else:
			# Células do caminho - cor amarela/laranja
			cell.set_path_cell_type(GridCell.PathCellType.PATH)

func update_path_manager():
	# Atualizar PathManager com as posições do caminho no grid
	var path_manager = get_node_or_null("/root/Main/PathManager")
	if not path_manager:
		return
	
	var path_points: Array[Vector3] = []
	for cell_pos in path_cells:
		var world_pos = grid_to_world(cell_pos)
		world_pos.y = 0.5  # Altura do caminho
		path_points.append(world_pos)
	
	var path_mgr = path_manager as PathManager
	if path_mgr:
		path_mgr.path_points = path_points
		path_mgr.create_path_from_points()

func world_to_grid(world_pos: Vector3) -> Vector2i:
	var local_pos = world_pos - grid_offset
	var x = int(round(local_pos.x / cell_size))
	var z = int(round(local_pos.z / cell_size))
	return Vector2i(x, z)

func grid_to_world(grid_pos: Vector2i) -> Vector3:
	return grid_offset + Vector3(grid_pos.x * cell_size, 0, grid_pos.y * cell_size)

func is_cell_occupied(grid_pos: Vector2i) -> bool:
	var result = occupied_cells.has(grid_pos)
	print("GridManager: [DEBUG] is_cell_occupied(", grid_pos, ") = ", result)
	if result:
		print("GridManager: [DEBUG] Torre encontrada: ", occupied_cells.get(grid_pos))
	return result

func get_cell_at(grid_pos: Vector2i) -> GridCell:
	return grid_cells.get(grid_pos)

func get_tower_at(grid_pos: Vector2i) -> Node:
	return occupied_cells.get(grid_pos)

func is_path_cell(grid_pos: Vector2i) -> bool:
	return path_cells_set.has(grid_pos)

func can_place_tower(grid_pos: Vector2i) -> bool:
	# Não pode colocar torre em células do caminho
	if path_cells_set.has(grid_pos):
		return false
	return grid_cells.has(grid_pos) and not is_cell_occupied(grid_pos)

func place_tower(grid_pos: Vector2i, tower: Node) -> bool:
	if not can_place_tower(grid_pos):
		return false
	
	var world_pos = grid_to_world(grid_pos)
	tower.position = world_pos
	tower.grid_position = grid_pos
	occupied_cells[grid_pos] = tower
	
	# Adicionar torre à cena (como filho do GridManager)
	add_child(tower)
	
	if grid_cells.has(grid_pos):
		grid_cells[grid_pos].set_occupied(true)
	
	tower_placed.emit(world_pos, tower)
	return true

func remove_tower(grid_pos: Vector2i):
	if occupied_cells.has(grid_pos):
		occupied_cells.erase(grid_pos)
		if grid_cells.has(grid_pos):
			grid_cells[grid_pos].set_occupied(false)

func _on_cell_clicked(cell: GridCell):
	var coords = cell.cell_coordinates
	print("GridManager: [CLICOU] Célula (", coords.x, ", ", coords.y, ")")
	print("GridManager: [CLICOU] Posição mundo: ", cell.position)
	cell_selected.emit(cell.position)
	# Emitir sinal para menu de seleção de torres
	cell_clicked_for_tower.emit(cell, cell.position)