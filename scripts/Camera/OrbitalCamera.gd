extends Camera3D
class_name OrbitalCamera

## Câmera orbital que gira ao redor de um ponto central
## Controlada com botão direito do mouse

@export var target_center: Vector3 = Vector3.ZERO  # Centro do mapa
@export var distance: float = 20.0  # Distância do centro
@export var min_angle: float = 10.0  # Ângulo mínimo (graus)
@export var max_angle: float = 80.0  # Ângulo máximo (graus)
@export var rotation_speed: float = 2.0  # Velocidade de rotação

var horizontal_angle: float = 45.0  # Rotação horizontal (azimute) em graus
var vertical_angle: float = 45.0  # Rotação vertical (elevação) em graus
var is_rotating: bool = false
var last_mouse_pos: Vector2 = Vector2.ZERO

func _ready():
	update_camera_position()

func _input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				# Iniciar rotação
				is_rotating = true
				last_mouse_pos = event.position
				# Capturar mouse para continuar recebendo eventos mesmo fora da janela
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				# Parar rotação
				is_rotating = false
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	elif event is InputEventMouseMotion:
		if is_rotating:
			# Calcular movimento do mouse
			var mouse_delta = event.relative
			
			# Rotação horizontal (ao redor do eixo Y)
			horizontal_angle -= mouse_delta.x * rotation_speed * 0.01
			
			# Rotação vertical (elevação)
			vertical_angle += mouse_delta.y * rotation_speed * 0.01
			
			# Limitar ângulo vertical
			vertical_angle = clamp(vertical_angle, min_angle, max_angle)
			
			# Atualizar posição da câmera
			update_camera_position()

func update_camera_position():
	# Converter ângulos para radianos
	var h_rad = deg_to_rad(horizontal_angle)
	var v_rad = deg_to_rad(vertical_angle)
	
	# Calcular posição usando coordenadas esféricas
	# X e Z no plano horizontal, Y vertical
	var x = distance * sin(v_rad) * cos(h_rad)
	var y = distance * cos(v_rad)
	var z = distance * sin(v_rad) * sin(h_rad)
	
	# Posicionar câmera
	global_position = target_center + Vector3(x, y, z)
	
	# Olhar para o centro (sempre mantém o foco no centro do mapa)
	look_at(target_center, Vector3.UP)

func set_target_center(center: Vector3):
	target_center = center
	update_camera_position()

func set_distance(new_distance: float):
	distance = new_distance
	update_camera_position()
