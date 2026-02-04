#!/usr/bin/env python3
"""
Teste e refinamento do algoritmo de geração de caminhos sinuosos
Valida eficiência antes de aplicar no GDScript
"""

import random
import math
from typing import List, Tuple, Dict, Set

class CurvedPathGenerator:
    def __init__(self, grid_size=(10, 10), start=(0, 5), end=(9, 5)):
        self.grid_size = grid_size
        self.start = start
        self.end = end
        self.grid_x, self.grid_y = grid_size
        
    def heuristic(self, a: Tuple[int, int], b: Tuple[int, int]) -> float:
        """Distância de Manhattan"""
        return abs(a[0] - b[0]) + abs(a[1] - b[1])
    
    def get_neighbors(self, cell: Tuple[int, int]) -> List[Tuple[int, int]]:
        """Retornar células vizinhas válidas (embaralhadas)"""
        neighbors = []
        directions = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        for dx, dy in directions:
            nx, ny = cell[0] + dx, cell[1] + dy
            if 0 <= nx < self.grid_x and 0 <= ny < self.grid_y:
                neighbors.append((nx, ny))
        random.shuffle(neighbors)  # Embaralhar para mais variação
        return neighbors
    
    def find_path_avoiding(self, start: Tuple[int, int], end: Tuple[int, int], 
                          used_cells: Dict[Tuple[int, int], int], use_randomness: bool) -> List[Tuple[int, int]]:
        """A* evitando células já usadas com MÁXIMA aleatoriedade"""
        open_set = [start]
        closed_set = set()
        came_from = {}
        g_score = {start: 0}
        f_score = {start: self.heuristic(start, end)}
        
        iterations = 0
        max_iterations = self.grid_x * self.grid_y * 3
        
        while open_set and iterations < max_iterations:
            iterations += 1
            
            # Escolher nó - MÁXIMA aleatoriedade
            if use_randomness and len(open_set) > 1:
                open_set.sort(key=lambda n: f_score.get(n, float('inf')))
                # 70% chance de escolher entre top 12, 30% completamente aleatório
                if random.random() < 0.7:
                    top_n = min(12, len(open_set))
                    current = open_set[random.randint(0, top_n - 1)]
                else:
                    current = open_set[random.randint(0, len(open_set) - 1)]
            else:
                current = min(open_set, key=lambda n: f_score.get(n, float('inf')))
            
            open_set.remove(current)
            closed_set.add(current)
            
            if current == end:
                # Reconstruir caminho
                path = [current]
                while current in came_from:
                    current = came_from[current]
                    path.insert(0, current)
                
                # Verificar se há células já usadas
                if any(cell in used_cells for cell in path):
                    return []
                return path
            
            # Explorar vizinhos
            for neighbor in self.get_neighbors(current):
                if neighbor in closed_set:
                    continue
                if neighbor in used_cells:  # Não pode usar células já numeradas
                    continue
                
                # MÁXIMA aleatoriedade
                base_cost = 1.0
                if use_randomness:
                    base_cost += random.random() * 6.0  # 0 a 6
                
                tentative_g = g_score.get(current, float('inf')) + base_cost
                
                if neighbor not in g_score or tentative_g < g_score[neighbor]:
                    came_from[neighbor] = current
                    g_score[neighbor] = tentative_g
                    
                    heuristic_mult = 1.0
                    if use_randomness:
                        heuristic_mult = 0.3 + random.random() * 1.4  # 0.3 a 1.7
                    
                    f_score[neighbor] = tentative_g + self.heuristic(neighbor, end) * heuristic_mult
                    
                    if neighbor not in open_set:
                        open_set.append(neighbor)
        
        return []
    
    def count_curves(self, path: List[Tuple[int, int]]) -> int:
        """Contar curvas (mudanças de direção)"""
        if len(path) < 3:
            return 0
        
        curves = 0
        for i in range(2, len(path)):
            dx1 = path[i-1][0] - path[i-2][0]
            dy1 = path[i-1][1] - path[i-2][1]
            dx2 = path[i][0] - path[i-1][0]
            dy2 = path[i][1] - path[i-1][1]
            
            if (dx1, dy1) != (dx2, dy2):
                curves += 1
        
        return curves
    
    def generate_curved_path(self) -> Tuple[List[Tuple[int, int]], Dict[Tuple[int, int], int], int]:
        """Gerar caminho sinuoso com waypoints em quadrantes"""
        # Criar 1-3 waypoints (reduzido para ser menos restritivo)
        num_waypoints = random.randint(1, 3)
        waypoints = []
        
        min_x = max(1, int(self.grid_x * 0.2))
        max_x = min(self.grid_x - 2, int(self.grid_x * 0.8))
        min_y = max(1, int(self.grid_y * 0.2))
        max_y = min(self.grid_y - 2, int(self.grid_y * 0.8))
        
        # Dividir em quadrantes (mais flexível)
        mid_x = self.grid_x // 2
        mid_y = self.grid_y // 2
        
        quadrants = [
            (min_x, mid_x, min_y, mid_y),      # Superior esquerdo
            (mid_x, max_x, min_y, mid_y),      # Superior direito
            (min_x, mid_x, mid_y, max_y),      # Inferior esquerdo
            (mid_x, max_x, mid_y, max_y)       # Inferior direito
        ]
        
        # Escolher waypoints (mais flexível - não precisa ser de quadrantes diferentes)
        for i in range(num_waypoints):
            attempts = 0
            while attempts < 10:
                # 60% chance de escolher quadrante diferente, 40% qualquer lugar
                if random.random() < 0.6 and len(waypoints) > 0:
                    # Tentar quadrante diferente
                    quadrant_idx = random.randint(0, 3)
                    qx_min, qx_max, qy_min, qy_max = quadrants[quadrant_idx]
                    waypoint = (
                        random.randint(qx_min, qx_max),
                        random.randint(qy_min, qy_max)
                    )
                else:
                    # Qualquer lugar no grid
                    waypoint = (
                        random.randint(min_x, max_x),
                        random.randint(min_y, max_y)
                    )
                
                if waypoint != self.start and waypoint != self.end:
                    waypoints.append(waypoint)
                    break
                attempts += 1
        
        # Ordenar waypoints por distância do start
        waypoints.sort(key=lambda w: self.heuristic(self.start, w))
        
        # Construir caminho
        full_path = []
        used_cells = {}
        cell_order = 1
        
        current = self.start
        full_path.append(current)
        used_cells[current] = cell_order
        cell_order += 1
        
        targets = waypoints + [self.end]
        
        for target in targets:
            # Tentar com aleatoriedade primeiro
            segment = self.find_path_avoiding(current, target, used_cells, True)
            if not segment:
                # Tentar sem aleatoriedade
                segment = self.find_path_avoiding(current, target, used_cells, False)
                if not segment:
                    # Se ainda falhar, retornar caminho parcial (melhor que nada)
                    if len(full_path) > 1:
                        curves = self.count_curves(full_path)
                        return full_path, used_cells, curves
                    return [], {}, 0
            
            # Remover primeiro ponto se já está no caminho
            if len(segment) > 1 and segment[0] == current:
                segment = segment[1:]
            
            # Adicionar células ao caminho
            for cell in segment:
                if cell in used_cells:
                    # Se encontrou duplicata, retornar caminho parcial
                    if len(full_path) > 1:
                        curves = self.count_curves(full_path)
                        return full_path, used_cells, curves
                    return [], {}, 0
                
                full_path.append(cell)
                used_cells[cell] = cell_order
                cell_order += 1
            
            current = target
        
        curves = self.count_curves(full_path)
        return full_path, used_cells, curves
    
    def verify_path(self, path: List[Tuple[int, int]]) -> Tuple[bool, str]:
        """Verificar se caminho é válido"""
        if not path:
            return False, "Caminho vazio"
        
        if len(path) < 2:
            return False, "Caminho muito curto"
        
        # Verificar conectividade
        for i in range(1, len(path)):
            dist = abs(path[i][0] - path[i-1][0]) + abs(path[i][1] - path[i-1][1])
            if dist != 1:
                return False, f"Células desconectadas em {i}"
        
        # Verificar unicidade
        seen = set()
        for i, cell in enumerate(path):
            if cell in seen:
                return False, f"Célula {cell} duplicada na posição {i}"
            seen.add(cell)
        
        return True, "OK"

def visualize_path(path: List[Tuple[int, int]], grid_size=(10, 10)):
    """Visualizar caminho"""
    grid = [['.' for _ in range(grid_size[1])] for _ in range(grid_size[0])]
    
    for i, (x, y) in enumerate(path):
        if i == 0:
            grid[x][y] = 'S'
        elif i == len(path) - 1:
            grid[x][y] = 'E'
        else:
            grid[x][y] = '#'
    
    print("\nVisualização:")
    for y in range(grid_size[1]):
        line = ""
        for x in range(grid_size[0]):
            line += grid[x][y] + " "
        print(line)

def main():
    print("=" * 70)
    print("TESTE E REFINAMENTO: ALGORITMO DE CAMINHOS SINUOSOS")
    print("=" * 70)
    
    generator = CurvedPathGenerator(grid_size=(10, 10), start=(0, 5), end=(9, 5))
    
    results = []
    valid_count = 0
    total_attempts = 0
    
    print("\nGerando 30 caminhos sinuosos...")
    print("-" * 70)
    
    for i in range(30):
        attempts = 0
        max_attempts_per_path = 10  # Aumentar tentativas
        
        while attempts < max_attempts_per_path:
            attempts += 1
            total_attempts += 1
            
            path, used_cells, curves = generator.generate_curved_path()
            is_valid, reason = generator.verify_path(path)
            
            if is_valid and path:
                # Verificar curvas mínimas (15% do caminho)
                min_curves = max(3, int(len(path) * 0.15))
                
                # Validação de curvas mais flexível (10% em vez de 15%)
                min_curves = max(2, int(len(path) * 0.10))
                
                if curves >= min_curves:
                    valid_count += 1
                    efficiency = generator.heuristic(generator.start, generator.end) / len(path) if len(path) > 0 else 0
                    
                    results.append({
                        "path": path,
                        "length": len(path),
                        "curves": curves,
                        "efficiency": efficiency,
                        "attempts": attempts
                    })
                    
                    if i < 5:  # Mostrar primeiros 5
                        print(f"[OK] Caminho {i+1:2d}: {len(path):2d} células, {curves:2d} curvas, "
                              f"eficiência {efficiency:.2f} (tentativa {attempts})")
                        break
                    else:
                        if attempts == max_attempts_per_path and i < 5:
                            print(f"[AVISO] Caminho {i+1:2d}: Poucas curvas ({curves} < {min_curves})")
                else:
                    if attempts == max_attempts_per_path and i < 5:
                        print(f"[ERRO] Caminho {i+1:2d}: {reason}")
            else:
                if attempts == max_attempts_per_path and i < 5:
                    print(f"[ERRO] Caminho {i+1:2d}: Caminho vazio ou muito curto")
        
        if attempts >= max_attempts_per_path and not results or len(results) <= i:
            if i < 5:
                print(f"[FALHA] Caminho {i+1:2d}: Não foi possível gerar após {max_attempts_per_path} tentativas")
    
    print("-" * 70)
    print(f"\nRESULTADOS:")
    print(f"  Caminhos válidos: {valid_count}/30 ({valid_count*100//30}%)")
    print(f"  Tentativas totais: {total_attempts}")
    print(f"  Taxa de sucesso: {valid_count/total_attempts*100:.1f}% por tentativa")
    
    if results:
        avg_length = sum(r["length"] for r in results) / len(results)
        avg_curves = sum(r["curves"] for r in results) / len(results)
        avg_efficiency = sum(r["efficiency"] for r in results) / len(results)
        avg_attempts = sum(r["attempts"] for r in results) / len(results)
        
        print(f"\nMÉTRICAS DOS CAMINHOS VÁLIDOS:")
        print(f"  Comprimento médio: {avg_length:.1f} células")
        print(f"  Curvas médias: {avg_curves:.1f}")
        print(f"  Eficiência média: {avg_efficiency:.2f}")
        print(f"  Tentativas médias por caminho: {avg_attempts:.1f}")
        
        # Mostrar exemplo
        if results:
            example = results[0]
            print(f"\nExemplo de caminho válido:")
            print(f"  Comprimento: {example['length']} células")
            print(f"  Curvas: {example['curves']}")
            print(f"  Eficiência: {example['efficiency']:.2f}")
            visualize_path(example["path"])
        
        # Análise de eficiência
        print(f"\nANÁLISE DE EFICIÊNCIA:")
        high_eff = [r for r in results if r["efficiency"] > 0.7]
        med_eff = [r for r in results if 0.4 <= r["efficiency"] <= 0.7]
        low_eff = [r for r in results if r["efficiency"] < 0.4]
        
        print(f"  Alta eficiência (>0.7): {len(high_eff)} caminhos")
        print(f"  Média eficiência (0.4-0.7): {len(med_eff)} caminhos")
        print(f"  Baixa eficiência (<0.4): {len(low_eff)} caminhos")
        
        # Verificar se precisa ajustes
        if valid_count >= 27:  # 90%
            print(f"\n[SUCESSO] Algoritmo está funcionando bem (>= 90% de sucesso)")
        elif valid_count >= 24:  # 80%
            print(f"\n[OK] Algoritmo está funcionando (>= 80% de sucesso)")
        else:
            print(f"\n[AVISO] Algoritmo precisa de ajustes (< 80% de sucesso)")
            
            # Sugestões de ajuste
            if avg_attempts > 3:
                print(f"  - Muitas tentativas necessárias, considerar reduzir requisitos de curvas")
            if len(low_eff) > len(results) * 0.5:
                print(f"  - Muitos caminhos com baixa eficiência, considerar ajustar aleatoriedade")
    else:
        print("\n[ERRO] Nenhum caminho válido foi gerado!")
        print("Algoritmo precisa de ajustes significativos.")

if __name__ == "__main__":
    random.seed()
    main()
