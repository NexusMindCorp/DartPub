class_name RigCamera
extends Node3D

# --- SINAIS ---
signal retorno_concluido

# --- PARAMETROS CONFIGURAVEIS ---
@export_range(10.0, 60.0, 0.5) var fov_mira: float = 24.0
@export_range(10.0, 60.0, 0.5) var fov_voo: float = 20.0
@export_range(10.0, 60.0, 0.5) var fov_closeup: float = 22.0
@export_range(15.0, 60.0, 0.5) var fov_placar: float = 34.0
@export_range(0.05, 1.5, 0.05, "suffix:s") var duracao_retorno: float = 0.45
@export_range(0.05, 1.5, 0.05, "suffix:s") var duracao_closeup: float = 0.48
@export_range(0.05, 1.5, 0.05, "suffix:s") var duracao_placar: float = 0.7

# --- REFERENCIAS A NODES ---
@onready var camera: Camera3D = $Camera
@onready var marcador_mira: Marker3D = $MarcadorMira
@onready var marcador_placar: Marker3D = $MarcadorPlacar

# --- ESTADO ---
var tween_ativo: Tween = null

# --- INICIALIZACAO ---
func _ready() -> void:
	ir_para_mira(true)

# --- API PUBLICA ---
func ir_para_mira(imediato: bool = false) -> void:
	parar_transicao()
	if imediato:
		camera.global_transform = marcador_mira.global_transform
		camera.fov = fov_mira
		retorno_concluido.emit()
		return
	_animar_para(marcador_mira.global_transform, fov_mira, duracao_retorno)
	tween_ativo.finished.connect(_on_retorno_finalizado, CONNECT_ONE_SHOT)

func aproximar_voo(duracao: float) -> void:
	parar_transicao()
	var destino: Transform3D = marcador_mira.global_transform
	destino.origin += -destino.basis.z * 0.28
	_animar_para(destino, fov_voo, maxf(duracao, 0.08))

func focar_impacto(ponto_mundo: Vector3, acertou: bool) -> void:
	parar_transicao()
	var foco: Vector3 = ponto_mundo if acertou else Vector3(0.0, 1.73, 0.0)
	var deslocamento: Vector3 = Vector3(0.06, 0.04, 0.72) if acertou else Vector3(0.0, 0.05, 1.15)
	var origem_cam: Vector3 = Vector3(
		clampf(foco.x + deslocamento.x, -0.55, 0.55),
		clampf(foco.y + deslocamento.y, 1.15, 2.25),
		maxf(foco.z + deslocamento.z, 0.55)
	)
	var basis_olhar: Basis = Transform3D(Basis.IDENTITY, origem_cam).looking_at(foco, Vector3.UP).basis
	_animar_para(Transform3D(basis_olhar, origem_cam), fov_closeup, duracao_closeup)

func ir_para_placar() -> void:
	parar_transicao()
	_animar_para(marcador_placar.global_transform, fov_placar, duracao_placar)

func parar_transicao() -> void:
	if tween_ativo != null and tween_ativo.is_valid():
		tween_ativo.kill()
	tween_ativo = null

# --- AUXILIARES ---
func _on_retorno_finalizado() -> void:
	retorno_concluido.emit()

func _animar_para(destino: Transform3D, fov_destino: float, duracao: float) -> void:
	tween_ativo = create_tween()
	tween_ativo.set_parallel(true)
	tween_ativo.set_ease(Tween.EASE_IN_OUT)
	tween_ativo.set_trans(Tween.TRANS_CUBIC)
	tween_ativo.tween_property(camera, "global_transform", destino, duracao)
	tween_ativo.tween_property(camera, "fov", fov_destino, duracao)
