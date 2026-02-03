extends Node3D
class_name Projectile

## Projétil para ataque tipo PROJECTILE

@export var speed: float = 10.0
@export var damage: float = 10.0

var target: Node = null
var has_hit: bool = false

func setup(target_node: Node, projectile_damage: float):
	target = target_node
	damage = projectile_damage
	
	# Criar mesh visual
	create_visual()

func create_visual():
	var mesh_instance = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = 0.15
	mesh_instance.mesh = sphere
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.0)  # Amarelo mais vibrante
	material.emission_enabled = true
	material.emission = Color(1.0, 0.9, 0.3, 1.0)  # Brilho amarelo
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
	
	# Verificar colisão
	if global_position.distance_to(target.global_position) < 0.3:
		hit_target()

func hit_target():
	if has_hit:
		return
	
	has_hit = true
	
	if target and is_instance_valid(target) and target.has_method("take_damage"):
		target.take_damage(damage)
	
	queue_free()
