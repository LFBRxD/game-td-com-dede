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
var fallback_path: Array[Vector2i] = []  # Rota mais curta para fallback

@export var tower_ratio: float = 0.4  # 40% do grid para torres
@export var path_ratio: float = 0.6  # 60% do grid para caminho
@export var min_tower_cells_ratio: float = 0.2  # Mínimo 20% das células disponíveis para torres
@export var max_generation_attempts: int = 10  # Máximo de tentativas antes de usar fallback

@onready var grid_cell_scene: PackedScene = preload("res://scenes/Grid/GridCell.tscn")

func _ready():
	# Ajustar offset para centralizar o grid no chão
	# Grid de 10x10 com células de 2.0 = 20x20 unidades
	# Chão também é 20x20, então centralizamos começando em -9 (para que o centro da primeira célula seja em -8)
	# Fórmula: -(grid_size * cell_size) / 2 + cell_size / 2
	var total_width = grid_size.x * cell_size
	var total_depth = grid_size.y * cell_size
	grid_offset = Vector3(-total_width / 2.0 + cell_size / 2.0, 0.0, -total_depth / 2.0 + cell_size / 2.0)
	
	# Criar grid primeiro (precisa existir antes de gerar caminho)
	create_grid()
	
	# Criar caminho padrão como fallback primeiro
	# Isso garante que sempre teremos um fallback válido
	create_default_path()
	
	# Gerar caminho aleatório (substituirá o fallback se for válido)
	print("GridManager: [INIT] Iniciando geração de mapa aleatório...")
	generate_random_path()
	
	# Marcar células do caminho visualmente
	mark_path_cells()
	
	print("GridManager: [INIT] Mapa gerado com ", path_cells.size(), " células de caminho")
	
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
	# Criar caminho padrão: linha reta do início ao fim (fallback)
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
	
	# Guardar como fallback
	fallback_path = path_cells.duplicate()
	
	# Criar set para busca rápida
	path_cells_set.clear()
	for cell in path_cells:
		path_cells_set[cell] = true

func generate_random_path():
	# Gerar caminho aleatório com todas as restrições
	print("GridManager: [PATH] Iniciando geração de caminho aleatório...")
	
	var total_cells = grid_size.x * grid_size.y
	var min_tower_cells = int(total_cells * min_tower_cells_ratio)
	var max_path_cells = int(total_cells * path_ratio)
	
	var best_path: Array[Vector2i] = []
	var shortest_path_length = INF
	
	# Guardar fallback atual (caminho padrão) como melhor opção inicial
	if not fallback_path.is_empty():
		best_path = fallback_path.duplicate()
		shortest_path_length = fallback_path.size()
	
	# Tentar gerar caminho válido até max_generation_attempts vezes
	for attempt in range(max_generation_attempts):
		print("GridManager: [PATH] === Tentativa ", attempt + 1, " de ", max_generation_attempts, " ===")
		var random_path = _generate_single_random_path()
		
		if random_path.is_empty():
			print("GridManager: [PATH] Tentativa ", attempt + 1, " falhou - caminho vazio")
			continue
		
		print("GridManager: [PATH] Caminho gerado com ", random_path.size(), " células")
		
		# Verificar se está conectado
		if not _is_path_connected(random_path):
			print("GridManager: [PATH] Tentativa ", attempt + 1, " falhou - caminho desconectado")
			continue
		
		# Verificar proporção de células
		var path_length = random_path.size()
		var available_tower_cells = total_cells - path_length
		
		if path_length > max_path_cells:
			print("GridManager: [PATH] Tentativa ", attempt + 1, " falhou - muito longo (", path_length, " > ", max_path_cells, ")")
			continue
		
		if available_tower_cells < min_tower_cells:
			print("GridManager: [PATH] Tentativa ", attempt + 1, " falhou - poucas células para torres (", available_tower_cells, " < ", min_tower_cells, ")")
			continue
		
		# Verificar se há espaço agrupado para torres
		if not _has_grouped_tower_space(random_path, min_tower_cells):
			print("GridManager: [PATH] Tentativa ", attempt + 1, " falhou - sem espaço agrupado para torres")
			continue
		
		# Guardar rota mais curta (para fallback futuro)
		if path_length < shortest_path_length:
			shortest_path_length = path_length
			best_path = random_path.duplicate()
			fallback_path = random_path.duplicate()
			print("GridManager: [PATH] Nova melhor rota encontrada - comprimento: ", path_length)
		
		# Se passou em todas as validações, usar este caminho
		print("GridManager: [PATH] ✓ Caminho válido encontrado na tentativa ", attempt + 1, " - comprimento: ", path_length)
		path_cells = random_path.duplicate()
		_update_path_cells_set()
		print("GridManager: [PATH] Caminho aplicado: ", path_cells.size(), " células")
		return
	
	# Se chegou aqui, nenhum caminho válido foi encontrado
	# Usar fallback (rota mais curta ou caminho padrão)
	if best_path.is_empty():
		print("GridManager: [PATH] Nenhum caminho válido encontrado, usando caminho padrão como fallback")
		# Fallback já está em path_cells do create_default_path(), apenas atualizar set
		_update_path_cells_set()
	else:
		print("GridManager: [PATH] Usando rota fallback (mais curta) - comprimento: ", best_path.size())
		path_cells = best_path.duplicate()
		fallback_path = best_path.duplicate()  # Atualizar fallback
		_update_path_cells_set()
		print("GridManager: [PATH] Caminho fallback aplicado: ", path_cells.size(), " células")

func _generate_single_random_path() -> Array[Vector2i]:
	# Gerar um caminho aleatório com curvas e variações
	# IMPORTANTE: Cada célula só pode aparecer UMA vez no caminho (sem retornos)
	# OBJETIVO: Forçar caminhos sinuosos, não linhas retas
	# VERSÃO OTIMIZADA: 1-2 waypoints para garantir alta taxa de sucesso
	
	# Criar 1-2 waypoints (otimizado para melhor taxa de sucesso)
	var num_waypoints = randi_range(1, 2)
	var waypoints: Array[Vector2i] = []
	
	# Gerar waypoints simples (mais flexível)
	var min_x = max(2, int(grid_size.x * 0.2))
	var max_x = min(grid_size.x - 3, int(grid_size.x * 0.8))
	var min_y = max(2, int(grid_size.y * 0.2))
	var max_y = min(grid_size.y - 3, int(grid_size.y * 0.8))
	
	# Gerar waypoints aleatórios (sem restrição de quadrantes)
	for i in range(num_waypoints):
		var attempts = 0
		while attempts < 20:
			var waypoint = Vector2i(
				randi_range(min_x, max_x),
				randi_range(min_y, max_y)
			)
			if waypoint != path_start_cell and waypoint != path_end_cell:
				waypoints.append(waypoint)
				break
			attempts += 1
	
	# Ordenar waypoints por distância do start para criar um caminho mais lógico
	waypoints.sort_custom(func(a, b): 
		var dist_a = _heuristic(path_start_cell, a)
		var dist_b = _heuristic(path_start_cell, b)
		return dist_a < dist_b
	)
	
	print("GridManager: [PATH] Gerando caminho sinuoso com ", waypoints.size(), " waypoints: ", waypoints)
	
	# Construir caminho passando pelos waypoints
	var full_path: Array[Vector2i] = []
	var used_cells: Dictionary = {}  # Rastrear células já usadas (sistema de numeração)
	var cell_order: int = 1  # Contador de ordem (1, 2, 3, 4, 5...)
	
	var current = path_start_cell
	full_path.append(current)
	used_cells[current] = cell_order
	cell_order += 1
	
	# Adicionar waypoints e destino
	var targets = waypoints.duplicate()
	targets.append(path_end_cell)
	
	for target in targets:
		# SEMPRE usar aleatoriedade máxima para forçar curvas
		var segment = _find_path_between_avoiding(current, target, used_cells, true)
		if segment.is_empty():
			# Se falhar, tentar sem aleatoriedade como fallback
			print("GridManager: [PATH] Tentativa com aleatoriedade falhou, tentando sem...")
			segment = _find_path_between_avoiding(current, target, used_cells, false)
			if segment.is_empty():
				print("GridManager: [PATH] Falha ao encontrar caminho entre ", current, " e ", target, " evitando células usadas")
				return []  # Falha total
		
		# Adicionar segmento (sem duplicar o ponto inicial)
		if segment.size() > 1:
			segment.remove_at(0)  # Remover primeiro ponto (já está no caminho)
		
		# Verificar se há células duplicadas antes de adicionar
		for cell in segment:
			if used_cells.has(cell):
				print("GridManager: [PATH] ERRO: Célula ", cell, " já está no caminho na posição ", used_cells[cell], "!")
				return []  # Caminho inválido - tem retorno
			
			full_path.append(cell)
			used_cells[cell] = cell_order
			cell_order += 1
		
		current = target
	
	# Verificar se o caminho tem curvas suficientes (não é linha reta)
	var curves = _count_curves(full_path)
	var min_curves = max(2, int(full_path.size() * 0.08))  # Pelo menos 8% do caminho deve ter curvas (otimizado)
	
	if curves < min_curves:
		print("GridManager: [PATH] Caminho muito reto (", curves, " curvas, mínimo: ", min_curves, "), tentando novamente...")
		return []  # Forçar nova tentativa
	
	print("GridManager: [PATH] Caminho gerado com ", full_path.size(), " células, ", curves, " curvas (ordem: 1-", cell_order - 1, ")")
	print("GridManager: [PATH] Verificação: Todas as células são únicas? ", _verify_path_uniqueness(full_path))
	return full_path

func _count_curves(path: Array[Vector2i]) -> int:
	# Contar quantas curvas (mudanças de direção) o caminho tem
	if path.size() < 3:
		return 0
	
	var curves = 0
	for i in range(2, path.size()):
		var dx1 = path[i-1].x - path[i-2].x
		var dy1 = path[i-1].y - path[i-2].y
		var dx2 = path[i].x - path[i-1].x
		var dy2 = path[i].y - path[i-1].y
		
		if dx1 != dx2 or dy1 != dy2:
			curves += 1
	
	return curves

func _verify_path_uniqueness(path: Array[Vector2i]) -> bool:
	# Verificar se todas as células do caminho são únicas
	var seen: Dictionary = {}
	for i in range(path.size()):
		var cell = path[i]
		if seen.has(cell):
			print("GridManager: [PATH] ERRO: Célula ", cell, " aparece nas posições ", seen[cell], " e ", i + 1)
			return false
		seen[cell] = i + 1
	return true

func _find_path_between_avoiding(start: Vector2i, end: Vector2i, used_cells: Dictionary, use_randomness: bool) -> Array[Vector2i]:
	# Encontrar caminho evitando células já usadas (sem retornos)
	var path: Array[Vector2i] = []
	var open_set: Array[Vector2i] = []
	var closed_set: Dictionary = {}  # Evitar revisitar células
	var came_from: Dictionary = {}
	var g_score: Dictionary = {}
	var f_score: Dictionary = {}
	
	# Inicializar
	open_set.append(start)
	g_score[start] = 0
	f_score[start] = _heuristic(start, end)
	
	# A* com aleatoriedade
	var iterations = 0
	var max_iterations = grid_size.x * grid_size.y * 2  # Otimizado (mesmo do Python)
	
	while not open_set.is_empty() and iterations < max_iterations:
		iterations += 1
		
		# Escolher nó - aleatoriedade balanceada se use_randomness for true
		var current: Vector2i
		if use_randomness and open_set.size() > 1:
			# Ordenar por f_score
			open_set.sort_custom(func(a, b): return f_score.get(a, INF) < f_score.get(b, INF))
			# Escolher entre os melhores 5-8 nós aleatoriamente (70% de chance)
			# Balanceado para curvas sem ser excessivo
			if randf() < 0.7:
				var top_n = min(8, open_set.size())  # Top 8 (otimizado)
				var random_index = randi() % top_n
				current = open_set[random_index]
			else:
				# 30% de chance de escolher completamente aleatório
				current = open_set[randi() % open_set.size()]
		else:
			# Escolher o melhor
			current = open_set[0]
			for node in open_set:
				if f_score.get(node, INF) < f_score.get(current, INF):
					current = node
		
		open_set.erase(current)
		closed_set[current] = true  # Marcar como visitado
		
		# Se chegou ao destino
		if current == end:
			# Reconstruir caminho
			path = _reconstruct_path(came_from, current)
			# Verificar se há células já usadas no caminho (exceto o start, que sempre estará lá)
			# Remover o start do caminho para verificação, pois ele já está em used_cells
			if path.size() > 1:
				var path_without_start = path.slice(1)  # Remover primeiro elemento (start)
				if _path_has_used_cells(path_without_start, used_cells):
					return []  # Caminho inválido - tem retorno
			return path
		
		# Explorar vizinhos
		var neighbors = _get_neighbors(current)
		for neighbor in neighbors:
			# Pular se já foi visitado nesta busca
			if closed_set.has(neighbor):
				continue
			
			# Pular se a célula já está no caminho principal (evitar retornos)
			if used_cells.has(neighbor):
				continue  # IMPORTANTE: Não pode usar células já numeradas
			
			# Adicionar aleatoriedade otimizada se use_randomness for true
			var base_cost = 1.0
			if use_randomness:
				# Aleatoriedade balanceada - força curvas sem ser excessivo
				base_cost += randf() * 3.0  # 0 a 3 (otimizado)
			
			var tentative_g = g_score.get(current, INF) + base_cost
			
			# Só atualizar se for melhor ou se ainda não foi visitado
			if not g_score.has(neighbor) or tentative_g < g_score.get(neighbor, INF):
				came_from[neighbor] = current
				g_score[neighbor] = tentative_g
				
				# Heurística com aleatoriedade balanceada
				var heuristic_mult = 1.0
				if use_randomness:
					heuristic_mult = 0.6 + randf() * 0.8  # Entre 0.6 e 1.4 (otimizado)
				
				f_score[neighbor] = tentative_g + _heuristic(neighbor, end) * heuristic_mult
				
				if not neighbor in open_set:
					open_set.append(neighbor)
	
	# Se não encontrou caminho, retornar vazio
	print("GridManager: [PATH] Falha ao encontrar caminho entre ", start, " e ", end, " evitando células usadas (iterações: ", iterations, ")")
	return []

func _path_has_used_cells(path: Array[Vector2i], used_cells: Dictionary) -> bool:
	# Verificar se o caminho contém células já usadas
	for cell in path:
		if used_cells.has(cell):
			print("GridManager: [PATH] ERRO: Célula ", cell, " já está no caminho na posição ", used_cells[cell])
			return true
	return false

func _find_path_between(start: Vector2i, end: Vector2i, use_randomness: bool) -> Array[Vector2i]:
	# Versão antiga mantida para compatibilidade (não usa mais)
	return _find_path_between_avoiding(start, end, {}, use_randomness)

func _remove_loops(path: Array[Vector2i]) -> Array[Vector2i]:
	# Remover loops do caminho (células repetidas)
	if path.size() < 2:
		return path
	
	var cleaned_path: Array[Vector2i] = []
	var seen: Dictionary = {}
	
	for cell in path:
		if not seen.has(cell):
			cleaned_path.append(cell)
			seen[cell] = true
		else:
			# Se encontrou loop, remover células até a primeira ocorrência
			while cleaned_path.size() > 0 and cleaned_path[-1] != cell:
				var removed = cleaned_path.pop_back()
				seen.erase(removed)
	
	return cleaned_path

func _heuristic(a: Vector2i, b: Vector2i) -> float:
	# Distância de Manhattan
	return abs(a.x - b.x) + abs(a.y - b.y)

func _get_neighbors(cell: Vector2i) -> Array[Vector2i]:
	# Retornar células vizinhas válidas (adjacentes)
	var neighbors: Array[Vector2i] = []
	var directions = [
		Vector2i(1, 0),   # Direita
		Vector2i(-1, 0),  # Esquerda
		Vector2i(0, 1),  # Baixo
		Vector2i(0, -1)  # Cima
	]
	
	for dir in directions:
		var neighbor = cell + dir
		if _is_valid_cell(neighbor):
			neighbors.append(neighbor)
	
	# Embaralhar para adicionar aleatoriedade
	neighbors.shuffle()
	return neighbors

func _is_valid_cell(cell: Vector2i) -> bool:
	# Verificar se a célula está dentro do grid
	return cell.x >= 0 and cell.x < grid_size.x and cell.y >= 0 and cell.y < grid_size.y

func _reconstruct_path(came_from: Dictionary, current: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [current]
	
	while came_from.has(current):
		current = came_from[current]
		path.insert(0, current)
	
	return path

func _is_path_connected(path: Array[Vector2i]) -> bool:
	# Verificar se cada célula está conectada à anterior
	if path.size() < 2:
		return true
	
	for i in range(1, path.size()):
		var prev = path[i - 1]
		var curr = path[i]
		
		# Verificar se são adjacentes (Manhattan distance = 1)
		var distance = abs(prev.x - curr.x) + abs(prev.y - curr.y)
		if distance != 1:
			print("GridManager: [PATH] Células desconectadas: ", prev, " -> ", curr, " (distância: ", distance, ")")
			return false
	
	return true

func _has_grouped_tower_space(path: Array[Vector2i], min_cells: int) -> bool:
	# Verificar se há pelo menos um grupo de células disponíveis para torres
	var path_set: Dictionary = {}
	for cell in path:
		path_set[cell] = true
	
	# Encontrar grupos de células disponíveis usando flood fill
	var visited: Dictionary = {}
	var groups: Array[Array] = []
	
	for x in range(grid_size.x):
		for y in range(grid_size.y):
			var cell = Vector2i(x, y)
			if not path_set.has(cell) and not visited.has(cell):
				var group = _flood_fill_group(cell, path_set, visited)
				if group.size() >= min_cells:
					groups.append(group)
	
	# Verificar se há pelo menos um grupo grande o suficiente
	# Isso garante que o jogador pode colocar torres em áreas agrupadas
	if groups.size() == 0:
		print("GridManager: [PATH] Nenhum grupo de células para torres encontrado (mínimo: ", min_cells, ")")
		return false
	
	print("GridManager: [PATH] Encontrados ", groups.size(), " grupos de células para torres (maior: ", groups[0].size(), ")")
	return true

func _flood_fill_group(start: Vector2i, path_set: Dictionary, visited: Dictionary) -> Array[Vector2i]:
	var group: Array[Vector2i] = []
	var stack: Array[Vector2i] = [start]
	visited[start] = true
	
	while not stack.is_empty():
		var current = stack.pop_back()
		group.append(current)
		
		var neighbors = _get_neighbors(current)
		for neighbor in neighbors:
			if not path_set.has(neighbor) and not visited.has(neighbor):
				visited[neighbor] = true
				stack.append(neighbor)
	
	return group

func _update_path_cells_set():
	# Atualizar set de células do caminho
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
	print("GridManager: [MARK] Marcando ", path_cells.size(), " células do caminho...")
	var marked_count = 0
	for i in range(path_cells.size()):
		var cell_pos = path_cells[i]
		if not grid_cells.has(cell_pos):
			print("GridManager: [MARK] AVISO: Célula ", cell_pos, " não encontrada no grid!")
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
		marked_count += 1
	
	print("GridManager: [MARK] ", marked_count, " células marcadas com sucesso")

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
