# Sistema de Grid - Explicação

## Como Funciona

O **GridManager** cria um mapa em formato de grade (grid) onde você pode posicionar torres.

### Conceitos Básicos

1. **Grid (Grade)**: Uma matriz de células quadradas no chão
2. **Célula (Cell)**: Cada quadrado individual do grid
3. **Coordenadas do Grid**: Posição (x, z) na grade (ex: 0,0 ou 5,3)
4. **Posição 3D**: Posição real no mundo 3D (Vector3)

### Configuração

No `GridManager` você pode configurar:

- **grid_size**: Tamanho do grid (ex: 10x10 = 100 células)
- **cell_size**: Tamanho de cada célula em unidades 3D (ex: 2.0 = 2 unidades)
- **grid_offset**: Posição inicial do grid no mundo

### Exemplo Visual

```
Grid 10x10 com cell_size = 2.0:

    0   2   4   6   8  10  12  14  16  18
 0 [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ]
 2 [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ]
 4 [ ] [ ] [T] [ ] [ ] [ ] [ ] [ ] [ ] [ ]
 6 [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ]
 8 [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ] [ ]
...

Cada [ ] é uma célula
[T] = Torre posicionada na célula (2, 1)
```

### Como Funciona o Posicionamento

1. **Você clica/seleciona uma torre** → `TowerManager` ativa o modo de posicionamento
2. **Você arrasta no grid** → Sistema converte posição do mouse para coordenadas do grid
3. **Sistema verifica** → A célula está livre? Tem moedas suficientes?
4. **Você solta** → Torre é posicionada no centro da célula

### Conversão de Coordenadas

- **world_to_grid()**: Converte posição 3D (ex: Vector3(6, 0, 4)) → Coordenada do grid (ex: Vector2i(3, 2))
- **grid_to_world()**: Converte coordenada do grid (ex: Vector2i(3, 2)) → Posição 3D (ex: Vector3(6, 0, 4))

### Estados das Células

- **Cinza**: Célula vazia e disponível
- **Verde**: Célula sendo hover (mouse sobre)
- **Vermelho**: Célula ocupada (já tem torre)

### Funções Principais

- `create_grid()`: Cria todas as células do grid
- `can_place_tower()`: Verifica se pode colocar torre
- `place_tower()`: Posiciona torre na célula
- `is_cell_occupied()`: Verifica se célula está ocupada
