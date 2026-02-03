# Assets .glb

Esta pasta é destinada para armazenar os assets 3D em formato .glb.

## Estrutura Recomendada

```
assets/
├── towers/
│   ├── basic_tower.glb
│   ├── beam_tower.glb
│   └── ...
├── enemies/
│   ├── basic_enemy.glb
│   ├── fast_enemy.glb
│   └── ...
├── projectiles/
│   └── ...
└── effects/
	└── ...
```

## Como Carregar Assets

### Via AssetConfig

1. Crie um recurso `AssetConfig` no Godot
2. Configure os paths no dicionário:
   - `tower_assets`: {"BasicTower": "res://assets/towers/basic_tower.glb"}
   - `enemy_assets`: {"BasicEnemy": "res://assets/enemies/basic_enemy.glb"}

### Via Código Direto

```gdscript
# Para torres
tower_manager.load_tower_asset(tower, "res://assets/towers/basic_tower.glb")

# Para inimigos
enemy.load_enemy_asset("res://assets/enemies/basic_enemy.glb")
```

## Requisitos dos Assets

- Formato: .glb (GLTF Binary)
- Escala: Ajustar conforme necessário no código
- Rotação: Assets devem estar orientados corretamente (Y-up)
- Nomes de nós: Não há requisitos específicos, o sistema carrega a raiz da cena

## Notas

- Os assets substituirão automaticamente os placeholders visuais
- O sistema mantém a estrutura de nós (TowerMesh, EnemyMesh)
- Assets podem conter animações, que serão preservadas
