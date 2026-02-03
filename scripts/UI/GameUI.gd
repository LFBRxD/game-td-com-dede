extends Control
class_name GameUI

## UI básica do jogo
## Exibe informações e controles

@onready var currency_label: Label = $VBoxContainer/CurrencyLabel
@onready var start_button: Button = $VBoxContainer/StartButton

var game_manager: Node
var tower_manager: Node

func _ready():
	# Configurar mouse_filter para ignorar eventos (apenas filhos capturam)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	print("GameUI: mouse_filter configurado para IGNORE")
	
	game_manager = get_node_or_null("/root/Main/GameManager")
	tower_manager = get_node_or_null("/root/Main/TowerManager")
	
	if start_button:
		start_button.pressed.connect(_on_start_button_pressed)
	
	update_currency_display()

func update_currency_display():
	var game = game_manager as GameManager
	if currency_label and game:
		currency_label.text = "Score: " + str(game.current_currency)

func _on_start_button_pressed():
	print("Start button pressed!")
	
	var game = game_manager as GameManager
	if not game:
		print("GameManager not found!")
		return
	
	if game.game_active:
		print("Game already active!")
		return
	
	print("Starting game...")
	game.start_game()
	if start_button:
		start_button.visible = false
		start_button.disabled = true
	print("Game started! Active: ", game.game_active)

func _process(_delta):
	var game = game_manager as GameManager
	if game:
		update_currency_display()
