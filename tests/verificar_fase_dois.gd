extends Node

# --- CONSTANTES ---
const CENA: PackedScene = preload("res://scenes/levels/partida.tscn")

# --- ESTADO ---
var falhas: int = 0

# --- INICIALIZACAO E EXECUCAO ---
func _ready() -> void:
	get_tree().create_timer(30.0).timeout.connect(_on_limite_execucao)
	_executar.call_deferred()

func _on_limite_execucao() -> void:
	push_error("A regressão não terminou dentro do limite.")
	get_tree().quit(1)

func _executar() -> void:
	_testar_regras()
	var partida: Partida = CENA.instantiate() as Partida
	add_child(partida)
	_testar_foco(partida.mira)
	partida.mira.amplitude = 0.0
	partida.tempo_resultado = 0.1
	partida.tempo_placar = 0.2
	partida.reiniciar()
	_verificar(await _jogar_partida(partida) == true, "Partida de teste interrompida.")
	_verificar(await _testar_bust_na_partida(partida) == true, "Verificacao de bust interrompida.")
	partida.queue_free()
	await get_tree().process_frame
	if falhas == 0:
		print("Fase 2 OK. Regras, foco e partida 301 até o double-out.")
	get_tree().quit(1 if falhas > 0 else 0)

func _testar_regras() -> void:
	var regras: Regras301 = Regras301.new()
	regras.iniciar(100, 3, true, 1)
	_verificar(regras.registrar(60, false) == Regras301.Resultado.CONTINUA and regras.saldos[1] == 40,
		"T20 deveria reduzir o saldo para 40.")
	_verificar(regras.registrar(50, true) == Regras301.Resultado.BUST_ESTOURO and regras.saldos[1] == 100,
		"Bust deveria restaurar o saldo do início do turno, incluindo os acertos anteriores.")
	regras.alternar()
	_verificar(regras.jogador == 0 and regras.dardos_restantes == 3, "Bust deveria devolver três dardos ao outro jogador.")

	regras.iniciar(61, 3, true, 0)
	_verificar(regras.registrar(60, false) == Regras301.Resultado.BUST_UM, "Restar 1 deveria causar bust.")
	regras.iniciar(25, 3, true, 0)
	_verificar(regras.registrar(25, false) == Regras301.Resultado.BUST_SEM_DOBRO, "Bull externo não fecha em double-out.")
	regras.iniciar(50, 3, true, 0)
	_verificar(regras.registrar(50, true) == Regras301.Resultado.VITORIA, "Bull interno vale dobro.")
	regras.iniciar(61, 3, false, 0)
	_verificar(regras.registrar(60, false) == Regras301.Resultado.CONTINUA and regras.saldos[0] == 1,
		"Saldo 1 deveria ser válido com double-out desligado.")
	_verificar(regras.registrar(1, false) == Regras301.Resultado.VITORIA, "Simples deveria fechar com double-out desligado.")
	regras.iniciar(2, 1, false, 0)
	_verificar(regras.registrar(3, false) == Regras301.Resultado.BUST_ESTOURO, "Saldo negativo sempre gera bust.")

func _testar_foco(mira: MiraArremesso) -> void:
	mira.restaurar_turno()
	_verificar(is_equal_approx(mira.reserva, 1.0), "Cada turno deve começar com 1 s de foco.")
	mira.atualizar(0.4, true, true)
	_verificar(is_equal_approx(mira.reserva, 0.6) and mira.foco_ativo and is_equal_approx(mira.efeito_foco, 1.0),
		"Foco deveria consumir reserva e reduzir mira.")
	mira.atualizar(0.3, true, false)
	_verificar(is_equal_approx(mira.reserva, 0.6) and is_zero_approx(mira.efeito_foco),
		"Soltar deveria restaurar a mira normal e preservar a reserva.")
	mira.atualizar(1.0, false, true)
	_verificar(is_equal_approx(mira.reserva, 0.6) and not mira.foco_ativo, "Voo não deveria consumir reserva.")
	mira.atualizar(0.61, true, true)
	_verificar(is_zero_approx(mira.reserva) and not mira.foco_ativo and is_zero_approx(mira.efeito_foco),
		"Esgotar deveria restaurar a mira normal.")

func _jogar_partida(partida: Partida) -> Variant:
	var primeiro: int = partida.regras.jogador
	var outro: int = 1 - primeiro
	_verificar(partida.regras.saldos == [301, 301], "Saldos devem começar em 301.")
	partida.mira.reserva = 0.75
	for esperado: int in [241, 181, 121]:
		if not await _lancar(partida, Vector2(0, 0.103)):
			return false
		_verificar(partida.regras.saldos[primeiro] == esperado, "T20 não reduziu o saldo esperado.")
		if esperado == 241:
			_verificar(is_equal_approx(partida.mira.reserva, 0.75), "Reserva deveria continuar entre dardos.")
	_verificar(partida.regras.jogador == outro and partida.regras.dardos_restantes == 3
		and partida.dardos.get_child_count() == 0 and is_equal_approx(partida.mira.reserva, 1.0),
		"Troca de turno deveria restaurar dardos e foco e limpar o alvo.")

	for lance: int in range(3):
		if not await _lancar(partida, Vector2(0.28, 0.0)):
			return false
		if lance == 0:
			_verificar(partida.som_quicar.stream == Partida.SOM_IMPACTO_PAREDE,
				"O contato com a parede deve selecionar seu efeito de impacto.")
	_verificar(partida.regras.jogador == primeiro and partida.regras.saldos[outro] == 301,
		"Três erros deveriam trocar o turno e preservar o saldo.")
	var indice_sete: int = PontuacaoAlvo.SETORES.find(7)
	var triplo_sete: Vector2 = Vector2(0, 0.103).rotated(-TAU * float(indice_sete) / 20.0)
	for destino: Vector2 in [Vector2(0, 0.103), triplo_sete, Vector2(0, 0.166)]:
		if not await _lancar(partida, destino):
			return false
	if not _verificar(partida.estado == Partida.Estado.VITORIA and partida.regras.saldos[primeiro] == 0,
			"D20 deveria vencer depois de T20 e T7. Saldo: %d." % partida.regras.saldos[primeiro]):
		return false
	partida.entrada.lancamento_pedido.emit()
	_verificar(partida.estado == Partida.Estado.VITORIA, "Vitória deve bloquear novos dardos.")
	partida.entrada.reinicio_pedido.emit()
	_verificar(partida.estado == Partida.Estado.MIRANDO and partida.regras.saldos == [301, 301]
		and partida.dardos.get_child_count() == 0 and is_equal_approx(partida.mira.reserva, 1.0),
		"Reiniciar deveria recompor saldos, alvo e foco.")
	return true

func _lancar(partida: Partida, destino: Vector2) -> bool:
	var ponto_global: Vector3 = partida.alvo.to_global(Vector3(destino.x, destino.y, 0.0))
	var ponto_tela: Vector2 = partida.camera_mira.unproject_position(ponto_global)
	var deslocamento: Vector2 = (ponto_tela - partida.mira.ponto_no_viewport()) / partida.mira.sensibilidade
	partida.entrada.mira_movida.emit(deslocamento)
	await get_tree().process_frame
	await get_tree().process_frame
	_verificar(partida.mira.ponto_no_viewport().distance_to(ponto_tela) <= 1.0,
		"Retícula deslocada do ponto solicitado.")
	var dardos_antes: int = partida.dardos.get_child_count()
	partida.entrada.lancamento_pedido.emit()
	partida.entrada.lancamento_pedido.emit()
	if not _verificar(partida.estado == Partida.Estado.EM_VOO
			and partida.dardos.get_child_count() == dardos_antes + 1,
			"Dois cliques deveriam gerar apenas um arremesso durante o voo."):
		return false
	for quadro: int in range(260):
		await get_tree().physics_frame
		if partida.estado == Partida.Estado.MIRANDO or partida.estado == Partida.Estado.VITORIA:
			return true
	return _verificar(false, "Arremesso não resolveu em tempo hábil.")

func _testar_bust_na_partida(partida: Partida) -> Variant:
	var prosseguiu: bool = await _conferir_bust(partida, 100, [Vector2(0, 0.103), Vector2.ZERO],
		Regras301.Resultado.BUST_ESTOURO, "BUST: estourou o saldo!")
	if not prosseguiu:
		return false
	prosseguiu = await _conferir_bust(partida, 61, [Vector2(0, 0.103)],
		Regras301.Resultado.BUST_UM, "BUST: restou 1 (double-out).")
	if not prosseguiu:
		return false
	return await _conferir_bust(partida, 25, [Vector2(0, 0.011)],
		Regras301.Resultado.BUST_SEM_DOBRO, "BUST: fechou sem dobro.")

func _conferir_bust(partida: Partida, saldo: int, destinos: Array[Vector2],
		efeito: Regras301.Resultado, resumo: String) -> bool:
	partida.pontuacao_inicial = saldo
	partida.reiniciar()
	var primeiro: int = partida.regras.jogador
	for destino: Vector2 in destinos:
		if not await _lancar(partida, destino):
			return false
	return _verificar(partida.regras.saldos[primeiro] == saldo and partida.regras.jogador == 1 - primeiro
		and partida.regras.dardos_restantes == 3 and partida.dardos.get_child_count() == 0
		and partida.ultimo_foi_bust and partida.ultimo_efeito == efeito and partida.ultimo_resumo_placar == resumo,
		"O bust deve restaurar o saldo, limpar o alvo e trocar o turno. Esperado: %s" % resumo)

# --- ASSERCOES ---
func _verificar(condicao: bool, mensagem: String) -> bool:
	if not condicao:
		falhas += 1
		push_error(mensagem)
	return condicao
