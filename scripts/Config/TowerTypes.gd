extends Resource
class_name TowerTypes

## Configuração de tipos de torres
## Exemplo de como criar diferentes tipos de torres

static func create_basic_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Basic Tower"
	tower.attack_type = Tower.AttackType.PROJECTILE
	tower.damage = 10.0
	tower.attack_range = 5.0
	tower.attack_cooldown = 1.0
	tower.cost = 50
	tower.sell_value = 25
	return tower

static func create_beam_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Beam Tower"
	tower.attack_type = Tower.AttackType.BEAM
	tower.damage = 15.0
	tower.attack_range = 6.0
	tower.attack_cooldown = 0.8
	tower.cost = 75
	tower.sell_value = 37
	return tower

static func create_sniper_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Sniper Tower"
	tower.attack_type = Tower.AttackType.PROJECTILE
	tower.damage = 50.0
	tower.attack_range = 12.0
	tower.attack_cooldown = 2.0
	tower.cost = 150
	tower.sell_value = 75
	return tower
