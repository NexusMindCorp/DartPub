extends Node3D

enum Estado { MIRANDO, EM_VOO, RESOLVENDO, TROCANDO_TURNO, VITORIA }

const CENA_DARDO: PackedScene = preload("res://scenes/entities/dardo_fisico.tscn")

@export_range(2, 1001, 1) var pontuacao_inicial: int = 301
@export_range(1, 9, 1) var dardos_por_turno: int = 3
@export var double_out: bool = true
@export_range(0.1, 1.0, 0.01, "suffix:s") var tempo_voo: float = 0.36
@export_range(0.1, 2.0, 0.05, "suffix:s") var tempo_resultado: float = 0.55

@onready var alvo: Alvo = $Alvo
@onready var origem: Marker3D = $LinhaLancamento/Origem
@onready var camera_mira: Camera3D = $LinhaLancamento/Camera
@onready var dardos: Node3D = $Dardos
@onready var entrada: EntradaArremesso = $Entrada
@onready var hud: HudPartida = $HUD
@onready var mira: MiraArremesso = $HUD/Mira
@onready var timer_resultado: Timer = $TempoResultado

var regras: Regras301 = Regras301.new()
var estado: Estado = Estado.MIRANDO
var mensagem: String = ""

func _ready() -> void:
	reiniciar()

func _process(delta: float) -> void:
	mira.atualizar(delta, estado == Estado.MIRANDO, entrada.foco_solicitado())
	hud.mostrar_foco(mira.reserva, mira.duracao_foco)

func reiniciar() -> void:
	if estado == Estado.EM_VOO:
		return
	timer_resultado.stop()
	_limpar_dardos()
	regras.iniciar(pontuacao_inicial, dardos_por_turno, double_out, randi_range(0, 1))
	mira.restaurar_turno()
	estado = Estado.MIRANDO
	mensagem = "Jogador %d começa." % (regras.jogador + 1)
	_atualizar_hud()

func _on_entrada_mira_movida(deslocamento: Vector2) -> void:
	if estado == Estado.MIRANDO:
		mira.mover(deslocamento)

func _on_entrada_lancamento_pedido() -> void:
	if estado != Estado.MIRANDO:
		return

	var ponto: Vector2 = mira.ponto_no_viewport()
	var plano: Plane = Plane(alvo.global_basis.z.normalized(), alvo.global_position)
	var intersecao: Variant = plano.intersects_ray(
		camera_mira.project_ray_origin(ponto), camera_mira.project_ray_normal(ponto))
	if intersecao == null:
		push_error("A câmera de mira não está voltada para o plano do alvo.")
		return

	var destino: Vector3 = intersecao as Vector3
	var dardo: Dardo = CENA_DARDO.instantiate() as Dardo
	dardos.add_child(dardo)
	if not dardo.lancar(origem.global_position, destino, tempo_voo):
		dardo.queue_free()
		push_error("Não foi possível iniciar o lançamento da partida.")
		return

	dardo.resolvido.connect(_on_dardo_resolvido, CONNECT_ONE_SHOT)
	estado = Estado.EM_VOO
	mira.atualizar(0.0, false, false)
	mensagem = "Dardo em voo…"
	_atualizar_hud()

func _on_dardo_resolvido(resultado: PontuacaoAlvo.Resultado) -> void:
	if estado != Estado.EM_VOO:
		return
	var efeito: Regras301.Resultado = regras.registrar(resultado.pontos, resultado.vale_dobro)
	mensagem = "%d pontos." % resultado.pontos if resultado.pontos > 0 else "Sem pontos."
	estado = Estado.TROCANDO_TURNO
	match efeito:
		Regras301.Resultado.VITORIA:
			estado = Estado.VITORIA
			mensagem = "%s Jogador %d venceu! Pressione R para reiniciar." % [mensagem, regras.jogador + 1]
		Regras301.Resultado.CONTINUA:
			estado = Estado.RESOLVENDO
		Regras301.Resultado.BUST_ESTOURO:
			mensagem = "Bust: passou de zero. Saldo do início do turno restaurado."
		Regras301.Resultado.BUST_UM:
			mensagem = "Bust: restou 1. Saldo do início do turno restaurado."
		Regras301.Resultado.BUST_SEM_DOBRO:
			mensagem = "Bust: zerou sem dobro. Saldo do início do turno restaurado."

	_atualizar_hud()
	if estado != Estado.VITORIA:
		timer_resultado.start(tempo_resultado)

func _on_tempo_resultado_timeout() -> void:
	if estado == Estado.TROCANDO_TURNO:
		_limpar_dardos()
		regras.alternar()
		mira.restaurar_turno()
	estado = Estado.MIRANDO
	_atualizar_hud()

func _limpar_dardos() -> void:
	for dardo: Node in dardos.get_children():
		dardos.remove_child(dardo)
		dardo.queue_free()

func _atualizar_hud() -> void:
	hud.mostrar_partida(regras.jogador, regras.saldos, regras.dardos_restantes, mensagem)
	hud.mostrar_foco(mira.reserva, mira.duracao_foco)
