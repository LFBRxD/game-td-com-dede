extends Node3D
class_name PathManager

## Gerenciador do caminho dos inimigos
## Define pontos A > B e calcula rota

signal path_ready

@export var path_points: Array[Vector3] = []
@export var path_height: float = 0.5

var path_curve: Curve3D
var path_follow: PathFollow3D
var path_3d: Path3D

func _ready():
	# Garantir que Path3D existe
	if not path_3d:
		path_3d = get_node_or_null("Path3D")
		if not path_3d:
			# Criar Path3D se não existir
			path_3d = Path3D.new()
			path_3d.name = "Path3D"
			add_child(path_3d)
	
	# Aguardar um frame para garantir que GridManager já criou o caminho
	await get_tree().process_frame
	
	if path_points.size() < 2:
		create_default_path()
	else:
		create_path_from_points()
	
	path_ready.emit()

func create_default_path():
	# Caminho padrão será criado pelo GridManager
	# Se não houver pontos, criar um caminho simples
	if path_points.is_empty():
		var start = Vector3(-10, path_height, 0)
		var end = Vector3(10, path_height, 0)
		path_points = [start, end]
		create_path_from_points()

func create_path_from_points():
	if path_points.size() < 2:
		push_error("PathManager: Precisa de pelo menos 2 pontos para criar o caminho")
		return
	
	# Garantir que path_3d existe
	if not path_3d:
		path_3d = get_node_or_null("Path3D")
		if not path_3d:
			path_3d = Path3D.new()
			path_3d.name = "Path3D"
			add_child(path_3d)
	
	path_curve = Curve3D.new()
	
	for point in path_points:
		path_curve.add_point(point)
	
	if path_3d:
		path_3d.curve = path_curve
		if not path_follow:
			path_follow = PathFollow3D.new()
			path_3d.add_child(path_follow)

func get_path_length() -> float:
	if not path_curve:
		return 0.0
	return path_curve.get_baked_length()

func get_position_at_progress(progress: float) -> Vector3:
	if not path_curve:
		return Vector3.ZERO
	
	progress = clamp(progress, 0.0, 1.0)
	var distance = progress * path_curve.get_baked_length()
	return path_curve.sample_baked(distance)

func get_direction_at_progress(progress: float) -> Vector3:
	if not path_curve:
		return Vector3.FORWARD
	
	progress = clamp(progress, 0.0, 1.0)
	var distance = progress * path_curve.get_baked_length()
	var next_distance = min(distance + 0.1, path_curve.get_baked_length())
	
	var current_pos = path_curve.sample_baked(distance)
	var next_pos = path_curve.sample_baked(next_distance)
	
	return (next_pos - current_pos).normalized()

func get_all_path_points() -> Array[Vector3]:
	if not path_curve:
		return []
	
	var points: Array[Vector3] = []
	var steps = 50
	for i in range(steps + 1):
		var progress = float(i) / float(steps)
		points.append(get_position_at_progress(progress))
	return points
