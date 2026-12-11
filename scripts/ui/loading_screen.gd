extends Control

@export var imagenes: Array[Texture2D] = []
## Escenas cuyas particulas se precalientan antes de entrar al juego.
@export var escenas_con_particulas: Array[PackedScene] = [
	preload("res://scenes/enemys/enemy.tscn"),
]
## Frames que se dejan dibujar las particulas para asegurar la compilacion.
@export var frames_precarga: int = 6

@onready var imagen_fondo: TextureRect = $ImagenFondo
@onready var timer_imagenes: Timer = $TimerImagenes
@onready var barra: ProgressBar = $BarraCarga
@onready var label_porcentaje: Label = $LabelPorcentaje
@onready var label_tip: Label = $LabelTip

var indice_imagen := 0

var tips := [
	"Consejo: manten el crosshair a la altura de los ojos de tu objetivo.",
	"Consejo: la precision importa mas que la velocidad de disparo.",
	"Consejo: practica en Modo Normal antes de ir a Modo Enemigos.",
	"Consejo: ajusta tu sensibilidad en Configuracion para un mejor control del arma.",
	"Consejo: mira 'MEJOR PUNTAJE' en el menu para ver tu record.",
]


func _ready() -> void:
	label_tip.text = tips[randi() % tips.size()]
	ResourceLoader.load_threaded_request(GameSettings.escena_a_cargar)

	if imagenes.size() > 0:
		indice_imagen = randi() % imagenes.size()
		imagen_fondo.texture = imagenes[indice_imagen]
	timer_imagenes.timeout.connect(_rotar_imagen)


func _rotar_imagen() -> void:
	if imagenes.size() <= 1:
		return

	var nuevo_indice := randi() % imagenes.size()
	while nuevo_indice == indice_imagen:
		nuevo_indice = randi() % imagenes.size()

	indice_imagen = nuevo_indice
	imagen_fondo.texture = imagenes[indice_imagen]

func _process(_delta: float) -> void:
	var progreso_carga := []
	var estado := ResourceLoader.load_threaded_get_status(
		GameSettings.escena_a_cargar, progreso_carga
	)

	match estado:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if progreso_carga.size() > 0:
				var porcentaje: float = progreso_carga[0] * 100.0
				barra.value = porcentaje
				label_porcentaje.text = "%d%%" % int(porcentaje)

		ResourceLoader.THREAD_LOAD_LOADED:
			set_process(false)
			barra.value = 100
			label_porcentaje.text = "100%"
			var escena: PackedScene = ResourceLoader.load_threaded_get(
				GameSettings.escena_a_cargar
			)
			_entrar_con_precarga(escena)

		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			set_process(false)
			label_tip.text = "Ocurrio un error al cargar. Volviendo al menu..."
			await get_tree().create_timer(2.0).timeout
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# --- PRECARGA DE PARTICULAS ---
# En Web (WebGL / GL Compatibility) los shaders de las particulas se compilan
# la primera vez que se dibujan, y eso congela el juego cuando explota la
# primera bola. Para evitarlo, se monta la escena del juego DEBAJO de esta
# pantalla de carga, se emiten las particulas una vez frente a la camara
# (tapadas por la pantalla de carga) y cuando ya se compilaron se quita.


func _entrar_con_precarga(escena: PackedScene) -> void:
	label_tip.text = "Preparando efectos..."

	# 1. Subir la pantalla de carga a una capa alta para que tape el juego y su HUD.
	var capa := CanvasLayer.new()
	capa.layer = 128
	get_tree().root.add_child(capa)
	reparent(capa)

	# 2. Montar la escena del juego por debajo y volverla la escena actual.
	var juego := escena.instantiate()
	get_tree().root.add_child(juego)
	get_tree().current_scene = juego

	# Esperar un frame para que la camara del jugador quede activa.
	await get_tree().process_frame

	# 3. Emitir copias de las particulas frente a la camara.
	var contenedor := Node3D.new()
	contenedor.name = "PrecargaParticulas"
	contenedor.process_mode = Node.PROCESS_MODE_ALWAYS
	juego.add_child(contenedor)

	var camara := get_viewport().get_camera_3d()
	if camara:
		contenedor.global_transform = camara.global_transform.translated_local(Vector3(0, 0, -3))

	for escena_particulas in escenas_con_particulas:
		if escena_particulas == null:
			continue
		# Se instancia sin agregarla al arbol para que no corra su _ready
		# (los enemigos se registrarian como objetivos en el grupo "target").
		var instancia := escena_particulas.instantiate()
		for nodo in _buscar_particulas(instancia):
			var copia := nodo.duplicate() as Node3D
			contenedor.add_child(copia)
			copia.position = Vector3.ZERO
			if copia is GPUParticles3D:
				var gpu := copia as GPUParticles3D
				gpu.one_shot = false
				gpu.emitting = true
				gpu.restart()
			elif copia is CPUParticles3D:
				var cpu := copia as CPUParticles3D
				cpu.emitting = true
				cpu.restart()
		instancia.free()

	# 4. Dejar que se dibujen unos frames (aqui ocurre la compilacion).
	for _i in frames_precarga:
		await RenderingServer.frame_post_draw

	# 5. Limpiar y quitar la pantalla de carga.
	contenedor.queue_free()
	capa.queue_free()


func _buscar_particulas(nodo: Node) -> Array[Node]:
	var resultado: Array[Node] = []
	if nodo is GPUParticles3D or nodo is CPUParticles3D:
		resultado.append(nodo)
	for hijo in nodo.get_children():
		resultado.append_array(_buscar_particulas(hijo))
	return resultado
