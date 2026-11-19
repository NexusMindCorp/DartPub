class_name HudPartida
extends CanvasLayer

# --- REFERENCIAS A NODES ---
@onready var painel_saldos: PanelContainer = $Superior
@onready var painel_controles: PanelContainer = $Inferior
@onready var cor_um: ColorRect = %CorUm
@onready var saldo_um: Label = %SaldoUm
@onready var vez: Label = %Vez
@onready var saldo_dois: Label = %SaldoDois
@onready var cor_dois: ColorRect = %CorDois
@onready var tentativas: Label = %Tentativas
@onready var checkout: Label = %Checkout
@onready var barra_foco: ProgressBar = %BarraFoco
@onready var painel_sorteio: PanelContainer = %PainelSorteio
@onready var aviso_sorteio: Label = %AvisoSorteio
@onready var painel_popup: PanelContainer = %PainelPopup
@onready var popup_pontos: Label = %PopupPontos
@onready var dica_pular: Label = %DicaPular

# --- INICIALIZACAO ---
func _ready() -> void:
	ocultar_popup()
	mostrar_checkout("")

# --- API PUBLICA ---
func mostrar_partida(jogador: int, saldos: Array[int], dardos_restantes: int, total_dardos: int) -> void:
	if saldos.size() >= 2:
		saldo_um.text = "P1   %03d" % saldos[0]
		saldo_dois.text = "%03d   P2" % saldos[1]
	vez.text = "Vez de P%d" % (jogador + 1)
	var cor_da_vez: Color = cor_um.color if jogador == 0 else cor_dois.color
	vez.add_theme_color_override(&"font_color", cor_da_vez)
	tentativas.add_theme_color_override(&"font_color", cor_da_vez)
	tentativas.text = ("%s%s" % ["● ".repeat(dardos_restantes), "○ ".repeat(maxi(0, total_dardos - dardos_restantes))]).strip_edges()


func definir_cores(cores: Array[Color]) -> void:
	if cores.size() >= 2:
		cor_um.color = cores[0]
		cor_dois.color = cores[1]

func definir_placar_em_exibicao(ativo: bool) -> void:
	painel_saldos.visible = not ativo
	painel_controles.visible = not ativo

# --- AVISO DE SORTEIO ---
func mostrar_sorteio(jogador: int) -> void:
	aviso_sorteio.text = "Sorteio: Jogador %d começa" % (jogador + 1)
	aviso_sorteio.add_theme_color_override(&"font_color", cor_um.color if jogador == 0 else cor_dois.color)
	painel_sorteio.show()

func ocultar_sorteio() -> void:
	painel_sorteio.hide()

# --- FOCO E CHECKOUT ---
func mostrar_foco(reserva: float, duracao: float) -> void:
	barra_foco.max_value = maxf(duracao, 0.01)
	barra_foco.value = clampf(reserva, 0.0, barra_foco.max_value)

func mostrar_checkout(texto_checkout: String) -> void:
	if texto_checkout.is_empty():
		checkout.text = ""
		return
	checkout.text = "Fechamento: %s" % texto_checkout

# --- RESULTADO DO DARDO ---
func mostrar_popup(titulo: String, subtitulo: String, eh_bust: bool, pode_pular: bool) -> void:
	popup_pontos.text = titulo if subtitulo.is_empty() else "%s\n%s" % [titulo, subtitulo]
	popup_pontos.modulate = Color(1.0, 0.45, 0.4, 1.0) if eh_bust else Color(0.95, 0.96, 0.92, 1.0)
	popup_pontos.visible = not titulo.is_empty() or not subtitulo.is_empty()
	dica_pular.visible = pode_pular
	painel_popup.visible = true

func ocultar_popup() -> void:
	painel_popup.visible = false
