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

func _ready():
	var ventana = get_window()
	ventana.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	ventana.content_scale_size = Vector2i(400,680)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var scroll = ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT,PRESET_MODE_MINSIZE,18)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	caja = UI.caja(scroll,14)
	clave = Crypto.new().generate_random_bytes(16).hex_encode()
	if FileAccess.file_exists("user://mando.cfg"):
		var datos = FileAccess.open("user://mando.cfg",FileAccess.READ).get_var()
		if datos is Array and datos.size() == 3:
			clave = datos[0]
			ip = datos[1]
			pin = datos[2]
	formulario()

func formulario(aviso = "Introduce los datos del portátil"):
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
	UI.limpiar(caja)
	estado = UI.texto(caja,v.ronda,16,UI.ORO)
	if v.id < 0:
		UI.texto(caja,"Elige tu mago",32)
		if v.libres.is_empty(): UI.texto(caja,"Sala llena. Libera un mando desde el portátil.")
		for i in v.libres:
			var fila = UI.caja(caja,12,true)
			var mago = v.magos[int(i)]
			UI.retrato(fila,mago.modelo,58,mago.tinte)
			UI.boton(fila,v.magos[int(i)].nombre,enviar.bind({"silla":i})).size_flags_horizontal = SIZE_EXPAND_FILL
	else:
		var encabezado = UI.caja(caja,9,true)
		var propio = v.magos[int(v.id)]
		UI.retrato(encabezado,propio.modelo,74,propio.tinte)
		UI.texto(encabezado,v.titulo,26,Color(propio.color))
		UI.texto(caja,v.texto)
		for key in v.botones:
			var boton = UI.boton(caja,v.botones[key],enviar.bind({"boton":key,"revision":v.revision}),key == v.botones.keys()[0])
			boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if v.grupo: UI.texto(caja,v.grupo,16,UI.ORO)
		for i in 4:
			var m = v.magos[i]
			var tarjeta = UI.panel(caja,Color("3c3053") if v.turno == i else Color("281f40"))
			var fila = UI.caja(tarjeta,8,true)
			UI.retrato(fila,m.modelo,48,m.tinte)
			if m.get("maldito",false):
				UI.dibujo(fila,"mal",26)
			var datos = UI.caja(fila,2)
			UI.texto(datos,m.nombre + (" · Tú" if v.id == i else "") + "    %d monedas" % m.oro,17,Color(m.color))
			UI.texto(datos,m.info,15,UI.SUAVE)
	UI.boton(caja,"Cambiar de sala",formulario)
