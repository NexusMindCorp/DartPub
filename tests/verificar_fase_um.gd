extends SceneTree

# --- CONSTANTES ---
const CENA_TESTE: PackedScene = preload("res://scenes/levels/teste_fase_um.tscn")
const CENA_DARDO: PackedScene = preload("res://scenes/entities/dardo_fisico.tscn")
const CENA_TESTE_SCRIPT = preload("res://scripts/levels/teste_fase_um.gd")

# --- ESTADO ---
var falhas: int = 0
var resultados: Array[PontuacaoAlvo.Resultado] = []
var contatos: Array[int] = []
var maior_desvio: float = 0.0

# --- INICIALIZACAO E EXECUCAO ---
func _initialize() -> void:
	_executar.call_deferred()

func _executar() -> void:
	_testar_pontuacao()
	var cena: CENA_TESTE_SCRIPT = CENA_TESTE.instantiate() as CENA_TESTE_SCRIPT
	root.add_child(cena)
	var pontos: Array[int] = [50, 25, 60, 40, 0, 0]
	for caso: int in range(pontos.size()):
		cena.limpar_dardos()
		var dardo: Dardo = cena.lancar_caso(caso)
		if not _verificar(dardo != null, "Não foi possível iniciar o caso %d." % (caso + 1)):
			continue
		var obstaculo: Node3D = null
		if caso == 4:
			obstaculo = cena.alvo
		elif caso == 5:
			obstaculo = cena.get_node("Sala/ParedeFisica") as Node3D
		await _aguardar_resultado(dardo, pontos[caso], obstaculo)
		if pontos[caso] == 0:
			_verificar(not is_instance_valid(dardo), "Dardo sem pontos ficou na cena.")
			var piso: Node = cena.get_node("Sala/PisoFisico")
			_verificar(contatos.has(piso.get_instance_id()), "Dardo deveria cair no piso antes de expirar.")
			continue
		if not _verificar(is_instance_valid(dardo) and dardo.freeze and dardo.estado == Dardo.Estado.CRAVADO,
				"O caso %d deveria terminar com dardo cravado." % (caso + 1)):
			continue
		var ponto: Vector3 = cena.alvo.to_local(dardo.ponta.global_position)
		var distancia: float = Vector2(ponto.x, ponto.y).distance_to(CENA_TESTE_SCRIPT.DESTINOS[caso])
		maior_desvio = maxf(maior_desvio, distancia)
		_verificar(distancia <= 0.003 and absf(ponto.z) <= 0.003,
			"Ponta em %s, destino %s, desvio lateral %.3f mm." % [
				ponto, CENA_TESTE_SCRIPT.DESTINOS[caso], distancia * 1000.0])
	await _testar_sequencia(cena, 0, 1, pontos)
	await _testar_sequencia(cena, 1, 0, pontos)
	await _testar_sequencia(cena, 0, 0, pontos)
	await _testar_sequencia(cena, 2, 3, pontos)

	var fora: Dardo = CENA_DARDO.instantiate() as Dardo
	cena.dardos.add_child(fora)
	fora.limite_voo = 0.2
	if _verificar(fora.lancar(Vector3(0, 8, 2), Vector3(0, 8, 8), 0.15), "Falha ao testar expiração."):
		await _aguardar_resultado(fora, 0)
		_verificar(not is_instance_valid(fora), "Dardo expirado ficou na cena.")
		_verificar(contatos.is_empty(), "O caso de expiração deveria terminar sem contato.")

	if falhas == 0:
		print("Fase 1 OK. Maior desvio lateral da ponta: %.3f mm." % (maior_desvio * 1000.0))
	quit(1 if falhas else 0)

func _testar_pontuacao() -> void:
	_conferir_ponto(Vector2.ZERO, 50, true)
	_conferir_ponto(Vector2(0, 0.00635), 50, true)
	_conferir_ponto(Vector2(0, 0.0159), 25, false)
	_conferir_ponto(Vector2(0, 0.099), 20, false)
	_conferir_ponto(Vector2(0, 0.107), 60, false)
	_conferir_ponto(Vector2(0, 0.162), 20, false)
	_conferir_ponto(Vector2(0, 0.170), 40, true)
	_conferir_ponto(Vector2(0, 0.1701), 0, false)
	_conferir_ponto(Vector2(0, 0.05).rotated(deg_to_rad(-9)), 1, false)
	_conferir_ponto(Vector2(0, 0.05).rotated(deg_to_rad(9)), 20, false)
	for indice: int in range(PontuacaoAlvo.SETORES.size()):
		var angulo: float = -TAU * float(indice) / float(PontuacaoAlvo.SETORES.size())
		_conferir_ponto(Vector2(0, 0.05).rotated(angulo), PontuacaoAlvo.SETORES[indice], false)

func _testar_sequencia(cena: CENA_TESTE_SCRIPT, primeiro: int, segundo: int, pontos: Array[int]) -> void:
	cena.limpar_dardos()
	var inicial: Dardo = cena.lancar_caso(primeiro)
	if not _verificar(inicial != null, "Falha no primeiro lançamento da sequência."):
		return
	await _aguardar_resultado(inicial, pontos[primeiro])
	if not _verificar(is_instance_valid(inicial) and inicial.freeze, "Primeiro dardo deveria permanecer cravado."):
		return
	var posicao_cravada: Transform3D = inicial.global_transform
	var seguinte: Dardo = cena.lancar_caso(segundo)
	if _verificar(seguinte != null, "Falha no segundo lançamento da sequência."):
		await _aguardar_resultado(seguinte, pontos[segundo])
		_verificar(is_instance_valid(seguinte) and seguinte.freeze, "Segundo dardo deveria cravar.")
		_verificar(not contatos.has(inicial.get_instance_id()), "Houve contato entre os dardos.")
		_verificar(inicial.global_transform.is_equal_approx(posicao_cravada), "Primeiro dardo saiu da posição.")

func _conferir_ponto(ponto: Vector2, pontos: int, dobro: bool) -> void:
	var resultado: PontuacaoAlvo.Resultado = PontuacaoAlvo.classificar(ponto, 0.170)
	_verificar(resultado.pontos == pontos and resultado.vale_dobro == dobro,
		"Classificação inesperada em %s: esperado %d, obtido %d." % [ponto, pontos, resultado.pontos])

func _aguardar_resultado(dardo: Dardo, esperado: int, obstaculo: Node3D = null) -> void:
	resultados.clear()
	contatos.clear()
	dardo.resolvido.connect(_on_resolvido)
	dardo.body_entered.connect(_on_contato)
	var voltou: bool = false
	for quadro: int in range(240):
		if not resultados.is_empty():
			break
		await physics_frame
		if is_instance_valid(dardo) and dardo.linear_velocity.z > 0.05:
			voltou = true
	await physics_frame
	await physics_frame
	if _verificar(resultados.size() == 1, "Esperado um resultado, recebidos %d." % resultados.size()):
		_verificar(resultados[0].pontos == esperado,
			"Esperados %d pontos, recebidos %d." % [esperado, resultados[0].pontos])
	if is_instance_valid(dardo):
		dardo.resolvido.disconnect(_on_resolvido)
		dardo.body_entered.disconnect(_on_contato)
	if obstaculo != null:
		_verificar(contatos.has(obstaculo.get_instance_id()), "Sem contato físico com %s." % obstaculo.name)
		_verificar(voltou, "Dardo deveria quicar após o contato com %s." % obstaculo.name)

func _on_resolvido(resultado: PontuacaoAlvo.Resultado) -> void:
	resultados.append(resultado)

func _on_contato(corpo: Node) -> void:
	contatos.append(corpo.get_instance_id())

# --- ASSERCOES ---
func _verificar(condicao: bool, erro: String) -> bool:
	if not condicao:
		falhas += 1
		push_error(erro)
	return condicao
