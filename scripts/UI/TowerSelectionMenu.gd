extends Control
class_name TowerSelectionMenu

## Menu flutuante para seleção de torres
## Aparece ao clicar em uma célula do grid

signal tower_selected(tower_type: String)
signal tower_sell_requested
signal menu_closed

@export var tower_buttons: Array[Button] = []

var target_cell: GridCell = null
var screen_position: Vector2 = Vector2.ZERO
var sell_button: Button = null
var current_tower: Node = null

@onready var panel: Panel = $Panel
@onready var vbox: VBoxContainer = $Panel/VBoxContainer

func _ready():
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	setup_menu()

func setup_menu():
	# Criar botões para cada tipo de torre disponível
	create_tower_button("BasicTower", "Torre Básica", 50, Color(0.2, 0.6, 0.9))
	create_tower_button("BeamTower", "Torre Feixe", 75, Color(0.9, 0.6, 0.2))

func create_tower_button(tower_type: String, tower_name: String, cost: int, color: Color):
	var button = Button.new()
	button.text = "%s\n%d moedas" % [tower_name, cost]
	button.custom_minimum_size = Vector2(150, 60)
	
	# Estilizar botão
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = color
	style_normal.bg_color.a = 0.8
	style_normal.corner_radius_top_left = 5
	style_normal.corner_radius_top_right = 5
	style_normal.corner_radius_bottom_left = 5
	style_normal.corner_radius_bottom_right = 5
	button.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = color.lightened(0.2)
	style_hover.bg_color.a = 1.0
	style_hover.corner_radius_top_left = 5
	style_hover.corner_radius_top_right = 5
	style_hover.corner_radius_bottom_left = 5
	style_hover.corner_radius_bottom_right = 5
	button.add_theme_stylebox_override("hover", style_hover)
	
	button.pressed.connect(func(): _on_tower_button_pressed(tower_type))
	vbox.add_child(button)
	tower_buttons.append(button)

func show_menu(cell: GridCell, world_position: Vector3):
	target_cell = cell
	current_tower = null
	
	# Esconder botão de venda se existir
	if sell_button:
		sell_button.visible = false
	
	# Mostrar botões de compra
	for button in tower_buttons:
		button.visible = true
	
	_position_menu(world_position)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Verificar moedas e desabilitar botões se necessário
	update_button_states()

func show_sell_menu(cell: GridCell, world_position: Vector3, tower: Node):
	print("TowerSelectionMenu: [VENDA] show_sell_menu chamado")
	target_cell = cell
	current_tower = tower
	
	# Esconder botões de compra
	for button in tower_buttons:
		button.visible = false
	
	# Criar ou mostrar botão de venda
	if not sell_button:
		print("TowerSelectionMenu: [VENDA] Criando botão de venda")
		_create_sell_button()
	
	var tower_obj = tower as Tower
	if tower_obj:
		sell_button.text = "Vender Torre\n+%d moedas" % tower_obj.sell_value
		sell_button.visible = true
		print("TowerSelectionMenu: [VENDA] Botão de venda configurado - valor: ", tower_obj.sell_value)
	else:
		print("TowerSelectionMenu: [VENDA] ERRO - Torre não é do tipo Tower")
	
	_position_menu(world_position)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	print("TowerSelectionMenu: [VENDA] Menu de venda visível: ", visible)

func _position_menu(world_position: Vector3):
	# Converter posição 3D para posição na tela
	var camera = get_viewport().get_camera_3d()
	if camera:
		var screen_pos = camera.unproject_position(world_position)
		# Ajustar para aparecer acima da célula
		# Usar tamanho fixo do painel se ainda não foi calculado
		var panel_width = 180.0
		var panel_height = 150.0
		if panel.size.x > 0:
			panel_width = panel.size.x
		if panel.size.y > 0:
			panel_height = panel.size.y
		
		screen_position = screen_pos - Vector2(panel_width / 2, panel_height + 30)
		
		# Garantir que não saia da tela
		var viewport_size = get_viewport().get_visible_rect().size
		screen_position.x = clamp(screen_position.x, 10, viewport_size.x - panel_width - 10)
		screen_position.y = clamp(screen_position.y, 10, viewport_size.y - panel_height - 10)
		
		position = screen_position

func _create_sell_button():
	sell_button = Button.new()
	sell_button.text = "Vender Torre"
	sell_button.custom_minimum_size = Vector2(150, 60)
	
	# Estilizar botão de venda (vermelho)
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.9, 0.2, 0.2)  # Vermelho
	style_normal.bg_color.a = 0.8
	style_normal.corner_radius_top_left = 5
	style_normal.corner_radius_top_right = 5
	style_normal.corner_radius_bottom_left = 5
	style_normal.corner_radius_bottom_right = 5
	sell_button.add_theme_stylebox_override("normal", style_normal)
	
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color(1.0, 0.3, 0.3)  # Vermelho claro
	style_hover.bg_color.a = 1.0
	style_hover.corner_radius_top_left = 5
	style_hover.corner_radius_top_right = 5
	style_hover.corner_radius_bottom_left = 5
	style_hover.corner_radius_bottom_right = 5
	sell_button.add_theme_stylebox_override("hover", style_hover)
	
	sell_button.pressed.connect(_on_sell_button_pressed)
	vbox.add_child(sell_button)

func _on_sell_button_pressed():
	print("TowerSelectionMenu: [VENDA] Botão de venda pressionado")
	tower_sell_requested.emit()
	hide_menu()

func hide_menu():
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_cell = null
	current_tower = null
	menu_closed.emit()

func update_button_states():
	var game_manager = get_node_or_null("/root/Main/GameManager") as GameManager
	if not game_manager:
		return
	
	# Verificar cada botão e desabilitar se não tiver moedas
	for i in range(tower_buttons.size()):
		var button = tower_buttons[i]
		var cost = 0
		
		match i:
			0: cost = 50  # BasicTower
			1: cost = 75  # BeamTower
		
		if game_manager.current_currency < cost:
			button.disabled = true
			button.modulate = Color(0.5, 0.5, 0.5, 0.5)
		else:
			button.disabled = false
			button.modulate = Color.WHITE

func _on_tower_button_pressed(tower_type: String):
	print("TowerSelectionMenu: [BOTÃO] Torre selecionada: ", tower_type)
	tower_selected.emit(tower_type)
	hide_menu()

func _input(event):
	if not visible:
		return
	
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			# Verificar se clicou fora do menu
			var mouse_pos = event.position
			var panel_rect = Rect2(position, panel.size)
			if not panel_rect.has_point(mouse_pos):
				hide_menu()
				get_viewport().set_input_as_handled()
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			# Fechar menu com botão direito
			hide_menu()
			get_viewport().set_input_as_handled()