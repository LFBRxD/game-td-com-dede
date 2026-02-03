extends Resource
class_name AssetConfig

## Configuração de assets .glb
## Facilita troca e leitura de assets

@export var tower_assets: Dictionary = {}  # String -> String (tower_type -> asset_path)
@export var enemy_assets: Dictionary = {}  # String -> String (enemy_type -> asset_path)
@export var projectile_assets: Dictionary = {}  # String -> String
@export var beam_assets: Dictionary = {}  # String -> String

static var instance: AssetConfig

func _init():
	instance = self

static func load_tower_asset(tower: Node, tower_type: String):
	if not instance:
		return
	
	var tower_obj = tower as Tower
	if not tower_obj:
		return
	
	var asset_path = instance.tower_assets.get(tower_type, "")
	if asset_path:
		var glb_scene = load(asset_path) as PackedScene
		if glb_scene and tower_obj.tower_mesh:
			# Limpar placeholder
			for child in tower_obj.tower_mesh.get_children():
				child.queue_free()
			# Carregar asset
			var asset_instance = glb_scene.instantiate()
			tower_obj.tower_mesh.add_child(asset_instance)

static func load_enemy_asset(enemy: Enemy, enemy_type: String):
	if not instance:
		return
	
	var asset_path = instance.enemy_assets.get(enemy_type, "")
	if asset_path:
		var glb_scene = load(asset_path) as PackedScene
		if glb_scene and enemy.enemy_mesh:
			# Limpar placeholder
			for child in enemy.enemy_mesh.get_children():
				child.queue_free()
			# Carregar asset
			var asset_instance = glb_scene.instantiate()
			enemy.enemy_mesh.add_child(asset_instance)
