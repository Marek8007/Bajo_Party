extends SceneTree

const Motor = preload("res://partida/motor.gd")

func _init():
	seed(9214)
	for rondas in [1,3,4,6]:
		for i in 30:
			simular(rondas)
	resultados()
	caminos()
	objetos()
	reliquias()
	duelos()
	persecucion()
	final()
	tablero()
	dados()
	migracion()
	print("OK · 120 partidas, duelos, 21 pruebas, 9 reliquias, mapas, varitas y contadores")
	quit()

func simular(rondas):
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,rondas)
	var vistos = []
	var normales = 0
	for paso in 1500:
		var s = juego.s
		if s.fase == "fin":
			assert(s.acto == 3 and normales == rondas*3)
			return
		var opciones = juego.opciones(-1)
		assert(s.tesoros.size() + int(s.portador >= 0) == 1)
		if s.fase == "casilla":
			assert(opciones.is_empty() and juego.finalizar_turno())
			continue
		assert(not opciones.is_empty())
		var accion = opciones.keys()[0]
		var quien = -1
		match s.fase:
			"turno":
				quien = s.turno
				assert(not juego.ejecutar((quien+1)%4,"tirar"))
				assert(not opciones.has("tienda"))
				if opciones.has("magia"): accion = "magia"
			"tienda":
				assert(Motor.Mapa.tipo(juego.activo().pos)=="tienda")
				accion = opciones.keys().pick_random()
			"ruta": accion = str(juego.rutas().pick_random())
			"prueba":
				assert(s.duelo == (juego.prueba()[1] == "1v1"))
				if not s.duelo:
					if vistos.size() == juego.candidatos().size(): vistos.clear()
					assert(not s.prueba in vistos)
					vistos.append(s.prueba)
					normales += 1
				if juego.prueba()[1] == "Todos":
					assert(not juego.ejecutar(-1,"revisar"))
					s.marcas = ["2","1","3","4"]
			"jefe": accion = opciones.keys().pick_random()
		assert(juego.ejecutar(quien,accion))
		if accion == "tirar":
			assert(s.dado in range(1,11))
			assert("Dado" not in s.mensaje)
		if s.fase != "turno": assert(not juego.opciones(s.turno).has("voluntario"))
		assert(not juego.ejecutar(0,"inventado"))
		var copia = bytes_to_var(var_to_bytes(juego.s))
		assert(copia == juego.s)
		juego.s = copia
		for j in juego.s.jugadores:
			assert(j.oro >= 0 and j.reliquias >= 0 and j.mana >= 0)
	assert(false,"Partida bloqueada")

func caminos():
	for acto in [1,2,3]:
		var cola = [0]
		var visitadas = []
		while cola:
			var n = cola.pop_front()
			if n in visitadas: continue
			visitadas.append(n)
			cola.append_array(Motor.Mapa.salidas(n,acto))
		assert(visitadas.size() == Motor.Mapa.LIMITES[acto])
		for origen in visitadas:
			assert(Motor.Mapa.distancia(origen,0,acto) >= 0)
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	juego.s.acto = 3
	juego.s.tesoros = {25:{"tipo":"Normal"}}
	juego.s.pasos = 11
	juego.avanzar()
	for cruce in [0,3,6,10]:
		assert(juego.s.fase == "ruta" and juego.activo().pos == cruce)
		assert(juego.rutas().size() == 2)
		assert(juego.ejecutar(0,str(cruce+1)))
	assert(juego.activo().pos == 11 and juego.s.pasos == 0)

func objetos():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var j = juego.activo()
	var s = juego.s
	for i in 3: assert(juego.ejecutar(0,"voluntario"))
	assert(not juego.ejecutar(0,"voluntario"))
	assert(not juego.ejecutar(1,"voluntario"))
	assert(j.chupitos == 3 and j.mana == 3 and not juego.ejecutar(0,"magia"))
	assert(j.oro == 10 and s.tesoros.values()[0].tipo == "Normal")
	s.tesoros = {3:{"tipo":"Normal"}}
	assert(not juego.ejecutar(1,"registro_0"))
	assert(s.jugadores[1].chupitos == 0 and s.jugadores[1].mana == 0)
	s.pasos = 2
	juego.avanzar()
	assert(s.fase == "entrada" and not juego.ejecutar(0,"Botas"))
	assert(juego.ejecutar(0,"entrar") and not juego.opciones(0).has("Escudo"))
	assert(s.fase == "tienda" and juego.ejecutar(0,"Botas"))
	assert(j.oro == 7 and not juego.ejecutar(0,"Botas"))
	s.fase = "jefe"
	assert(juego.ejecutar(-1,"ganar"))
	assert(not j.varita and j.mana == 3)
	j.pos = 6
	s.pasos = 1
	juego.avanzar(40)
	assert(not j.varita)
	s.pasos = 2
	juego.avanzar()
	assert(j.varita and j.oro >= 2)
	s.fase = "turno"
	assert(juego.ejecutar(0,"magia") and j.mana == 2 and s.bonus == 3)
	j.pos = 6
	s.pasos = 1
	juego.avanzar(7)
	assert(juego.ejecutar(0,"brindar"))
	assert(j.mana == 3 and j.chupitos == 4)
	s.fase = "jefe"
	assert(juego.ejecutar(-1,"perder"))
	assert(not s.jugadores[1].varita)
	j.pos = 54
	j.oro = 12
	s.pasos = 1
	juego.avanzar(55)
	assert(s.fase == "academia" and juego.ejecutar(0,"Vendaval"))
	assert(j.oro == 0 and "Vendaval" in j.aprendidos)
	s.bonus = 0
	juego.iniciar_turno()
	assert(juego.ejecutar(0,"Vendaval") and s.bonus == 5 and j.mana == 1)
	assert(not juego.ejecutar(0,"Alquimia"))

func reliquias():
	for tipo in Motor.Reliquias.TIPOS:
		var juego = Motor.new()
		juego.iniciar(Motor.NOMBRES,1)
		var s = juego.s
		var j = juego.activo()
		s.tesoros = {0:{"tipo":tipo,"objeto":"Botas"}}
		s.fase = "reliquia"
		s.resuelto = true
		assert(not juego.ejecutar(1,"obtener"))
		if tipo in ["Normal","Avariciosa","Sacrificio","Arcana","Viajera"]:
			assert(not juego.ejecutar(0,"obtener"))
		j.oro = 30
		j.bolsa = ["Botas"]
		j.pasos = 12
		j.mana = 3
		match tipo:
			"Ludópata":
				assert(juego.ejecutar(0,"cara"))
				assert(not juego.ejecutar(0,"sale_cara"))
				assert(juego.ejecutar(-1,"sale_cara"))
			"Desafiadora":
				assert(juego.ejecutar(0,"reto"))
				assert(juego.ejecutar(-1,"superado"))
			"Gemela":
				assert(not juego.ejecutar(0,"dar0"))
				assert(juego.ejecutar(0,"dar2") and s.jugadores[2].reliquias == 0)
			_: assert(juego.ejecutar(0,"obtener"))
		assert(s.tesoros.is_empty() and j.reliquias == 0 and s.portador == 0)
		juego.iniciar_turno()
		assert(s.tesoros.size() == 1 and j.reliquias == 1)
		if tipo == "Gemela": assert(s.jugadores[2].reliquias == 1)
		assert(j.oro == 30-Motor.Reliquias.PRECIOS.get(tipo,0))
		if tipo == "Sacrificio": assert(j.bolsa.is_empty())
		if tipo == "Borracha": assert(j.chupitos == 3 and j.mana == 6)
		assert(not juego.ejecutar(0,"obtener"))

func duelos():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var s = juego.s
	s.turno = 3
	s.jugadores[3].pos = 3
	s.pasos = 1
	s.grupo = "Maldición"
	juego.avanzar(4)
	assert(s.fase == "rival")
	assert(not juego.ejecutar(0,"rival_2"))
	assert(not juego.ejecutar(3,"rival_3"))
	assert(juego.ejecutar(3,"rival_2"))
	for i in 12:
		assert(juego.prueba()[1] == "1v1" and s.orden.slice(0,2) == [3,2])
		assert(juego.ejecutar(-1,"cambiar"))
	var revision = s.revision
	assert(juego.ejecutar(0,"apuesta_a") and juego.ejecutar(1,"apuesta_b"))
	assert(s.revision == revision)
	assert(juego.ejecutar(-1,"a") and juego.ejecutar(-1,"aceptar"))
	assert(s.jugadores[3].oro == 10 + Motor.PREMIO_DUELO and s.jugadores[2].oro == 2)
	assert(s.jugadores[0].oro == 11 and s.jugadores[1].oro == 9)
	assert(s.grupo and s.duelos == 1)
	assert(juego.ejecutar(-1,"seguir") and s.fase == "casilla")
	assert(juego.finalizar_turno() and not s.duelo and juego.prueba()[1] != "1v1")

func resultados():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var s = juego.s
	s.fase = "prueba"
	s.orden = [0,1,2,3]
	s.prueba = 2
	s.marcas = ["4","0","0","2"]
	assert(juego.ejecutar(-1,"revisar"))
	assert(juego.puesto(1)==1 and juego.puesto(3)==3)
	assert(juego.ejecutar(-1,"editar"))
	s.prueba = 20
	assert(not juego.ejecutar(0,"apuesta_a"))
	assert(juego.ejecutar(2,"apuesta_a"))
	assert(not juego.ejecutar(2,"apuesta_b"))
	assert(juego.ejecutar(-1,"nadie"))
	assert(juego.ejecutar(-1,"aceptar"))
	assert(s.jugadores[2].oro == 9 and s.jugadores[3].oro == 10)
	s.pausa = true
	assert(not juego.ejecutar(-1,"seguir"))
	assert(juego.ejecutar(-1,"volver"))
	for n in Motor.Catalogo.JUEGOS.size():
		s.prueba = n
		s.fase = "prueba"
		var accion = "revisar" if juego.prueba()[1]=="Todos" else "a"
		s.marcas = ["1","2","3","4"]
		assert(juego.ejecutar(-1,accion))
		assert(juego.ejecutar(-1,"aceptar"))
		assert(not juego.ejecutar(-1,"aceptar"))

func persecucion():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var s = juego.s
	s.tesoros = {1:{"tipo":"Normal"}}
	s.pasos = 3
	juego.activo().oro = 20
	juego.avanzar()
	assert(s.fase == "reliquia" and s.pasos == 2)
	juego.cargar(s)
	s = juego.s
	assert(juego.ejecutar(0,"obtener"))
	assert(s.portador == 0 and juego.activo().pos == 3 and juego.activo().oro == 4)
	assert(juego.finalizar_turno())
	s.pasos = 4
	s.resuelto = false
	juego.avanzar()
	assert(s.portador == 1 and s.fase == "ruta")
	assert(juego.ejecutar(1,"24"))
	assert(juego.finalizar_turno())
	s.pasos = 2
	juego.activo().pos = 3
	juego.avanzar(24)
	assert(s.portador == 2 and juego.activo().pos == 25)
	s.turno = 0
	juego.iniciar_turno()
	assert(s.portador == 2)
	s.turno = 2
	juego.iniciar_turno()
	assert(s.portador == -1 and juego.activo().reliquias == 1)
	s.fase = "prueba"
	s.orden = [0,1,2,3]
	s.prueba = 20
	s.duelo = true
	s.jugadores[0].oro = 3
	s.jugadores[1].oro = 8
	assert(juego.ejecutar(-1,"b") and juego.ejecutar(-1,"aceptar"))
	assert(s.jugadores[0].oro == 0 and s.jugadores[1].oro == 11)

func final():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var s = juego.s
	s.jugadores[0].pasos = 12
	s.jugadores[1].chupitos = 1
	s.jugadores[2].hechizos = 2
	s.jugadores[2].victorias = 3
	s.tesoros.clear()
	s.portador = 3
	s.pendiente = {"tipo":"Normal"}
	juego.cerrar_partida()
	juego.cargar(s)
	juego.cerrar_partida()
	assert(juego.s.distinciones.size() == 5)
	assert(juego.s.jugadores.map(func(j): return j.reliquias) == [2,2,3,2])
	assert(juego.clasificacion()[0].nombre == "Iris")

func tablero():
	var mapa = Motor.Mapa
	assert(mapa.ZONAS.size() == mapa.LIMITES[3])
	var tipos = range(104).map(func(n): return Motor.Mapa.tipo(n))
	assert(tipos.count("oro") == 50 and tipos.count("roja") == 12)
	assert(not tipos.has("cruce") and tipos.count("academia") == 1)
	assert(tipos.count("varita") == 3)
	for limites in [[40,45],[45,54],[54,68]]:
		assert(tipos.slice(limites[0],limites[1]).count("varita") == 1)
	for origen in [6,12,18]:
		assert(not mapa.PORTALES[origen] in mapa.salidas(origen,1))
		assert(mapa.PORTALES[origen] in mapa.salidas(origen,2))
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var j = juego.activo()
	j.pos = 5
	j.oro = 2
	juego.efecto(j)
	assert(j.oro == 0)

func dados():
	var juego = Motor.new()
	for acto in [1,2,3]:
		var caras = {}
		for i in 200:
			juego.iniciar(Motor.NOMBRES,1)
			juego.s.acto = acto
			assert(juego.ejecutar(0,"tirar"))
			caras[juego.s.dado] = true
		assert(caras.size() == 10 and caras.keys().min() == 1 and caras.keys().max() == 10)

func migracion():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var s = juego.s
	s.version = 3
	s.mensaje = "Dado 6  ·  Encuentras 4 monedas."
	s.fase = "reliquia"
	s.jugadores[0].pos = 1
	s.tesoros = {1:{"tipo":"Normal"}}
	s.jugadores[0].oro = 25
	juego.cargar(s)
	assert(juego.s.version == 4 and "Dado" not in juego.s.mensaje)
	assert(juego.ejecutar(0,"obtener"))
	assert(juego.activo().oro == 5 and juego.s.portador == 0)
