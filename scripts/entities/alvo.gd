class_name Alvo
extends StaticBody3D

# --- PARAMETROS CONFIGURAVEIS ---
# Deve acompanhar a escala do desenho da face.
@export_range(0.01, 1.0, 0.001, "suffix:m") var raio_duplo: float = 0.170
@export_range(0.0001, 0.01, 0.0001, "suffix:m") var tolerancia_face: float = 0.002

# --- API PUBLICA ---
func classificar_contato(ponto_global: Vector3, direcao: Vector3) -> PontuacaoAlvo.Resultado:
	var ponto_local: Vector3 = to_local(ponto_global)
	var normal_face: Vector3 = global_basis.z.normalized()
	if absf(ponto_local.z) > tolerancia_face or direcao.dot(normal_face) >= 0.0:
		return PontuacaoAlvo.Resultado.new(0, 0)
	return PontuacaoAlvo.classificar(Vector2(ponto_local.x, ponto_local.y), raio_duplo)
