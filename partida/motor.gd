extends RefCounted

const Mapa = preload("res://partida/mapa.gd")
const Catalogo = preload("res://partida/catalogo.gd")
const NOMBRES = ["Ámbar", "Menta", "Iris", "Coral"]
const PREMIOS = [6, 4, 3, 2]
const PRECIOS = {"Botas":3, "Escudo":4, "Brújula":5, "Reliquia":10}
const DESCRIPCIONES = {"Botas":"+3 pasos", "Escudo":"bloquea un maleficio", "Brújula":"viaje al mercado", "Reliquia":"una por acto"}
var s: Dictionary

func iniciar(nombres: Array, rondas: int):
	s = {
		"fase":"turno", "acto":1, "ronda":1, "rondas":rondas, "turno":0,
		"jugadores":[], "vistos":[], "prueba":-1, "orden":[], "apuestas":{},
		"marcas":[], "resultado":"", "pasos":0, "anterior":-1, "bonus":0,
		"mensaje":"", "grupo":"", "jefes":0, "pausa":false, "segundos":0,
		"revision":0, "camino":[], "visitada":false
	}
	for i in 4:
		s.jugadores.append({
			"nombre":nombres[i], "pos":0, "oro":5, "reliquias":0, "compra":0,
			"bolsa":[], "mal":"", "victorias":0, "pasos":0, "mana":0, "hechizos":0
		})

func activo() -> Dictionary:
	return s.jugadores[s.turno]

func prueba() -> Array:
	return Catalogo.JUEGOS[s.prueba]

func rutas() -> Array:
	var opciones = Mapa.salidas(activo().pos, s.acto)
	if opciones.size() > 1:
		opciones.erase(s.anterior)
	return opciones

func equipo(lado: int) -> Array:
	match prueba()[1]:
		"2v2": return s.orden.slice(lado * 2, lado * 2 + 2)
		"1v3": return s.orden.slice(1) if lado else [s.orden[0]]
	return [s.orden[lado]]

func nombres_equipo(lado: int) -> String:
	var nombres = []
	for i in equipo(lado):
		nombres.append(s.jugadores[i].nombre)
	return " + ".join(nombres)

func clasificacion() -> Array:
	var lista = s.jugadores.duplicate()
	lista.sort_custom(func(a,b):
		if a.reliquias != b.reliquias:
			return a.reliquias > b.reliquias
		return a.victorias > b.victorias)
	return lista

func titulo() -> String:
	if s.pausa:
		return "Pausa para agua"
	match s.fase:
		"turno": return "Turno de " + activo().nombre
		"ruta": return "Elige camino"
		"tienda": return "El bazar"
		"casilla": return Mapa.ZONAS[activo().pos][2]
		"prueba","confirmar": return prueba()[0]
		"premio": return "Recompensas"
		"jefe": return Catalogo.JEFES[s.acto-1][0]
		"acto": return Mapa.ACTOS[s.acto-1]
		"fin": return "Fin de la partida"
	return ""

func detalle() -> String:
	if s.pausa:
		return "Una hora de juego. Parad para beber agua y estirar las piernas."
	match s.fase:
		"turno":
			return "Dado de %d caras. Consigue 10 monedas y compra una reliquia en el bazar." % (5+s.acto)
		"ruta": return "%s · %d pasos por gastar" % [s.mensaje, s.pasos]
		"tienda": return "Puedes hacer una compra antes de tirar. Tienes %d monedas." % activo().oro
		"prueba":
			var texto = prueba()[1]
			if prueba()[1] != "Todos":
				texto += "   " + nombres_equipo(0) + "  vs  " + nombres_equipo(1)
			return texto + "\n" + prueba()[2]
		"confirmar": return "Revisad el resultado antes de repartir las monedas.\n" + resumen()
		"jefe": return Catalogo.JEFES[s.acto-1][1] + "\nSi falláis, maldición de grupo durante una ronda."
		"fin":
			var primero = clasificacion()[0]
			var ganan = []
			for j in clasificacion():
				if j.reliquias == primero.reliquias and j.victorias == primero.victorias:
					ganan.append(j.nombre)
			return "Victoria de " + " y ".join(ganan) + "\n%d jefes vencidos · %d minijuegos" % [s.jefes, s.rondas*3]
	return s.mensaje

# El anfitrión (-1) puede suplir cualquier mando. Solo se aceptan acciones visibles.
func opciones(id: int) -> Dictionary:
	var botones = {}
	var host = id == -1
	if s.pausa:
		return {"volver":"Reanudar"} if host else {}
	var j = activo()
	if s.fase in ["turno","ruta","tienda","casilla"] and not host and id != s.turno:
		return {}
	match s.fase:
		"turno":
			botones.tirar = "Tirar dado" + ("  +3" if s.bonus else "")
			if not s.visitada:
				botones.tienda = "Visitar el bazar"
			for item in j.bolsa:
				if item == "Botas" and not s.bonus:
					botones.botas = "Botas  ·  +3 pasos"
				if item == "Brújula":
					botones.viajar = "Brújula  ·  ir al mercado"
			if j.mana >= 2 and not s.bonus:
				botones.magia = "Varita de viento  ·  +3 pasos"
		"tienda":
			for item in PRECIOS:
				if j.oro < PRECIOS[item] or (item == "Reliquia" and j.compra == s.acto):
					continue
				botones[item] = "%s (%d) · %s" % [item, PRECIOS[item], DESCRIPCIONES[item]]
			botones.salir = "Salir del bazar"
		"ruta":
			for pos in rutas():
				botones[str(pos)] = Mapa.nombre_ruta(j.pos,pos)
		"casilla": botones.siguiente = "Terminar turno"
		"prueba":
			if host:
				if prueba()[1] == "Todos":
					botones.revisar = "Revisar resultados"
				else:
					botones.a = "Gana " + nombres_equipo(0)
					botones.b = "Gana " + nombres_equipo(1)
					botones.empate = "Empate"
					if prueba()[0] == "Miradas sin reírte":
						botones.nadie = "Pierden ambos"
				botones.cambiar = "Cambiar prueba"
			elif puede_apostar(id):
				botones.apuesta_a = "Apostar 1 por " + nombres_equipo(0)
				botones.apuesta_b = "Apostar 1 por " + nombres_equipo(1)
		"confirmar":
			if host:
				botones.aceptar = "Repartir premios"
				botones.editar = "Corregir"
		"premio","acto":
			if host: botones.seguir = "Continuar"
		"jefe":
			if host:
				botones.ganar = "Jefe derrotado"
				botones.perder = "Hemos fallado"
	return botones

func puede_apostar(id: int) -> bool:
	return prueba()[1] == "1v1" and id in s.orden.slice(2) and not s.apuestas.has(id) and s.jugadores[id].oro > 0

func marcas_validas() -> bool:
	for valor in s.marcas:
		if not valor.is_valid_int() or valor.length() > 7 or int(valor) < 0:
			return false
		if prueba()[3] == "Puesto" and not int(valor) in [1,2,3,4]:
			return false
	return true

func ejecutar(id: int, accion: String) -> bool:
	if not opciones(id).has(accion):
		return false
	var j = activo()
	s.camino = []
	match accion:
		"volver":
			s.pausa = false
			s.segundos = 0
		"tirar":
			var dado = randi_range(1,5+s.acto)
			s.pasos = dado + s.bonus
			s.mensaje = "Dado %d" % dado + (" + 3" if s.bonus else "")
			s.bonus = 0
			s.anterior = -1
			avanzar()
		"botas":
			j.bolsa.erase("Botas")
			s.bonus = 3
		"magia":
			j.mana -= 2
			j.hechizos += 1
			s.bonus = 3
		"viajar":
			j.bolsa.erase("Brújula")
			j.pos = 2
			s.camino = [2]
			s.visitada = false
			s.fase = "tienda"
		"tienda": s.fase = "tienda"
		"salir": s.fase = "turno"
		"siguiente":
			s.visitada = false
			if s.turno < 3:
				s.turno += 1
				s.fase = "turno"
			else:
				sortear()
		"cambiar": sortear()
		"apuesta_a","apuesta_b": s.apuestas[id] = accion.right(1)
		"a","b","empate","nadie","revisar":
			if accion == "revisar" and not marcas_validas():
				return false
			s.resultado = accion
			s.fase = "confirmar"
		"editar": s.fase = "prueba"
		"aceptar": repartir()
		"seguir":
			if s.fase == "acto":
				s.fase = "turno"
			elif s.ronda < s.rondas:
				s.ronda += 1
				s.turno = 0
				s.fase = "turno"
			elif s.acto < 3:
				s.fase = "jefe"
			else:
				s.fase = "fin"
		"ganar","perder":
			if accion == "ganar":
				s.jefes += 1
			else:
				s.grupo = Catalogo.GRUPALES.pick_random()
			s.acto += 1
			s.ronda = 1
			s.turno = 0
			s.fase = "acto"
			for jugador in s.jugadores:
				jugador.mana = 2
			s.mensaje = "Aparecen portales violetas. Recibes una varita de viento. Cada prueba recarga un punto de maná." if s.acto == 2 else "Los tejados se elevan. Sigue las rutas doradas para cruzar el mapa."
		_:
			if s.fase == "tienda":
				j.oro -= PRECIOS[accion]
				if accion == "Reliquia":
					j.compra = s.acto
					j.reliquias += 1
				else:
					j.bolsa.append(accion)
				s.visitada = true
				s.fase = "turno"
			else:
				avanzar(int(accion))
	s.revision += 1
	return true

func avanzar(destino = -1):
	var j = activo()
	while s.pasos > 0:
		var salidas = rutas()
		if destino == -1 and salidas.size() > 1:
			s.fase = "ruta"
			return
		s.anterior = j.pos
		j.pos = destino if destino != -1 else salidas[0]
		destino = -1
		s.camino.append(j.pos)
		j.pasos += 1
		s.pasos -= 1
	s.fase = "casilla"
	s.mensaje += "  ·  " + efecto(j)

func efecto(j):
	match Mapa.ZONAS[j.pos][3]:
		"oro":
			j.oro += 4
			return "Encuentras 4 monedas."
		"carta": return Catalogo.CARTAS.pick_random()
		"tienda":
			j.oro += 3
			return "El mercader te regala 3 monedas para tu próxima compra."
		"salto":
			var destinos = [0,5,8,11,14]
			if s.acto > 1: destinos.append(19)
			if s.acto > 2: destinos.append(22)
			j.pos = destinos.pick_random()
			s.camino.append(j.pos)
			return "La catapulta te lanza hasta " + Mapa.ZONAS[j.pos][2] + "."
		"peaje":
			var pago = mini(j.oro,2)
			j.oro -= pago
			return "Pagas %d monedas de peaje." % pago
		"mal","doble":
			if "Escudo" in j.bolsa:
				j.bolsa.erase("Escudo")
				return "Tu escudo bloquea la maldición."
			if j.mal:
				return "Ya tienes una maldición para la próxima prueba."
			var candidatos = s.jugadores.filter(func(k): return k.nombre != j.nombre and k.mal.is_empty())
			if Mapa.ZONAS[j.pos][3] == "doble" and not candidatos.is_empty():
				var otro = candidatos.pick_random()
				var texto = Catalogo.DOBLES.pick_random()
				j.mal = otro.nombre + " · " + texto
				otro.mal = j.nombre + " · " + texto
			else:
				j.mal = Catalogo.INDIVIDUALES.pick_random()
			return j.mal
	j.oro += 1
	return "Ganas una moneda."

func sortear():
	var disponibles = []
	for i in Catalogo.JUEGOS.size():
		if not i in s.vistos and i != s.prueba:
			disponibles.append(i)
	if disponibles.is_empty():
		s.vistos.clear()
		sortear()
		return
	# Evita que el gran número de pruebas individuales eclipse a los equipos.
	var formatos = {}
	for i in disponibles:
		var formato = Catalogo.JUEGOS[i][1]
		if not formatos.has(formato): formatos[formato] = []
		formatos[formato].append(i)
	s.prueba = formatos.values().pick_random().pick_random()
	s.vistos.append(s.prueba)
	s.orden = [0,1,2,3]
	s.orden.shuffle()
	s.apuestas = {}
	s.marcas = ["","","",""]
	s.fase = "prueba"

func puesto(i: int) -> int:
	if s.resultado == "revisar":
		if prueba()[3] == "Puesto":
			return int(s.marcas[i])
		var lugar = 1
		for valor in s.marcas:
			var diferencia = int(valor)-int(s.marcas[i])
			if diferencia * (-1 if prueba()[3] == "Letras" else 1) > 0:
				lugar += 1
		return lugar
	if s.resultado == "empate": return 2
	if s.resultado == "nadie": return 4
	return 1 if i in equipo(0 if s.resultado == "a" else 1) else 4

func resumen() -> String:
	var lineas = []
	for i in 4:
		if prueba()[1] == "1v1" and i in s.orden.slice(2):
			continue
		var lugar = puesto(i)
		var texto = "%d.º" % lugar
		if s.resultado != "revisar":
			texto = "Gana" if lugar == 1 else ("Empate" if lugar == 2 else "Pierde")
		lineas.append("%s · %s · +%d" % [s.jugadores[i].nombre, texto, PREMIOS[lugar-1]])
	return "\n".join(lineas)

func repartir():
	s.mensaje = resumen()
	for i in 4:
		var j = s.jugadores[i]
		j.mal = ""
		if s.acto > 1: j.mana += 1
		if prueba()[1] == "1v1" and i in s.orden.slice(2):
			if s.apuestas.has(i) and s.resultado != "empate":
				var cambio = 1 if s.apuestas[i] == s.resultado else -1
				j.oro += cambio
				s.mensaje += "\n%s · apuesta %+d" % [j.nombre,cambio]
			continue
		var lugar = puesto(i)
		j.oro += PREMIOS[lugar-1]
		if lugar == 1: j.victorias += 1
	s.grupo = ""
	s.fase = "premio"
