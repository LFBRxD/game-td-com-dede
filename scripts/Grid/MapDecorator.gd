extends Node3D
class_name MapDecorator

## Decorador do mapa usando modelos GLB
## Coloca objetos decorativos baseado no tipo identificado pelo nome

@export var model_scale: float = 2.0  # Escala dos modelos (são pequenos)
@export var decoration_density: float = 0.3  # Densidade de decorações (0.0 a 1.0)

var grid_manager: GridManager
var path_cells: Array[Vector2i] = []

# Categorias de modelos baseadas no nome
var tile_models: Array[String] = []
var detail_models: Array[String] = []
var structure_models: Array[String] = []
var spawn_models: Array[String] = []

func _ready():
	grid_manager = get_node_or_null("../GridManager")
	if not grid_manager:
		grid_manager = get_node_or_null("/root/Main/GridManager")
	
	if grid_manager:
		# Aguardar grid ser criado e caminho ser gerado
		await get_tree().process_frame
		await get_tree().process_frame
		path_cells = grid_manager.path_cells
		load_model_categories()
		decorate_map()
	else:
		print("MapDecorator: AVISO - GridManager não encontrado")

func load_model_categories():
	# Carregar modelos baseado no nome
	var base_path = "res://assets/Caminho/Models/GLB format/"
	
	# Tiles do caminho
	tile_models = [
		"tile-straight.glb",
		"tile-corner-round.glb",
		"tile-corner-square.glb",
		"tile-transition.glb",
		"tile-split.glb",
		"tile-end.glb",
		"tile-end-round.glb",
		"tile-dirt.glb",
		"tile-rock.glb",
		"tile-hill.glb"
	]
	
	# Detalhes decorativos
	detail_models = [
		"detail-tree.glb",
		"detail-tree-large.glb",
		"detail-rocks.glb",
		"detail-rocks-large.glb",
		"detail-crystal.glb",
		"detail-crystal-large.glb",
		"detail-dirt.glb",
		"detail-dirt-large.glb"
	]
	
	# Estruturas
	structure_models = [
		"wood-structure.glb",
		"wood-structure-high.glb",
		"wood-structure-part.glb",
		"wood-structure-high-part.glb"
	]
	
	# Pontos de spawn
	spawn_models = [
		"spawn-square.glb",
		"spawn-round.glb",
		"tile-spawn.glb",
		"tile-spawn-round.glb",
		"tile-spawn-end.glb",
		"tile-spawn-end-round.glb"
	]

func decorate_map():
	if not grid_manager:
		print("MapDecorator: GridManager não encontrado")
		return
	
	print("MapDecorator: Iniciando decoração do mapa...")
	
	# Colocar spawn no início do caminho
	if path_cells.size() > 0:
		place_spawn_at_cell(path_cells[0])
	
	# Colocar spawn no fim do caminho
	if path_cells.size() > 1:
		place_spawn_at_cell(path_cells[-1])
	
	# Decorar células do caminho
	decorate_path_cells()
	
	# Decorar células vazias (não-caminho)
	decorate_empty_cells()
	
	print("MapDecorator: Decoração concluída")

func place_spawn_at_cell(cell_pos: Vector2i):
	var world_pos = grid_manager.grid_to_world(cell_pos)
	world_pos.y = 0.0
	
	# Escolher modelo de spawn aleatório
	var spawn_model = spawn_models[randi() % spawn_models.size()]
	place_model_at_position(spawn_model, world_pos, 0.0)

func decorate_path_cells():
	# Decorar células do caminho com tiles apropriados
	for i in range(path_cells.size()):
		var cell_pos = path_cells[i]
		var world_pos = grid_manager.grid_to_world(cell_pos)
		world_pos.y = 0.0
		
		# Escolher tile baseado na posição no caminho
		var tile_model = choose_path_tile(i)
		if tile_model:
			place_model_at_position(tile_model, world_pos, 0.0)
		
		# Adicionar detalhes ocasionalmente
		if randf() < decoration_density * 0.5:
			var detail_model = detail_models[randi() % detail_models.size()]
			var detail_pos = world_pos + Vector3(
				randf_range(-0.3, 0.3),
				0.0,
				randf_range(-0.3, 0.3)
			)
			place_model_at_position(detail_model, detail_pos, 0.0)

func choose_path_tile(index: int) -> String:
	# Escolher tile apropriado baseado na posição no caminho
	if index == 0:
		# Início
		return "tile-spawn.glb"
	elif index == path_cells.size() - 1:
		# Fim
		return "tile-spawn-end.glb"
	else:
		# Meio - escolher baseado na direção
		var prev_cell = path_cells[index - 1]
		var curr_cell = path_cells[index]
		var next_cell = path_cells[index + 1] if index + 1 < path_cells.size() else curr_cell
		
		var dir_prev = curr_cell - prev_cell
		var dir_next = next_cell - curr_cell
		
		# Determinar tipo de curva
		if dir_prev == dir_next:
			# Reto
			return "tile-straight.glb"
		else:
			# Curva
			return "tile-corner-round.glb"

func decorate_empty_cells():
	# Decorar células que não são caminho
	if not grid_manager:
		return
	
	var grid_size = grid_manager.grid_size
	var decorated_count = 0
	
	for x in range(grid_size.x):
		for z in range(grid_size.y):
			var cell_pos = Vector2i(x, z)
			
			# Pular se for célula do caminho
			if grid_manager.path_cells_set.has(cell_pos):
				continue
			
			# Pular se estiver ocupada por torre
			if grid_manager.is_cell_occupied(cell_pos):
				continue
			
			# Adicionar decoração aleatória
			if randf() < decoration_density:
				var world_pos = grid_manager.grid_to_world(cell_pos)
				world_pos.y = 0.0
				
				# Escolher tipo de decoração
				var decoration_type = randf()
				if decoration_type < 0.4:
					# Árvore
					var tree_model = "detail-tree.glb"
					if randf() < 0.3:
						tree_model = "detail-tree-large.glb"
					place_model_at_position(tree_model, world_pos, 0.0)
				elif decoration_type < 0.7:
					# Pedras
					var rock_model = "detail-rocks.glb"
					if randf() < 0.3:
						rock_model = "detail-rocks-large.glb"
					place_model_at_position(rock_model, world_pos, 0.0)
				elif decoration_type < 0.9:
					# Cristal
					var crystal_model = "detail-crystal.glb"
					if randf() < 0.3:
						crystal_model = "detail-crystal-large.glb"
					place_model_at_position(crystal_model, world_pos, 0.0)
				else:
					# Estrutura de madeira (mais raro)
					var structure_model = structure_models[randi() % structure_models.size()]
					place_model_at_position(structure_model, world_pos, 0.0)
				
				decorated_count += 1
	
	print("MapDecorator: ", decorated_count, " células decoradas")

func place_model_at_position(model_name: String, position: Vector3, rotation_y: float = 0.0):
	var model_path = "res://assets/Caminho/Models/GLB format/" + model_name
	var glb_scene = load(model_path) as PackedScene
	
	if not glb_scene:
		print("MapDecorator: AVISO - Modelo não encontrado: ", model_path)
		return
	
	var model_instance = glb_scene.instantiate()
	add_child(model_instance)
	
	# Posicionar e escalar
	model_instance.global_position = position
	model_instance.scale = Vector3(model_scale, model_scale, model_scale)
	
	# Rotação aleatória se não especificada
	if rotation_y == 0.0:
		rotation_y = randf() * 360.0
	
	model_instance.rotation_degrees.y = rotation_y
	
	return model_instance
