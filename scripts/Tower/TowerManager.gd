extends Node
class_name TowerManager

## Gerenciador de torres
## Controla criação, posicionamento e drag & drop

signal tower_placed(tower: Node)

@export var tower_scenes: Dictionary = {}  # String -> PackedScene
@export var default_tower_scene: PackedScene

var selected_tower_type: String = ""
var tower_being_placed: Node = null
var is_dragging: bool = false
var selected_cell: GridCell = null
var selected_cell_world_position: Vector3 = Vector3.ZERO

var grid_manager: Node
var game_manager: Node
var tower_menu: Node

func _ready():
	grid_manager = get_node_or_null("/root/Main/GridManager")
	game_manager = get_node_or_null("/root/Main/GameManager")
	setup_default_towers()
	setup_tower_menu()
	
	# Conectar com GridManager
	if grid_manager:
		var grid = grid_manager as GridManager
		if grid:
			grid.cell_clicked_for_tower.connect(_on_cell_clicked_for_tower)

func setup_default_towers():
	# Criar torre padrão se não houver cenas
	if not default_tower_scene:
		# Será criada dinamicamente
		pass

func setup_tower_menu():
	# Carregar e instanciar menu de seleção de torres
	var menu_scene = load("res://scenes/UI/TowerSelectionMenu.tscn") as PackedScene
	if menu_scene:
		tower_menu = menu_scene.instantiate()
		# Adicionar à cena principal (Main) usando call_deferred
		var main_scene = get_tree().current_scene
		if main_scene:
			main_scene.add_child.call_deferred(tower_menu)
			# Aguardar para conectar sinais
			await get_tree().process_frame
		
		var menu = tower_menu as TowerSelectionMenu
		if menu:
			menu.tower_selected.connect(_on_menu_tower_selected)
			menu.tower_sell_requested.connect(_on_menu_tower_sell_requested)
			menu.menu_closed.connect(_on_menu_closed)

func _on_cell_clicked_for_tower(cell: GridCell, world_position: Vector3):
	var coords = cell.cell_coordinates
	print("TowerManager: [CLICOU] Célula (", coords.x, ", ", coords.y, ") para torre")
	print("TowerManager: [CLICOU] Posição mundo: ", world_position)
	
	# Verificar se a célula está ocupada
	var grid = grid_manager as GridManager
	if not grid:
		print("TowerManager: [ERRO] GridManager não encontrado")
		return
	
	var grid_pos = grid.world_to_grid(world_position)
	print("TowerManager: [CLICOU] Posição grid: (", grid_pos.x, ", ", grid_pos.y, ")")
	
	# Verificar se há torre na célula
	var is_occupied = grid.is_cell_occupied(grid_pos)
	print("TowerManager: [DEBUG] Célula ocupada? ", is_occupied)
	
	if is_occupied:
		# Célula ocupada - mostrar menu de venda
		var tower = grid.get_tower_at(grid_pos)
		print("TowerManager: [DEBUG] Torre encontrada: ", tower)
		if tower:
			print("TowerManager: [VENDA] Célula ocupada, mostrando menu de venda")
			selected_cell = cell
			selected_cell_world_position = world_position
			var menu = tower_menu as TowerSelectionMenu
			if menu:
				print("TowerManager: [VENDA] Chamando show_sell_menu")
				menu.show_sell_menu(cell, world_position, tower)
			else:
				print("TowerManager: [ERRO] Menu de torres não encontrado")
		else:
			print("TowerManager: [ERRO] Célula marcada como ocupada mas torre não encontrada")
		return
	
	# Célula vazia - verificar se pode receber torre
	var can_place = grid.can_place_tower(grid_pos)
	print("TowerManager: [DEBUG] Pode colocar torre? ", can_place)
	if not can_place:
		# Verificar o motivo
		var is_path = grid.is_path_cell(grid_pos)
		var has_cell = grid.grid_cells.has(grid_pos)
		var is_occ = grid.is_cell_occupied(grid_pos)
		print("TowerManager: [BLOQUEADO] Célula não pode receber torre - (", grid_pos.x, ", ", grid_pos.y, ")")
		print("TowerManager: [DEBUG] Motivo - É caminho: ", is_path, " Tem célula: ", has_cell, " Está ocupada: ", is_occ)
		return
	
	# Mostrar menu de seleção de compra
	selected_cell = cell
	selected_cell_world_position = world_position
	var menu = tower_menu as TowerSelectionMenu
	if menu:
		print("TowerManager: [MENU] Mostrando menu de torres na célula (", coords.x, ", ", coords.y, ")")
		menu.show_menu(cell, world_position)
	else:
		print("TowerManager: [ERRO] Menu de torres não encontrado")

func _on_menu_tower_selected(tower_type: String):
	print("TowerManager: [TORRE SELECIONADA] Tipo: ", tower_type)
	
	if not selected_cell or not grid_manager:
		print("TowerManager: [ERRO] Célula ou GridManager não encontrado")
		return
	
	var grid = grid_manager as GridManager
	if not grid:
		print("TowerManager: [ERRO] GridManager cast falhou")
		return
	
	# Usar a posição do mundo que foi salva quando a célula foi clicada
	var grid_pos = grid.world_to_grid(selected_cell_world_position)
	print("TowerManager: [TORRE] Posição grid: (", grid_pos.x, ", ", grid_pos.y, ")")
	print("TowerManager: [TORRE] Posição mundo: ", selected_cell_world_position)
	
	# Verificar se a célula ainda está disponível
	if not grid.can_place_tower(grid_pos):
		print("TowerManager: [ERRO] Célula não pode receber torre")
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO
		return
	
	# Criar torre como instância do prefab
	print("TowerManager: [TORRE] Criando torre...")
	var tower = create_tower(tower_type)
	if not tower:
		print("TowerManager: [ERRO] Falha ao criar torre")
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO
		return
	
	print("TowerManager: [TORRE] Torre criada: ", tower)
	
	var tower_obj = tower as Tower
	if not tower_obj:
		print("TowerManager: [ERRO] Torre não é do tipo Tower")
		tower.queue_free()
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO
		return
	
	print("TowerManager: [TORRE] Custo: ", tower_obj.cost)
	
	# Verificar moedas
	var game = game_manager as GameManager
	if not game:
		print("TowerManager: [ERRO] GameManager não encontrado")
		tower.queue_free()
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO
		return
	
	if not game.spend_currency(tower_obj.cost):
		print("TowerManager: [ERRO] Moedas insuficientes. Atual: ", game.current_currency, " Necessário: ", tower_obj.cost)
		tower.queue_free()
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO
		return
	
	print("TowerManager: [TORRE] Moedas gastas. Restante: ", game.current_currency)
	
	# Posicionar torre automaticamente na célula
	print("TowerManager: [TORRE] Posicionando torre no grid...")
	if grid.place_tower(grid_pos, tower):
		print("TowerManager: [TORRE] Torre posicionada com sucesso!")
		tower_placed.emit(tower)
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO
	else:
		print("TowerManager: [ERRO] Falha ao posicionar torre no grid")
		tower.queue_free()
		selected_cell = null
		selected_cell_world_position = Vector3.ZERO

func _on_menu_closed():
	selected_cell = null
	selected_cell_world_position = Vector3.ZERO

func _on_menu_tower_sell_requested():
	if not selected_cell or selected_cell_world_position == Vector3.ZERO:
		print("TowerManager: [VENDA] Célula não selecionada")
		return
	
	print("TowerManager: [VENDA] Solicitação de venda recebida")
	sell_tower_at_cell(selected_cell, selected_cell_world_position)

func sell_tower_at_cell(cell: GridCell, world_position: Vector3):
	var grid = grid_manager as GridManager
	if not grid:
		print("TowerManager: [VENDA] GridManager não encontrado")
		return
	
	var grid_pos = grid.world_to_grid(world_position)
	if not grid.is_cell_occupied(grid_pos):
		print("TowerManager: [VENDA] Célula não está ocupada")
		return
	
	var tower = grid.get_tower_at(grid_pos)
	if not tower:
		print("TowerManager: [VENDA] Torre não encontrada")
		return
	
	var tower_obj = tower as Tower
	if not tower_obj:
		print("TowerManager: [VENDA] Objeto não é uma torre")
		return
	
	# Adicionar moedas de venda
	var game = game_manager as GameManager
	if game:
		game.add_currency(tower_obj.sell_value)
		print("TowerManager: [VENDA] Torre vendida por ", tower_obj.sell_value, " moedas")
	
	# Remover torre do grid
	grid.remove_tower(grid_pos)
	
	# Remover torre da cena
	tower.queue_free()
	
	print("TowerManager: [VENDA] Torre removida com sucesso")

func _input(event):
	if event is InputEventMouseMotion and is_dragging:
		handle_tower_drag(event)
	
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if selected_tower_type and not is_dragging:
					handle_tower_placement_start()
			else:
				if is_dragging:
					handle_tower_placement_end()

func select_tower_type(tower_type: String):
	selected_tower_type = tower_type
	is_dragging = false  # Será ativado quando começar o drag

func handle_tower_placement_start():
	if not selected_tower_type or not grid_manager:
		return
	
	var grid = grid_manager as GridManager
	if not grid:
		return
	
	if not tower_being_placed:
		# Criar torre para drag
		tower_being_placed = create_tower(selected_tower_type)
		if tower_being_placed:
			grid.add_child(tower_being_placed)
			tower_being_placed.visible = false
			is_dragging = true

func handle_tower_drag(event: InputEventMouseMotion):
	if not tower_being_placed or not grid_manager:
		return
	
	var grid = grid_manager as GridManager
	if not grid:
		return
	
	# Raycast para posição no grid
	var viewport = get_viewport()
	if not viewport:
		return
	
	var camera = viewport.get_camera_3d()
	if not camera:
		return
	
	var from = camera.project_ray_origin(event.position)
	var to = from + camera.project_ray_normal(event.position) * 100.0
	
	var space_state = get_tree().root.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	var result = space_state.intersect_ray(query)
	
	if result:
		var grid_pos = grid.world_to_grid(result.position)
		var world_pos = grid.grid_to_world(grid_pos)
		
		tower_being_placed.position = world_pos
		tower_being_placed.visible = true
		
		# Visual feedback via material
		update_tower_visual_feedback(grid_pos)

func handle_tower_placement_end():
	if not tower_being_placed or not grid_manager:
		return
	
	var grid = grid_manager as GridManager
	if not grid:
		return
	
	var grid_pos = grid.world_to_grid(tower_being_placed.position)
	
	if grid.can_place_tower(grid_pos):
		var tower = tower_being_placed as Tower
		var game = game_manager as GameManager
		if tower and game and game.spend_currency(tower.cost):
			grid.place_tower(grid_pos, tower_being_placed)
			reset_tower_visual_feedback()
			tower_placed.emit(tower_being_placed)
			tower_being_placed = null
			is_dragging = false
			selected_tower_type = ""
		else:
			tower_being_placed.queue_free()
			tower_being_placed = null
			is_dragging = false
	else:
		tower_being_placed.queue_free()
		tower_being_placed = null
		is_dragging = false

func update_tower_visual_feedback(grid_pos: Vector2i):
	if not tower_being_placed or not grid_manager:
		return
	
	var tower = tower_being_placed as Tower
	var grid = grid_manager as GridManager
	if not tower or not tower.tower_mesh or not grid:
		return
	
	var can_place = grid.can_place_tower(grid_pos)
	var mesh_instance = tower.tower_mesh.get_child(0) as MeshInstance3D
	if mesh_instance and mesh_instance.material_override:
		var material = mesh_instance.material_override as StandardMaterial3D
		if material:
			material.albedo_color = Color.WHITE if can_place else Color.RED

func reset_tower_visual_feedback():
	if not tower_being_placed:
		return
	
	var tower = tower_being_placed as Tower
	if not tower or not tower.tower_mesh:
		return
	
	var mesh_instance = tower.tower_mesh.get_child(0) as MeshInstance3D
	if mesh_instance and mesh_instance.material_override:
		var material = mesh_instance.material_override as StandardMaterial3D
		if material:
			material.albedo_color = Color.WHITE

func create_tower(tower_type: String) -> Node:
	# Tentar carregar prefab primeiro
	var tower_scene = tower_scenes.get(tower_type)
	
	# Se não estiver no dicionário, tentar carregar da pasta de prefabs
	if not tower_scene:
		match tower_type:
			"BasicTower":
				tower_scene = load("res://scenes/Towers/BasicTower.tscn") as PackedScene
			"BeamTower":
				tower_scene = load("res://scenes/Towers/BeamTower.tscn") as PackedScene
	
	# Se ainda não encontrou, usar default
	if not tower_scene:
		tower_scene = default_tower_scene
	
	if tower_scene:
		return tower_scene.instantiate()
	else:
		# Fallback: criar torre dinamicamente
		match tower_type:
			"BasicTower":
				var tower = Tower.new()
				tower.tower_name = "Basic Tower"
				tower.attack_type = Tower.AttackType.PROJECTILE
				tower.projectile_type = Projectile.ProjectileType.ALL
				tower.ammo_model = "weapon-ammo-bullet.glb"  # Bala padrão
				tower.damage = 10.0
				tower.attack_range = 5.0
				tower.attack_cooldown = 1.0
				tower.cost = 50
				tower.sell_value = 25
				return tower
			"BeamTower":
				var tower = Tower.new()
				tower.tower_name = "Beam Tower"
				tower.attack_type = Tower.AttackType.BEAM
				tower.damage = 15.0
				tower.attack_range = 6.0
				tower.attack_cooldown = 0.8
				tower.cost = 75
				tower.sell_value = 37
				return tower
			_:
				# Torre básica padrão
				var tower = Tower.new()
				tower.tower_name = tower_type
				return tower

func load_tower_asset(tower: Node, asset_path: String):
	# Carregar asset .glb para a torre
	var tower_obj = tower as Tower
	if not tower_obj:
		return
	
	var glb_scene = load(asset_path) as PackedScene
	if glb_scene:
		var asset_instance = glb_scene.instantiate()
		if tower_obj.tower_mesh:
			# Limpar mesh placeholder
			for child in tower_obj.tower_mesh.get_children():
				child.queue_free()
			# Adicionar asset
			tower_obj.tower_mesh.add_child(asset_instance)
