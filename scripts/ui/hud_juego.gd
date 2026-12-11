extends Control
## HUD de la partida: puntos, precision, racha, hitmarker y popups de puntos.
## Se construye por codigo para que sea igual en todos los jugadores
## (pistola, AK-47 y minigun) y se mantenga en un solo lugar.

const COLOR_ACENTO := Color("#47D8D7")
const COLOR_FONDO := Color(0.027, 0.07, 0.078, 0.85)
const COLOR_TEXTO := Color(0.93, 0.97, 0.97)
const COLOR_TENUE := Color(0.55, 0.68, 0.68)
const COLOR_BUENO := Color("#5BE38C")
const COLOR_MEDIO := Color("#F2C14E")
const COLOR_MALO := Color("#F2545B")

## A partir de esta racha el contador se resalta.
const RACHA_DESTACADA := 5
## Tiempo minimo entre popups de "+puntos" (agrupa los impactos rapidos de la minigun).
const INTERVALO_POPUP := 0.15


## Marca en X que aparece en el centro al acertar.
class Hitmarker extends Control:
	var color_trazo := Color.WHITE
	var hueco := 5.0
	var largo := 7.0
	var grosor := 2.0

	func _draw() -> void:
		var centro := size / 2.0
		for dir in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var d: Vector2 = dir.normalized()
			draw_line(centro + d * hueco, centro + d * (hueco + largo), color_trazo, grosor, true)


var _valor_puntos: Label
var _valor_precision: Label
var _valor_racha: Label
var _label_record: Label
var _aviso_record: Label
var _hitmarker: Hitmarker

var _record_inicial := 0
var _record_superado := false
var _ultima_racha := 0
var _puntos_pendientes := 0
var _enfriamiento_popup := 0.0

var _tween_hit: Tween
var _tween_puntos: Tween
var _tween_racha: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_record_inicial = Estadisticas.mejor_puntaje_de(Estadisticas.modo_actual)

	_construir_barra_superior()
	_construir_hitmarker()
	_construir_aviso_record()

	Estadisticas.stats_changed.connect(_actualizar)
	Estadisticas.acierto_registrado.connect(_on_acierto)
	Estadisticas.fallo_registrado.connect(_on_fallo)
	_actualizar()


func _process(delta: float) -> void:
	_enfriamiento_popup -= delta
	if _puntos_pendientes > 0 and _enfriamiento_popup <= 0.0:
		_mostrar_popup(_puntos_pendientes)
		_puntos_pendientes = 0
		_enfriamiento_popup = INTERVALO_POPUP


# --- CONSTRUCCION ---

func _construir_barra_superior() -> void:
	var barra := HBoxContainer.new()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 8)
	add_child(barra)
	barra.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	barra.grow_horizontal = Control.GROW_DIRECTION_BOTH
	barra.offset_top = 6

	var caja_precision := _crear_tarjeta(barra, "PRECISIÓN", 100)
	_valor_precision = _crear_label("-", 17, COLOR_TEXTO)
	caja_precision.add_child(_valor_precision)

	var caja_puntos := _crear_tarjeta(barra, "PUNTOS", 140)
	_valor_puntos = _crear_label("0", 22, COLOR_TEXTO)
	caja_puntos.add_child(_valor_puntos)
	_label_record = _crear_label("", 9, COLOR_TENUE)
	caja_puntos.add_child(_label_record)

	var caja_racha := _crear_tarjeta(barra, "RACHA", 100)
	_valor_racha = _crear_label("x0", 17, COLOR_TEXTO)
	caja_racha.add_child(_valor_racha)


func _construir_hitmarker() -> void:
	_hitmarker = Hitmarker.new()
	_hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hitmarker)
	_hitmarker.set_anchors_preset(Control.PRESET_CENTER)
	_hitmarker.offset_left = -20
	_hitmarker.offset_top = -20
	_hitmarker.offset_right = 20
	_hitmarker.offset_bottom = 20
	_hitmarker.pivot_offset = Vector2(20, 20)
	_hitmarker.modulate.a = 0.0


func _construir_aviso_record() -> void:
	_aviso_record = _crear_label("¡NUEVO RÉCORD!", 22, COLOR_ACENTO)
	_aviso_record.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_aviso_record.add_theme_constant_override("outline_size", 6)
	add_child(_aviso_record)
	_aviso_record.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso_record.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso_record.offset_top = 76
	_aviso_record.visible = false


func _crear_tarjeta(padre: Control, titulo: String, ancho_min: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(ancho_min, 0)

	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_FONDO
	estilo.border_color = COLOR_ACENTO
	estilo.border_width_bottom = 2
	estilo.set_corner_radius_all(4)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 2
	estilo.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", estilo)
	padre.add_child(panel)

	var caja := VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", -2)
	panel.add_child(caja)
	caja.add_child(_crear_label(titulo, 10, COLOR_TENUE))
	return caja


func _crear_label(texto: String, tamano: int, color: Color) -> Label:
	var label := Label.new()
	label.text = texto
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	return label


# --- ACTUALIZACION ---

func _actualizar() -> void:
	var puntos: int = Estadisticas.puntuacion
	_valor_puntos.text = _formatear(puntos)

	if Estadisticas.disparos_totales == 0:
		_valor_precision.text = "-"
		_valor_precision.add_theme_color_override("font_color", COLOR_TEXTO)
	else:
		var precision: float = Estadisticas.porcentaje_aciertos()
		_valor_precision.text = "%.1f%%" % precision
		_valor_precision.add_theme_color_override("font_color", _color_precision(precision))

	_valor_racha.text = "x%d" % Estadisticas.racha
	_valor_racha.add_theme_color_override(
		"font_color", COLOR_ACENTO if Estadisticas.racha >= RACHA_DESTACADA else COLOR_TEXTO
	)
	_ultima_racha = Estadisticas.racha

	if puntos > _record_inicial and _record_inicial > 0:
		_label_record.text = "RÉCORD  %s" % _formatear(puntos)
		_label_record.add_theme_color_override("font_color", COLOR_ACENTO)
		if not _record_superado:
			_record_superado = true
			_mostrar_aviso_record()
	else:
		_label_record.text = "RÉCORD  %s" % _formatear(_record_inicial)


func _on_acierto(puntos: int) -> void:
	_flash_hitmarker(COLOR_ACENTO if puntos > 0 else Color.WHITE)
	if puntos > 0:
		_puntos_pendientes += puntos
		_punch(_valor_puntos)


func _on_fallo() -> void:
	# Si se pierde una racha buena, el contador parpadea en rojo.
	if _ultima_racha >= RACHA_DESTACADA:
		if _tween_racha:
			_tween_racha.kill()
		_valor_racha.modulate = COLOR_MALO
		_tween_racha = create_tween()
		_tween_racha.tween_property(_valor_racha, "modulate", Color.WHITE, 0.4)


# --- EFECTOS ---

func _flash_hitmarker(color: Color) -> void:
	if _tween_hit:
		_tween_hit.kill()
	_hitmarker.color_trazo = color
	_hitmarker.queue_redraw()
	_hitmarker.modulate.a = 1.0
	_hitmarker.scale = Vector2.ONE * 1.3
	_tween_hit = create_tween().set_parallel(true)
	_tween_hit.tween_property(_hitmarker, "scale", Vector2.ONE, 0.12)
	_tween_hit.tween_property(_hitmarker, "modulate:a", 0.0, 0.2).set_delay(0.06)


func _punch(label: Label) -> void:
	if _tween_puntos:
		_tween_puntos.kill()
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * 1.18
	_tween_puntos = create_tween()
	_tween_puntos.tween_property(label, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _mostrar_popup(puntos: int) -> void:
	var label := _crear_label("+%d" % puntos, 18, COLOR_ACENTO)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)
	label.position = size / 2.0 + Vector2(18 + randf_range(-4, 4), -36)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 36, 0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.15)
	tween.chain().tween_callback(label.queue_free)


func _mostrar_aviso_record() -> void:
	_aviso_record.visible = true
	_aviso_record.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_aviso_record, "modulate:a", 1.0, 0.2)
	tween.tween_interval(1.6)
	tween.tween_property(_aviso_record, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_aviso_record.hide)


# --- UTILIDADES ---

func _color_precision(precision: float) -> Color:
	if precision >= 80.0:
		return COLOR_BUENO
	if precision >= 50.0:
		return COLOR_MEDIO
	return COLOR_MALO


## 12345 -> "12.345"
func _formatear(numero: int) -> String:
	var texto := str(absi(numero))
	var resultado := ""
	while texto.length() > 3:
		resultado = "." + texto.substr(texto.length() - 3) + resultado
		texto = texto.substr(0, texto.length() - 3)
	return ("-" if numero < 0 else "") + texto + resultado
