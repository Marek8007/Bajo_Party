extends RefCounted

const COLORES = ["#ffca73","#7eebcb","#c7a6ff","#ff9886"]
const PAPEL = Color("fff3dc")
const ORO = Color("ffcb78")
const TINTA = Color("211931")
const SUAVE = Color("cabedc")

static func fondo(color: Color, radio = 14, margen = 12) -> StyleBoxFlat:
	var estilo = StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(radio)
	estilo.set_content_margin_all(margen)
	return estilo

static func caja(padre, distancia = 10, horizontal = false):
	var fila = HBoxContainer.new() if horizontal else VBoxContainer.new()
	fila.add_theme_constant_override("separation",distancia)
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(fila)
	return fila

static func texto(padre, valor, tam = 18, color = PAPEL, ajustar = true):
	var etiqueta = Label.new()
	etiqueta.text = valor
	etiqueta.add_theme_font_size_override("font_size",tam)
	etiqueta.add_theme_color_override("font_color",color)
	if ajustar:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(etiqueta)
	return etiqueta

static func boton(padre, valor, accion: Callable, destacar = false):
	var b = Button.new()
	b.text = valor
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size",17)
	b.add_theme_stylebox_override("normal",fondo(ORO if destacar else Color("423457"),12,9))
	b.add_theme_stylebox_override("hover",fondo(PAPEL if destacar else Color("5b4875"),12,9))
	b.add_theme_stylebox_override("pressed",fondo(Color("a96e66"),12,9))
	for estado in ["font_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(estado,TINTA if destacar else PAPEL)
	b.pressed.connect(accion)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	padre.add_child(b)
	return b

static func entrada(padre, valor, limite):
	var campo = LineEdit.new()
	campo.text = valor
	campo.max_length = limite
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo.add_theme_font_size_override("font_size",18)
	campo.add_theme_stylebox_override("normal",fondo(Color("36294c"),10,10))
	padre.add_child(campo)
	return campo

static func limpiar(padre):
	for n in padre.get_children():
		padre.remove_child(n)
		n.queue_free()

static func panel(padre, color = Color("211931")):
	var marco = PanelContainer.new()
	marco.add_theme_stylebox_override("panel",fondo(color,18,14))
	marco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(marco)
	return marco

static func retrato(padre,i,tam = 44):
	var icono = TextureRect.new()
	icono.custom_minimum_size = Vector2(tam,tam)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture = load("res://arte/mago%d.png" % i)
	padre.add_child(icono)

static var imagenes = {}

static func icono(nombre):
	if not imagenes.has(nombre):
		imagenes[nombre] = load("res://arte/iconos/"+nombre+".png")
	return imagenes[nombre]

static func dibujo(padre,nombre,tam):
	var imagen = TextureRect.new()
	imagen.custom_minimum_size = Vector2(tam,tam)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture = icono(nombre)
	padre.add_child(imagen)
	return imagen
