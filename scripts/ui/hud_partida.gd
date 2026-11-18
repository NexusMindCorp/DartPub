class_name HudPartida
extends CanvasLayer

# --- REFERENCIAS A NODES ---
@onready var cor_um: ColorRect = %CorUm
@onready var saldo_um: Label = %SaldoUm
@onready var vez: Label = %Vez
@onready var saldo_dois: Label = %SaldoDois
@onready var cor_dois: ColorRect = %CorDois
@onready var tentativas: Label = %Tentativas
@onready var checkout: Label = %Checkout
@onready var barra_foco: ProgressBar = %BarraFoco
@onready var mensagem: Label = %Mensagem
@onready var painel_popup: PanelContainer = %PainelPopup
@onready var popup_pontos: Label = %PopupPontos
@onready var dica_pular: Label = %DicaPular

# --- INICIALIZACAO ---
func _ready() -> void:
	ocultar_popup()
	mostrar_checkout("")

# --- API PUBLICA ---
func mostrar_partida(jogador: int, saldos: Array[int], dardos_restantes: int, texto: String) -> void:
	if saldos.size() >= 2:
		saldo_um.text = "Jogador 1   %d" % saldos[0]
		saldo_dois.text = "Jogador 2   %d" % saldos[1]
	vez.text = "Vez do Jogador %d" % (jogador + 1)
	tentativas.text = "Dardos restantes: %d" % dardos_restantes
	mensagem.text = texto

func definir_cores(cores: Array[Color]) -> void:
	if cores.size() >= 2:
		cor_um.color = cores[0]
		cor_dois.color = cores[1]

func mostrar_foco(reserva: float, duracao: float) -> void:
	barra_foco.max_value = maxf(duracao, 0.01)
	barra_foco.value = clampf(reserva, 0.0, barra_foco.max_value)

func mostrar_checkout(texto_checkout: String) -> void:
	if texto_checkout.is_empty():
		checkout.text = ""
		checkout.visible = false
		return
	checkout.text = "Fechamento: %s" % texto_checkout
	checkout.visible = true

func mostrar_popup(titulo: String, subtitulo: String, eh_bust: bool, pode_pular: bool) -> void:
	popup_pontos.text = titulo if subtitulo.is_empty() else "%s\n%s" % [titulo, subtitulo]
	popup_pontos.modulate = Color(1.0, 0.45, 0.4, 1.0) if eh_bust else Color(0.95, 0.96, 0.92, 1.0)
	dica_pular.visible = pode_pular
	painel_popup.visible = true

func ocultar_popup() -> void:
	painel_popup.visible = false
