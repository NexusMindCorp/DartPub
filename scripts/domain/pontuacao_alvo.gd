class_name PontuacaoAlvo
extends RefCounted

# --- RESULTADO DA PONTUACAO ---
class Resultado:
	extends RefCounted

	var setor: int
	var multiplicador: int
	var pontos: int
	var vale_dobro: bool

	func _init(numero: int, fator: int) -> void:
		setor = numero
		multiplicador = fator
		pontos = numero * fator
		vale_dobro = fator == 2

# --- CONSTANTES ---
const SETORES: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
const TOLERANCIA_RELATIVA_RAIO_QUADRADO: float = 0.0000002
const TOLERANCIA_SETOR: float = 0.0000001

# --- API PUBLICA ---
static func classificar(ponto: Vector2, raio_duplo: float) -> Resultado:
	# A arte usa 170 mm como raio externo do duplo. Escalar os demais anéis com ele.
	var escala: float = raio_duplo / 0.170
	var raio_quadrado: float = ponto.length_squared()
	if not ponto.is_finite() or not is_finite(escala) or escala <= 0.0 or not _dentro(raio_quadrado, raio_duplo):
		return Resultado.new(0, 0)
	if _dentro(raio_quadrado, 0.00635 * escala):
		return Resultado.new(25, 2)
	if _dentro(raio_quadrado, 0.0159 * escala):
		return Resultado.new(25, 1)

	var largura: float = TAU / float(SETORES.size())
	var angulo: float = atan2(ponto.x, ponto.y)
	var indice: int = posmod(floori(angulo / largura + 0.5 + TOLERANCIA_SETOR), SETORES.size())
	var setor: int = SETORES[indice]
	if not _dentro(raio_quadrado, 0.162 * escala):
		return Resultado.new(setor, 2)
	if not _dentro(raio_quadrado, 0.099 * escala) and _dentro(raio_quadrado, 0.107 * escala):
		return Resultado.new(setor, 3)
	return Resultado.new(setor, 1)

# --- AUXILIARES GEOMETRICOS ---
static func _dentro(raio_quadrado: float, limite: float) -> bool:
	return raio_quadrado <= limite * limite * (1.0 + TOLERANCIA_RELATIVA_RAIO_QUADRADO)
