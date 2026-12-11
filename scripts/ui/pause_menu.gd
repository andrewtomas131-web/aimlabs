extends CanvasLayer

@onready var panel = $Panel
@onready var panel_configuracion = $Panel/PanelConfiguracion
@onready var panel_principal = $Panel/VBoxContainer

const COLOR_ACENTO := Color("#47D8D7")
const COLOR_TEXTO := Color(0.93, 0.97, 0.97)
const COLOR_TENUE := Color(0.55, 0.68, 0.68)

const NOMBRES_MODOS := {
	"res://scenes/modes/main.tscn": "MODO NORMAL",
	"res://scenes/modes/modo_enemys.tscn": "MODO ENEMIGOS",
	"res://scenes/modes/modo_enemys_life.tscn": "MODO VIDA",
	"res://scenes/modes/modo_follow_enemy.tscn": "MODO SEGUIMIENTO",
}

var _fondo: ColorRect
var _resumen: Control
var _valores: Dictionary = {}


func _ready() -> void:
	_crear_fondo()
	_crear_resumen()
	panel.hide()
	panel_configuracion.hide()
	panel_configuracion.volver.connect(_on_configuracion_volver)

## Segundos al iniciar el modo en los que no se pausa sola
## (el navegador puede tardar en capturar el mouse).
const ESPERA_INICIAL := 0.5
## Tiempo minimo entre abrir y cerrar la pausa (evita que se abra y cierre en cadena).
const ENFRIAMIENTO_PAUSA := 0.25
var _tiempo_activo := 0.0
var _ultimo_cambio_ms := -100000


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel", false):
		get_viewport().set_input_as_handled()
		if Time.get_ticks_msec() - _ultimo_cambio_ms < ENFRIAMIENTO_PAUSA * 1000.0:
			return
		# En el navegador, Esc lo usa el propio navegador para soltar el mouse
		# y no deja volver a capturarlo con esa tecla. Ahi Esc solo pausa;
		# para continuar se usa P o el boton CONTINUAR.
		if get_tree().paused and OS.has_feature("web") and _es_escape(event):
			return
		toggle_pause()


func _process(delta: float) -> void:
	# Si el mouse se solto sin pasar por la pausa (Esc del navegador,
	# Alt+Tab, clic fuera de la ventana), se abre la pausa sola.
	if get_tree().paused:
		return
	_tiempo_activo += delta
	if _tiempo_activo > ESPERA_INICIAL and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		pause_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not get_tree().paused and _tiempo_activo > ESPERA_INICIAL:
		pause_game()


func _es_escape(event: InputEvent) -> bool:
	if not event is InputEventKey:
		return false
	var tecla := event as InputEventKey
	return tecla.physical_keycode == KEY_ESCAPE or tecla.keycode == KEY_ESCAPE

func toggle_pause() -> void:
	if get_tree().paused:
		resume_game()
	else:
		pause_game()

func pause_game() -> void:
	if get_tree().paused:
		return
	_ultimo_cambio_ms = Time.get_ticks_msec()
	_actualizar_resumen()
	_fondo.show()
	panel.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func resume_game() -> void:
	if not get_tree().paused:
		return
	_ultimo_cambio_ms = Time.get_ticks_msec()
	# Se reinicia la espera para darle tiempo al navegador de capturar el mouse
	# antes de que la pausa automatica vuelva a revisar.
	_tiempo_activo = 0.0
	_fondo.hide()
	panel.hide()
	_mostrar_menu_principal_pausa()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _mostrar_menu_principal_pausa() -> void:
	panel_configuracion.hide()
	panel_principal.show()
	_resumen.show()

func _on_continue_button_pressed() -> void:
	resume_game()

func _on_settings_button_pressed() -> void:
	panel_principal.hide()
	_resumen.hide()
	panel_configuracion.show()

func _on_configuracion_volver() -> void:
	panel_configuracion.hide()
	panel_principal.show()
	_resumen.show()

func _on_main_menu_button_pressed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# --- FONDO Y RESUMEN DE LA PARTIDA ---

func _crear_fondo() -> void:
	# Oscurece el juego detras del menu de pausa.
	_fondo = ColorRect.new()
	_fondo.color = Color(0, 0, 0, 0.6)
	_fondo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fondo)
	move_child(_fondo, 0)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.hide()


func _crear_resumen() -> void:
	_resumen = Control.new()
	_resumen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_resumen)
	panel.move_child(_resumen, 0)
	_resumen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Titulo y nombre del modo
	var titulo := _crear_label("PAUSA", 30, COLOR_ACENTO, HORIZONTAL_ALIGNMENT_CENTER)
	_resumen.add_child(titulo)
	titulo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	titulo.offset_top = 18
	titulo.offset_bottom = 58

	var modo := _crear_label(
		NOMBRES_MODOS.get(Estadisticas.modo_actual, ""), 13, COLOR_TENUE, HORIZONTAL_ALIGNMENT_CENTER
	)
	_resumen.add_child(modo)
	modo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	modo.offset_top = 58
	modo.offset_bottom = 78

	# Los botones pasan a la mitad derecha; el resumen va a la izquierda.
	panel_principal.offset_left += 150
	panel_principal.offset_right += 150

	var divisor := ColorRect.new()
	divisor.color = Color(COLOR_ACENTO, 0.35)
	divisor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divisor.position = Vector2(355, 105)
	divisor.size = Vector2(1, 160)
	_resumen.add_child(divisor)

	var tabla := GridContainer.new()
	tabla.columns = 2
	tabla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabla.add_theme_constant_override("h_separation", 24)
	tabla.add_theme_constant_override("v_separation", 8)
	tabla.position = Vector2(50, 105)
	tabla.custom_minimum_size = Vector2(270, 0)
	_resumen.add_child(tabla)

	for fila in [
		["puntos", "Puntos"],
		["precision", "Precisión"],
		["aciertos", "Aciertos / disparos"],
		["racha", "Mejor racha"],
		["record", "Récord del modo"],
	]:
		var nombre := _crear_label(fila[1], 15, COLOR_TENUE, HORIZONTAL_ALIGNMENT_LEFT)
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabla.add_child(nombre)
		var valor := _crear_label("-", 17, COLOR_TEXTO, HORIZONTAL_ALIGNMENT_RIGHT)
		tabla.add_child(valor)
		_valores[fila[0]] = valor


func _actualizar_resumen() -> void:
	_valores["puntos"].text = str(Estadisticas.puntuacion)
	_valores["precision"].text = (
		"%.1f%%" % Estadisticas.porcentaje_aciertos() if Estadisticas.disparos_totales > 0 else "-"
	)
	_valores["aciertos"].text = "%d / %d" % [Estadisticas.aciertos, Estadisticas.disparos_totales]
	_valores["racha"].text = "x%d" % Estadisticas.mejor_racha
	_valores["record"].text = str(Estadisticas.mejor_puntaje_de(Estadisticas.modo_actual))


func _crear_label(texto: String, tamano: int, color: Color, alineacion: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.text = texto
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alineacion
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	return label
