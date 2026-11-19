extends Node3D

# --- CONSTANTES ---
const CENA_DARDO: PackedScene = preload("res://scenes/entities/dardo_fisico.tscn")
const DESTINOS: Array[Vector2] = [
	Vector2.ZERO, Vector2(0, 0.011), Vector2(0, 0.103),
	Vector2(0, 0.166), Vector2(0, 0.195), Vector2(0.45, 0),
]
const TECLAS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6]
const ROTULOS: Array[String] = ["Bull interno", "Bull externo", "T20", "D20", "Moldura", "Parede"]

# --- PARAMETROS CONFIGURAVEIS ---
@export_range(0.1, 1.0, 0.01, "suffix:s") var tempo_voo: float = 0.36

# --- REFERENCIAS A NODES ---
@onready var alvo: Alvo = $Alvo
@onready var origem: Marker3D = $LinhaLancamento/Origem
@onready var dardos: Node3D = $Dardos
@onready var mensagem: Label = $Interface/Painel/Margens/Conteudo/Mensagem

# --- ESTADO ---
var lancamento_ativo: bool = false

# --- ENTRADA DE TESTE F6 ---
func _unhandled_key_input(evento: InputEvent) -> void:
	var tecla: InputEventKey = evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or lancamento_ativo:
		return
	if tecla.keycode == KEY_R:
		limpar_dardos()
		get_viewport().set_input_as_handled()
		return
	var caso: int = TECLAS.find(tecla.keycode)
	if caso >= 0:
		lancar_caso(caso)
		get_viewport().set_input_as_handled()

# --- API PUBLICA ---
func lancar_caso(caso: int) -> Dardo:
	if lancamento_ativo or caso < 0 or caso >= DESTINOS.size():
		return null
	var ponto: Vector2 = DESTINOS[caso]
	var destino: Vector3 = alvo.to_global(Vector3(ponto.x, ponto.y, 0))
	var dardo: Dardo = CENA_DARDO.instantiate() as Dardo
	dardos.add_child(dardo)
	if not dardo.lancar(origem.global_position, destino, tempo_voo):
		dardo.queue_free()
		mensagem.text = "Configuração de voo inválida."
		push_error("Não foi possível iniciar o lançamento da cena de teste.")
		return null
	lancamento_ativo = true
	dardo.resolvido.connect(_on_dardo_resolvido.bind(ROTULOS[caso]), CONNECT_ONE_SHOT)
	mensagem.text = "%s · em voo" % ROTULOS[caso]
	return dardo

func limpar_dardos() -> void:
	if lancamento_ativo:
		return
	for dardo: Node in dardos.get_children():
		dardos.remove_child(dardo)
		dardo.queue_free()
	mensagem.text = "Aguardando lançamento."

# --- RESULTADO DO TESTE ---
func _on_dardo_resolvido(resultado: PontuacaoAlvo.Resultado, rotulo: String) -> void:
	lancamento_ativo = false
	mensagem.text = "%s · %d pontos" % [rotulo, resultado.pontos]
