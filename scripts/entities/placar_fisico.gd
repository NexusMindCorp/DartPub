class_name PlacarFisico
extends Node3D

# --- REFERENCIAS A NODES ---
@onready var jogador_um: Label3D = $JogadorUm
@onready var saldo_um: Label3D = $SaldoUm
@onready var jogador_dois: Label3D = $JogadorDois
@onready var saldo_dois: Label3D = $SaldoDois
@onready var resumo_turno: Label3D = $ResumoTurno

# --- INICIALIZACAO ---
func _ready() -> void:
	_carregar_dados_padrao_teste()

# --- API PUBLICA ---
func atualizar_placar(saldos: Array[int], cores: Array[Color], jogador_turno: int, texto_resumo: String, eh_bust: bool) -> void:
	if saldos.size() < 2 or cores.size() < 2:
		return
	jogador_um.text = "▶ JOGADOR 1" if jogador_turno == 0 else "JOGADOR 1"
	jogador_dois.text = "▶ JOGADOR 2" if jogador_turno == 1 else "JOGADOR 2"
	jogador_um.modulate = cores[0]
	jogador_dois.modulate = cores[1]
	saldo_um.text = str(saldos[0])
	saldo_dois.text = str(saldos[1])
	resumo_turno.text = texto_resumo
	resumo_turno.modulate = Color(1.0, 0.48, 0.42, 1.0) if eh_bust else Color(0.92, 0.9, 0.82, 1.0)

# --- AUXILIARES / SCAFFOLDING F6 ---
func _carregar_dados_padrao_teste() -> void:
	var saldos_teste: Array[int] = [241, 301]
	var cores_teste: Array[Color] = [Color("#3b82f6"), Color("#ef4444")]
	atualizar_placar(saldos_teste, cores_teste, 0, "Turno do Jogador 1: 60 pts", false)
