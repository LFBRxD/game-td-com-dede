extends Node
class_name EnemyManager

## Gerenciador de inimigos e ondas

signal wave_spawned(wave_number: int)
signal all_enemies_spawned

@export var enemy_scene: PackedScene
@export var spawn_delay: float = 0.5
@export var enemies_per_wave_base: int = 5
@export var wave_multiplier: float = 1.2
@export var enemy_type_distribution: Dictionary = {
	Enemy.EnemyType.TERRESTRE: 0.6,  # 60% terrestres
	Enemy.EnemyType.VOADOR: 0.3,      # 30% voadores
	Enemy.EnemyType.SUBMERSO: 0.1    # 10% submersos
}

var current_wave: int = 0
var enemies_to_spawn: int = 0
var enemies_spawned: int = 0
var spawn_timer: float = 0.0
var is_spawning: bool = false

var path_manager: Node
var game_manager: Node

func _ready():
	path_manager = get_node_or_null("/root/Main/PathManager")
	game_manager = get_node_or_null("/root/Main/GameManager")
	if game_manager:
		game_manager.wave_started.connect(_on_wave_started)
	
	# Carregar prefab padrão se não estiver definido
	if not enemy_scene:
		enemy_scene = load("res://scenes/Enemies/BasicEnemy.tscn") as PackedScene

func _process(delta):
	if is_spawning:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and enemies_spawned < enemies_to_spawn:
			spawn_enemy()
			spawn_timer = spawn_delay

func spawn_wave(wave_number: int):
	print("EnemyManager: Spawning wave ", wave_number)
	current_wave = wave_number
	enemies_to_spawn = int(enemies_per_wave_base * pow(wave_multiplier, wave_number - 1))
	enemies_spawned = 0
	is_spawning = true
	spawn_timer = 0.0
	print("Enemies to spawn: ", enemies_to_spawn)
	wave_spawned.emit(wave_number)

func spawn_enemy():
	var path_mgr = path_manager as PathManager
	if not path_mgr or not enemy_scene:
		# Criar inimigo básico se não houver cena
		create_basic_enemy()
		return
	
	var enemy = enemy_scene.instantiate() as Enemy
	get_tree().current_scene.add_child(enemy)
	
	# Definir tipo aleatório baseado na distribuição
	enemy.enemy_type = get_random_enemy_type()
	
	# Posicionar no início do caminho
	enemy.global_position = path_mgr.get_position_at_progress(0.0)
	enemy.path_progress = 0.0
	
	# Conectar sinais
	enemy.enemy_killed.connect(_on_enemy_killed)
	enemy.enemy_reached_end.connect(_on_enemy_reached_end)
	
	var game = game_manager as GameManager
	if game:
		game.on_enemy_spawned()
	
	enemies_spawned += 1
	
	if enemies_spawned >= enemies_to_spawn:
		is_spawning = false
		all_enemies_spawned.emit()

func get_random_enemy_type() -> Enemy.EnemyType:
	# Gerar tipo aleatório baseado na distribuição
	var rand = randf()
	var cumulative = 0.0
	
	for type in [Enemy.EnemyType.TERRESTRE, Enemy.EnemyType.VOADOR, Enemy.EnemyType.SUBMERSO]:
		var probability = enemy_type_distribution.get(type, 0.0)
		cumulative += probability
		if rand <= cumulative:
			return type
	
	# Fallback: terrestre
	return Enemy.EnemyType.TERRESTRE

func create_basic_enemy():
	var path_mgr = path_manager as PathManager
	if not path_mgr:
		return
	
	var enemy = Enemy.new()
	get_tree().current_scene.add_child(enemy)
	
	# Definir tipo aleatório baseado na distribuição
	enemy.enemy_type = get_random_enemy_type()
	
	enemy.global_position = path_mgr.get_position_at_progress(0.0)
	enemy.path_progress = 0.0
	
	enemy.enemy_killed.connect(_on_enemy_killed)
	enemy.enemy_reached_end.connect(_on_enemy_reached_end)
	
	var game = game_manager as GameManager
	if game:
		game.on_enemy_spawned()
	
	enemies_spawned += 1
	
	if enemies_spawned >= enemies_to_spawn:
		is_spawning = false
		all_enemies_spawned.emit()

func _on_enemy_killed(enemy: Enemy):
	var game = game_manager as GameManager
	if game:
		game.on_enemy_killed(enemy)

func _on_enemy_reached_end(enemy: Enemy):
	var game = game_manager as GameManager
	if game:
		game.on_enemy_reached_end(enemy)

func _on_wave_started(wave_number: int):
	print("EnemyManager: Wave started - ", wave_number)
	spawn_wave(wave_number)
