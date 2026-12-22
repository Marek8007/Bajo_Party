extends Control

const Motor = preload("res://partida/motor.gd")
const Servidor = preload("res://red/servidor.gd")
const Tablero = preload("res://interfaz/tablero.gd")
const UI = preload("res://interfaz/tema.gd")
const ARCHIVO = "user://partida-v1.dat"
var juego = Motor.new()
var red: Servidor
var tablero
var lateral
var cabecera
var barra
var scroll
var aviso
var datos_red
var resumen_sala
var interfaz = 0
var en_sala = true
var guardada = {}
var campos = []
var tiempo = 0.0
var listo = false
var estado_conexion = []
var sonido
var boton_audio
var espectaculo
var bloqueado = false
var tienda
var marco
var oculto = false
var cortina
var retratos = []
var selectores = []
var ventana
var fin_automatico = 0

func _ready():
	if OS.has_feature("android") or "--mando" in OS.get_cmdline_user_args():
		add_child(preload("res://interfaz/android.gd").new())
		return
	juego.iniciar(Motor.NOMBRES,4)
	if FileAccess.file_exists(ARCHIVO):
		var copia = FileAccess.open(ARCHIVO,FileAccess.READ).get_var()
		if copia is Dictionary and copia.has("jugadores") and copia.has("revision"):
			juego.cargar(copia)
			guardada = juego.s.duplicate(true)
	red = Servidor.new()
	add_child(red)
	red.accion.connect(actuar)
	red.cambio.connect(actualizar_red)
	listo = red.abrir(vista)
	sonido = preload("res://interfaz/sonido.gd").new()
	add_child(sonido)
	tablero = Tablero.new()
	add_child(tablero)
	tablero.size = Vector2(900,720)
	cabecera = UI.caja(self)
	cabecera.position = Vector2(24,16)
	cabecera.size.x = 850
	barra = UI.caja(self,8,true)
	barra.position = Vector2(16,637)
	barra.size = Vector2(868,76)
	cortina = ColorRect.new()
	cortina.color = Color("100c26bf")
	cortina.size = Vector2(1320,720)
	add_child(cortina)
	marco = UI.panel(self,Color("1d172e"))
	marco.position = Vector2(900,0)
	marco.size = Vector2(420,720)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	marco.add_child(scroll)
	lateral = UI.caja(scroll,11)
	aviso = UI.texto(self,"",17,Color("ffbe9f"))
	aviso.position = Vector2(28,85)
	aviso.size.x = 840
	sala()
	espectaculo = preload("res://interfaz/espectaculo.gd").new()
	add_child(espectaculo)
	var portada = preload("res://interfaz/portada.gd").new()
	add_child(portada)
	portada.entrar.connect(portada.queue_free)

func sala():
	fin_automatico += 1
	en_sala = true
	tablero.zoom = false
	distribuir(false)
	tablero.colocar(juego)
	UI.limpiar(cabecera)
	UI.limpiar(barra)
	UI.limpiar(lateral)
	var logo = UI.texto(cabecera,"✦  Bajo Party",43)
	logo.add_theme_constant_override("outline_size",10)
	logo.add_theme_color_override("font_outline_color",UI.TINTA)
	UI.texto(lateral,"La mesa de magos",28)
	UI.texto(lateral,"Elige nombre, color y sombrero aquí o personaliza tu mago desde el mando.",16,UI.SUAVE)
	campos.clear()
	retratos.clear()
	selectores.clear()
	estado_conexion.clear()
	for i in 4:
		var j = juego.s.jugadores[i]
		var fila = UI.caja(lateral,9,true)
		retratos.append(UI.retrato(fila,j.modelo,63,j.color))
		var datos = UI.caja(fila,5)
		var campo = UI.entrada(datos,j.nombre,12)
		campo.add_theme_color_override("font_color",Color(UI.COLORES[j.color]))
		campo.text_changed.connect(renombrar.bind(i))
		campos.append(campo)
		var estilo = UI.caja(datos,7,true)
		var tinte = UI.boton(estilo,UI.TINTES[j.color],personalizar.bind(i,"color"))
		var modelo = UI.boton(estilo,UI.MODELOS[j.modelo],personalizar.bind(i,"modelo"))
		for b in [tinte,modelo]:
			b.add_theme_font_size_override("font_size",14)
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			b.custom_minimum_size.y = 31
		selectores.append([tinte,modelo])
		var liberar = UI.boton(fila,"Libre",red.liberar.bind(i))
		liberar.custom_minimum_size.x = 87
		estado_conexion.append(liberar)
	if not guardada.is_empty():
		var cargar = "Ver resumen" if guardada.fase == "fin" else "Continuar · Acto %d, ronda %d" % [guardada.acto,guardada.ronda]
		UI.boton(lateral,cargar,empezar.bind(0),true)
	UI.texto(lateral,"Nueva partida",20)
	var duracion = UI.caja(lateral,8,true)
	for n in [1,3,4,6]:
		var etiqueta = "Prueba" if n == 1 else str(n)
		UI.boton(duracion,etiqueta,confirmar_inicio.bind(n),n == 4).size_flags_horizontal = SIZE_EXPAND_FILL
	UI.texto(lateral,"Rondas por acto · Una por acto en modo Prueba.",15,UI.SUAVE)
	datos_red = UI.caja(lateral,4)
	resumen_sala = UI.panel(self,Color("211931f5"))
	resumen_sala.position = Vector2(125,302)
	resumen_sala.size = Vector2(650,190)
	conexion()
	actualizar_red()

func personalizar(i, atributo):
	if not en_sala or atributo not in ["color","modelo"]: return
	var j = juego.s.jugadores[i]
	var cantidad = UI.TINTES.size() if atributo == "color" else UI.MODELOS.size()
	j[atributo] = (j[atributo]+1)%cantidad
	retratos[i].texture = UI.mago(j.modelo,j.color)
	campos[i].add_theme_color_override("font_color",Color(UI.COLORES[j.color]))
	selectores[i][0].text = UI.TINTES[j.color]
	selectores[i][1].text = UI.MODELOS[j.modelo]
	tablero.colocar(juego)
	red.publicar()

func renombrar(valor, i):
	juego.s.jugadores[i].nombre = valor.strip_edges().left(12)
	red.publicar()

func conexion():
	UI.limpiar(datos_red)
	UI.limpiar(resumen_sala)
	var fila = UI.caja(resumen_sala,18,true)
	if not listo:
		UI.texto(fila,"Puertos 8765 o 8766 ocupados. Puedes jugar desde el portátil.",20)
		return
	var ip = red.direcciones[interfaz]
	var url = "http://%s:8765/" % ip
	var png = ProjectSettings.globalize_path("user://sala.png")
	if FileAccess.file_exists("/usr/bin/qrencode") and OS.execute("/usr/bin/qrencode",["-s","6","-m","2","-o",png,url+"#"+red.codigo]) == 0:
		var qr = TextureRect.new()
		qr.texture = ImageTexture.create_from_image(Image.load_from_file(png))
		qr.custom_minimum_size = Vector2(162,162)
		qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		qr.texture_filter = TEXTURE_FILTER_NEAREST
		fila.add_child(qr)
	var ayuda = UI.caja(fila,7)
	UI.texto(ayuda,"Conecta los mandos",25,UI.ORO)
	UI.texto(ayuda,"Misma red Wi-Fi · Abre el enlace o escanea el código con la cámara.",16)
	UI.texto(ayuda,url,19,UI.SUAVE)
	UI.texto(ayuda,"Código   " + red.codigo,25)
	UI.texto(datos_red,"APK Android    " + ip + "    ·    " + red.codigo,17,UI.ORO)
	if red.direcciones.size() > 1:
		UI.boton(datos_red,"Mostrar otra dirección",cambiar_ip)

func cambiar_ip():
	interfaz = (interfaz+1)%red.direcciones.size()
	conexion()

func actualizar_red():
	if en_sala:
		for i in estado_conexion.size():
			var b = estado_conexion[i]
			b.disabled = red.reservas[i].is_empty()
			b.text = "Libre" if b.disabled else ("Liberar" if red.conectado(i) else "Olvidar")
	else:
		marcador()
	red.publicar()

func confirmar_inicio(n):
	if not guardada.is_empty() and guardada.fase != "fin":
		var pregunta = ConfirmationDialog.new()
		pregunta.dialog_text = "¿Sustituir la partida guardada por una nueva?"
		pregunta.ok_button_text = "Nueva partida"
		pregunta.confirmed.connect(empezar.bind(n))
		pregunta.visibility_changed.connect(func():
			if not pregunta.visible: pregunta.queue_free())
		add_child(pregunta)
		pregunta.popup_centered()
	else:
		empezar(n)

func empezar(n):
	var estilos = juego.s.jugadores
	if n == 0:
		juego.s = guardada.duplicate(true)
	else:
		var nombres = []
		for i in 4:
			var nombre = campos[i].text.strip_edges()
			if nombre.is_empty() or nombre.to_lower() in nombres.map(func(x): return x.to_lower()):
				aviso.text = "Elige cuatro nombres distintos."
				return
			nombres.append(nombre)
		juego.iniciar(nombres,n)
	for i in 4:
		juego.s.jugadores[i].color = estilos[i].color
		juego.s.jugadores[i].modelo = estilos[i].modelo
	en_sala = false
	resumen_sala.queue_free()
	tiempo = 0.0
	actualizar()

func _exit_tree():
	if not en_sala:
		guardar()

func guardar():
	var temp = ARCHIVO+".tmp"
	var archivo = FileAccess.open(temp,FileAccess.WRITE)
	if archivo:
		archivo.store_var(juego.s)
		archivo.flush()
		var correcto = archivo.get_error() == OK
		archivo.close()
		if correcto and DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(ARCHIVO)) == OK:
			if is_instance_valid(aviso): aviso.text = ""
			guardada = juego.s.duplicate(true)
			return true
	if is_instance_valid(aviso): aviso.text = "Error al guardar. Comprueba el espacio disponible."
	return false

func _process(delta):
	if en_sala or bloqueado or juego.s.pausa or juego.s.fase == "fin": return
	tiempo += delta
	if tiempo < 1: return
	tiempo -= 1
	juego.s.segundos += 1
	if juego.s.segundos >= 3600:
		juego.s.pausa = true
		juego.s.revision += 1
		actualizar()
	elif juego.s.segundos % 30 == 0:
		guardar()

func cantidad(n,unidad):
	return "%d %s%s" % [n,unidad,"" if n == 1 else "s"]

func estadisticas(j):
	return " · ".join([cantidad(j.chupitos,"chupito"),cantidad(j.victorias,"victoria"),cantidad(j.pasos,"paso"),cantidad(j.hechizos,"hechizo")])

func inventario(j):
	var info = cantidad(j.reliquias,"reliquia")+" · %d maná · " % j.mana + cantidad(j.chupitos,"chupito")
	if j.varita: info += " · Varita"
	if j.bolsa: info += " · " + ", ".join(j.bolsa)
	if j.mal: info += "\nMaldición · " + j.mal
	if juego.s.grupo: info += "\nMaldición grupal"
	return info

func ficha_mando(j, i):
	var ficha = {"nombre":j.nombre,"color":UI.COLORES[j.color],"tinte":j.color,"modelo":j.modelo,
		"estilo":UI.MODELOS[j.modelo]+" · "+UI.TINTES[j.color]}
	if en_sala: return ficha
	var s = juego.s
	var hechizos = j.aprendidos.duplicate()
	if j.varita: hechizos.push_front("Viento")
	ficha.merge({
		"oro":j.oro,"mana":j.mana,"varita":j.varita,"copas":j.reliquias,"porta":s.portador == i,
		"resumen":estadisticas(j),
		"mal":j.mal,"zona":Motor.Mapa.nombre(j.pos),
		"objetos":j.bolsa.map(func(obj): return obj+" · "+Motor.DESCRIPCIONES.get(obj,"Objeto antiguo")),
		"hechizos":hechizos.map(func(h): return h+" · "+Motor.CONJUROS[h])
	})
	return ficha

func vista(id):
	var s = juego.s
	var magos = []
	for i in 4:
		magos.append(ficha_mando(s.jugadores[i],i))
	var botones = {}
	if id >= 0 and not bloqueado:
		if en_sala:
			var j = s.jugadores[id]
			botones = {"color":"Color · "+UI.TINTES[j.color],"modelo":"Sombrero · "+UI.MODELOS[j.modelo]}
		else:
			botones = juego.opciones(id)
	var mensaje = "Esperando al anfitrión" if en_sala else juego.detalle()
	if not en_sala and s.fase == "prueba" and s.apuestas.has(id):
		mensaje += "\nApuesta registrada."
	var estilos = {}
	for clave in botones:
		var par = UI.aspecto(clave)
		estilos[clave] = ["#"+par[0].to_html(false),par[1]]
	var reliquia = ""
	if not en_sala and s.fase != "fin":
		reliquia = Motor.Reliquias.informacion(s)
		if id >= 0 and s.portador != id:
			var pasos = Motor.Mapa.distancia(s.jugadores[id].pos,Motor.Reliquias.meta(s),s.acto)
			if pasos == 0: reliquia += " Está en tu casilla."
			else: reliquia += " A 1 paso de ti." if pasos == 1 else " A %d pasos de ti." % pasos
	return {
		"estilos":estilos,"leyenda":Motor.Mapa.EFECTOS,"tipos":Motor.Mapa.TIPOS,
		"reliquia":reliquia,"premios":s.distinciones if not en_sala and s.fase == "fin" else [],
		"ronda":"Bajo Party" if en_sala else "Acto %d · Ronda %d/%d" % [s.acto,s.ronda,s.rondas],
		"titulo":"En la sala" if en_sala else ("Mira el tablero" if bloqueado else juego.titulo()),"texto":"" if bloqueado else mensaje,
		"grupo":"" if en_sala else s.grupo,"magos":magos,"revision":s.revision,
		"botones":botones, "turno":-1 if en_sala else s.turno
	}

func actuar(id,boton,revision):
	if bloqueado or revision != juego.s.revision: return
	if en_sala:
		if id >= 0: personalizar(id,boton)
		return
	var fase = juego.s.fase
	var mal = juego.activo().mal
	var cambio = juego.finalizar_turno() if id == -2 else juego.ejecutar(id,boton)
	if cambio:
		var s = juego.s
		bloqueado = true
		guardar()
		if is_instance_valid(tienda): tienda.queue_free()
		red.publicar()
		if ventana and not boton.begins_with("apuesta_"):
			marco.hide()
			cortina.hide()
		if boton == "tirar":
			espectaculo.dado(s.dado,10)
			await esperar_animacion()
		if s.evento and s.camino.is_empty():
			await anunciar("Reliquia en juego",s.evento,"reliquia",2.7)
		if s.camino:
			tablero.colocar(juego,true)
			await tablero.animacion.finished
			if s.evento: await anunciar("Reliquia en juego",s.evento,"reliquia",2.7)
		if s.fase == "prueba" and (boton in ["cambiar","siguiente"] or fase == "rival"):
			if boton == "siguiente":
				await anunciar("¡Minijuego de grupo!","Los cuatro magos han movido. ¡Todos a jugar!","duelo",2.7)
			var candidatos = []
			for i in juego.candidatos():
				var ficha = Motor.Catalogo.JUEGOS[i]
				candidatos.append(ficha[0]+" ("+ficha[1]+")")
			var elegida = juego.prueba()
			espectaculo.ruleta("Duelo" if s.duelo else "Próximo minijuego",candidatos,elegida[0]+" ("+elegida[1]+")")
			await esperar_animacion()
			await anunciar(juego.titulo(),juego.detalle(),"duelo" if s.duelo else "estrella",3.0)
		elif s.fase == "acto":
			await anunciar("Jefe derrotado" if boton == "ganar" else "El jefe ha vencido",Motor.Catalogo.JEFES[s.acto-2][0],"estrella" if boton == "ganar" else "mal")
			if s.grupo:
				espectaculo.ruleta("Maldición de grupo",Motor.Catalogo.GRUPALES,s.grupo)
				await esperar_animacion()
				await anunciar("Maldición de grupo",s.grupo,"mal",4.0)
			if s.acto == 3:
				tablero.ascenso = 0.0
				tablero.colocar(juego)
				await get_tree().create_timer(2.35).timeout
		elif s.camino and juego.activo().mal and not mal:
			var texto = juego.activo().mal
			var dobles = Motor.Catalogo.DOBLES
			if texto in Motor.Catalogo.INDIVIDUALES:
				espectaculo.ruleta("Maldición",Motor.Catalogo.INDIVIDUALES,texto)
			else:
				for doble in dobles:
					if texto.ends_with(doble):
						espectaculo.ruleta("Enlace",dobles,doble)
						break
			await esperar_animacion()
			await anunciar("Maldición de "+juego.activo().nombre,texto,"mal",4.0)
		elif s.camino and s.fase not in ["ruta","reliquia"]:
			await anunciar(juego.activo().nombre+" · "+Motor.Mapa.nombre(juego.activo().pos),s.mensaje,Motor.Mapa.tipo(juego.activo().pos))
		elif s.fase == "casilla" and fase in ["tienda","academia","moneda","reto","reliquia","brindis"] and boton not in ["salir","pasar"]:
			await anunciar(juego.activo().nombre,s.mensaje,"estrella")
		elif boton == "Alquimia":
			await anunciar(juego.activo().nombre,"Alquimia · +6 monedas","oro")
		elif boton in ["botas","viajar","magia","Vendaval"]:
			await anunciar(juego.activo().nombre,"+%d pasos en la próxima tirada" % s.bonus,{"botas":"botas","viajar":"brujula","magia":"varita","Vendaval":"varita"}[boton])
		bloqueado = false
		if fase != juego.s.fase:
			sonido.tocar(juego.s.fase)
		actualizar()
	elif boton == "revisar":
		aviso.text = "Rellena las cuatro cifras. Los puestos van del 1 al 4."

func esperar_animacion():
	await get_tree().create_timer(espectaculo.duracion).timeout
	espectaculo.hide()

func anunciar(titulo, mensaje, icono, duracion = 2.4):
	marcador()
	var velo = ColorRect.new()
	velo.size = Vector2(1320,720)
	velo.color = Color("150d2da6")
	add_child(velo)
	var placa = UI.panel(velo)
	placa.add_theme_stylebox_override("panel",UI.relieve(Color("281d43"),UI.ORO,UI.TINTA,28))
	placa.position = Vector2(285,222)
	placa.size = Vector2(750,255)
	var fila = UI.caja(placa,24,true)
	UI.dibujo(fila,icono,112)
	var info = UI.caja(fila,13)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.texto(info,titulo,32,UI.ORO)
	UI.texto(info,mensaje,23)
	placa.pivot_offset = placa.size/2
	placa.scale = Vector2(.85,.85)
	var efecto = placa.create_tween()
	efecto.tween_property(placa,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(duracion).timeout
	velo.queue_free()

func marcador():
	UI.limpiar(barra)
	for i in 4:
		var j = juego.s.jugadores[i]
		var maldito = j.mal or juego.s.grupo
		var color = Color(UI.COLORES[j.color])
		var actual = i == juego.s.turno
		var tarjeta = UI.panel(barra)
		var base = UI.TINTA.lerp(color,.24 if actual else .06)
		var estilo = UI.relieve(Color("722853") if maldito else base,color if actual else color.darkened(.43),Color("130e21"),8)
		estilo.border_width_top = 5 if actual else 2
		tarjeta.add_theme_stylebox_override("panel",estilo)
		var fila = UI.caja(tarjeta,5,true)
		var retrato = UI.retrato(fila,j.modelo,43,j.color)
		if j.varita: insignia(retrato,"varita",Vector2(24,22))
		if juego.s.portador == i: insignia(retrato,"reliquia",Vector2(-6,-9))
		if maldito: insignia(retrato,"mal",Vector2(-7,22)).tooltip_text = j.mal + " " + juego.s.grupo
		var datos = UI.caja(fila,1)
		var nombre = UI.texto(datos,("● " if red.conectado(i) else "") + j.nombre,16,color)
		nombre.max_lines_visible = 1
		nombre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var cifras = UI.caja(datos,4,true)
		for par in [["oro",j.oro],["reliquia",j.reliquias],["mana",j.mana]]:
			UI.dibujo(cifras,par[0],17)
			UI.texto(cifras,str(par[1]),14,UI.PAPEL,false)

func insignia(retrato,icono,pos):
	var dibujo = UI.dibujo(retrato,icono,25)
	dibujo.position = pos
	return dibujo

func distribuir(modal):
	ventana = modal
	var ancho = 1320 if (oculto or modal) and not en_sala else 900
	tablero.size = Vector2(ancho,720)
	barra.size.x = ancho-32
	cabecera.size.x = ancho-50
	marco.visible = modal or en_sala or not oculto
	cortina.visible = modal
	var alto = 570
	if modal:
		alto = {"entrada":304,"rival":365,"brindis":340,"moneda":345,"reto":378,"acto":392,"jefe":425,"premio":510,"fin":688}.get(juego.s.fase,570)
		if juego.s.pausa: alto = 300
	marco.position = Vector2(278,(720-alto)*.5) if modal else Vector2(900,0)
	marco.size = Vector2(764,alto) if modal else Vector2(420,720)
	var estilo = UI.relieve(UI.TINTA,UI.ORO,Color("151029"),23) if modal else UI.fondo(Color("1d172e"),16,14)
	marco.add_theme_stylebox_override("panel",estilo)

func alternar_menu():
	if bloqueado: return
	oculto = not oculto
	distribuir(ventana)
	encabezado()

func acercar():
	tablero.zoom = not tablero.zoom
	encabezado()

func encabezado():
	UI.limpiar(cabecera)
	var s = juego.s
	var fila = UI.caja(cabecera,9,true)
	var titulo = UI.texto(fila,"✦  " + juego.Mapa.ACTOS[s.acto-1],22)
	if oculto and not ventana:
		var estado = juego.titulo()
		if s.fase == "ruta":
			estado = "%s · %d %s" % [juego.activo().nombre,s.pasos,"paso" if s.pasos == 1 else "pasos"]
		titulo.text += "   ·   Ronda %d/%d   ·   %s" % [s.ronda,s.rondas,estado]
	titulo.add_theme_constant_override("outline_size",7)
	titulo.add_theme_color_override("font_outline_color",UI.TINTA)
	boton_audio = UI.boton(fila,"Silenciar" if sonido.volume_db > -50 else "Activar sonido", alternar_sonido)
	UI.boton(fila,"Sala",volver_sala)
	UI.boton(fila,"Alejar" if tablero.zoom else "Acercar",acercar)
	UI.boton(fila,"Mostrar menú" if oculto else "Ocultar menú",alternar_menu)

func pasar_turno(ticket,revision):
	await get_tree().create_timer(1.45).timeout
	if ticket == fin_automatico and not en_sala and juego.s.fase == "casilla":
		actuar(-2,"siguiente",revision)

func actualizar(mover = false):
	fin_automatico += 1
	if is_instance_valid(tienda): tienda.queue_free()
	guardar()
	red.publicar()
	tablero.colocar(juego,mover)
	marcador()
	UI.limpiar(lateral)
	scroll.scroll_vertical = 0
	var s = juego.s
	if s.fase == "casilla" and not s.pausa: pasar_turno(fin_automatico,s.revision)
	distribuir(s.pausa or s.fase in ["entrada","rival","brindis","reliquia","moneda","reto","prueba","confirmar","premio","jefe","acto","fin"])
	encabezado()
	var titulo = lateral
	if ventana:
		var franja = UI.caja(lateral,18,true)
		var iconos = {"entrada":"tienda","rival":"duelo","brindis":"brindis","reliquia":"reliquia","moneda":"oro","reto":"duelo","premio":"oro","fin":"reliquia","acto":"estrella" if s.acto == 3 else "portal","jefe":"mal"}
		UI.dibujo(franja,iconos.get(s.fase,"duelo" if s.duelo else "estrella"),68)
		titulo = UI.caja(franja,3)
	UI.texto(titulo,"ACTO  %d     /     RONDA  %d DE %d" % [s.acto,s.ronda,s.rondas],16,UI.ORO)
	UI.texto(titulo,juego.titulo(),29)
	if s.fase == "premio" and not s.pausa and s.cambios:
		mostrar_podio()
	else:
		UI.texto(lateral,juego.detalle(),18)
	if s.fase == "prueba" and not s.pausa:
		formulario()
	var botones = juego.opciones(-1)
	if s.fase in ["tienda","academia"] and not s.pausa:
		mostrar_tienda(botones)
		return
	var acciones = lateral
	if ventana and botones.size() >= 2:
		acciones = GridContainer.new()
		acciones.columns = 2
		acciones.add_theme_constant_override("h_separation",15)
		acciones.add_theme_constant_override("v_separation",13)
		lateral.add_child(acciones)
	for clave in botones:
		var b = UI.boton(acciones,botones[clave],actuar.bind(-1,clave,s.revision),clave)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if clave == "voluntario":
			b.size_flags_horizontal = SIZE_SHRINK_CENTER
			b.custom_minimum_size.x = 145
	if s.fase == "fin":
		var podio = GridContainer.new()
		podio.columns = 2
		podio.add_theme_constant_override("h_separation",13)
		podio.add_theme_constant_override("v_separation",13)
		lateral.add_child(podio)
		for j in juego.clasificacion():
			var cuadro = UI.caja(UI.panel(podio,Color("36294c")),7,true)
			UI.retrato(cuadro,j.modelo,63,j.color)
			var tarjeta = UI.caja(cuadro,4)
			UI.texto(tarjeta,j.nombre+" · "+cantidad(j.reliquias,"reliquia"),19,Color(UI.COLORES[j.color]))
			UI.texto(tarjeta,estadisticas(j),15)
		if s.distinciones:
			UI.texto(lateral,"Copas extra · +1 por categoría",19,UI.ORO)
			UI.texto(lateral,"\n".join(s.distinciones),16)
		UI.boton(lateral,"Volver al inicio",volver_sala,true)
		return
	if s.grupo: UI.texto(lateral,"Grupo · " + s.grupo,16,UI.ORO)
	for i in 4:
		var j = s.jugadores[i]
		if j.mal or (s.fase in ["turno","tienda","ruta"] and s.turno == i):
			UI.texto(lateral,j.nombre + "  ·  " + inventario(j),16,Color(UI.COLORES[j.color]))
	if s.fase == "turno":
		var leyenda = GridContainer.new()
		leyenda.columns = 2
		lateral.add_child(leyenda)
		for tipo in juego.Mapa.TIPOS:
			var item = UI.caja(leyenda,6,true)
			UI.dibujo(item,"verde" if tipo == "oro" else tipo,24)
			UI.texto(item,juego.Mapa.TIPOS[tipo],15,UI.SUAVE,false)
		var tesoros = UI.caja(lateral,8,true)
		UI.dibujo(tesoros,"reliquia",32)
		UI.texto(tesoros,Motor.Reliquias.informacion(s),15,UI.ORO)

func alternar_sonido():
	sonido.volume_db = -80 if sonido.volume_db > -50 else -12
	boton_audio.text = "Silenciar" if sonido.volume_db > -50 else "Activar sonido"

func volver_sala():
	if bloqueado: return
	if guardar(): sala()

func formulario():
	var s = juego.s
	if juego.prueba()[1] == "Todos":
		UI.texto(lateral,juego.prueba()[3] + " por mago",16,UI.SUAVE)
		for i in 4:
			var fila = UI.caja(lateral,10,true)
			UI.texto(fila,s.jugadores[i].nombre,17,Color(UI.COLORES[s.jugadores[i].color]))
			var campo = UI.entrada(fila,s.marcas[i],7)
			campo.text_changed.connect(anotar.bind(i))
	elif juego.prueba()[1] == "1v1":
		UI.texto(lateral,"Apuestas desde los mandos · %d/2" % s.apuestas.size(),16,UI.ORO)

func anotar(valor,i):
	juego.s.marcas[i] = valor
	guardar()

func mostrar_tienda(botones):
	var magia = juego.s.fase == "academia"
	var precios = Motor.CLASES if magia else Motor.PRECIOS
	tienda = ColorRect.new()
	tienda.size = Vector2(1320,720)
	tienda.color = Color("140e28ed")
	add_child(tienda)
	var panel = UI.panel(tienda, Color("2c2041"))
	panel.position = Vector2(178,88)
	panel.size = Vector2(964,544)
	var contenido = UI.caja(panel,20)
	contenido.alignment = BoxContainer.ALIGNMENT_CENTER
	var letrero = UI.caja(contenido,16,true)
	UI.dibujo(letrero,"academia" if magia else "tienda",76)
	var titulo = UI.caja(letrero,6)
	UI.texto(titulo,juego.titulo(),33,UI.ORO)
	UI.texto(titulo,juego.detalle(),19)
	var escaparate = UI.caja(contenido,15,true)
	var iconos = {"Botas":"botas","Brújula":"brujula","Vendaval":"varita","Alquimia":"oro"}
	for objeto in precios:
		var ficha = UI.caja(UI.panel(escaparate,Color("48335b")),12)
		UI.dibujo(ficha,iconos[objeto],108)
		UI.texto(ficha,objeto,24,UI.ORO).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var info = UI.texto(ficha,Motor.CONJUROS[objeto] if magia else Motor.DESCRIPCIONES[objeto],17)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.custom_minimum_size.y = 56
		var disponible = botones.has(objeto)
		var precio = "%d monedas" % precios[objeto]
		var etiqueta = ("Comprar · " if disponible else "Necesitas ") + precio
		if magia and objeto in juego.activo().aprendidos: etiqueta = "Aprendido"
		UI.boton(ficha,etiqueta,actuar.bind(-1,objeto,juego.s.revision),objeto).disabled = not disponible
	var pie = UI.caja(contenido,12,true)
	UI.boton(pie,botones.salir,actuar.bind(-1,"salir",juego.s.revision),"salir").size_flags_horizontal = SIZE_EXPAND_FILL

func mostrar_podio():
	var s = juego.s
	var orden = s.cambios.keys()
	orden.sort_custom(func(a,b): return juego.puesto(a) < juego.puesto(b))
	if orden.size() >= 3: orden.insert(1,orden.pop_front())
	var fila = UI.caja(lateral,10,true)
	for i in orden:
		var j = s.jugadores[i]
		var puesto = juego.puesto(i)
		var tono = Color(UI.COLORES[j.color])
		var columna = UI.caja(fila,3)
		columna.alignment = BoxContainer.ALIGNMENT_END
		UI.retrato(columna,j.modelo,79,j.color)
		var base = UI.panel(columna)
		base.add_theme_stylebox_override("panel",UI.relieve(UI.TINTA.lerp(tono,.19),UI.ORO if puesto == 1 else tono,UI.TINTA))
		base.custom_minimum_size.y = 95+21*(4-puesto)
		var info = UI.caja(base,2)
		var etiqueta = "%d.º" % puesto
		if s.resultado != "revisar":
			etiqueta = "Victoria" if puesto == 1 else ("Empate" if puesto == 2 else "Derrota")
		for dato in [[etiqueta,22,UI.ORO],[j.nombre,17,tono],["%+d monedas" % s.cambios[i],16,UI.PAPEL]]:
			UI.texto(info,dato[0],dato[1],dato[2]).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var anim = columna.create_tween()
		anim.tween_property(columna,"modulate:a",1.0,.38).from(0.0).set_delay(.1*(4-puesto))
	if s.apuestas:
		for linea in s.mensaje.split("\n"):
			if "apuesta" in linea: UI.texto(lateral,linea,16,UI.ORO)
