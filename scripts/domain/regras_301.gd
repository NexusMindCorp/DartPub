class_name Regras301
extends RefCounted

# --- ENUMS DE RESULTADO ---
enum Resultado { CONTINUA, FIM_DOS_DARDOS, BUST_ESTOURO, BUST_UM, BUST_SEM_DOBRO, VITORIA }

# --- ESTADO ---
var saldos: Array[int] = [0, 0]
var jogador: int = 0
var dardos_restantes: int = 0
var saldo_inicio_turno: int = 0
var dardos_por_turno: int = 0
var double_out: bool = true

# --- API PUBLICA ---
func iniciar(pontuacao: int, quantidade: int, exigir_dobro: bool, primeiro: int) -> void:
	saldos = [pontuacao, pontuacao]
	dardos_por_turno = quantidade
	double_out = exigir_dobro
	_iniciar_turno(primeiro)

func registrar(pontos: int, vale_dobro: bool) -> Resultado:
	dardos_restantes -= 1
	var saldo: int = saldos[jogador] - pontos
	if saldo < 0:
		return _anular_turno(Resultado.BUST_ESTOURO)
	if double_out and saldo == 1:
		return _anular_turno(Resultado.BUST_UM)
	if double_out and saldo == 0 and not vale_dobro:
		return _anular_turno(Resultado.BUST_SEM_DOBRO)

	saldos[jogador] = saldo
	if saldo == 0:
		return Resultado.VITORIA
	if dardos_restantes == 0:
		return Resultado.FIM_DOS_DARDOS
	return Resultado.CONTINUA

func alternar() -> void:
	_iniciar_turno(1 - jogador)

# --- AUXILIARES DO TURNO ---
func _iniciar_turno(indice: int) -> void:
	jogador = indice
	saldo_inicio_turno = saldos[jogador]
	dardos_restantes = dardos_por_turno

func _anular_turno(resultado: Resultado) -> Resultado:
	saldos[jogador] = saldo_inicio_turno
	dardos_restantes = 0
	return resultado
