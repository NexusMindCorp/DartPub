class_name Dardo
extends RigidBody3D

# --- ENUMS DE ESTADO ---
enum Estado { PRONTO, EM_VOO, ENCERRANDO, CRAVADO, ERRO }

# --- SINAIS ---
signal resolvido(resultado: PontuacaoAlvo.Resultado)
signal quicou(posicao: Vector3, na_parede: bool)

# --- PARAMETROS CONFIGURAVEIS ---
@export_range(0.1, 10.0, 0.05, "suffix:s") var limite_voo: float = 3.0
@export_range(0.0, 0.01, 0.0005, "suffix:m") var profundidade_cravada: float = 0.002

# --- REFERENCIAS A NODES ---
@onready var ponta: Marker3D = $Modelo/Ponta
@onready var colisor_ponta: CollisionShape3D = $ColisorPonta
@onready var tempo_limite: Timer = $TempoLimite
@onready var haste: MeshInstance3D = $Modelo/Visual/Haste
@onready var aleta_horizontal: MeshInstance3D = $Modelo/Visual/AletaHorizontal
@onready var aleta_vertical: MeshInstance3D = $Modelo/Visual/AletaVertical

# --- ESTADO ---
var estado: Estado = Estado.PRONTO
var velocidade_anterior: Vector3 = Vector3.ZERO
var ponto_impacto: Vector3 = Vector3.ZERO
var cravou_no_alvo: bool = false
var ja_quicou: bool = false

# --- INICIALIZACAO E LOOP DE FISICA ---
func _integrate_forces(fisica: PhysicsDirectBodyState3D) -> void:
	if estado != Estado.EM_VOO:
		return

	var tocou_piso: bool = false
	var tocou_parede: bool = false
	var teve_contato: bool = false
	for indice: int in range(fisica.get_contact_count()):
		var outro: Node = fisica.get_contact_collider_object(indice) as Node
		if outro == null:
			continue
		teve_contato = true
		if outro.is_in_group(&"piso_dardos"):
			tocou_piso = true
		tocou_parede = tocou_parede or outro.is_in_group(&"parede_dardos")
		var forma: int = fisica.get_contact_local_shape(indice)
		if outro is Alvo and shape_owner_get_owner(shape_find_owner(forma)) == colisor_ponta:
			var alvo: Alvo = outro as Alvo
			var contato: Vector3 = fisica.get_contact_collider_position(indice)
			var direcao: Vector3 = velocidade_anterior.normalized()
			var resultado: PontuacaoAlvo.Resultado = alvo.classificar_contato(contato, direcao)
			if resultado.pontos > 0:
				var ponto_local: Vector3 = alvo.to_local(contato)
				ponto_local.z = 0.0
				estado = Estado.ENCERRANDO
				_cravar.call_deferred(alvo.to_global(ponto_local), direcao, resultado)
				return

	if teve_contato and not ja_quicou:
		ja_quicou = true
		_notificar_quique.call_deferred(tocou_parede)

	if tocou_piso:
		estado = Estado.ENCERRANDO
		_encerrar_erro.call_deferred()
		return
	velocidade_anterior = fisica.linear_velocity

# --- API PUBLICA ---
## Origem e destino descrevem a trajetória da ponta em coordenadas globais.
func lancar(origem: Vector3, destino: Vector3, duracao: float) -> bool:
	if estado != Estado.PRONTO or not is_node_ready():
		return false
	if not is_finite(duracao) or duracao <= 0.0 or duracao >= limite_voo:
		return false

	var gravidade: Vector3 = ProjectSettings.get_setting("physics/3d/default_gravity_vector") as Vector3
	var intensidade: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	gravidade *= intensidade * gravity_scale
	# O Jolt atualiza a velocidade antes de avançar a posição em cada passo.
	var passo: float = Engine.time_scale / float(Engine.physics_ticks_per_second)
	var deslocamento_gravidade: Vector3 = 0.5 * gravidade * duracao * (duracao + passo)
	var velocidade: Vector3 = (destino - origem - deslocamento_gravidade) / duracao
	if not velocidade.is_finite() or velocidade.is_zero_approx():
		return false

	_posicionar_ponta(origem, velocidade.normalized())
	velocidade_anterior = velocidade
	ponto_impacto = destino
	cravou_no_alvo = false
	ja_quicou = false
	estado = Estado.EM_VOO
	freeze = false
	linear_velocity = velocidade
	tempo_limite.start(limite_voo)
	return true

# --- VISUAL DO DARDO ---
func definir_cor(cor: Color) -> void:
	if not is_node_ready() or haste == null:
		return
	var base: Material = haste.get_active_material(0)
	var material: StandardMaterial3D = (base.duplicate() as StandardMaterial3D) if base is StandardMaterial3D else StandardMaterial3D.new()
	material.albedo_color = cor
	haste.material_override = material
	if aleta_horizontal != null:
		aleta_horizontal.material_override = material
	if aleta_vertical != null:
		aleta_vertical.material_override = material

# --- AUXILIARES ---
func _posicionar_ponta(posicao: Vector3, direcao: Vector3) -> void:
	var acima: Vector3 = Vector3.UP
	if absf(direcao.dot(acima)) > 0.99:
		acima = Vector3.RIGHT
	var orientacao: Basis = Basis.looking_at(direcao, acima)
	global_transform = Transform3D(orientacao, posicao - orientacao * ponta.position)

# --- RESOLUCAO DO CONTATO ---
func _cravar(contato: Vector3, direcao: Vector3, resultado: PontuacaoAlvo.Resultado) -> void:
	freeze = true
	linear_velocity = Vector3.ZERO
	ponto_impacto = contato
	cravou_no_alvo = true
	_posicionar_ponta(contato + direcao * profundidade_cravada, direcao)
	tempo_limite.stop()
	estado = Estado.CRAVADO
	resolvido.emit(resultado)

func _encerrar_erro() -> void:
	tempo_limite.stop()
	cravou_no_alvo = false
	estado = Estado.ERRO
	queue_free()
	resolvido.emit(PontuacaoAlvo.Resultado.new(0, 0))

func _notificar_quique(na_parede: bool) -> void:
	if estado == Estado.EM_VOO:
		quicou.emit(global_position, na_parede)

func _on_tempo_limite_timeout() -> void:
	if estado == Estado.EM_VOO:
		_encerrar_erro()
