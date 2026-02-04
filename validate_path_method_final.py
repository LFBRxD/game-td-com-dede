#!/usr/bin/env python3
"""
Validação Final do Método de Geração de Caminho
Foco: Sistema de Numeração Sequencial (sem retornos)
"""

import random
from typing import List, Tuple, Dict

class PathValidator:
    def __init__(self, grid_size=(10, 10), start=(0, 5), end=(9, 5)):
        self.grid_size = grid_size
        self.start = start
        self.end = end
        self.grid_x, self.grid_y = grid_size
        
    def heuristic(self, a: Tuple[int, int], b: Tuple[int, int]) -> float:
        return abs(a[0] - b[0]) + abs(a[1] - b[1])
    
    def get_neighbors(self, cell: Tuple[int, int]) -> List[Tuple[int, int]]:
        neighbors = []
        directions = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        for dx, dy in directions:
            nx, ny = cell[0] + dx, cell[1] + dy
            if 0 <= nx < self.grid_x and 0 <= ny < self.grid_y:
                neighbors.append((nx, ny))
        random.shuffle(neighbors)
        return neighbors
    
    def find_path_avoiding(self, start: Tuple[int, int], end: Tuple[int, int], 
                          used_cells: Dict[Tuple[int, int], int]) -> List[Tuple[int, int]]:
        """A* evitando células já usadas (sistema de numeração)"""
        open_set = [start]
        closed_set = set()
        came_from = {}
        g_score = {start: 0}
        f_score = {start: self.heuristic(start, end)}
        
        while open_set:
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
                if neighbor in closed_set:
                    continue
                if neighbor in used_cells:  # IMPORTANTE: Não pode usar células já numeradas
                    continue
                
                tentative_g = g_score.get(current, float('inf')) + 1.0
                if neighbor not in g_score or tentative_g < g_score[neighbor]:
                    came_from[neighbor] = current
                    g_score[neighbor] = tentative_g
                    f_score[neighbor] = tentative_g + self.heuristic(neighbor, end)
                    if neighbor not in open_set:
                        open_set.append(neighbor)
        
        return []
    
    def verify_path_uniqueness(self, path: List[Tuple[int, int]]) -> Tuple[bool, Dict]:
        """Verificar se todas as células são únicas"""
        seen = {}
        duplicates = {}
        for i, cell in enumerate(path):
            if cell in seen:
                if cell not in duplicates:
                    duplicates[cell] = [seen[cell], i + 1]
                else:
                    duplicates[cell].append(i + 1)
            else:
                seen[cell] = i + 1
        return len(duplicates) == 0, duplicates
    
    def test_path_with_numbering(self) -> Tuple[bool, List[Tuple[int, int]], Dict]:
        """Testar caminho com sistema de numeração sequencial"""
        full_path = []
        used_cells = {}
        cell_order = 1
        
        current = self.start
        full_path.append(current)
        used_cells[current] = cell_order
        cell_order += 1
        
        # Encontrar caminho até o destino
        segment = self.find_path_avoiding(current, self.end, used_cells)
        if not segment:
            return False, [], {}
        
        if len(segment) > 1:
            segment = segment[1:]
        
        for cell in segment:
            if cell in used_cells:
                return False, [], {}  # ERRO: Célula já numerada!
            
            full_path.append(cell)
            used_cells[cell] = cell_order
            cell_order += 1
        
        return True, full_path, used_cells

def main():
    print("=" * 70)
    print("VALIDACAO FINAL: SISTEMA DE NUMERACAO SEQUENCIAL")
    print("=" * 70)
    print("\nObjetivo: Validar que cada celula aparece apenas UMA vez no caminho")
    print("         (Sistema de numeracao: 1, 2, 3, 4, 5... sem retornos)\n")
    
    validator = PathValidator(grid_size=(10, 10), start=(0, 5), end=(9, 5))
    
    success_count = 0
    total_tests = 50
    all_paths_valid = True
    
    print(f"Testando {total_tests} caminhos...")
    print("-" * 70)
    
    for i in range(total_tests):
        success, path, used_cells = validator.test_path_with_numbering()
        
        if success:
            # Verificar unicidade
            is_unique, duplicates = validator.verify_path_uniqueness(path)
            
            # Verificar numeração sequencial
            numbering_correct = True
            for j, cell in enumerate(path):
                if used_cells.get(cell, 0) != j + 1:
                    numbering_correct = False
                    break
            
            if is_unique and numbering_correct:
                success_count += 1
                if i < 5:  # Mostrar primeiros 5
                    print(f"[OK] Teste {i+1:2d}: Caminho valido - {len(path)} celulas, "
                          f"numeracao 1-{len(path)}, sem duplicatas")
            else:
                all_paths_valid = False
                print(f"[ERRO] Teste {i+1:2d}: Problema na validacao")
                if not is_unique:
                    print(f"        Duplicatas: {duplicates}")
                if not numbering_correct:
                    print(f"        Numeracao incorreta")
        else:
            all_paths_valid = False
            if i < 5:
                print(f"[ERRO] Teste {i+1:2d}: Falha ao gerar caminho")
    
    print("-" * 70)
    print(f"\nRESULTADOS:")
    print(f"  Caminhos validos: {success_count}/{total_tests} ({success_count*100//total_tests}%)")
    print(f"  Todos os caminhos sao unicos: {all_paths_valid}")
    
    # Teste detalhado de um caminho
    print("\n" + "=" * 70)
    print("TESTE DETALHADO: Exemplo de caminho gerado")
    print("=" * 70)
    
    success, path, used_cells = validator.test_path_with_numbering()
    if success:
        print(f"\nCaminho gerado: {len(path)} celulas")
        print(f"Primeiras 10 celulas: {path[:10]}")
        print(f"Ultimas 10 celulas: {path[-10:]}")
        
        print(f"\nVerificacao de numeracao sequencial:")
        for i in range(min(10, len(path))):
            cell = path[i]
            order = used_cells[cell]
            status = "OK" if order == i + 1 else "ERRO"
            print(f"  Posicao {i+1:2d}: Celula {str(cell):8s} -> Numero {order:2d} [{status}]")
        
        is_unique, duplicates = validator.verify_path_uniqueness(path)
        print(f"\nVerificacao de unicidade:")
        print(f"  Todas as celulas sao unicas: {is_unique}")
        if duplicates:
            print(f"  Duplicatas encontradas: {duplicates}")
        else:
            print(f"  Nenhuma duplicata encontrada - SUCESSO!")
        
        # Visualizar caminho
        print(f"\nVisualizacao do caminho (primeiras 20 celulas):")
        grid = [['.' for _ in range(10)] for _ in range(10)]
        for i, (x, y) in enumerate(path[:20]):
            if i == 0:
                grid[x][y] = 'S'
            elif i == len(path) - 1:
                grid[x][y] = 'E'
            else:
                num = (i + 1) % 10
                grid[x][y] = str(num)
        
        for y in range(10):
            line = ""
            for x in range(10):
                line += grid[x][y] + " "
            print("  " + line)
    
    print("\n" + "=" * 70)
    print("CONCLUSAO")
    print("=" * 70)
    
    if success_count == total_tests:
        print("[SUCESSO] Sistema de numeracao sequencial funcionando perfeitamente!")
        print("         - Todas as celulas aparecem apenas UMA vez")
        print("         - Numeracao sequencial correta (1, 2, 3, 4, 5...)")
        print("         - Nenhum retorno detectado")
    elif success_count >= total_tests * 0.9:
        print("[SUCESSO] Sistema funcionando bem (>= 90% de sucesso)")
    else:
        print("[AVISO] Sistema precisa de ajustes")

if __name__ == "__main__":
    random.seed()
    main()
