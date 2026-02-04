#!/usr/bin/env python3
"""
Versão simplificada e otimizada do algoritmo de caminhos sinuosos
Foco: Garantir que funcione antes de adicionar complexidade
"""

import random
from typing import List, Tuple, Dict

class OptimizedPathGenerator:
    def __init__(self, grid_size=(10, 10), start=(0, 5), end=(9, 5)):
        self.grid_size = grid_size
        self.start = start
        self.end = end
        self.grid_x, self.grid_y = grid_size
        
    def heuristic(self, a: Tuple[int, int], b: Tuple[int, int]) -> float:
        return abs(a[0] - b[0]) + abs(a[1] - b[1])
    
    def get_neighbors(self, cell: Tuple[int, int]) -> List[Tuple[int, int]]:
        neighbors = []
        for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
            nx, ny = cell[0] + dx, cell[1] + dy
            if 0 <= nx < self.grid_x and 0 <= ny < self.grid_y:
                neighbors.append((nx, ny))
        random.shuffle(neighbors)
        return neighbors
    
    def find_path_avoiding(self, start: Tuple[int, int], end: Tuple[int, int], 
                          used_cells: Dict[Tuple[int, int], int], use_randomness: bool) -> List[Tuple[int, int]]:
        """A* simplificado mas eficiente"""
        open_set = [start]
        closed_set = set()
        came_from = {}
        g_score = {start: 0}
        f_score = {start: self.heuristic(start, end)}
        
        max_iterations = self.grid_x * self.grid_y * 2
        
        iterations = 0
        while open_set and iterations < max_iterations:
            iterations += 1
            
            # Escolher nó com aleatoriedade
            if use_randomness and len(open_set) > 1:
                open_set.sort(key=lambda n: f_score.get(n, float('inf')))
                if random.random() < 0.7:
                    top_n = min(8, len(open_set))
                    current = open_set[random.randint(0, top_n - 1)]
                else:
                    current = open_set[random.randint(0, len(open_set) - 1)]
            else:
                current = min(open_set, key=lambda n: f_score.get(n, float('inf')))
            
            open_set.remove(current)
            closed_set.add(current)
            
            if current == end:
                path = [current]
                while current in came_from:
                    current = came_from[current]
                    path.insert(0, current)
                return path
            
            for neighbor in self.get_neighbors(current):
                if neighbor in closed_set or neighbor in used_cells:
                    continue
                
                base_cost = 1.0
                if use_randomness:
                    base_cost += random.random() * 3.0
                
                tentative_g = g_score.get(current, float('inf')) + base_cost
                
                if neighbor not in g_score or tentative_g < g_score[neighbor]:
                    came_from[neighbor] = current
                    g_score[neighbor] = tentative_g
                    
                    heuristic_mult = 1.0
                    if use_randomness:
                        heuristic_mult = 0.6 + random.random() * 0.8
                    
                    f_score[neighbor] = tentative_g + self.heuristic(neighbor, end) * heuristic_mult
                    
                    if neighbor not in open_set:
                        open_set.append(neighbor)
        
        return []
    
    def count_curves(self, path: List[Tuple[int, int]]) -> int:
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
    
    def generate_path(self) -> Tuple[List[Tuple[int, int]], Dict[Tuple[int, int], int], int]:
        """Gerar caminho com 1-2 waypoints (mais simples)"""
        # Usar 1-2 waypoints para garantir sucesso
        num_waypoints = random.randint(1, 2)
        waypoints = []
        
        min_x, max_x = 2, self.grid_x - 3
        min_y, max_y = 2, self.grid_y - 3
        
        # Gerar waypoints simples
        for _ in range(num_waypoints):
            attempts = 0
            while attempts < 20:
                waypoint = (
                    random.randint(min_x, max_x),
                    random.randint(min_y, max_y)
                )
                if waypoint != self.start and waypoint != self.end:
                    waypoints.append(waypoint)
                    break
                attempts += 1
        
        # Ordenar por distância
        waypoints.sort(key=lambda w: self.heuristic(self.start, w))
        
        full_path = []
        used_cells = {}
        cell_order = 1
        
        current = self.start
        full_path.append(current)
        used_cells[current] = cell_order
        cell_order += 1
        
        targets = waypoints + [self.end]
        
        for target in targets:
            segment = self.find_path_avoiding(current, target, used_cells, True)
            if not segment:
                segment = self.find_path_avoiding(current, target, used_cells, False)
                if not segment:
                    return [], {}, 0
            
            if len(segment) > 1 and segment[0] == current:
                segment = segment[1:]
            
            for cell in segment:
                if cell in used_cells:
                    return [], {}, 0
                full_path.append(cell)
                used_cells[cell] = cell_order
                cell_order += 1
            
            current = target
        
        curves = self.count_curves(full_path)
        return full_path, used_cells, curves
    
    def verify_path(self, path: List[Tuple[int, int]]) -> Tuple[bool, str]:
        if not path or len(path) < 2:
            return False, "Caminho muito curto"
        
        for i in range(1, len(path)):
            dist = abs(path[i][0] - path[i-1][0]) + abs(path[i][1] - path[i-1][1])
            if dist != 1:
                return False, f"Desconectado em {i}"
        
        if len(set(path)) != len(path):
            return False, "Células duplicadas"
        
        return True, "OK"

def main():
    print("=" * 70)
    print("ALGORITMO OTIMIZADO: TESTE DE EFICIÊNCIA")
    print("=" * 70)
    
    generator = OptimizedPathGenerator()
    
    results = []
    valid_count = 0
    
    print("\nGerando 50 caminhos...")
    print("-" * 70)
    
    for i in range(50):
        path, used_cells, curves = generator.generate_path()
        is_valid, reason = generator.verify_path(path)
        
        if is_valid and path:
            min_curves = max(2, int(len(path) * 0.08))  # 8% mínimo
            
            if curves >= min_curves:
                valid_count += 1
                efficiency = generator.heuristic(generator.start, generator.end) / len(path)
                
                results.append({
                    "length": len(path),
                    "curves": curves,
                    "efficiency": efficiency
                })
                
                if i < 10:
                    print(f"[OK] {i+1:2d}: {len(path):2d} células, {curves:2d} curvas, "
                          f"ef {efficiency:.2f}")
    
    print("-" * 70)
    print(f"\nRESULTADOS: {valid_count}/50 ({valid_count*2}%)")
    
    if results:
        avg_length = sum(r["length"] for r in results) / len(results)
        avg_curves = sum(r["curves"] for r in results) / len(results)
        avg_eff = sum(r["efficiency"] for r in results) / len(results)
        
        print(f"\nMÉTRICAS:")
        print(f"  Comprimento médio: {avg_length:.1f}")
        print(f"  Curvas médias: {avg_curves:.1f}")
        print(f"  Eficiência média: {avg_eff:.2f}")
        
        if valid_count >= 45:
            print(f"\n[SUCESSO] Algoritmo eficiente (>= 90%)")
        elif valid_count >= 40:
            print(f"\n[OK] Algoritmo funcional (>= 80%)")
        else:
            print(f"\n[AVISO] Precisa ajustes (< 80%)")
    else:
        print("\n[ERRO] Nenhum caminho válido!")

if __name__ == "__main__":
    random.seed()
    main()
