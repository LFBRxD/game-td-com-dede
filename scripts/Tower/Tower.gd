extends Node3D
class_name Tower

## Torre base com sistema de ataque
## Suporta 2 tipos de ataque diferentes

enum AttackType {
	PROJECTILE,  # Ataque com projétil
	BEAM         # Ataque com raio/feixe
}

signal tower_attacked(target: Node)
signal tower_sold

@export var tower_name: String = "Basic Tower"
@export var attack_type: AttackType = AttackType.PROJECTILE
@export var projectile_type: Projectile.ProjectileType = Projectile.ProjectileType.ALL
@export var ammo_model: String = ""  # Modelo GLB de munição (ex: "weapon-ammo-arrow.glb")
@export var damage: float = 10.0
@export var attack_range: float = 5.0
@export var attack_cooldown: float = 1.0
@export var cost: int = 50
@export var sell_value: int = 25

@export var projectile_scene: PackedScene
@export var beam_scene: PackedScene

var grid_position: Vector2i = Vector2i(-1, -1)
var current_target: Node = null
var attack_timer: float = 0.0
var can_attack: bool = true

var detection_area: Area3D
var attack_point: Node3D
var tower_mesh: Node3D

func _ready():
	setup_tower()

func setup_tower():
	# Criar área de detecção
	if not detection_area:
		detection_area = Area3D.new()
		detection_area.name = "DetectionArea"
		# IMPORTANTE: Desabilitar input_ray_pickable para não bloquear cliques nas células
		detection_area.input_ray_pickable = false
		add_child(detection_area)
		
		var collision = CollisionShape3D.new()
		var shape = SphereShape3D.new()
		shape.radius = attack_range
		collision.shape = shape
		detection_area.add_child(collision)
	
	# Criar ponto de ataque
	if not attack_point:
		attack_point = Node3D.new()
		attack_point.name = "AttackPoint"
		attack_point.position = Vector3(0, 1, 0)
		add_child(attack_point)
	
	# Criar mesh placeholder
	if not tower_mesh:
		tower_mesh = Node3D.new()
		tower_mesh.name = "TowerMesh"
		add_child(tower_mesh)
		create_placeholder_mesh()
	
	# Conectar sinais
	detection_area.body_entered.connect(_on_enemy_entered)
	detection_area.body_exited.connect(_on_enemy_exited)
	
	# Configurar área de detecção
	detection_area.monitoring = true
	detection_area.monitorable = false
	# IMPORTANTE: Desabilitar input_ray_pickable para não bloquear cliques nas células
	detection_area.input_ray_pickable = false

func create_placeholder_mesh():
	# Mesh placeholder até carregar asset .glb
	var mesh_instance = MeshInstance3D.new()
	var cylinder = CylinderMesh.new()
	cylinder.height = 2.0
	cylinder.top_radius = 0.3
	cylinder.bottom_radius = 0.3
	mesh_instance.mesh = cylinder
	
	var material = StandardMaterial3D.new()
	# Cor diferente baseada no tipo de ataque
	match attack_type:
		AttackType.PROJECTILE:
			material.albedo_color = Color(0.2, 0.6, 0.9)  # Azul para projétil
		AttackType.BEAM:
			material.albedo_color = Color(0.9, 0.6, 0.2)  # Laranja para beam
	material.metallic = 0.3
	material.roughness = 0.4
	mesh_instance.material_override = material
	
	tower_mesh.add_child(mesh_instance)
	
	# Adicionar topo da torre para melhor visualização
	create_tower_top()

func create_tower_top():
	# Adicionar um topo/canção na torre para melhor identificação
	var top_mesh = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.3
	top_mesh.mesh = sphere
	top_mesh.position = Vector3(0, 1.15, 0)
	
	var top_material = StandardMaterial3D.new()
	top_material.albedo_color = Color(0.9, 0.9, 0.9)
	top_material.metallic = 0.5
	top_material.roughness = 0.3
	top_mesh.material_override = top_material
	
	tower_mesh.add_child(top_mesh)

func _process(delta):
	if not can_attack:
		attack_timer -= delta
		if attack_timer <= 0.0:
			can_attack = true
	
	if can_attack and current_target:
		look_at_target()
		perform_attack()

func look_at_target():
	if not current_target:
		return
	
	var target_pos = current_target.global_position
	target_pos.y = global_position.y
	look_at(target_pos, Vector3.UP)

func perform_attack():
	if not current_target or not can_attack:
		return
	
	match attack_type:
		AttackType.PROJECTILE:
			attack_with_projectile()
		AttackType.BEAM:
			attack_with_beam()
	
	can_attack = false
	attack_timer = attack_cooldown
	tower_attacked.emit(current_target)

func attack_with_projectile():
	if not projectile_scene:
		# Criar projétil básico se não houver cena
		create_basic_projectile()
		return
	
	var projectile = projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = attack_point.global_position
	# Configurar tipo de projétil
	if projectile is Projectile:
		var proj = projectile as Projectile
		proj.projectile_type = projectile_type
		proj.ammo_model = ammo_model  # Passar modelo de munição
		proj.setup(current_target, damage)
	else:
		# Se não for Projectile, tentar setup direto
		if projectile.has_method("setup"):
			projectile.setup(current_target, damage)

func attack_with_beam():
	if not beam_scene:
		# Criar beam básico se não houver cena
		create_basic_beam()
		return
	
	var beam = beam_scene.instantiate()
	add_child(beam)
	# Configurar tipo de beam
	if beam is Beam:
		var beam_obj = beam as Beam
		beam_obj.projectile_type = projectile_type
		beam_obj.setup(attack_point, current_target, damage)
	else:
		# Se não for Beam, tentar setup direto
		if beam.has_method("setup"):
			beam.setup(attack_point, current_target, damage)

func create_basic_projectile():
	# Projétil básico para MVP
	var projectile = Projectile.new()
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = attack_point.global_position
	projectile.projectile_type = projectile_type
	projectile.ammo_model = ammo_model  # Passar modelo de munição
	projectile.setup(current_target, damage)

func create_basic_beam():
	# Beam básico para MVP
	var beam = Beam.new()
	add_child(beam)
	beam.projectile_type = projectile_type
	beam.setup(attack_point, current_target, damage)

func _on_enemy_entered(body: Node):
	if body is Enemy:
		var enemy = body as Enemy
		# Verificar se a torre pode atingir este tipo de inimigo
		if not can_target_enemy_type(enemy.enemy_type):
			return
		
		if not current_target:
			current_target = body
		else:
			# Verificar se o novo inimigo está mais próximo
			var new_distance = global_position.distance_to(body.global_position)
			var current_distance = global_position.distance_to(current_target.global_position)
			if new_distance < current_distance:
				current_target = body

func _on_enemy_exited(body: Node):
	if body == current_target:
		current_target = null
		# Procurar próximo alvo
		current_target = get_nearest_enemy()

func sell():
	tower_sold.emit()
	queue_free()

func get_nearest_enemy() -> Node:
	var enemies = detection_area.get_overlapping_bodies()
	var nearest: Node = null
	var nearest_distance: float = INF
	
	for enemy in enemies:
		if enemy is Enemy:
			var enemy_obj = enemy as Enemy
			# Verificar se a torre pode atingir este tipo de inimigo
			if not can_target_enemy_type(enemy_obj.enemy_type):
				continue
			
			var distance = global_position.distance_to(enemy.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = enemy
	
	return nearest

func can_target_enemy_type(enemy_type: Enemy.EnemyType) -> bool:
	# Verificar se a torre pode atingir este tipo de inimigo
	match projectile_type:
		Projectile.ProjectileType.ALL:
			return true
		Projectile.ProjectileType.TERRESTRE:
			return (enemy_type == Enemy.EnemyType.TERRESTRE)
		Projectile.ProjectileType.VOADOR:
			return (enemy_type == Enemy.EnemyType.VOADOR)
		Projectile.ProjectileType.SUBMERSO:
			return (enemy_type == Enemy.EnemyType.SUBMERSO)
	return false
