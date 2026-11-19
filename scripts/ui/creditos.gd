class_name Creditos
extends Control

# --- CONSTANTES ---
const CENA_MENU_PADRAO: String = "res://scenes/ui/menu_principal.tscn"

# --- TRANSPORTE ESTATICO ENTRE CENAS ---
static var cena_retorno_pendente: String = ""

# --- REFERENCIAS A NODES ---
@onready var botao_voltar: Button = %BotaoVoltar
@onready var sons: SonsInterface = $SonsInterface

# --- ESTADO ---
var caminho_retorno: String = CENA_MENU_PADRAO

# --- API ESTATICA ---
static func definir_retorno(caminho: String) -> void:
	cena_retorno_pendente = caminho

# --- INICIALIZACAO ---
func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if cena_retorno_pendente.is_empty():
		_carregar_dados_padrao_teste()
	else:
		caminho_retorno = cena_retorno_pendente
		cena_retorno_pendente = ""
	botao_voltar.grab_focus()

# --- CALLBACKS ---
func _on_voltar_pressed() -> void:
	_transicionar_para(caminho_retorno)

# --- AUXILIARES / SCAFFOLDING F6 ---
func _carregar_dados_padrao_teste() -> void:
	caminho_retorno = CENA_MENU_PADRAO

# --- TROCA DE CENA ---
func _transicionar_para(caminho_cena: String) -> void:
	botao_voltar.disabled = true
	if sons != null:
		await sons.tocar_confirmacao()
	if is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file(caminho_cena)
