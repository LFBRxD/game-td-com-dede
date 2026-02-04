extends Node3D
class_name Beam

## Feixe/Raio para ataque tipo BEAM

@export var damage_per_second: float = 20.0
@export var duration: float = 0.5
@export var projectile_type: Projectile.ProjectileType = Projectile.ProjectileType.ALL

var source: Node3D = null
var target: Node = null
var damage_timer: float = 0.0
var beam_line: MeshInstance3D = null

func setup(source_node: Node3D, target_node: Node, beam_damage: float):
	source = source_node
	target = target_node
	damage_per_second = beam_damage
	
	create_beam_visual()
	
	await get_tree().create_timer(duration).timeout
	queue_free()

func create_beam_visual():
	# Criar linha visual do beam usando CSGPolygon3D ou MeshInstance3D simples
	var immediate_mesh = ImmediateMesh.new()
	var material = StandardMaterial3D.new()
	
	# Cor diferente baseada no tipo de beam
	match projectile_type:
		Projectile.ProjectileType.TERRESTRE:
			material.albedo_color = Color(0.8, 0.4, 0.0)  # Laranja
			material.emission = Color(0.8, 0.4, 0.0)
		Projectile.ProjectileType.VOADOR:
			material.albedo_color = Color(0.0, 0.6, 1.0)  # Azul claro
			material.emission = Color(0.0, 0.6, 1.0)
		Projectile.ProjectileType.SUBMERSO:
			material.albedo_color = Color(0.0, 1.0, 0.8)  # Ciano
			material.emission = Color(0.0, 1.0, 0.8)
		Projectile.ProjectileType.ALL:
			material.albedo_color = Color.CYAN
			material.emission = Color.CYAN
	
	material.emission_enabled = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	beam_line = MeshInstance3D.new()
	beam_line.mesh = immediate_mesh
	beam_line.material_override = material
	add_child(beam_line)

func _process(delta):
	if not target or not is_instance_valid(target) or not source:
		queue_free()
		return
	
	update_beam_visual()
	
	damage_timer += delta
	var damage_interval = 0.1  # Aplicar dano a cada 0.1 segundos
	if damage_timer >= damage_interval:
		# Verificar se o beam pode atingir este tipo de inimigo
		if target and is_instance_valid(target) and target is Enemy:
			var enemy = target as Enemy
			var can_hit = false
			
			match projectile_type:
				Projectile.ProjectileType.ALL:
					can_hit = true
				Projectile.ProjectileType.TERRESTRE:
					can_hit = (enemy.enemy_type == Enemy.EnemyType.TERRESTRE)
				Projectile.ProjectileType.VOADOR:
					can_hit = (enemy.enemy_type == Enemy.EnemyType.VOADOR)
				Projectile.ProjectileType.SUBMERSO:
					can_hit = (enemy.enemy_type == Enemy.EnemyType.SUBMERSO)
			
			if can_hit and enemy.has_method("take_damage"):
				# Aplicar dano proporcional ao intervalo
				enemy.take_damage(damage_per_second * damage_interval)
		
		damage_timer = 0.0

func update_beam_visual():
	if not beam_line or not source or not target:
		return
	
	var start_pos = source.global_position
	var end_pos = target.global_position
	
	# Criar linha entre pontos
	var immediate = beam_line.mesh as ImmediateMesh
	if immediate:
		immediate.clear_surfaces()
		immediate.surface_begin(Mesh.PRIMITIVE_LINES)
		immediate.surface_add_vertex(to_local(start_pos))
		immediate.surface_add_vertex(to_local(end_pos))
		immediate.surface_end()
