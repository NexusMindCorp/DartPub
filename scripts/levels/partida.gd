class_name Partida
extends Node3D

# --- ENUMS DE ESTADO ---
enum Estado { MIRANDO, EM_VOO, APRESENTACAO_IMPACTO, PLACAR, VITORIA }

# --- CONSTANTES ---
const CENA_DARDO: PackedScene = preload("res://scenes/entities/dardo_fisico.tscn")
const CENA_MENU: String = "res://scenes/ui/menu_principal.tscn"
const CENA_VITORIA: String = "res://scenes/ui/tela_vitoria.tscn"
const CAMINHO_SOM_CRAVAR: String = "res://assets/sounds/sfx/cravar.ogg"
const SOM_IMPACTO_PAREDE: AudioStreamWAV = preload("res://assets/sounds/sfx/impacto_parede.wav")
const CAMINHO_SOM_QUICAR: String = "res://assets/sounds/sfx/quicar.ogg"
const COOLDOWN_QUICAR_MS: int = 120

# --- TRANSPORTE ESTATICO ENTRE CENAS ---
static var configuracao_pendente: Dictionary = {}

# --- PARAMETROS CONFIGURAVEIS ---
@export_range(2, 1001, 1) var pontuacao_inicial: int = 301
@export_range(1, 9, 1) var dardos_por_turno: int = 3
@export var double_out: bool = true
@export_range(0.1, 1.0, 0.01, "suffix:s") var tempo_voo: float = 0.36
@export_range(0.5, 5.0, 0.1, "suffix:s") var tempo_aviso_sorteio: float = 2.5
@export_range(0.05, 3.0, 0.05, "suffix:s") var tempo_resultado: float = 1.6
@export_range(0.05, 5.0, 0.05, "suffix:s") var tempo_placar: float = 3.6
@export_range(0.1, 5.0, 0.05, "suffix:s") var tempo_vitoria: float = 2.4

# --- REFERENCIAS A NODES ---
@onready var alvo: Alvo = $Alvo
@onready var origem: Marker3D = $LinhaLancamento/Origem
@onready var rig_camera: RigCamera = $RigCamera
@onready var camera_mira: Camera3D = $RigCamera/Camera
@onready var placar_fisico: PlacarFisico = $PlacarFisico
@onready var dardos: Node3D = $Dardos
@onready var entrada: EntradaArremesso = $Entrada
@onready var hud: HudPartida = $HUD
@onready var mira: MiraArremesso = $HUD/Mira
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var timer_sorteio: Timer = $TempoSorteio
@onready var timer_resultado: Timer = $TempoResultado
@onready var timer_placar: Timer = $TempoPlacar
@onready var timer_vitoria: Timer = $TempoVitoria
@onready var som_cravar: AudioStreamPlayer3D = $SomCravar
@onready var som_quicar: AudioStreamPlayer3D = $SomQuicar

# --- ESTADO ---
var regras: Regras301 = Regras301.new()
var estado: Estado = Estado.MIRANDO
var mensagem: String = ""
var cores_jogadores: Array[Color] = [Color("#3b82f6"), Color("#ef4444")]
var pontos_turno: int = 0
var ultimo_efeito: Regras301.Resultado = Regras301.Resultado.CONTINUA
var ultimo_resumo_placar: String = ""
var ultimo_foi_bust: bool = false
var retornando_para_mira: bool = false
var dardo_em_voo: Dardo = null
var som_quique_padrao: AudioStream
var ultimo_quicar_ms: int = -999999

# --- API ESTATICA ---
static func definir_configuracao(cores: Array[Color], exigir_dobro: bool) -> void:
	configuracao_pendente = {
		"cores": cores.duplicate(),
		"double_out": exigir_dobro
	}

# --- INICIALIZACAO E LOOP ---
func _ready() -> void:
	if configuracao_pendente.is_empty():
		_carregar_dados_padrao_teste()
	else:
		_aplicar_configuracao(configuracao_pendente)
		configuracao_pendente = {}
	if not rig_camera.retorno_concluido.is_connected(_on_rig_camera_retorno_concluido):
		rig_camera.retorno_concluido.connect(_on_rig_camera_retorno_concluido)
	_preparar_som_espacial(som_cravar, CAMINHO_SOM_CRAVAR)
	_preparar_som_espacial(som_quicar, CAMINHO_SOM_QUICAR)
	som_quique_padrao = som_quicar.stream
	AudioManager.iniciar_ambiente()
	reiniciar()

func _process(delta: float) -> void:
	mira.atualizar(delta, estado == Estado.MIRANDO, entrada.foco_solicitado())
	hud.mostrar_foco(mira.reserva, mira.duracao_foco)

# --- API PUBLICA ---
func reiniciar() -> void:
	if estado == Estado.EM_VOO:
		return
	get_tree().paused = false
	AudioManager.interromper_arremesso()
	som_cravar.stop()
	som_quicar.stop()
	timer_resultado.stop()
	timer_placar.stop()
	timer_vitoria.stop()
	retornando_para_mira = false
	dardo_em_voo = null
	_limpar_dardos()
	regras.iniciar(pontuacao_inicial, dardos_por_turno, double_out, randi_range(0, 1))
	mira.restaurar_turno()
	entrada.definir_modo_apresentacao(false)
	entrada.capturar_mouse()
	rig_camera.ir_para_mira(true)
	hud.definir_cores(cores_jogadores)
	hud.ocultar_popup()
	hud.definir_placar_em_exibicao(false)
	pontos_turno = 0
	ultimo_efeito = Regras301.Resultado.CONTINUA
	ultimo_foi_bust = false
	ultimo_resumo_placar = "Início da partida"
	placar_fisico.atualizar_placar(regras.saldos, cores_jogadores, regras.jogador, ultimo_resumo_placar, false)
	estado = Estado.MIRANDO
	hud.mostrar_sorteio(regras.jogador)
	timer_sorteio.start(tempo_aviso_sorteio)
	_atualizar_hud()

# --- ENTRADA E DISPARO ---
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
	dardo.definir_cor(cores_jogadores[regras.jogador])
	if not dardo.lancar(origem.global_position, destino, tempo_voo):
		dardo.queue_free()
		push_error("Não foi possível iniciar o lançamento da partida.")
		return

	timer_sorteio.stop()
	hud.ocultar_sorteio()
	dardo_em_voo = dardo
	dardo.resolvido.connect(_on_dardo_resolvido, CONNECT_ONE_SHOT)
	dardo.quicou.connect(_on_dardo_quicou)
	AudioManager.tocar_arremesso()
	rig_camera.aproximar_voo(tempo_voo)
	estado = Estado.EM_VOO
	entrada.definir_modo_apresentacao(false)
	mira.atualizar(0.0, false, false)
	mensagem = "Dardo em voo…"
	_atualizar_hud()

# --- CONTATOS E RESULTADO DO DARDO ---
func _on_dardo_quicou(posicao: Vector3, na_parede: bool) -> void:
	AudioManager.interromper_arremesso()
	var agora_ms: int = Time.get_ticks_msec()
	if agora_ms - ultimo_quicar_ms < COOLDOWN_QUICAR_MS:
		return
	ultimo_quicar_ms = agora_ms
	if not get_tree().paused:
		som_quicar.stream = SOM_IMPACTO_PAREDE if na_parede else som_quique_padrao
		som_quicar.global_position = posicao
		som_quicar.play()

func _on_dardo_resolvido(resultado: PontuacaoAlvo.Resultado) -> void:
	if estado != Estado.EM_VOO:
		return

	var acertou_alvo: bool = is_instance_valid(dardo_em_voo) and dardo_em_voo.cravou_no_alvo
	var ponto_foco: Vector3 = dardo_em_voo.ponto_impacto if is_instance_valid(dardo_em_voo) else alvo.global_position
	dardo_em_voo = null
	if acertou_alvo:
		if som_cravar != null and som_cravar.stream != null and not get_tree().paused:
			som_cravar.global_position = ponto_foco
			som_cravar.play()
		AudioManager.aplicar_ducking_impacto()

	var efeito: Regras301.Resultado = regras.registrar(resultado.pontos, resultado.vale_dobro)
	ultimo_efeito = efeito
	var rotulo: String = Checkout301.formatar_alvo(resultado.setor, resultado.multiplicador)
	var titulo_popup: String = "%s = %d" % [rotulo, resultado.pontos] if resultado.pontos > 0 else "Sem pontos"
	mensagem = "%d pontos." % resultado.pontos if resultado.pontos > 0 else "Sem pontos."
	ultimo_foi_bust = false

	match efeito:
		Regras301.Resultado.VITORIA:
			estado = Estado.VITORIA
			AudioManager.tocar_vitoria()
			mensagem = "%s Jogador %d venceu!" % [mensagem, regras.jogador + 1]
			ultimo_resumo_placar = "Jogador %d venceu!" % (regras.jogador + 1)
			entrada.definir_modo_apresentacao(true)
			rig_camera.focar_impacto(ponto_foco, acertou_alvo)
			hud.mostrar_popup(titulo_popup, "Jogador %d venceu!" % (regras.jogador + 1), false, true)
			_atualizar_hud()
			timer_vitoria.start(tempo_vitoria)
			return
		Regras301.Resultado.CONTINUA:
			pontos_turno += resultado.pontos
			ultimo_resumo_placar = "Jogador %d: %d pts no turno" % [regras.jogador + 1, pontos_turno]
		Regras301.Resultado.FIM_DOS_DARDOS:
			pontos_turno += resultado.pontos
			ultimo_resumo_placar = "Jogador %d fez %d pts no turno" % [regras.jogador + 1, pontos_turno]
		Regras301.Resultado.BUST_ESTOURO:
			AudioManager.tocar_bust()
			ultimo_foi_bust = true
			mensagem = "Bust: passou de zero. Saldo do início do turno restaurado."
			ultimo_resumo_placar = "BUST: estourou o saldo!"
			titulo_popup = "BUST!"
		Regras301.Resultado.BUST_UM:
			AudioManager.tocar_bust()
			ultimo_foi_bust = true
			mensagem = "Bust: restou 1. Saldo do início do turno restaurado."
			ultimo_resumo_placar = "BUST: restou 1 (double-out)."
			titulo_popup = "BUST!"
		Regras301.Resultado.BUST_SEM_DOBRO:
			AudioManager.tocar_bust()
			ultimo_foi_bust = true
			mensagem = "Bust: zerou sem dobro. Saldo do início do turno restaurado."
			ultimo_resumo_placar = "BUST: fechou sem dobro."
			titulo_popup = "BUST!"

	estado = Estado.APRESENTACAO_IMPACTO
	entrada.definir_modo_apresentacao(true)
	rig_camera.focar_impacto(ponto_foco, acertou_alvo)
	hud.mostrar_popup(titulo_popup, ultimo_resumo_placar if ultimo_foi_bust else "", ultimo_foi_bust, true)
	_atualizar_hud()
	timer_resultado.start(tempo_resultado)

# --- TEMPORIZADORES DE APRESENTACAO ---
func _on_tempo_sorteio_timeout() -> void:
	hud.ocultar_sorteio()

func _on_tempo_resultado_timeout() -> void:
	if estado != Estado.APRESENTACAO_IMPACTO:
		return
	if ultimo_efeito == Regras301.Resultado.CONTINUA:
		_retomar_mira(false)
		return
	_entrar_placar()

func _on_tempo_placar_timeout() -> void:
	if estado != Estado.PLACAR:
		return
	_concluir_troca_turno(false)

func _on_tempo_vitoria_timeout() -> void:
	if estado == Estado.VITORIA:
		_ir_para_vitoria()

# --- ATALHOS E PAUSA ---
func _on_entrada_pular_pedido() -> void:
	if retornando_para_mira:
		_retomar_mira(true)
		return
	match estado:
		Estado.APRESENTACAO_IMPACTO:
			timer_resultado.stop()
			if ultimo_efeito == Regras301.Resultado.CONTINUA:
				mira.centralizar()
				_retomar_mira(true)
			else:
				_entrar_placar()
		Estado.PLACAR:
			timer_placar.stop()
			_concluir_troca_turno(true)
		Estado.VITORIA:
			timer_vitoria.stop()
			_ir_para_vitoria()

func _on_entrada_pausa_pedida() -> void:
	if estado == Estado.VITORIA:
		return
	get_tree().paused = true
	AudioManager.pausar_audio_jogo(true)
	entrada.liberar_mouse()
	pause_menu.abrir()

func _on_pause_menu_continuar_pedido() -> void:
	pause_menu.fechar()
	get_tree().paused = false
	AudioManager.pausar_audio_jogo(false)
	entrada.capturar_mouse()

func _on_pause_menu_reiniciar_pedido() -> void:
	pause_menu.fechar()
	get_tree().paused = false
	AudioManager.pausar_audio_jogo(false)
	estado = Estado.MIRANDO
	reiniciar()

func _on_pause_menu_menu_pedido() -> void:
	pause_menu.fechar()
	get_tree().paused = false
	AudioManager.pausar_audio_jogo(false)
	timer_resultado.stop()
	timer_placar.stop()
	timer_vitoria.stop()
	if som_cravar != null:
		som_cravar.stop()
	if som_quicar != null:
		som_quicar.stop()
	_limpar_dardos()
	AudioManager.parar_todos()
	get_tree().change_scene_to_file(CENA_MENU)

# --- CONFIGURACAO DE AUDIO ESPACIAL ---
func _preparar_som_espacial(player: AudioStreamPlayer3D, caminho: String) -> void:
	if player == null or not ResourceLoader.exists(caminho):
		return
	var stream_carregado: AudioStream = load(caminho) as AudioStream
	if stream_carregado is AudioStreamOggVorbis:
		(stream_carregado as AudioStreamOggVorbis).loop = false
	elif stream_carregado is AudioStreamWAV:
		(stream_carregado as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	player.stream = stream_carregado
# --- PLACAR E TROCA DE TURNO ---
func _entrar_placar() -> void:
	estado = Estado.PLACAR
	_limpar_dardos()
	placar_fisico.atualizar_placar(regras.saldos, cores_jogadores, regras.jogador, ultimo_resumo_placar, ultimo_foi_bust)
	rig_camera.ir_para_placar()
	hud.definir_placar_em_exibicao(true)
	hud.mostrar_popup("", "", false, true)
	timer_placar.start(tempo_placar)

func _concluir_troca_turno(imediato: bool) -> void:
	regras.alternar()
	mira.restaurar_turno()
	pontos_turno = 0
	_retomar_mira(imediato)

func _retomar_mira(imediato: bool) -> void:
	hud.ocultar_popup()
	retornando_para_mira = not imediato
	rig_camera.ir_para_mira(imediato)

func _on_rig_camera_retorno_concluido() -> void:
	retornando_para_mira = false
	if estado != Estado.APRESENTACAO_IMPACTO and estado != Estado.PLACAR and estado != Estado.MIRANDO:
		return
	entrada.definir_modo_apresentacao(false)
	estado = Estado.MIRANDO
	hud.definir_placar_em_exibicao(false)
	_atualizar_hud()

# --- ENCERRAMENTO DA PARTIDA ---
func _ir_para_vitoria() -> void:
	entrada.definir_modo_apresentacao(false)
	entrada.liberar_mouse()
	AudioManager.parar_ambiente()
	TelaVitoria.definir_resultado(regras.jogador, regras.saldos, cores_jogadores, regras.double_out)
	get_tree().change_scene_to_file(CENA_VITORIA)

# --- SINCRONIZACAO DO CENARIO E HUD ---
func _limpar_dardos() -> void:
	for dardo: Node in dardos.get_children():
		dardos.remove_child(dardo)
		dardo.queue_free()

func _atualizar_hud() -> void:
	hud.mostrar_partida(regras.jogador, regras.saldos, regras.dardos_restantes, dardos_por_turno)
	hud.mostrar_foco(mira.reserva, mira.duracao_foco)
	if estado == Estado.MIRANDO:
		var dica: String = Checkout301.sugerir(regras.saldos[regras.jogador], regras.dardos_restantes, regras.double_out)
		hud.mostrar_checkout(dica)
	else:
		hud.mostrar_checkout("")

# --- CONFIGURACAO DA PARTIDA E PREVIA F6 ---
func _aplicar_configuracao(dados: Dictionary) -> void:
	var cores: Array = dados.get("cores", []) as Array
	if cores.size() >= 2:
		cores_jogadores = [cores[0] as Color, cores[1] as Color]
	double_out = dados.get("double_out", true) as bool

func _carregar_dados_padrao_teste() -> void:
	cores_jogadores = [Color("#3b82f6"), Color("#ef4444")]
