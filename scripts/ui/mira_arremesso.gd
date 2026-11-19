class_name MiraArremesso
extends Control

# --- CONSTANTES ---
const COR_FOCO: Color = Color(1.0, 0.85, 0.52, 0.85)

# --- PARAMETROS CONFIGURAVEIS ---
@export_range(0.01, 3.0, 0.01) var sensibilidade: float = 0.65
@export_range(0.0, 30.0, 0.5, "suffix:px") var amplitude: float = 8.0
@export_range(0.1, 5.0, 0.05, "suffix:Hz") var frequencia: float = 1.15
@export_range(0.1, 10.0, 0.05, "suffix:s") var duracao_foco: float = 1.0
@export_range(0.0, 1.0, 0.01) var amplitude_com_foco: float = 0.40
@export_range(3.0, 24.0, 0.5, "suffix:px") var raio_reticula: float = 9.0
@export_range(0.30, 1.0, 0.01) var tamanho_com_foco: float = 0.70
@export_range(0.01, 1.0, 0.01, "suffix:s") var transicao_foco: float = 0.12

# --- ESTADO ---
var intencao: Vector2 = Vector2.ZERO
var ponto_exibido: Vector2 = Vector2.ZERO
var fase: float = 0.0
var reserva: float = 0.0
var efeito_foco: float = 0.0
var foco_ativo: bool = false

# --- DESENHO DA RETICULA ---
func _draw() -> void:
	var raio: float = raio_reticula * lerpf(1.0, tamanho_com_foco, efeito_foco)
	var cor: Color = Color.WHITE.lerp(COR_FOCO, efeito_foco)
	var largura_contorno: float = lerpf(4.0, 2.6, efeito_foco)
	var largura_anel: float = lerpf(1.8, 1.2, efeito_foco)
	var raio_ponto: float = lerpf(1.4, 0.9, efeito_foco)
	draw_arc(ponto_exibido, raio, 0.0, TAU, 32, Color("#171419"), largura_contorno, true)
	draw_arc(ponto_exibido, raio, 0.0, TAU, 32, cor, largura_anel, true)
	draw_circle(ponto_exibido, raio_ponto, cor, true, -1.0, true)

# --- API PUBLICA ---
func centralizar() -> void:
	intencao = Vector2.ZERO
	ponto_exibido = size * 0.5
	queue_redraw()

func restaurar_turno() -> void:
	reserva = duracao_foco
	fase = 0.0
	efeito_foco = 0.0
	foco_ativo = false
	centralizar()

func mover(deslocamento: Vector2) -> void:
	# A zona é relativa à altura da tela, como o FOV vertical da câmera.
	var altura: float = maxf(size.y, 1.0)
	intencao += deslocamento * sensibilidade / altura
	var limite: Vector2 = Vector2(minf(0.37, size.x * 0.44 / altura), 0.32)
	intencao = intencao.clamp(-limite, limite)

# --- ATUALIZACAO DO FOCO E DA RETICULA ---
func atualizar(delta: float, mirando: bool, pediu_foco: bool) -> void:
	visible = mirando
	foco_ativo = mirando and pediu_foco and reserva > 0.0
	if foco_ativo:
		reserva = maxf(0.0, reserva - delta)
		foco_ativo = reserva > 0.0
	if not mirando:
		efeito_foco = 0.0
		return

	efeito_foco = move_toward(efeito_foco, 1.0 if foco_ativo else 0.0, delta / transicao_foco)
	fase = fposmod(fase + delta * frequencia * TAU, 5.0 * TAU)
	var oscilacao: Vector2 = Vector2(sin(fase), sin(fase * 1.4))
	var variacao: float = amplitude * lerpf(1.0, amplitude_com_foco, efeito_foco)
	var margem: Vector2 = Vector2.ONE * (raio_reticula + 4.0)
	ponto_exibido = (size * 0.5 + intencao * size.y + oscilacao * variacao).clamp(
		margem, (size - margem).max(margem))
	queue_redraw()

func ponto_no_viewport() -> Vector2:
	return get_global_transform_with_canvas() * ponto_exibido
