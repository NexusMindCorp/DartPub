class_name HudPartida
extends CanvasLayer

@onready var saldo_um: Label = %SaldoUm
@onready var saldo_dois: Label = %SaldoDois
@onready var vez: Label = %Vez
@onready var tentativas: Label = %Tentativas
@onready var barra_foco: ProgressBar = %BarraFoco
@onready var mensagem: Label = %Mensagem

func mostrar_partida(jogador: int, saldos: Array[int], dardos_restantes: int, texto: String) -> void:
	saldo_um.text = "Jogador 1   %d" % saldos[0]
	saldo_dois.text = "Jogador 2   %d" % saldos[1]
	vez.text = "Vez do jogador %d" % (jogador + 1)
	tentativas.text = "Dardos restantes: %d" % dardos_restantes
	mensagem.text = texto

func mostrar_foco(reserva: float, duracao: float) -> void:
	barra_foco.max_value = duracao
	barra_foco.value = reserva
