# Tower Defense 3D - Godot 4

Jogo Tower Defense 3D desenvolvido em Godot 4 com sistema completo de grid, drag & drop de torres, caminho de inimigos e suporte para assets .glb.

## Estrutura do Projeto

```
td-s/
├── scripts/
│   ├── GameManager.gd          # Gerenciador principal do jogo
│   ├── Grid/
│   │   ├── GridManager.gd      # Gerenciador do grid do mapa
│   │   └── GridCell.gd         # Célula individual do grid
│   ├── Path/
│   │   └── PathManager.gd     # Gerenciador do caminho A > B
│   ├── Tower/
│   │   ├── Tower.gd            # Torre base com 2 tipos de ataque
│   │   ├── TowerManager.gd     # Gerenciador de torres e drag & drop
│   │   ├── Projectile.gd       # Projétil para ataque tipo PROJECTILE
│   │   └── Beam.gd             # Feixe para ataque tipo BEAM
│   ├── Enemy/
│   │   ├── Enemy.gd            # Inimigo base
│   │   └── EnemyManager.gd     # Gerenciador de inimigos e ondas
│   ├── UI/
│   │   └── GameUI.gd           # Interface do jogo
│   └── Config/
│       └── AssetConfig.gd      # Configuração de assets .glb
├── scenes/
│   ├── Main.tscn               # Cena principal
│   ├── Grid/
│   │   └── GridCell.tscn       # Cena da célula do grid
│   └── UI/
│       └── GameUI.tscn         # Cena da UI
└── project.godot               # Configuração do projeto
```

## Funcionalidades Implementadas

### ✅ Sistema de Grid
- Grid configurável com células clicáveis
- Visual feedback para células ocupadas/disponíveis
- Sistema de posicionamento baseado em coordenadas do grid

### ✅ Sistema de Torres
- **2 Tipos de Ataque:**
  - `PROJECTILE`: Ataque com projétil que segue o alvo
  - `BEAM`: Ataque com feixe/raio contínuo
- Drag & Drop de torres no grid
- Sistema de detecção de inimigos por área
- Cooldown de ataque configurável
- Custo e valor de venda

### ✅ Sistema de Caminho
- Caminho definido por pontos (A > B)
- Caminho padrão criado automaticamente
- Cálculo de progresso e direção ao longo do caminho
- Suporte para caminhos complexos com múltiplos pontos

### ✅ Sistema de Inimigos
- Inimigos seguem o caminho definido
- Sistema de ondas com multiplicador
- Sistema de vida e dano
- Recompensas por eliminação

### ✅ Sistema de Assets .glb
- Estrutura preparada para carregar assets .glb
- `AssetConfig` para gerenciar paths dos assets
- Funções auxiliares para carregar assets em torres e inimigos
- Placeholders visuais até carregar assets reais

## Como Usar

### Iniciar o Jogo
1. Abra o projeto no Godot 4
2. Execute a cena `Main.tscn`
3. Clique em "Iniciar Jogo" na UI
4. Selecione uma torre e arraste para o grid
5. Solte para posicionar (se tiver moedas suficientes)

### Adicionar Assets .glb

#### Para Torres:
```gdscript
# No AssetConfig ou diretamente no TowerManager
tower_manager.load_tower_asset(tower, "res://assets/towers/basic_tower.glb")
```

#### Para Inimigos:
```gdscript
# No EnemyManager ou diretamente no Enemy
enemy.load_enemy_asset("res://assets/enemies/basic_enemy.glb")
```

### Configurar Caminho Customizado

No `PathManager`, defina os pontos do caminho:
```gdscript
path_points = [
    Vector3(-10, 0.5, 0),  # Ponto A
    Vector3(0, 0.5, 5),    # Ponto intermediário
    Vector3(10, 0.5, 0)    # Ponto B
]
```

### Criar Novos Tipos de Torre

1. Crie uma cena baseada em `Tower.gd`
2. Configure `attack_type` (PROJECTILE ou BEAM)
3. Ajuste `damage`, `attack_range`, `attack_cooldown`, `cost`
4. Adicione ao `TowerManager.tower_scenes`

## Configurações Importantes

### GridManager
- `grid_size`: Tamanho do grid (ex: Vector2i(10, 10))
- `cell_size`: Tamanho de cada célula em unidades 3D
- `grid_offset`: Offset do grid no mundo 3D

### GameManager
- `starting_currency`: Moedas iniciais
- `currency_per_kill`: Moedas por inimigo eliminado
- `max_waves`: Número máximo de ondas

### EnemyManager
- `enemies_per_wave_base`: Inimigos base por onda
- `wave_multiplier`: Multiplicador de dificuldade por onda
- `spawn_delay`: Delay entre spawns

## Próximos Passos

- [ ] Adicionar sistema de upgrade de torres
- [ ] Implementar diferentes tipos de inimigos
- [ ] Adicionar efeitos visuais e sonoros
- [ ] Sistema de save/load
- [ ] Menu principal e game over
- [ ] Balanceamento de gameplay

## Notas Técnicas

- Todos os scripts usam `class_name` para facilitar referências
- Sistema de sinais para comunicação entre componentes
- Placeholders visuais até carregar assets .glb
- Estrutura modular e extensível
- Preparado para produção com validações e tratamento de erros
