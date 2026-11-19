class_name TelaVitoria
extends Control

# --- CONSTANTES ---
const CENA_PARTIDA: String = "res://scenes/levels/partida.tscn"
const CENA_SELECAO_CORES: String = "res://scenes/ui/selecao_cores.tscn"
const CENA_MENU: String = "res://scenes/ui/menu_principal.tscn"

# --- TRANSPORTE ESTATICO ENTRE CENAS ---
static var resultado_pendente: Dictionary = {}

# --- REFERENCIAS A NODES ---
@onready var titulo_vencedor: Label = %TituloVencedor
@onready var saldo_final_um: Label = %SaldoFinalUm
@onready var saldo_final_dois: Label = %SaldoFinalDois
@onready var botao_jogar_novamente: Button = %BotaoJogarNovamente
@onready var botao_novo_jogo: Button = %BotaoNovoJogo
@onready var botao_menu: Button = %BotaoMenu
@onready var sons: SonsInterface = $SonsInterface

# --- ESTADO ---
var cores_partida: Array[Color] = [Color("#3b82f6"), Color("#ef4444")]
var double_out_partida: bool = true

# --- API ESTATICA ---
static func definir_resultado(vencedor: int, saldos: Array[int], cores: Array[Color], double_out: bool) -> void:
	resultado_pendente = {
		"vencedor": vencedor,
		"saldos": saldos.duplicate(),
		"cores": cores.duplicate(),
		"double_out": double_out
	}

# --- INICIALIZACAO ---
func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if resultado_pendente.is_empty():
		_carregar_dados_padrao_teste()
	else:
		_aplicar_resultado(resultado_pendente)
		resultado_pendente = {}
	AudioManager.tocar_musica_vitoria()
	botao_jogar_novamente.grab_focus()

# --- CALLBACKS ---
func _on_jogar_novamente_pressed() -> void:
	Partida.definir_configuracao(cores_partida, double_out_partida)
	_transicionar_para(CENA_PARTIDA)

func _on_novo_jogo_pressed() -> void:
	_transicionar_para(CENA_SELECAO_CORES)

func _on_menu_pressed() -> void:
	_transicionar_para(CENA_MENU)

# --- AUXILIARES / SCAFFOLDING F6 ---
func _aplicar_resultado(dados: Dictionary) -> void:
	var vencedor: int = dados.get("vencedor", 0) as int
	var saldos: Array = dados.get("saldos", [0, 84]) as Array
	var cores: Array = dados.get("cores", [Color("#3b82f6"), Color("#ef4444")]) as Array
	double_out_partida = dados.get("double_out", true) as bool
	if cores.size() >= 2:
		cores_partida = [cores[0] as Color, cores[1] as Color]

	titulo_vencedor.add_theme_color_override(&"font_color", cores_partida[clampi(vencedor, 0, 1)])
	titulo_vencedor.text = "Jogador %d Venceu!" % (vencedor + 1)
	var s1: int = saldos[0] as int if saldos.size() >= 1 else 0
	var s2: int = saldos[1] as int if saldos.size() >= 2 else 0
	saldo_final_um.text = str(s1)
	saldo_final_dois.text = str(s2)

func _carregar_dados_padrao_teste() -> void:
	_aplicar_resultado({
		"vencedor": 0,
		"saldos": [0, 72],
		"cores": [Color("#3b82f6"), Color("#ef4444")],
		"double_out": true
	})

# --- TROCA DE CENA ---
func _transicionar_para(caminho_cena: String) -> void:
	botao_jogar_novamente.disabled = true
	botao_novo_jogo.disabled = true
	botao_menu.disabled = true
	AudioManager.parar_todos()
	if sons != null:
		await sons.tocar_confirmacao()
	if is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file(caminho_cena)
