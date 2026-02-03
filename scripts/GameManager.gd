extends Node
class_name GameManager

## Gerenciador principal do jogo Tower Defense
## Controla ondas, recursos, estado do jogo e comunicação entre sistemas

signal wave_started(wave_number: int)
signal wave_completed(wave_number: int)
signal game_over
signal game_won

@export var starting_currency: int = 100
@export var currency_per_kill: int = 5
@export var max_waves: int = 10

var current_currency: int = 0
var current_wave: int = 0
var enemies_alive: int = 0
var game_active: bool = false

var path_manager: Node
var tower_manager: Node
var enemy_manager: Node

func _ready():
	path_manager = get_node_or_null("/root/Main/PathManager")
	tower_manager = get_node_or_null("/root/Main/TowerManager")
	enemy_manager = get_node_or_null("/root/Main/EnemyManager")
	current_currency = starting_currency
	update_currency_display()

func start_game():
	print("GameManager.start_game() called")
	if game_active:
		print("Game already active, ignoring start")
		return
	
	game_active = true
	current_wave = 0
	current_currency = starting_currency
	update_currency_display()
	print("Game active: ", game_active)
	print("Starting first wave...")
	start_next_wave()

func start_next_wave():
	if current_wave >= max_waves:
		game_won.emit()
		return
	
	current_wave += 1
	wave_started.emit(current_wave)
	
	var enemy_mgr = enemy_manager as EnemyManager
	if enemy_mgr:
		enemy_mgr.spawn_wave(current_wave)

func on_enemy_spawned():
	enemies_alive += 1

func on_enemy_killed(_enemy: Node):
	enemies_alive -= 1
	add_currency(currency_per_kill)
	
	if enemies_alive <= 0:
		check_wave_completion()

func on_enemy_reached_end(_enemy: Node):
	enemies_alive -= 1
	
	if enemies_alive <= 0:
		check_wave_completion()

func check_wave_completion():
	if enemies_alive <= 0 and game_active:
		wave_completed.emit(current_wave)
		await get_tree().create_timer(2.0).timeout
		start_next_wave()

func add_currency(amount: int):
	current_currency += amount
	update_currency_display()

func spend_currency(amount: int) -> bool:
	if current_currency >= amount:
		current_currency -= amount
		update_currency_display()
		return true
	return false

func update_currency_display():
	# Será conectado com UI
	pass
