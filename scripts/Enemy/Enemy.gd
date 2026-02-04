extends CharacterBody3D
class_name Enemy

## Inimigo base que segue o caminho A > B

enum EnemyType {
	TERRESTRE,  # Inimigo terrestre (no chão)
	VOADOR,     # Inimigo voador (no ar)
	SUBMERSO    # Inimigo submerso (água/terra)
}

signal enemy_killed(enemy: Enemy)
signal enemy_reached_end(enemy: Enemy)

@export var enemy_type: EnemyType = EnemyType.TERRESTRE
@export var max_health: float = 100.0
@export var speed: float = 2.0
@export var reward: int = 5

var current_health: float = 100.0
var path_progress: float = 0.0
var path_manager: Node = null
var is_alive: bool = true

var enemy_mesh: Node3D

func _ready():
	current_health = max_health
	path_manager = get_node_or_null("/root/Main/PathManager")
	setup_enemy()

func setup_enemy():
	# Criar mesh placeholder
	if not enemy_mesh:
		enemy_mesh = Node3D.new()
		enemy_mesh.name = "EnemyMesh"
		add_child(enemy_mesh)
		create_placeholder_mesh()
	
	# Collision
	var collision = CollisionShape3D.new()
	var shape = CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.0
	collision.shape = shape
	add_child(collision)

func create_placeholder_mesh():
	var mesh_instance = MeshInstance3D.new()
	var cube = BoxMesh.new()
	cube.size = Vector3(0.6, 0.6, 0.6)
	mesh_instance.mesh = cube
	
	var material = StandardMaterial3D.new()
	# Cor diferente baseada no tipo de inimigo
	match enemy_type:
		EnemyType.TERRESTRE:
			material.albedo_color = Color(0.8, 0.1, 0.1)  # Vermelho - terrestre
		EnemyType.VOADOR:
			material.albedo_color = Color(0.1, 0.1, 0.8)  # Azul - voador
		EnemyType.SUBMERSO:
			material.albedo_color = Color(0.1, 0.8, 0.8)  # Ciano - submerso
	
	material.emission_enabled = true
	match enemy_type:
		EnemyType.TERRESTRE:
			material.emission = Color(0.3, 0.0, 0.0, 1.0)  # Brilho vermelho
		EnemyType.VOADOR:
			material.emission = Color(0.0, 0.0, 0.3, 1.0)  # Brilho azul
		EnemyType.SUBMERSO:
			material.emission = Color(0.0, 0.3, 0.3, 1.0)  # Brilho ciano
	
	material.metallic = 0.2
	material.roughness = 0.6
	mesh_instance.material_override = material
	
	enemy_mesh.add_child(mesh_instance)
	
	# Ajustar altura baseada no tipo
	match enemy_type:
		EnemyType.VOADOR:
			# Voadores ficam mais alto
			enemy_mesh.position.y = 1.5
		EnemyType.SUBMERSO:
			# Submersos ficam mais baixo
			enemy_mesh.position.y = -0.3
		_:
			# Terrestres no chão
			enemy_mesh.position.y = 0.0
	
	# Adicionar indicador de direção
	create_direction_indicator()

func create_direction_indicator():
	# Seta indicando direção do movimento
	var arrow = MeshInstance3D.new()
	var cone = CylinderMesh.new()
	cone.height = 0.3
	cone.top_radius = 0.0
	cone.bottom_radius = 0.15
	arrow.mesh = cone
	arrow.position = Vector3(0, 0.5, 0.3)
	arrow.rotation_degrees = Vector3(90, 0, 0)
	
	var arrow_material = StandardMaterial3D.new()
	arrow_material.albedo_color = Color(1.0, 0.3, 0.3)
	arrow.material_override = arrow_material
	
	enemy_mesh.add_child(arrow)

func _physics_process(delta):
	if not is_alive or not path_manager:
		return
	
	var path_mgr = path_manager as PathManager
	if not path_mgr:
		return
	
	# Seguir caminho
	path_progress += (speed * delta) / path_mgr.get_path_length()
	path_progress = clamp(path_progress, 0.0, 1.0)
	
	var target_pos = path_mgr.get_position_at_progress(path_progress)
	var direction = path_mgr.get_direction_at_progress(path_progress)
	
	# Ajustar altura baseada no tipo
	match enemy_type:
		EnemyType.VOADOR:
			target_pos.y = 1.5  # Voadores voam acima do chão
		EnemyType.SUBMERSO:
			target_pos.y = -0.3  # Submersos ficam abaixo do chão
		_:
			target_pos.y = 0.0  # Terrestres no chão
	
	global_position = target_pos
	
	# Olhar na direção do movimento
	if direction.length() > 0.1:
		look_at(global_position + direction, Vector3.UP)
	
	# Verificar se chegou ao fim
	if path_progress >= 1.0:
		reached_end()

func take_damage(amount: float):
	if not is_alive:
		return
	
	current_health -= amount
	
	if current_health <= 0:
		die()

func die():
	if not is_alive:
		return
	
	is_alive = false
	enemy_killed.emit(self)
	queue_free()

func reached_end():
	if not is_alive:
		return
	
	is_alive = false
	enemy_reached_end.emit(self)
	queue_free()

func load_enemy_asset(asset_path: String):
	# Carregar asset .glb para o inimigo
	var glb_scene = load(asset_path) as PackedScene
	if glb_scene:
		var asset_instance = glb_scene.instantiate()
		if enemy_mesh:
			# Limpar mesh placeholder
			for child in enemy_mesh.get_children():
				child.queue_free()
			# Adicionar asset
			enemy_mesh.add_child(asset_instance)
