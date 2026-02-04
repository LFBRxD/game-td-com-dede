extends Resource
class_name TowerTypes

## Configuração de tipos de torres
## Exemplo de como criar diferentes tipos de torres

static func create_basic_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Basic Tower"
	tower.attack_type = Tower.AttackType.PROJECTILE
	tower.projectile_type = Projectile.ProjectileType.ALL  # Atinge todos os tipos
	tower.ammo_model = "weapon-ammo-bullet.glb"  # Bala padrão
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
	tower.projectile_type = Projectile.ProjectileType.ALL  # Atinge todos os tipos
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
	tower.projectile_type = Projectile.ProjectileType.ALL  # Atinge todos os tipos
	tower.damage = 50.0
	tower.attack_range = 12.0
	tower.attack_cooldown = 2.0
	tower.cost = 150
	tower.sell_value = 75
	return tower

# Exemplos de torres especializadas por tipo
static func create_anti_air_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Anti-Air Tower"
	tower.attack_type = Tower.AttackType.PROJECTILE
	tower.projectile_type = Projectile.ProjectileType.VOADOR  # Apenas voadores
	tower.ammo_model = "weapon-ammo-arrow.glb"  # Flecha para voadores
	tower.damage = 25.0
	tower.attack_range = 8.0
	tower.attack_cooldown = 0.6
	tower.cost = 100
	tower.sell_value = 50
	return tower

static func create_ground_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Ground Tower"
	tower.attack_type = Tower.AttackType.PROJECTILE
	tower.projectile_type = Projectile.ProjectileType.TERRESTRE  # Apenas terrestres
	tower.ammo_model = "weapon-ammo-boulder.glb"  # Pedra para terrestres
	tower.damage = 20.0
	tower.attack_range = 6.0
	tower.attack_cooldown = 0.8
	tower.cost = 80
	tower.sell_value = 40
	return tower

static func create_underwater_tower() -> Tower:
	var tower = Tower.new()
	tower.tower_name = "Underwater Tower"
	tower.attack_type = Tower.AttackType.PROJECTILE
	tower.projectile_type = Projectile.ProjectileType.SUBMERSO  # Apenas submersos
	tower.ammo_model = "weapon-ammo-cannonball.glb"  # Bala de canhão para submersos
	tower.damage = 18.0
	tower.attack_range = 5.0
	tower.attack_cooldown = 0.7
	tower.cost = 90
	tower.sell_value = 45
	return tower
