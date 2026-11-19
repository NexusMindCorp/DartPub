class_name Checkout301
extends RefCounted

# --- CONSTANTES ---
const SETORES_PREFERIDOS: Array[int] = [20, 19, 18, 17, 16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1]
const DOBROS_PREFERIDOS: Array[int] = [20, 16, 18, 12, 10, 8, 14, 6, 4, 2, 19, 17, 15, 13, 11, 9, 7, 5, 3, 1]

# --- API PUBLICA ---
static func sugerir(saldo: int, dardos_restantes: int, double_out: bool) -> String:
	if dardos_restantes <= 0 or saldo <= 0:
		return ""
	if double_out and (saldo == 1 or saldo > 170):
		return ""
	if not double_out and saldo > 180:
		return ""

	var finais: Array[Dictionary] = _alvos_finais(double_out)
	var mapa_final: Dictionary = {}
	for alvo: Dictionary in finais:
		var pontos: int = alvo["pontos"] as int
		if not mapa_final.has(pontos):
			mapa_final[pontos] = alvo["nome"]

	if mapa_final.has(saldo):
		return mapa_final[saldo] as String

	if dardos_restantes == 1:
		return ""

	var todos: Array[Dictionary] = _todos_alvos(false)
	var simples_primeiro: Array[Dictionary] = _todos_alvos(true)
	var base_dois: Array[Dictionary] = simples_primeiro if saldo <= 60 else todos
	for primeiro: Dictionary in base_dois:
		var restante: int = saldo - (primeiro["pontos"] as int)
		if restante > 0 and mapa_final.has(restante):
			return "%s · %s" % [primeiro["nome"] as String, mapa_final[restante] as String]

	if dardos_restantes == 2:
		return ""

	for primeiro: Dictionary in todos:
		var apos_primeiro: int = saldo - (primeiro["pontos"] as int)
		if apos_primeiro <= 0:
			continue
		var base_segundo: Array[Dictionary] = simples_primeiro if apos_primeiro <= 60 else todos
		for segundo: Dictionary in base_segundo:
			var restante: int = apos_primeiro - (segundo["pontos"] as int)
			if restante > 0 and mapa_final.has(restante):
				return "%s · %s · %s" % [
					primeiro["nome"] as String,
					segundo["nome"] as String,
					mapa_final[restante] as String
				]

	return ""

# --- ROTULOS DE PONTUACAO ---
static func formatar_alvo(setor: int, multiplicador: int) -> String:
	if setor <= 0 or multiplicador <= 0:
		return "Sem pontos"
	match multiplicador:
		3:
			return "T%d" % setor
		2:
			return "D%d" % setor
		_:
			return "S%d" % setor

# --- AUXILIARES ---
static func _alvos_finais(double_out: bool) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if double_out:
		lista.append({"nome": "D25", "pontos": 50})
		for setor: int in DOBROS_PREFERIDOS:
			lista.append({"nome": "D%d" % setor, "pontos": setor * 2})
		return lista
	return _todos_alvos(true)

static func _todos_alvos(preferir_simples: bool) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if preferir_simples:
		lista.append({"nome": "S25", "pontos": 25})
		for setor: int in SETORES_PREFERIDOS:
			lista.append({"nome": "S%d" % setor, "pontos": setor})
		lista.append({"nome": "D25", "pontos": 50})
		for setor: int in SETORES_PREFERIDOS:
			lista.append({"nome": "T%d" % setor, "pontos": setor * 3})
		for setor: int in SETORES_PREFERIDOS:
			lista.append({"nome": "D%d" % setor, "pontos": setor * 2})
		return lista

	for setor: int in SETORES_PREFERIDOS:
		lista.append({"nome": "T%d" % setor, "pontos": setor * 3})
	lista.append({"nome": "D25", "pontos": 50})
	lista.append({"nome": "S25", "pontos": 25})
	for setor: int in SETORES_PREFERIDOS:
		lista.append({"nome": "S%d" % setor, "pontos": setor})
	for setor: int in SETORES_PREFERIDOS:
		lista.append({"nome": "D%d" % setor, "pontos": setor * 2})
	return lista
