extends Area3D
class_name GridCell

## Célula individual do grid
## Detecta cliques e hover para interação

signal cell_clicked(cell: GridCell)
signal cell_hovered(cell: GridCell, is_hovering: bool)

enum PathCellType {
	NORMAL,  # Célula normal (pode colocar torre)
	START,   # Célula inicial do caminho
	PATH,    # Célula do caminho (não pode colocar torre)
	END      # Célula final do caminho
}

@export var cell_size: float = 2.0
@export var cell_coordinates: Vector2i = Vector2i.ZERO

var is_occupied: bool = false
var is_hovered: bool = false
var path_cell_type: PathCellType = PathCellType.NORMAL
var last_mouse_motion_time: float = 0.0
var hover_timeout: float = 0.1  # Resetar hover após 0.1s sem movimento do mouse

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

func _ready():
	setup_cell()

func _process(_delta):
	# Resetar hover se não houver movimento do mouse por um tempo
	# Só verificar se a célula está com hover ativo (otimização)
	if is_hovered:
		var current_time = Time.get_ticks_msec() / 1000.0
		if current_time - last_mouse_motion_time > hover_timeout:
			# Verificar se o mouse ainda está sobre a célula usando raycast
			# Só fazer raycast se passou o timeout (otimização)
			if not _is_mouse_over_cell():
				is_hovered = false
				update_visual()
				cell_hovered.emit(self, false)

func setup_cell():
	# Criar mesh visual para debug - quadrado no chão
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(cell_size, 0.1, cell_size)
	mesh_instance.mesh = box_mesh
	
	# Material padrão - cinza semi-transparente
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.4, 0.4, 0.4, 0.6)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.metallic = 0.1
	material.roughness = 0.8
	mesh_instance.material_override = material
	
	# Adicionar borda visual
	create_border()
	
	# Collision shape
	var shape = BoxShape3D.new()
	shape.size = Vector3(cell_size, 0.5, cell_size)
	collision_shape.shape = shape
	
	# Conectar sinais
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	input_event.connect(_on_input_event)
	
	# Configurar input - IMPORTANTE para detectar cliques
	input_ray_pickable = true

func set_occupied(occupied: bool):
	is_occupied = occupied
	if occupied:
		# Resetar hover quando célula fica ocupada
		is_hovered = false
	update_visual()

func set_path_cell_type(type: PathCellType):
	path_cell_type = type
	if type != PathCellType.NORMAL:
		# Resetar hover quando célula não é mais normal
		is_hovered = false
	update_visual()

func update_visual():
	var material = mesh_instance.material_override as StandardMaterial3D
	if not material:
		return
	
	# Prioridade: ocupada > hover > path type > normal
	if is_occupied:
		# Vermelho - célula ocupada (não pode colocar torre)
		material.albedo_color = Color(0.9, 0.1, 0.1, 0.7)
		material.emission_enabled = true
		material.emission = Color(0.5, 0.0, 0.0, 1.0)
	elif is_hovered and path_cell_type == PathCellType.NORMAL:
		# Verde brilhante - célula disponível (pode colocar torre)
		material.albedo_color = Color(0.2, 0.9, 0.2, 0.8)
		material.emission_enabled = true
		material.emission = Color(0.0, 0.5, 0.0, 1.0)
	elif path_cell_type == PathCellType.START:
		# Verde - célula inicial do caminho
		material.albedo_color = Color(0.1, 0.8, 0.1, 0.8)
		material.emission_enabled = true
		material.emission = Color(0.0, 0.6, 0.0, 1.0)
	elif path_cell_type == PathCellType.END:
		# Vermelho escuro - célula final do caminho
		material.albedo_color = Color(0.8, 0.1, 0.1, 0.8)
		material.emission_enabled = true
		material.emission = Color(0.6, 0.0, 0.0, 1.0)
	elif path_cell_type == PathCellType.PATH:
		# Amarelo/Laranja - células do caminho
		material.albedo_color = Color(0.9, 0.7, 0.2, 0.7)
		material.emission_enabled = true
		material.emission = Color(0.8, 0.5, 0.0, 0.8)
	else:
		# Cinza - célula vazia e disponível
		material.albedo_color = Color(0.4, 0.4, 0.4, 0.6)
		material.emission_enabled = false


func _on_input_event(_camera: Node, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int):
	# Ignorar eventos se o botão direito estiver pressionado (rotação da câmera)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	
	# Log para qualquer evento recebido
	if event is InputEventMouseButton:
		print("GridCell: [EVENTO] Mouse button - pressed: ", event.pressed, " button: ", event.button_index, " célula: (", cell_coordinates.x, ", ", cell_coordinates.y, ")")
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("GridCell: [CLIQUE] Evento recebido na célula (", cell_coordinates.x, ", ", cell_coordinates.y, ")")
		print("GridCell: [CLIQUE] Posição 3D: ", _position)
		
		# Verificar se há menu aberto bloqueando
		if _is_ui_blocking():
			print("GridCell: [BLOQUEADO] Menu de torres está aberto")
			is_hovered = false
			update_visual()
			return
		
		# Verificar se há controles UI visíveis na posição do mouse
		var mouse_pos = get_viewport().get_mouse_position()
		if _has_ui_at_position(mouse_pos):
			print("GridCell: [BLOQUEADO] UI na posição do mouse: ", mouse_pos)
			return
		
		print("GridCell: [CLICOU] Célula (", cell_coordinates.x, ", ", cell_coordinates.y, ") - OK!")
		cell_clicked.emit(self)
	elif event is InputEventMouseMotion:
		# Atualizar tempo do último movimento do mouse
		last_mouse_motion_time = Time.get_ticks_msec() / 1000.0
		
		# Verificar se há menu aberto bloqueando
		if _is_ui_blocking():
			is_hovered = false
			update_visual()
			return
		
		var mouse_pos = get_viewport().get_mouse_position()
		if not _has_ui_at_position(mouse_pos):
			# Só mostrar hover se a célula pode receber torre
			if _can_show_hover():
				is_hovered = true
				update_visual()
				cell_hovered.emit(self, true)
			else:
				is_hovered = false
				update_visual()
		else:
			is_hovered = false
			update_visual()

func _is_ui_blocking() -> bool:
	# Verificar se há um menu aberto
	var tower_menu = get_node_or_null("/root/Main/TowerSelectionMenu")
	if tower_menu:
		var menu = tower_menu as TowerSelectionMenu
		if menu and menu.visible:
			return true
	return false

func _can_show_hover() -> bool:
	# Só mostrar hover se:
	# 1. Célula não está ocupada
	# 2. Célula não é do tipo PATH (inimigos passam por ela)
	if is_occupied:
		return false
	
	if path_cell_type != PathCellType.NORMAL:
		return false
	
	return true

func _is_mouse_over_cell() -> bool:
	# Verificar se o mouse ainda está sobre a célula usando raycast
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return false
	
	var mouse_pos = get_viewport().get_mouse_position()
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000.0
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	
	var result = space_state.intersect_ray(query)
	if result:
		# Verificar se o resultado é esta célula
		if result.collider == self:
			return true
	
	return false

func _has_ui_at_position(pos: Vector2) -> bool:
	# Verificar menu de torres primeiro (mais importante)
	var tower_menu = get_node_or_null("/root/Main/TowerSelectionMenu")
	if tower_menu:
		var menu = tower_menu as TowerSelectionMenu
		if menu and menu.visible:
			var menu_rect = Rect2(menu.position, menu.size)
			if menu_rect.has_point(pos):
				return true
	
	# Verificar se há controles UI visíveis na posição especificada
	var game_ui = get_node_or_null("/root/Main/GameUI")
	if not game_ui:
		return false
	
	var ui = game_ui as Control
	if not ui:
		return false
	
	# Verificar se há botões visíveis na posição
	var start_button = ui.get_node_or_null("VBoxContainer/StartButton")
	if start_button:
		var button = start_button as Button
		# IMPORTANTE: Só bloquear se o botão estiver VISÍVEL
		if button and button.visible and not button.disabled:
			# Usar posição local do botão dentro do VBoxContainer
			var vbox = ui.get_node_or_null("VBoxContainer")
			if vbox:
				var vbox_global_pos = vbox.global_position
				var button_local_pos = button.position
				var button_global_pos = vbox_global_pos + button_local_pos
				var button_rect = Rect2(button_global_pos, button.size)
				if button_rect.has_point(pos):
					return true
	
	return false

func _on_body_entered(_body: Node3D):
	pass

func _on_body_exited(_body: Node3D):
	pass

func create_border():
	# Criar borda visual ao redor da célula para melhor visualização
	var border_mesh = MeshInstance3D.new()
	border_mesh.name = "Border"
	
	# Criar linhas para as bordas usando ImmediateMesh
	var immediate = ImmediateMesh.new()
	var border_material = StandardMaterial3D.new()
	border_material.albedo_color = Color(0.2, 0.2, 0.2, 0.8)
	border_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	border_mesh.mesh = immediate
	border_mesh.material_override = border_material
	
	# Desenhar bordas do quadrado
	var half_size = cell_size * 0.5
	immediate.surface_begin(Mesh.PRIMITIVE_LINES)
	
	# Linha superior
	immediate.surface_add_vertex(Vector3(-half_size, 0.05, -half_size))
	immediate.surface_add_vertex(Vector3(half_size, 0.05, -half_size))
	
	# Linha direita
	immediate.surface_add_vertex(Vector3(half_size, 0.05, -half_size))
	immediate.surface_add_vertex(Vector3(half_size, 0.05, half_size))
	
	# Linha inferior
	immediate.surface_add_vertex(Vector3(half_size, 0.05, half_size))
	immediate.surface_add_vertex(Vector3(-half_size, 0.05, half_size))
	
	# Linha esquerda
	immediate.surface_add_vertex(Vector3(-half_size, 0.05, half_size))
	immediate.surface_add_vertex(Vector3(-half_size, 0.05, -half_size))
	
	immediate.surface_end()
	
	add_child(border_mesh)
