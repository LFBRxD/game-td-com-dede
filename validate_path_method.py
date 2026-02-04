#!/usr/bin/env python3
"""
Validação do algoritmo de geração de caminho com sistema de numeração sequencial
Garante que cada célula aparece apenas UMA vez no caminho (sem retornos)
"""

import random
import math
from typing import List, Tuple, Dict, Set

class PathValidator:
    def __init__(self, grid_size=(10, 10), start=(0, 5), end=(9, 5)):
        self.grid_size = grid_size
        self.start = start
        self.end = end
        self.grid_x, self.grid_y = grid_size
        
    def heuristic(self, a: Tuple[int, int], b: Tuple[int, int]) -> float:
        """Distância de Manhattan"""
        return abs(a[0] - b[0]) + abs(a[1] - b[1])
    
    def get_neighbors(self, cell: Tuple[int, int]) -> List[Tuple[int, int]]:
        """Retornar células vizinhas válidas"""
        neighbors = []
        directions = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        
        for dx, dy in directions:
            nx, ny = cell[0] + dx, cell[1] + dy
            if 0 <= nx < self.grid_x and 0 <= ny < self.grid_y:
                neighbors.append((nx, ny))
        
        random.shuffle(neighbors)
        return neighbors
    
    def find_path_avoiding(self, start: Tuple[int, int], end: Tuple[int, int], 
                          used_cells: Dict[Tuple[int, int], int], use_randomness: bool) -> List[Tuple[int, int]]:
        """A* evitando células já usadas (sistema de numeração)"""
        path = []
        open_set = [start]
        closed_set = set()
        came_from = {}
        g_score = {start: 0}
        f_score = {start: self.heuristic(start, end)}
        
        iterations = 0
        max_iterations = self.grid_x * self.grid_y * 3
        
        while open_set and iterations < max_iterations:
            iterations += 1
            
            # Escolher nó
            if use_randomness and len(open_set) > 1:
                open_set.sort(key=lambda n: f_score.get(n, float('inf')))
                if random.random() < 0.8:
                    top_n = min(8, len(open_set))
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
                if self.path_has_used_cells(path, used_cells):
                    return []
                return path
            
            # Explorar vizinhos
            neighbors = self.get_neighbors(current)
            for neighbor in neighbors:
                if neighbor in closed_set:
                    continue
                
                # IMPORTANTE: Pular se a célula já está no caminho principal
                if neighbor in used_cells:
                    continue  # Não pode usar células já numeradas
                
                base_cost = 1.0
                if use_randomness:
                    base_cost += random.random() * 4.0
                
                tentative_g = g_score.get(current, float('inf')) + base_cost
                
                if neighbor not in g_score or tentative_g < g_score[neighbor]:
                    came_from[neighbor] = current
                    g_score[neighbor] = tentative_g
                    
                    heuristic_mult = 1.0
                    if use_randomness:
                        heuristic_mult = 0.5 + random.random() * 1.0
                    
                    f_score[neighbor] = tentative_g + self.heuristic(neighbor, end) * heuristic_mult
                    
                    if neighbor not in open_set:
                        open_set.append(neighbor)
        
        return []
    
    def path_has_used_cells(self, path: List[Tuple[int, int]], used_cells: Dict[Tuple[int, int], int]) -> bool:
        """Verificar se o caminho contém células já usadas"""
        for cell in path:
            if cell in used_cells:
                return True
        return False
    
    def generate_single_path(self) -> Tuple[List[Tuple[int, int]], Dict[Tuple[int, int], int]]:
        """Gerar caminho com waypoints e sistema de numeração"""
        # Tentar múltiplas vezes com diferentes configurações
        max_attempts = 10
        
        for attempt in range(max_attempts):
            # Reduzir waypoints em tentativas posteriores
            max_waypoints = max(1, 3 - (attempt // 3))
            num_waypoints = random.randint(1, max_waypoints)
            waypoints = []
            
            min_x = max(1, int(self.grid_x * 0.2))
            max_x = min(self.grid_x - 2, int(self.grid_x * 0.8))
            min_y = max(1, int(self.grid_y * 0.2))
            max_y = min(self.grid_y - 2, int(self.grid_y * 0.8))
            
            for i in range(num_waypoints):
                waypoint = (random.randint(min_x, max_x), random.randint(min_y, max_y))
                if waypoint != self.start and waypoint != self.end:
                    waypoints.append(waypoint)
            
            # Construir caminho com numeração sequencial
            full_path = []
            used_cells = {}  # Sistema de numeração: célula -> posição (1, 2, 3, 4, 5...)
            cell_order = 1
            
            current = self.start
            full_path.append(current)
            used_cells[current] = cell_order
            cell_order += 1
            
            targets = waypoints + [self.end]
            success = True
            
            for target in targets:
                # Tentar encontrar caminho evitando células usadas
                segment = self.find_path_avoiding(current, target, used_cells, True)
                if not segment:
                    segment = self.find_path_avoiding(current, target, used_cells, False)
                    if not segment:
                        success = False
                        break  # Falha neste segmento
                
                if len(segment) > 1:
                    segment = segment[1:]  # Remover primeiro ponto
                
                # Verificar duplicatas antes de adicionar
                for cell in segment:
                    if cell in used_cells:
                        success = False
                        break  # Caminho inválido - tem retorno
                    
                    full_path.append(cell)
                    used_cells[cell] = cell_order
                    cell_order += 1
                
                if not success:
                    break
                
                current = target
            
            if success and len(full_path) > 0:
                return full_path, used_cells
        
        # Se todas as tentativas falharam, retornar caminho vazio
        return [], {}
    
    def verify_path_uniqueness(self, path: List[Tuple[int, int]]) -> Tuple[bool, Dict[Tuple[int, int], List[int]]]:
        """Verificar se todas as células são únicas"""
        seen = {}
        duplicates = {}
        
        for i in range(len(path)):
            cell = path[i]
            if cell in seen:
                if cell not in duplicates:
                    duplicates[cell] = [seen[cell], i + 1]
                else:
                    duplicates[cell].append(i + 1)
            else:
                seen[cell] = i + 1
        
        return len(duplicates) == 0, duplicates
    
    def is_path_connected(self, path: List[Tuple[int, int]]) -> bool:
        """Verificar se caminho está conectado"""
        if len(path) < 2:
            return True
        
        for i in range(1, len(path)):
            prev = path[i-1]
            curr = path[i]
            distance = abs(prev[0] - curr[0]) + abs(prev[1] - curr[1])
            if distance != 1:
                return False
        
        return True
    
    def analyze_path(self, path: List[Tuple[int, int]], used_cells: Dict[Tuple[int, int], int]) -> Dict:
        """Analisar características do caminho"""
        if not path:
            return {"valid": False, "reason": "Caminho vazio"}
        
        # Verificar unicidade
        is_unique, duplicates = self.verify_path_uniqueness(path)
        if not is_unique:
            return {
                "valid": False,
                "reason": f"Células duplicadas: {duplicates}",
                "duplicates": duplicates
            }
        
        # Verificar conectividade
        if not self.is_path_connected(path):
            return {"valid": False, "reason": "Caminho desconectado"}
        
        # Verificar se numeração está correta
        numbering_correct = True
        numbering_errors = []
        for i, cell in enumerate(path):
            expected_order = i + 1
            if cell not in used_cells:
                numbering_correct = False
                numbering_errors.append(f"Célula {cell} na posição {expected_order} não está numerada")
            elif used_cells[cell] != expected_order:
                numbering_correct = False
                numbering_errors.append(f"Célula {cell} na posição {expected_order} tem número {used_cells[cell]}")
        
        if not numbering_correct:
            return {
                "valid": False,
                "reason": "Erro na numeração sequencial",
                "errors": numbering_errors
            }
        
        # Calcular curvas
        curves = 0
        if len(path) >= 3:
            for i in range(2, len(path)):
                dx1 = path[i-1][0] - path[i-2][0]
                dy1 = path[i-1][1] - path[i-2][1]
                dx2 = path[i][0] - path[i-1][0]
                dy2 = path[i][1] - path[i-1][1]
                
                if (dx1, dy1) != (dx2, dy2):
                    curves += 1
        
        # Calcular eficiência
        straight_distance = self.heuristic(self.start, self.end)
        path_length = len(path) - 1
        
        return {
            "valid": True,
            "length": len(path),
            "curves": curves,
            "straight_distance": straight_distance,
            "efficiency": straight_distance / path_length if path_length > 0 else 0,
            "is_connected": True,
            "is_unique": True,
            "numbering_correct": True,
            "used_cells_count": len(used_cells),
            "path": path
        }

def visualize_path(path: List[Tuple[int, int]], used_cells: Dict[Tuple[int, int], int], grid_size=(10, 10)):
    """Visualizar caminho com numeração"""
    grid = [['.' for _ in range(grid_size[1])] for _ in range(grid_size[0])]
    
    for i, (x, y) in enumerate(path):
        if i == 0:
            grid[x][y] = 'S'  # Start
        elif i == len(path) - 1:
            grid[x][y] = 'E'  # End
        else:
            # Mostrar número da célula (mod 10 para caber em 1 char)
            num = used_cells.get((x, y), 0) % 10
            grid[x][y] = str(num)
    
    print("\nVisualização do caminho (números = ordem sequencial):")
    for y in range(grid_size[1]):
        line = ""
        for x in range(grid_size[0]):
            line += grid[x][y] + " "
        print(line)

def test_simple_path():
    """Testar caminho simples sem waypoints"""
    print("\n" + "=" * 70)
    print("TESTE 1: CAMINHO SIMPLES SEM WAYPOINTS")
    print("=" * 70)
    
    validator = PathValidator(grid_size=(10, 10), start=(0, 5), end=(9, 5))
    
    # Testar caminho direto
    used_cells = {}
    path = validator.find_path_avoiding((0, 5), (9, 5), used_cells, True)
    
    if path:
        print(f"[OK] Caminho simples encontrado: {len(path)} células")
        print(f"     Caminho: {path[:5]}...{path[-5:]}")
        
        # Verificar unicidade
        is_unique, duplicates = validator.verify_path_uniqueness(path)
        print(f"     Células únicas: {is_unique}")
        if duplicates:
            print(f"     Duplicatas: {duplicates}")
    else:
        print("[ERRO] Não foi possível encontrar caminho simples")
    
    return path is not None

def main():
    print("=" * 70)
    print("VALIDAÇÃO DO MÉTODO DE GERAÇÃO DE CAMINHO COM NUMERAÇÃO SEQUENCIAL")
    print("=" * 70)
    
    # Teste 1: Caminho simples
    simple_works = test_simple_path()
    
    validator = PathValidator(grid_size=(10, 10), start=(0, 5), end=(9, 5))
    
    results = []
    valid_count = 0
    invalid_count = 0
    
    print("\n" + "=" * 70)
    print("TESTE 2: CAMINHOS COM WAYPOINTS")
    print("=" * 70)
    print("Gerando e validando 20 caminhos...")
    print("-" * 70)
    
    for i in range(20):
        path, used_cells = validator.generate_single_path()
        analysis = validator.analyze_path(path, used_cells)
        results.append(analysis)
        
        if analysis["valid"]:
            valid_count += 1
            print(f"\n[OK] Geração {i+1:2d}: Caminho válido")
            print(f"     Comprimento: {analysis['length']:2d} células | "
                  f"Curvas: {analysis['curves']:2d} | "
                  f"Eficiência: {analysis['efficiency']:.2f}")
            print(f"     Numeração: {analysis['used_cells_count']} células numeradas corretamente")
            
            # Verificar se numeração está sequencial
            numbering_ok = True
            for j, cell in enumerate(path):
                if used_cells.get(cell, 0) != j + 1:
                    numbering_ok = False
                    break
            
            if not numbering_ok:
                print(f"     [ERRO] Numeração sequencial incorreta!")
            else:
                print(f"     [OK] Numeração sequencial correta (1-{len(path)})")
        else:
            invalid_count += 1
            print(f"\n[ERRO] Geração {i+1:2d}: {analysis.get('reason', 'Caminho inválido')}")
            if 'duplicates' in analysis:
                print(f"     Duplicatas: {analysis['duplicates']}")
            if 'errors' in analysis:
                for error in analysis['errors'][:3]:  # Mostrar apenas 3 primeiros erros
                    print(f"     - {error}")
    
    # Análise estatística
    print("\n" + "=" * 70)
    print("ANÁLISE ESTATÍSTICA")
    print("=" * 70)
    
    valid_paths = [r for r in results if r["valid"]]
    
    print(f"\nTaxa de sucesso: {valid_count}/20 ({valid_count*5}%)")
    print(f"Taxa de falha: {invalid_count}/20 ({invalid_count*5}%)")
    
    if valid_paths:
        avg_length = sum(r["length"] for r in valid_paths) / len(valid_paths)
        avg_curves = sum(r["curves"] for r in valid_paths) / len(valid_paths)
        avg_efficiency = sum(r["efficiency"] for r in valid_paths) / len(valid_paths)
        
        print(f"\nMétricas dos caminhos válidos:")
        print(f"  Comprimento médio: {avg_length:.1f} células")
        print(f"  Curvas médias: {avg_curves:.1f}")
        print(f"  Eficiência média: {avg_efficiency:.2f}")
        
        # Verificar se todos têm numeração correta
        all_numbered_correctly = all(r.get("numbering_correct", False) for r in valid_paths)
        print(f"\nValidação de numeração:")
        print(f"  Todas as células são únicas: {all(r.get('is_unique', False) for r in valid_paths)}")
        print(f"  Numeração sequencial correta: {all_numbered_correctly}")
        
        # Mostrar exemplo de caminho válido
        if valid_paths:
            example = valid_paths[0]
            print(f"\nExemplo de caminho válido (Geração 1):")
            visualize_path(example["path"], 
                          {cell: i+1 for i, cell in enumerate(example["path"])},
                          (10, 10))
    else:
        print("\n[ERRO] Nenhum caminho válido foi gerado!")
        print("O algoritmo precisa ser ajustado.")
    
    print("\n" + "=" * 70)
    print("CONCLUSÃO")
    print("=" * 70)
    
    if valid_count >= 18:  # 90% de sucesso
        print("[SUCESSO] Método está funcionando bem (>= 90% de sucesso)")
    elif valid_count >= 15:  # 75% de sucesso
        print("[AVISO] Método está funcionando, mas pode ser melhorado (>= 75% de sucesso)")
    else:
        print("[ERRO] Método precisa de ajustes (< 75% de sucesso)")

if __name__ == "__main__":
    random.seed()  # Usar seed aleatória
    main()
