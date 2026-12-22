extends Node

signal accion(id: int, boton: String, revision: int)
signal cambio
const HTTP = 8765
const WS = 8766
var pagina = TCPServer.new()
var canal = TCPServer.new()
var peticiones = []
var clientes = []
var codigo = str(randi_range(100000,999999))
var reservas = ["","","",""]
var vista: Callable
var html: PackedByteArray
var retratos: PackedByteArray
var direcciones = []

func abrir(estado: Callable) -> bool:
	vista = estado
	if pagina.listen(HTTP, "0.0.0.0") != OK or canal.listen(WS, "0.0.0.0") != OK:
		pagina.stop()
		canal.stop()
		return false
	var cuerpo = FileAccess.get_file_as_string("res://mando-web/index.html").to_utf8_buffer()
	html = ("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nConnection: close\r\nContent-Length: %d\r\n\r\n" % cuerpo.size()).to_ascii_buffer()
	html.append_array(cuerpo)
	var imagen = preload("res://arte/magos.png").get_image().save_png_to_buffer()
	retratos = ("HTTP/1.1 200 OK\r\nContent-Type: image/png\r\nConnection: close\r\nContent-Length: %d\r\n\r\n" % imagen.size()).to_ascii_buffer()
	retratos.append_array(imagen)
	for ip in IP.get_local_addresses():
		if not ":" in ip and not ip.begins_with("127."):
			direcciones.append(ip)
	if direcciones.is_empty(): direcciones.append("127.0.0.1")
	return true

func _process(_delta):
	if not pagina.is_listening(): return
	var ahora = Time.get_ticks_msec()
	if pagina.is_connection_available() and peticiones.size() < 12:
		peticiones.append({"tcp":pagina.take_connection(), "fin":ahora+4000, "texto":""})
	for p in peticiones.duplicate():
		var tcp: StreamPeerTCP = p.tcp
		tcp.poll()
		if ahora >= p.fin or tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			peticiones.erase(p)
			continue
		var bytes = tcp.get_available_bytes()
		if bytes:
			p.texto += tcp.get_string(mini(bytes,8192))
			if "\r\n\r\n" in p.texto or p.texto.length() >= 8192:
				if p.texto.begins_with("GET / "):
					tcp.put_data(html)
				elif p.texto.begins_with("GET /magos.png "):
					tcp.put_data(retratos)
				else:
					tcp.put_data("HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n".to_ascii_buffer())
				peticiones.erase(p)
	if canal.is_connection_available() and clientes.size() < 16:
		var ws = WebSocketPeer.new()
		ws.heartbeat_interval = 5
		if ws.accept_stream(canal.take_connection()) == OK:
			clientes.append({"ws":ws,"id":-1,"clave":"","fin":ahora+15000})
	for cliente in clientes.duplicate():
		var socket: WebSocketPeer = cliente.ws
		socket.poll()
		if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or ahora > cliente.fin:
			clientes.erase(cliente)
			if cliente.id >= 0: cambio.emit()
			continue
		if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: continue
		while socket.get_available_packet_count() > 0:
			var paquete = socket.get_packet()
			if paquete.size() > 1024:
				socket.close(1009)
				break
			var mensaje = JSON.parse_string(paquete.get_string_from_utf8())
			if mensaje is Dictionary:
				recibir(cliente, mensaje)

func recibir(c, m):
	if c.clave.is_empty():
		if m.get("pin") != codigo or not m.get("clave") is String or m.clave.length() < 16:
			c.ws.close(4001,"Código incorrecto")
			return
		c.clave = m.clave
		var anterior = reservas.find(c.clave)
		if anterior >= 0:
			asignar(c, anterior)
	elif c.id == -1:
		var silla = int(str(m.get("silla",-1)))
		if silla in range(4) and reservas[silla] == "":
			asignar(c,silla)
	elif m.get("boton") is String and m.get("revision") is float:
		accion.emit(c.id,m.boton,int(m.revision))
	c.fin = Time.get_ticks_msec()+30000
	enviar(c)

func asignar(c,id):
	for otro in clientes:
		if otro != c and otro.id == id:
			otro.id = -1
			otro.ws.close(4002,"Mando abierto en otra ventana")
	reservas[id] = c.clave
	c.id = id
	cambio.emit()

func liberar(id):
	reservas[id] = ""
	for c in clientes:
		if c.id == id:
			c.id = -1
	cambio.emit()

func conectado(id):
	return clientes.any(func(c): return c.id == id)

func enviar(c):
	if c.clave.is_empty() or c.ws.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	var estado = vista.call(c.id)
	estado.id = c.id
	estado.libres = []
	for i in 4:
		if reservas[i] == "": estado.libres.append(i)
	c.ws.send_text(JSON.stringify(estado,"",false))

func publicar():
	for c in clientes:
		enviar(c)
