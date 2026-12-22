extends Control

const UI = preload("res://interfaz/tema.gd")
var ws = WebSocketPeer.new()
var caja
var estado
var clave
var ip = ""
var pin = ""
var reintento = 0
var ping = 0
var previo = ""
var scroll
var nav
var ultimo
var seccion = 0
const PAGINAS = ["Turno","Mochila","Magos","Guía"]

func _ready():
	var ventana = get_window()
	ventana.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	ventana.content_scale_size = Vector2i(400,680)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	scroll = ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,18)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja = UI.caja(scroll,14)
	nav = UI.caja(self,6,true)
	nav.set_anchors_preset(PRESET_BOTTOM_WIDE)
	nav.offset_left = 12
	nav.offset_right = -12
	nav.offset_top = -80
	nav.offset_bottom = -18
	clave = Crypto.new().generate_random_bytes(16).hex_encode()
	if FileAccess.file_exists("user://mando.cfg"):
		var datos = FileAccess.open("user://mando.cfg",FileAccess.READ).get_var()
		if datos is Array and datos.size() == 3:
			clave = datos[0]
			ip = datos[1]
			pin = datos[2]
	formulario()

func formulario(aviso = "Introduce los datos del portátil"):
	nav.hide()
	seccion = 0
	reintento = 0
	ws.close()
	ws = WebSocketPeer.new()
	UI.limpiar(caja)
	UI.texto(caja,"Bajo Party",36,UI.ORO)
	estado = UI.texto(caja,aviso)
	UI.texto(caja,"Dirección IP",16,UI.SUAVE)
	var direccion = UI.entrada(caja,ip,15)
	direccion.placeholder_text = "192.168.1.20"
	UI.texto(caja,"Código de sala",16,UI.SUAVE)
	var codigo = UI.entrada(caja,pin,6)
	codigo.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	UI.boton(caja,"Conectar",func():
		ip = direccion.text.strip_edges()
		pin = codigo.text
		if not ip.is_valid_ip_address() or pin.length() != 6:
			estado.text = "Comprueba la IP y el código de seis cifras."
			return
		conectar()
	,true)

func conectar():
	nav.hide()
	ws = WebSocketPeer.new()
	previo = ""
	UI.limpiar(caja)
	estado = UI.texto(caja,"Conectando a "+ip+"…")
	UI.boton(caja,"Cambiar de sala",formulario)
	reintento = Time.get_ticks_msec()+12000
	ws.connect_to_url("ws://%s:8766" % ip)
	ping = 0

func enviar(m):
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(m))

func _process(_delta):
	if not reintento: return
	var ahora = Time.get_ticks_msec()
	ws.poll()
	match ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if ahora >= ping:
				enviar({"pin":pin,"clave":clave} if not ping else {"ping":true})
				ping = ahora+6000
			while ws.get_available_packet_count():
				var texto = ws.get_packet().get_string_from_utf8()
				reintento = ahora+16000
				if texto != previo:
					mostrar(JSON.parse_string(texto))
					previo = texto
		WebSocketPeer.STATE_CLOSED:
			if ws.get_close_code() in [4001,4002]:
				formulario(ws.get_close_reason())
				return
			reintento = mini(reintento,ahora+1800)
			estado.text = "Reconectando…"
	if ahora >= reintento:
		conectar()

func mostrar(v):
	if previo == "":
		var archivo = FileAccess.open("user://mando.cfg",FileAccess.WRITE)
		if archivo: archivo.store_var([clave,ip,pin])
	ultimo = v
	renderizar()

func seleccionar(i):
	seccion = i
	scroll.scroll_vertical = 0
	renderizar()

func renderizar():
	var v = ultimo
	UI.limpiar(caja)
	UI.limpiar(nav)
	nav.visible = v.id >= 0
	scroll.offset_bottom = -92 if nav.visible else -18
	estado = UI.texto(caja,"✦  " + v.ronda,17,UI.ORO)
	if v.id < 0:
		seccion = 0
		UI.texto(caja,"Elige tu mago",32)
		if v.libres.is_empty(): UI.texto(caja,"Sala llena. Libera un mando desde el portátil.")
		for i in v.libres:
			var fila = UI.caja(caja,12,true)
			var m = v.magos[int(i)]
			UI.retrato(fila,m.modelo,58,m.tinte)
			var b = UI.boton(fila,m.nombre,enviar.bind({"silla":i}))
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.add_theme_stylebox_override("normal",UI.relieve(Color(m.color),UI.PAPEL,UI.TINTA))
		UI.boton(caja,"Cambiar de sala",formulario)
		return
	var propio = v.magos[int(v.id)]
	var tono = Color(propio.color)
	for i in PAGINAS.size():
		var titulo = PAGINAS[i]
		if i == 0 and seccion and v.botones: titulo += " •"
		var b = UI.boton(nav,titulo,seleccionar.bind(i))
		b.add_theme_font_size_override("font_size",14)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.icon = UI.icono(["estrella","mochila","duelo","academia"][i])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width",25)
		var fondo = tono if i == seccion else Color("44345b")
		b.add_theme_stylebox_override("normal",UI.relieve(fondo,tono if i == seccion else Color("65537c"),UI.TINTA,5))
		if i != seccion: b.add_theme_color_override("font_color",UI.PAPEL)
	if seccion: UI.texto(caja,PAGINAS[seccion],26,tono)
	if seccion in [0,1]: ficha(propio,seccion == 1,v.id == v.turno)
	match seccion:
		0:
			UI.texto(caja,v.titulo,27,tono)
			if v.texto: UI.texto(caja,v.texto)
			for key in v.botones:
				var b = UI.boton(caja,v.botones[key],enviar.bind({"boton":key,"revision":v.revision}),key)
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.custom_minimum_size.y = 56
				if key == "voluntario":
					b.size_flags_horizontal = SIZE_SHRINK_CENTER
					b.custom_minimum_size.x = 144
			if v.grupo: UI.texto(caja,v.grupo,16,UI.ORO)
			for premio in v.premios: UI.texto(caja,premio,16,UI.ORO)
		2:
			for i in 4: ficha(v.magos[i],true,v.turno == i)
		3:
			var nombres = {"mana":"Maná","portal":"Portal","estrella":"Constelación","reliquia":"Copa"}
			for k in v.leyenda:
				var fila = UI.caja(caja,14,true)
				UI.dibujo(fila,"verde" if k == "oro" else k,42)
				var datos = UI.caja(fila,3)
				UI.texto(datos,v.tipos.get(k,nombres.get(k,"")),17,tono)
				UI.texto(datos,v.leyenda[k],16)
	if seccion != 3 and v.reliquia:
		var fila = UI.caja(UI.panel(caja,Color("3a2a49")),12,true)
		UI.dibujo(fila,"reliquia",46)
		var detalle = UI.caja(fila,5)
		UI.texto(detalle,"Copa en juego",19,UI.ORO)
		UI.texto(detalle,v.reliquia,16)
	if seccion == 3: UI.boton(caja,"Cambiar de sala",formulario)

func ficha(m,detalles,activo):
	var tono = Color(m.color)
	var panel = UI.panel(caja)
	panel.add_theme_stylebox_override("panel",UI.relieve(UI.TINTA.lerp(tono,.13),tono,Color("0f0920"),12))
	var cuerpo = UI.caja(panel,9)
	var fila = UI.caja(cuerpo,10,true)
	UI.retrato(fila,m.modelo,68,m.tinte)
	var datos = UI.caja(fila,5)
	UI.texto(datos,m.nombre,23,tono)
	if not m.has("oro"):
		UI.texto(datos,m.estilo,16)
		return
	var cifras = UI.caja(datos,7,true)
	for par in [["oro",m.oro],["reliquia",m.copas],["mana",m.mana]]:
		UI.dibujo(cifras,par[0],22)
		UI.texto(cifras,str(int(par[1])),16,UI.PAPEL,false)
	if m.varita: UI.dibujo(cifras,"varita",24)
	if m.porta: UI.texto(cuerpo,"Lleva la copa",16,UI.ORO)
	if m.mal: UI.texto(cuerpo,m.mal,16,Color("ffadad"))
	if detalles:
		UI.texto(cuerpo,("En turno · " if activo else "")+m.zona+" · "+m.estilo,15,tono)
		UI.texto(cuerpo,m.resumen,16)
		for par in [["mochila",m.objetos,"Mochila vacía"],["academia",m.hechizos,"Encuentra una varita en las islas."]]:
			var item = UI.caja(cuerpo,10,true)
			UI.dibujo(item,par[0],34)
			UI.texto(item,"\n".join(par[1]) if par[1] else par[2],16)
		if m.hechizos and not m.varita: UI.texto(cuerpo,"Necesitas una varita para lanzar hechizos.",15,UI.ORO)
