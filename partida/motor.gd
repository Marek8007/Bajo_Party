extends RefCounted

const Mapa = preload("res://partida/mapa.gd")
const Catalogo = preload("res://partida/catalogo.gd")
const Reliquias = preload("res://partida/reliquias.gd")
const NOMBRES = ["Ámbar", "Menta", "Iris", "Coral"]
const PREMIOS = [6, 4, 3, 2]
const PRECIOS = {"Botas":3, "Brújula":5}
const DESCRIPCIONES = {"Botas":"Suma tres pasos a una tirada.", "Brújula":"Suma un paso a una tirada."}
const PREMIO_DUELO = 8
const CLASES = {"Vendaval":12,"Alquimia":8}
const CONJUROS = {
	"Viento":"+3 pasos · 1 maná",
	"Vendaval":"+5 pasos · 2 maná",
	"Alquimia":"+6 monedas · 2 maná"
}
const DISTINCIONES = {"pasos":"Más pasos","oro":"Más monedas","chupitos":"Más chupitos","victorias":"Más victorias","hechizos":"Más hechizos"}
var s: Dictionary

func iniciar(nombres: Array, rondas: int):
	s = {
		"fase":"turno", "acto":1, "ronda":1, "rondas":rondas, "turno":0,
		"jugadores":[], "vistos":[], "prueba":-1, "orden":[], "apuestas":{},
		"marcas":[], "resultado":"", "pasos":0, "anterior":-1, "bonus":0,
		"mensaje":"", "grupo":"", "jefes":0, "pausa":false, "segundos":0,
		"revision":0, "camino":[]
	}
	for i in 4:
		s.jugadores.append({
			"nombre":nombres[i], "pos":0, "oro":10, "reliquias":0, "color":i, "modelo":i,
			"bolsa":[], "mal":"", "victorias":0, "pasos":0, "mana":0, "hechizos":0
		})
	preparar()

func preparar():
	actualizar_reglas()
	s.duelo = false
	s.duelos = 0
	s.mazo = Reliquias.TIPOS.duplicate()
	s.mazo.erase("Normal")
	s.mazo.shuffle()
	s.mazo.append("Normal")
	s.tesoros = {}
	s.voluntarios = 0
	s.dado = 0
	s.pronostico = ""
	for j in s.jugadores:
		j.varita = false
		j.chupitos = 0
	Reliquias.repartir(s,PRECIOS.keys())

func actualizar_reglas():
	s.version = 4
	s.portador = -1
	s.pendiente = {}
	s.evento = ""
	s.resuelto = false
	s.distinciones = []
	s.cambios = {}
	s.conjuro = false
	for j in s.jugadores: j.aprendidos = []

func cargar(datos):
	s = datos.duplicate(true)
	var version = s.get("version",1)
	if version >= 4: return
	actualizar_reglas()
	if s.fase in ["moneda","reto","reliquia"]: s.resuelto = true
	if s.mensaje.begins_with("Dado "): s.mensaje = s.mensaje.split("  ·  ")[-1] if "  ·  " in s.mensaje else ""
	if version == 3: return
	var original = not s.has("version")
	if original:
		preparar()
		if s.fase == "tienda": s.fase = "turno"
	for i in 4:
		var j = s.jugadores[i]
		j.color = i
		j.modelo = i
		if original:
			j.pos = Mapa.ANTERIORES[j.pos]
			j.varita = s.acto >= 2
		j.pos = Mapa.VERSION_DOS[j.pos]
	var posicion = datos.jugadores[s.turno].pos
	if not original and s.tesoros:
		var lugar = posicion if s.fase in ["moneda","reto","reliquia"] else s.tesoros.keys()[0]
		var tesoro = s.tesoros[lugar]
		if tesoro.get("objeto") == "Escudo": tesoro.objeto = "Botas"
		var destino = Mapa.VERSION_DOS[lugar]
		if Mapa.tipo(destino) not in ["oro","carta","roja"]:
			destino = 1
			if s.fase in ["moneda","reto","reliquia"]: activo().pos = destino
		s.tesoros = {destino:tesoro}
	s.duelo = false
	s.duelos = 0
	s.camino = []
	s.anterior = -1
	if s.fase == "ruta": avanzar()

func activo() -> Dictionary:
	return s.jugadores[s.turno]

func prueba() -> Array:
	return Catalogo.JUEGOS[s.prueba]

func rutas() -> Array:
	return Mapa.salidas(activo().pos, s.acto)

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
	lista.sort_custom(func(a,b): return a.reliquias > b.reliquias)
	return lista

func titulo() -> String:
	if s.pausa:
		return "Pausa para agua"
	match s.fase:
		"turno": return "Turno de " + activo().nombre
		"ruta": return "Elige camino"
		"entrada": return "¿Quieres entrar en la tienda?"
		"rival": return "Elige a tu rival"
		"tienda": return "El bazar"
		"academia": return "Tienda mágica"
		"casilla": return Mapa.nombre(activo().pos)
		"brindis": return "Brindis"
		"reliquia": return "Reliquia " + s.tesoros[activo().pos].tipo
		"moneda": return "Cara o cruz"
		"reto": return activo().nombre + " contra el resto"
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
			return "Prepara tu jugada · 1 a 10 pasos"
		"entrada": return "%s · %d monedas" % [activo().nombre,activo().oro]
		"rival": return "Reto 1v1 · El perdedor paga al ganador hasta %d monedas." % PREMIO_DUELO
		"ruta": return "%s · %d %s" % [activo().nombre, s.pasos, "paso restante" if s.pasos == 1 else "pasos restantes"]
		"academia": return "%d monedas · Aprende un hechizo permanente. Para usarlo necesitas varita." % activo().oro
		"tienda": return "%s · %d monedas disponibles. Elige un objeto." % [activo().nombre,activo().oro]
		"brindis": return "Puedes registrar un chupito con la bebida que elijas. Suma un punto de maná."
		"reliquia": return Reliquias.informacion(s) + "\nTe quedan %d pasos." % s.pasos
		"moneda": return "%s ha elegido %s. Lanzad la moneda y anotad qué ha salido." % [activo().nombre,s.pronostico]
		"reto": return Reliquias.reto()
		"prueba":
			var texto = prueba()[1]
			if prueba()[1] != "Todos":
				texto += "   " + nombres_equipo(0) + "  vs  " + nombres_equipo(1)
			if s.duelo: texto += "\nEl perdedor paga hasta %d monedas" % PREMIO_DUELO
			return texto + "\n" + prueba()[2]
		"confirmar": return "Revisad el resultado antes de repartir las monedas.\n" + resumen()
		"jefe": return Catalogo.JEFES[s.acto-1][1] + "\nSi falláis, maldición de grupo durante una ronda."
		"fin":
			var primero = clasificacion()[0]
			var ganan = []
			for j in clasificacion():
				if j.reliquias == primero.reliquias:
					ganan.append(j.nombre)
			return "Victoria de " + " y ".join(ganan) + "\n%d jefes vencidos · %d minijuegos · %d duelos" % [s.jefes, s.rondas*3, s.duelos]
	return s.mensaje

# El anfitrión (-1) puede suplir cualquier mando. Solo se aceptan acciones visibles.
func opciones(id: int) -> Dictionary:
	var botones = {}
	var host = id == -1
	if s.pausa:
		return {"volver":"Reanudar"} if host else {}
	var j = activo()
	if s.fase in ["turno","ruta","tienda","academia","casilla","reliquia","brindis","rival","entrada"] and not host and id != s.turno:
		return {}
	match s.fase:
		"turno":
			botones.tirar = "Tirar dado" + ("  +%d" % s.bonus if s.bonus else "")
			if s.voluntarios < 3: botones.voluntario = "+1   %d/3" % s.voluntarios
			for item in j.bolsa:
				if item == "Botas" and not s.bonus:
					botones.botas = "Botas  ·  +3 pasos"
				if item == "Brújula" and not s.bonus:
					botones.viajar = "Brújula  ·  +1 paso"
			if j.varita and not s.conjuro:
				if j.mana >= 1 and not s.bonus: botones.magia = "Viento · " + CONJUROS.Viento
				if j.mana >= 2:
					for nombre in j.aprendidos:
						if nombre != "Vendaval" or not s.bonus:
							botones[nombre] = nombre + " · " + CONJUROS[nombre]
		"academia":
			for nombre in CLASES:
				if j.oro >= CLASES[nombre] and nombre not in j.aprendidos:
					botones[nombre] = "%s (%d) · %s" % [nombre,CLASES[nombre],CONJUROS[nombre]]
			botones.salir = "Salir de la tienda mágica"
		"reliquia": return Reliquias.botones(s)
		"entrada": return {"entrar":"Sí, entrar","salir":"Seguir de largo"}
		"rival":
			for i in 4:
				if i != s.turno: botones["rival_"+str(i)] = "Retar a " + s.jugadores[i].nombre
		"moneda":
			if host: return {"sale_cara":"Ha salido cara","sale_cruz":"Ha salido cruz"}
		"reto":
			if host: return {"superado":"Gana el solista","fallido":"Gana el trío"}
		"brindis":
			return {"brindar":"Confirmar · +1 maná","pasar":"Pasar"}
		"tienda":
			for item in PRECIOS:
				if j.oro < PRECIOS[item]:
					continue
				botones[item] = "%s (%d) · %s" % [item, PRECIOS[item], DESCRIPCIONES[item]]
			botones.salir = "Salir del bazar"
		"ruta":
			for pos in rutas():
				botones[str(pos)] = str(botones.size()+1) + "  " + Mapa.nombre_ruta(j.pos,pos)
				if s.portador == s.turno: continue
				var pasos = 1 + Mapa.distancia(pos,Reliquias.meta(s),s.acto)
				botones[str(pos)] += " · Reliquia a %d" % pasos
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
	s.evento = ""
	var j = activo()
	s.camino = []
	match accion:
		"volver":
			s.pausa = false
			s.segundos = 0
		"tirar":
			s.dado = randi_range(1,10)
			s.pasos = s.dado + s.bonus
			s.mensaje = ""
			s.resuelto = false
			s.bonus = 0
			s.anterior = -1
			avanzar()
		"botas":
			j.bolsa.erase("Botas")
			s.bonus = 3
		"magia","Vendaval","Alquimia":
			if s.fase == "academia":
				j.oro -= CLASES[accion]
				j.aprendidos.append(accion)
				s.mensaje = "Aprendes %s. %s" % [accion,CONJUROS[accion]]
				s.fase = "casilla"
			else:
				s.conjuro = true
				j.mana -= 1 if accion == "magia" else 2
				j.hechizos += 1
				if accion == "Alquimia": j.oro += 6
				else: s.bonus = 3 if accion == "magia" else 5
		"viajar":
			j.bolsa.erase("Brújula")
			s.bonus = 1
		"voluntario","brindar":
			j.chupitos += 1
			j.mana += 1
			if accion == "voluntario":
				s.voluntarios += 1
			else:
				s.mensaje += "\nBrindis registrado · +1 maná."
				s.fase = "casilla"
		"entrar": s.fase = "tienda"
		"salir","pasar": s.fase = "casilla"
		"cambiar": sortear()
		"apuesta_a","apuesta_b":
			# Cada espectador conserva su única apuesta hasta el cierre del duelo.
			s.apuestas[id] = accion.right(1)
			return true
		"a","b","empate","nadie","revisar":
			if accion == "revisar" and not marcas_validas():
				return false
			s.resultado = accion
			s.fase = "confirmar"
		"editar": s.fase = "prueba"
		"aceptar": repartir()
		"seguir":
			if s.duelo:
				s.duelo = false
				s.fase = "casilla"
			elif s.fase == "acto":
				iniciar_turno()
			elif s.ronda < s.rondas:
				s.ronda += 1
				s.turno = 0
				iniciar_turno()
			elif s.acto < 3:
				s.fase = "jefe"
			else:
				cerrar_partida()
		"ganar","perder":
			if accion == "ganar":
				s.jefes += 1
			else:
				s.grupo = Catalogo.GRUPALES.pick_random()
			s.acto += 1
			s.ronda = 1
			s.turno = 0
			s.fase = "acto"
			s.mensaje = "Se han abierto tres portales. Cada isla tiene una casilla de varita. Busca la tienda mágica en la isla oriental."
			if s.acto == 3:
				s.mensaje = "Las piedras emergen del vacío. Usa las constelaciones para viajar entre ellas."
		_:
			if s.fase == "rival":
				s.duelo = true
				var rival = int(accion.right(1))
				s.orden = [s.turno,rival]
				for i in 4:
					if i != rival and i != s.turno: s.orden.append(i)
				sortear()
			elif s.fase in ["reliquia","moneda","reto"]:
				Reliquias.resolver(s,accion,PRECIOS.keys())
				if s.fase == "avanzar": avanzar()
			elif s.fase == "tienda":
				j.oro -= PRECIOS[accion]
				j.bolsa.append(accion)
				s.mensaje += "\nHas comprado " + accion + "."
				s.fase = "casilla"
			else:
				avanzar(int(accion))
	s.revision += 1
	return true

func finalizar_turno() -> bool:
	if s.pausa or s.fase != "casilla": return false
	s.evento = ""
	s.camino = []
	s.revision += 1
	if s.turno < 3:
		s.turno += 1
		iniciar_turno()
	else:
		sortear()
	return true

func iniciar_turno():
	s.fase = "turno"
	s.voluntarios = 0
	s.conjuro = false
	if s.turno == s.portador: Reliquias.asegurar(s,PRECIOS.keys())

func cerrar_partida():
	if s.fase == "fin": return
	s.fase = "fin"
	if s.portador >= 0: Reliquias.asegurar(s,PRECIOS.keys())
	s.tesoros.clear()
	for atributo in DISTINCIONES:
		var record = s.jugadores.map(func(j): return j[atributo]).max()
		if record == 0: continue
		var nombres = []
		for j in s.jugadores:
			if j[atributo] == record:
				j.reliquias += 1
				nombres.append(j.nombre)
		s.distinciones.append("%s (%d)  ·  %s" % [DISTINCIONES[atributo],record,", ".join(nombres)])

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
		if Reliquias.interceptar(s): return
	s.fase = "casilla"
	if not s.resuelto:
		s.mensaje = efecto(j)
	s.resuelto = s.fase == "reliquia"

func efecto(j):
	match Mapa.tipo(j.pos):
		"oro":
			j.oro += 4
			return "Encuentras 4 monedas."
		"carta": return Catalogo.CARTAS.pick_random()
		"tienda":
			s.fase = "entrada"
			return "Visita al bazar."
		"duelo":
			s.fase = "rival"
			return "Reto 1v1."
		"brindis":
			s.fase = "brindis"
			return "Brindis."
		"salto":
			var destinos = [0,5,8,12,23]
			if s.acto > 1: destinos.append(48)
			if s.acto > 2: destinos.append(86)
			j.pos = destinos.pick_random()
			s.camino.append(j.pos)
			Reliquias.interceptar(s)
			return "La catapulta te lanza hasta " + Mapa.nombre(j.pos) + "."
		"roja":
			var pago = mini(j.oro,3)
			j.oro -= pago
			return "Pierdes %d monedas." % pago
		"varita":
			if j.varita:
				j.mana += 1
				return "Recargas tu varita · +1 maná."
			j.varita = true
			return "¡Recibes tu varita y aprendes Viento! +3 pasos por 1 de maná."
		"academia":
			s.fase = "academia"
			return "Descubres la tienda mágica."
		"mal","doble":
			if "Escudo" in j.bolsa:
				j.bolsa.erase("Escudo")
				return "Tu escudo bloquea la maldición."
			if j.mal:
				return "Ya tienes una maldición para la próxima prueba."
			var candidatos = s.jugadores.filter(func(k): return k.nombre != j.nombre and k.mal.is_empty())
			if Mapa.tipo(j.pos) == "doble" and not candidatos.is_empty():
				var otro = candidatos.pick_random()
				var texto = Catalogo.DOBLES.pick_random()
				j.mal = otro.nombre + " · " + texto
				otro.mal = j.nombre + " · " + texto
			else:
				j.mal = Catalogo.INDIVIDUALES.pick_random()
			return j.mal
	j.oro += 1
	return "Ganas una moneda."

func candidatos() -> Array:
	var lista = []
	for i in Catalogo.JUEGOS.size():
		if (Catalogo.JUEGOS[i][1] == "1v1") == s.duelo:
			lista.append(i)
	return lista

func sortear():
	var grupo = candidatos()
	var disponibles = grupo.filter(func(i): return not i in s.vistos and i != s.prueba)
	if disponibles.is_empty():
		for i in grupo: s.vistos.erase(i)
		disponibles = grupo.duplicate()
		if disponibles.size() > 1: disponibles.erase(s.prueba)
	# Evita que el gran número de pruebas individuales eclipse a los equipos.
	var formatos = {}
	for i in disponibles:
		var formato = Catalogo.JUEGOS[i][1]
		if not formatos.has(formato): formatos[formato] = []
		formatos[formato].append(i)
	s.prueba = formatos.values().pick_random().pick_random()
	s.vistos.append(s.prueba)
	if not s.duelo:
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

func premio(lugar):
	if not s.duelo: return PREMIOS[lugar-1]
	if s.resultado not in ["a","b"]: return 0
	var perdedor = s.orden[1 if s.resultado == "a" else 0]
	var importe = mini(PREMIO_DUELO,s.jugadores[perdedor].oro)
	return importe if lugar == 1 else -importe

func resumen() -> String:
	var lineas = []
	for i in 4:
		if prueba()[1] == "1v1" and i in s.orden.slice(2):
			continue
		var lugar = puesto(i)
		var texto = "%d.º" % lugar
		if s.resultado != "revisar":
			texto = "Gana" if lugar == 1 else ("Empate" if lugar == 2 else "Pierde")
		lineas.append("%s · %s · %+d" % [s.jugadores[i].nombre, texto, premio(lugar)])
	return "\n".join(lineas)

func repartir():
	s.mensaje = resumen()
	s.cambios = {}
	# Fijar el importe antes de cambiar el saldo del perdedor.
	for i in 4:
		if not s.duelo or i in s.orden.slice(0,2): s.cambios[i] = premio(puesto(i))
	for i in 4:
		var j = s.jugadores[i]
		if not s.duelo: j.mal = ""
		if prueba()[1] == "1v1" and i in s.orden.slice(2):
			if s.apuestas.has(i) and s.resultado != "empate":
				var cambio = 1 if s.apuestas[i] == s.resultado else -1
				j.oro += cambio
				s.mensaje += "\n%s · apuesta %+d" % [j.nombre,cambio]
			continue
		var lugar = puesto(i)
		j.oro += s.cambios[i]
		if lugar == 1: j.victorias += 1
	if s.duelo: s.duelos += 1
	else: s.grupo = ""
	s.fase = "premio"
