extends RefCounted

const COLORES = ["#ffca73","#7eebcb","#c7a6ff","#ff9886","#78caff","#ff9ecf"]
const TINTES = ["Ámbar","Menta","Iris","Coral","Cielo","Rosa"]
const MODELOS = ["Astral","Cascabel","Corona","Pluma"]
const MAGOS = preload("res://arte/magos.png")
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

static func relieve(color: Color, borde: Color, fondo_bajo: Color, margen = 9):
	var estilo = fondo(color,15,margen)
	estilo.border_color = borde
	estilo.set_border_width_all(2)
	estilo.shadow_color = fondo_bajo
	estilo.shadow_size = 1
	estilo.shadow_offset = Vector2(0,4)
	return estilo

static func aspecto(clave: String) -> Array:
	if clave.is_valid_int():
		var tipo = preload("res://partida/mapa.gd").tipo(int(clave))
		match tipo:
			"oro": return [Color("8eeabb"),"verde"]
			"roja","mal","duelo","doble": return [Color("ff9886"),tipo]
			"varita","academia": return [Color("d4aeff"),tipo]
			"tienda": return [ORO,tipo]
		return [Color("81daf6"),tipo]
	if clave.begins_with("rival_"): return [Color("ff9886"),"duelo"]
	if clave.begins_with("dar"): return [Color("ffa7cd"),"reliquia"]
	match clave:
		"salir","pasar","editar","dejar","cambiar","empate": return [Color("c4b8ea"),"brujula"]
		"perder","nadie","fallido": return [Color("ff8989"),"mal"]
		"voluntario","brindar": return [Color("77ccff"),"mana"]
		"a","apuesta_a","cara","sale_cara","modelo": return [Color("8dd5ff"),"estrella"]
		"b","apuesta_b","cruz","sale_cruz","color": return [Color("ffa7ce"),"estrella"]
		"Alquimia": return [ORO,"oro"]
		"magia","Vendaval": return [Color("daa2ff"),"varita"]
		"botas","Botas": return [Color("ffb28e"),"botas"]
		"viajar","Brújula": return [Color("7eebcb"),"brujula"]
		"obtener": return [ORO,"reliquia"]
		"tirar","revisar","reto": return [ORO,"estrella"]
		"entrar","ganar","seguir","aceptar","superado","volver": return [Color("76e2bb"),"estrella"]
	return [Color("bcaff1"),""]

static func boton(padre, valor, accion: Callable, variante = false):
	var b = Button.new()
	b.text = valor
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size",17)
	var estilo = aspecto(str(variante))
	if str(variante) == "true": estilo = [ORO,"estrella"]
	var tono = estilo[0]
	b.add_theme_stylebox_override("normal",relieve(tono,tono.lightened(.47),tono.darkened(.56)))
	b.add_theme_stylebox_override("hover",relieve(tono.lightened(.23),PAPEL,tono.darkened(.46)))
	b.add_theme_stylebox_override("pressed",relieve(tono.darkened(.13),tono,TINTA))
	b.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	if estilo[1]:
		b.icon = icono(estilo[1])
		b.add_theme_constant_override("icon_max_width",28)
		b.add_theme_constant_override("h_separation",7)
	if str(variante) == "voluntario":
		b.tooltip_text = "Un chupito suma 1 de maná. También sin alcohol."
	for estado in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		b.add_theme_color_override(estado,TINTA)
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

static func mago(modelo, tinte):
	var clave = "%s/%s" % [modelo,tinte]
	if not imagenes.has(clave):
		var recorte = AtlasTexture.new()
		recorte.atlas = MAGOS
		recorte.region = Rect2(int(tinte)*128,int(modelo)*144,128,144)
		imagenes[clave] = recorte
	return imagenes[clave]

static func retrato(padre,i,tam = 44, tinte = -1):
	var icono = TextureRect.new()
	icono.custom_minimum_size = Vector2(tam,tam)
	icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icono.texture = mago(i,i if tinte == -1 else tinte)
	padre.add_child(icono)
	return icono

static var imagenes = {}

static func icono(nombre):
	if not imagenes.has(nombre):
		var recurso = {"reliquia":"copa","portal":"vortice"}.get(nombre,nombre)
		var ruta = "res://arte/iconos/" + recurso
		imagenes[nombre] = load(ruta + (".svg" if ResourceLoader.exists(ruta+".svg") else ".png"))
	return imagenes[nombre]

static func dibujo(padre,nombre,tam):
	var imagen = TextureRect.new()
	imagen.custom_minimum_size = Vector2(tam,tam)
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagen.texture = icono(nombre)
	padre.add_child(imagen)
	return imagen
