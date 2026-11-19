extends Node

# --- CONSTANTES ---
const CENA_PARTIDA: PackedScene = preload("res://scenes/levels/partida.tscn")
const CENA_VITORIA: PackedScene = preload("res://scenes/ui/tela_vitoria.tscn")
const CENA_CORES: PackedScene = preload("res://scenes/ui/selecao_cores.tscn")
const CENA_CREDITOS: PackedScene = preload("res://scenes/ui/creditos.tscn")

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
	_testar_checkout()
	_verificar(await _testar_fluxo_fase_tres() == true, "Fluxo da fase 3 interrompido.")
	_verificar(await _testar_f6_telas() == true, "Verificacao de telas interrompida.")
	if falhas == 0:
		print("Fase 3 OK. Checkout, apresentações puláveis, placar físico, pausa e telas.")
	get_tree().quit(1 if falhas > 0 else 0)

func _testar_checkout() -> void:
	_verificar(Checkout301.sugerir(170, 3, true) == "T20 · T20 · D25", "170 deveria sugerir T20 · T20 · D25.")
	_verificar(Checkout301.sugerir(167, 3, true) == "T20 · T19 · D25", "167 deveria sugerir T20 · T19 · D25.")
	_verificar(Checkout301.sugerir(50, 1, true) == "D25", "50 com 1 dardo deveria sugerir D25.")
	_verificar(Checkout301.sugerir(40, 1, true) == "D20", "40 com 1 dardo deveria sugerir D20.")
	_verificar(Checkout301.sugerir(25, 1, true) == "", "25 com 1 dardo não pode fechar em double-out.")
	_verificar(Checkout301.sugerir(25, 2, true) != "", "25 com 2 dardos deve ter fechamento em double-out.")
	_verificar(Checkout301.sugerir(25, 1, false) == "S25", "25 sem double-out deve sugerir S25.")
	_verificar(Checkout301.sugerir(1, 3, true) == "", "Saldo 1 em double-out não tem fechamento.")
	_verificar(Checkout301.sugerir(1, 1, false) == "S1", "Saldo 1 sem double-out fecha em S1.")
	_verificar(Checkout301.sugerir(99, 2, true) == "", "99 é impossível em 2 dardos com double-out.")
	_verificar(Checkout301.sugerir(99, 3, true) != "", "99 deve ter fechamento em 3 dardos.")

	for impossivel: int in [169, 168, 166, 165, 163, 162, 159]:
		_verificar(Checkout301.sugerir(impossivel, 3, true) == "",
			"Saldo %d não deveria ter fechamento em double-out." % impossivel)

	for saldo: int in range(2, 171):
		var sugestao: String = Checkout301.sugerir(saldo, 3, true)
		if sugestao.is_empty():
			continue
		var partes: PackedStringArray = sugestao.split(" · ")
		var soma: int = 0
		for parte: String in partes:
			soma += _valor_alvo(parte)
		var ultimo: String = partes[partes.size() - 1]
		_verificar(soma == saldo and ultimo.begins_with("D"),
			"Checkout inválido para %d: %s (soma=%d)." % [saldo, sugestao, soma])

func _testar_fluxo_fase_tres() -> Variant:
	var cor_a: Color = Color("#22c55e")
	var cor_b: Color = Color("#a855f7")
	Partida.definir_configuracao([cor_a, cor_b], true)
	var partida: Partida = CENA_PARTIDA.instantiate() as Partida
	add_child(partida)
	await get_tree().process_frame
	_verificar(Partida.configuracao_pendente.is_empty(), "Configuração pendente deve ter consumo único.")
	_verificar(partida.cores_jogadores == [cor_a, cor_b], "Partida deveria aplicar as cores escolhidas.")

	partida.mira.amplitude = 0.0
	partida.tempo_resultado = 0.6
	partida.tempo_placar = 0.8
	partida.reiniciar()
	var primeiro: int = partida.regras.jogador
	_verificar_cor_da_vez(partida.hud, partida.cores_jogadores[primeiro])
	_verificar(partida.hud.painel_sorteio.visible
		and partida.hud.aviso_sorteio.text.contains("Jogador %d" % (primeiro + 1)),
		"O painel de sorteio deve identificar o primeiro jogador.")
	await get_tree().create_timer(partida.tempo_aviso_sorteio + 0.1).timeout
	_verificar(not partida.hud.painel_sorteio.visible, "O aviso deve desaparecer ao terminar o tempo.")
	partida.reiniciar()
	primeiro = partida.regras.jogador
	_verificar_enquadramento(partida, false)

	# Primeiro dardo: T20 e skip da apresentação
	await _mirar_e_lancar(partida, Vector2(0, 0.103))
	_verificar(not partida.hud.painel_sorteio.visible, "Arremessar deve recolher o aviso.")
	for _q: int in range(80):
		await get_tree().physics_frame
		if partida.estado == Partida.Estado.APRESENTACAO_IMPACTO:
			break
	_verificar(partida.estado == Partida.Estado.APRESENTACAO_IMPACTO and partida.entrada.modo_apresentacao,
		"Após impacto deveria entrar em APRESENTACAO_IMPACTO com modo_apresentacao.")

	_verificar(partida.hud.tentativas.text == "● ● ○", "O primeiro dardo gasto deve ficar vazado.")

	var dardos_antes_skip: int = partida.dardos.get_child_count()
	partida.mira.intencao = Vector2(0.15, 0.1)
	var clique_skip: InputEventMouseButton = InputEventMouseButton.new()
	clique_skip.button_index = MOUSE_BUTTON_LEFT
	clique_skip.pressed = true
	partida.entrada._unhandled_input(clique_skip)
	_verificar(partida.estado == Partida.Estado.MIRANDO
		and partida.dardos.get_child_count() == dardos_antes_skip
		and partida.mira.intencao == Vector2.ZERO,
		"Pular apresentação com clique deve retomar mira centralizada sem lançar outro dardo.")

	# Segundo e terceiro dardos para fechar turno e abrir placar físico
	for _i: int in range(2):
		await _mirar_e_lancar(partida, Vector2(0, 0.103))
		for _q: int in range(80):
			await get_tree().physics_frame
			if partida.estado == Partida.Estado.APRESENTACAO_IMPACTO:
				break
		partida.entrada.pular_pedido.emit()
		await get_tree().process_frame

	_verificar(partida.estado == Partida.Estado.PLACAR and partida.dardos.get_child_count() == 0,
		"Fim de turno deveria entrar em PLACAR e limpar os dardos cravados.")
	_verificar(partida.placar_fisico.saldo_um.text == str(partida.regras.saldos[0])
		and partida.placar_fisico.saldo_dois.text == str(partida.regras.saldos[1]),
		"Placar físico deveria refletir os saldos atuais.")

	await get_tree().create_timer(partida.rig_camera.duracao_placar + 0.05).timeout
	_verificar_enquadramento(partida, true)
	_verificar(not partida.hud.painel_saldos.visible and not partida.hud.painel_controles.visible,
		"O placar fisico deve ter o enquadramento sem os paineis da mira.")

	# Pular placar troca o jogador exatamente uma vez
	partida.entrada.pular_pedido.emit()
	_verificar(partida.estado == Partida.Estado.MIRANDO and partida.regras.jogador == 1 - primeiro,
		"Pular placar deveria retomar mira com o próximo jogador.")
	_verificar(partida.hud.painel_saldos.visible and partida.hud.painel_controles.visible,
		"Os paineis do HUD devem voltar com a mira.")

	_verificar_cor_da_vez(partida.hud, partida.cores_jogadores[1 - primeiro])
	_verificar(partida.hud.tentativas.text == "● ● ●", "O novo turno deve restaurar os tres dardos.")

	# Pausa congela e retoma
	partida.entrada.pausa_pedida.emit()
	_verificar(get_tree().paused and partida.pause_menu.visible, "Esc deveria pausar a árvore e abrir PauseMenu.")
	_verificar(AudioManager.player_ambiente.stream_paused and AudioManager.player_trilha_pub.stream_paused,
		"As duas camadas do pub devem pausar juntas.")
	_verificar(AudioManager.audio_pausado, "O som da partida deve pausar no mesmo quadro.")
	partida.pause_menu.continuar_pedido.emit()
	_verificar(not AudioManager.player_ambiente.stream_paused and not AudioManager.player_trilha_pub.stream_paused,
		"As duas camadas do pub devem retomar juntas.")
	_verificar(not AudioManager.audio_pausado, "O som da partida deve retomar no mesmo quadro.")
	_verificar(not get_tree().paused and not partida.pause_menu.visible, "Continuar deveria despausar e fechar PauseMenu.")

	partida.queue_free()
	await get_tree().process_frame
	return true

func _verificar_enquadramento(partida: Partida, mostrar_quadro: bool) -> void:
	var moldura: MeshInstance3D = partida.placar_fisico.get_node("Moldura") as MeshInstance3D
	var caixa: AABB = moldura.get_aabb()
	for indice: int in range(8):
		var canto: Vector3 = moldura.to_global(caixa.get_endpoint(indice))
		_verificar(partida.camera_mira.is_position_in_frustum(canto) == mostrar_quadro,
			"O quadro deve ficar fora da mira e inteiro na camera de placar.")

func _verificar_cor_da_vez(hud: HudPartida, cor: Color) -> void:
	_verificar(hud.vez.get_theme_color(&"font_color") == cor
		and hud.tentativas.get_theme_color(&"font_color") == cor,
		"Vez e indicadores devem usar a cor do jogador atual.")

func _testar_f6_telas() -> Variant:
	var selecao: SelecaoCores = CENA_CORES.instantiate() as SelecaoCores
	add_child(selecao)
	var seletor: OptionButton = selecao.seletor_double_out
	_verificar(seletor.item_count == 2 and seletor.selected == 0 and seletor.get_item_text(0) == "Ativado",
		"Double Out deve iniciar ativo e oferecer duas opcoes.")
	seletor.select(1)
	seletor.item_selected.emit(1)
	_verificar(seletor.get_item_text(seletor.selected) == "Desativado"
		and selecao.descricao_double_out.text == "Double Out: fechar zerando o saldo",
		"O seletor deve atualizar a regra quando desativado.")
	seletor.select(0)
	seletor.item_selected.emit(0)
	_verificar(selecao.descricao_double_out.text.ends_with("dobro ou bullseye"), "A regra deve voltar a exibir o double-out.")
	selecao.queue_free()

	var vitoria: TelaVitoria = CENA_VITORIA.instantiate() as TelaVitoria
	add_child(vitoria)
	await get_tree().process_frame
	_verificar(vitoria.titulo_vencedor.text.contains("Jogador"), "TelaVitoria F6 deve carregar dados padrão.")
	vitoria.queue_free()

	var cores_finais: Array[Color] = [Color.BLUE, Color.ORANGE]
	TelaVitoria.definir_resultado(1, [105, 0], cores_finais, false)
	var resultado: TelaVitoria = CENA_VITORIA.instantiate() as TelaVitoria
	add_child(resultado)
	_verificar(resultado.titulo_vencedor.text == "Jogador 2 Venceu!"
		and resultado.titulo_vencedor.get_theme_color(&"font_color") == cores_finais[1],
		"O titulo da vitoria deve identificar o vencedor e usar sua cor.")
	_verificar(resultado.saldo_final_um.text == "105" and resultado.saldo_final_dois.text == "0",
		"O placar final deve mostrar os saldos de cada jogador.")
	_verificar(resultado.cores_partida == cores_finais and not resultado.double_out_partida,
		"Jogar de novo deve preservar as cores e a regra da partida.")
	resultado.queue_free()

	var creditos: Creditos = CENA_CREDITOS.instantiate() as Creditos
	add_child(creditos)
	await get_tree().process_frame
	_verificar(creditos.botao_voltar.has_focus() and not creditos.botao_voltar.disabled,
		"Créditos F6 deve habilitar e focar o botão Voltar.")
	creditos.queue_free()
	await get_tree().process_frame
	return true

func _mirar_e_lancar(partida: Partida, destino: Vector2) -> void:
	var ponto_global: Vector3 = partida.alvo.to_global(Vector3(destino.x, destino.y, 0.0))
	var ponto_tela: Vector2 = partida.camera_mira.unproject_position(ponto_global)
	var deslocamento: Vector2 = (ponto_tela - partida.mira.ponto_no_viewport()) / partida.mira.sensibilidade
	partida.entrada.mira_movida.emit(deslocamento)
	await get_tree().process_frame
	partida.entrada.lancamento_pedido.emit()

func _valor_alvo(nome: String) -> int:
	var numero: int = int(nome.substr(1))
	if nome.begins_with("T"):
		return numero * 3
	if nome.begins_with("D"):
		return numero * 2
	return numero

# --- ASSERCOES ---
func _verificar(condicao: bool, mensagem: String) -> bool:
	if not condicao:
		falhas += 1
		push_error(mensagem)
	return condicao
