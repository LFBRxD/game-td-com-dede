extends Node3D
class_name Projectile

## Projétil para ataque tipo PROJECTILE

enum ProjectileType {
	TERRESTRE,  # Atinge apenas inimigos terrestres
	VOADOR,     # Atinge apenas inimigos voadores
	SUBMERSO,   # Atinge apenas inimigos submersos
	ALL         # Atinge todos os tipos
}

@export var speed: float = 10.0
@export var damage: float = 10.0
@export var projectile_type: ProjectileType = ProjectileType.ALL
@export var ammo_model: String = ""  # Nome do modelo GLB (ex: "weapon-ammo-arrow.glb")

var target: Node = null
var has_hit: bool = false
var ammo_mesh: Node3D = null

func setup(target_node: Node, projectile_damage: float):
	target = target_node
	damage = projectile_damage
	
	# Criar mesh visual (tentar carregar modelo GLB primeiro)
	if not load_ammo_model():
		# Se não conseguir carregar, usar placeholder
		create_visual()

func load_ammo_model() -> bool:
	# Tentar carregar modelo GLB de munição
	var model_name = ammo_model
	if model_name.is_empty():
		# Escolher modelo baseado no tipo de projétil
		model_name = get_default_ammo_model()
	
	if model_name.is_empty():
		return false
	
	var model_path = "res://assets/Caminho/Models/GLB format/" + model_name
	var glb_scene = load(model_path) as PackedScene
	
	if not glb_scene:
		print("Projectile: AVISO - Modelo de munição não encontrado: ", model_path)
		return false
	
	# Criar container para o modelo
	ammo_mesh = Node3D.new()
	ammo_mesh.name = "AmmoMesh"
	add_child(ammo_mesh)
	
	# Instanciar modelo GLB
	var model_instance = glb_scene.instantiate()
	ammo_mesh.add_child(model_instance)
	
	# Escalar modelo (são pequenos)
	ammo_mesh.scale = Vector3(2.0, 2.0, 2.0)
	
	# Rotacionar para apontar na direção do movimento
	ammo_mesh.rotation_degrees = Vector3(0, 0, 0)
	
	return true

func get_default_ammo_model() -> String:
	# Retornar modelo padrão baseado no tipo de projétil
	match projectile_type:
		ProjectileType.TERRESTRE:
			return "weapon-ammo-boulder.glb"  # Pedra para terrestres
		ProjectileType.VOADOR:
			return "weapon-ammo-arrow.glb"  # Flecha para voadores
		ProjectileType.SUBMERSO:
			return "weapon-ammo-cannonball.glb"  # Bala de canhão para submersos
		ProjectileType.ALL:
			return "weapon-ammo-bullet.glb"  # Bala padrão para todos
	return ""

func create_visual():
	var mesh_instance = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.15
	mesh_instance.mesh = sphere
	
	var material = StandardMaterial3D.new()
	# Cor diferente baseada no tipo de projétil
	match projectile_type:
		ProjectileType.TERRESTRE:
			material.albedo_color = Color(0.8, 0.4, 0.0)  # Laranja - terrestre
		ProjectileType.VOADOR:
			material.albedo_color = Color(0.0, 0.6, 1.0)  # Azul claro - voador
		ProjectileType.SUBMERSO:
			material.albedo_color = Color(0.0, 1.0, 0.8)  # Ciano - submerso
		ProjectileType.ALL:
			material.albedo_color = Color(1.0, 0.8, 0.0)  # Amarelo - todos
	
	material.emission_enabled = true
	match projectile_type:
		ProjectileType.TERRESTRE:
			material.emission = Color(0.8, 0.4, 0.0, 1.0)
		ProjectileType.VOADOR:
			material.emission = Color(0.0, 0.6, 1.0, 1.0)
		ProjectileType.SUBMERSO:
			material.emission = Color(0.0, 1.0, 0.8, 1.0)
		ProjectileType.ALL:
			material.emission = Color(1.0, 0.9, 0.3, 1.0)
	
	material.metallic = 0.1
	material.roughness = 0.2
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
	
	# Adicionar rastro/trail visual
	create_trail()

func create_trail():
	# Criar um pequeno rastro atrás do projétil
	var trail = MeshInstance3D.new()
	var trail_mesh = CylinderMesh.new()
	trail_mesh.height = 0.2
	trail_mesh.top_radius = 0.05
	trail_mesh.bottom_radius = 0.1
	trail.mesh = trail_mesh
	trail.position = Vector3(0, 0, -0.1)
	
	var trail_material = StandardMaterial3D.new()
	trail_material.albedo_color = Color(1.0, 0.6, 0.0, 0.5)
	trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_material.emission_enabled = true
	trail_material.emission = Color(1.0, 0.7, 0.0, 0.5)
	trail.material_override = trail_material
	
	add_child(trail)

func _process(delta):
	if has_hit:
		return
	
	if not target or not is_instance_valid(target):
		queue_free()
		return
	
	var direction = (target.global_position - global_position).normalized()
	global_position += direction * speed * delta
	
	# Rotacionar projétil para apontar na direção do movimento
	if ammo_mesh:
		if direction.length() > 0.1:
			# Calcular rotação para apontar na direção do movimento
			var target_pos = global_position + direction
			ammo_mesh.look_at(target_pos, Vector3.UP)
			# Ajustar rotação inicial se necessário (alguns modelos precisam de offset)
			# ammo_mesh.rotate_object_local(Vector3(1, 0, 0), deg_to_rad(90))
	
	# Verificar colisão
	if global_position.distance_to(target.global_position) < 0.3:
		hit_target()

func hit_target():
	if has_hit:
		return
	
	has_hit = true
	
	# Verificar se o projétil pode atingir este tipo de inimigo
	if target and is_instance_valid(target) and target is Enemy:
		var enemy = target as Enemy
		var can_hit = false
		
		match projectile_type:
			ProjectileType.ALL:
				can_hit = true
			ProjectileType.TERRESTRE:
				can_hit = (enemy.enemy_type == Enemy.EnemyType.TERRESTRE)
			ProjectileType.VOADOR:
				can_hit = (enemy.enemy_type == Enemy.EnemyType.VOADOR)
			ProjectileType.SUBMERSO:
				can_hit = (enemy.enemy_type == Enemy.EnemyType.SUBMERSO)
		
		if can_hit and enemy.has_method("take_damage"):
			enemy.take_damage(damage)
		else:
			# Projétil passa através (não atinge este tipo)
			pass
	
	queue_free()
