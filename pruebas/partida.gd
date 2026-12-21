extends SceneTree

const Motor = preload("res://partida/motor.gd")

func _init():
	seed(9214)
	for rondas in [1,3,4]:
		for i in 30:
			simular(rondas)
	resultados()
	caminos()
	objetos()
	reliquias()
	print("OK · 90 partidas, 21 pruebas, 9 reliquias, mapas, varitas y contadores")
	quit()

func simular(rondas):
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,rondas)
	var vistos = []
	for paso in 1500:
		var s = juego.s
		if s.fase == "fin":
			assert(s.acto == 3 and vistos.size() == rondas*3)
			return
		var opciones = juego.opciones(-1)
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
				assert(not s.prueba in vistos)
				vistos.append(s.prueba)
				if juego.prueba()[1] == "Todos":
					assert(not juego.ejecutar(-1,"revisar"))
					s.marcas = ["2","1","3","4"]
			"jefe": accion = opciones.keys().pick_random()
		assert(juego.ejecutar(quien,accion))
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
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	juego.s.acto = 3
	juego.s.pasos = 6
	juego.avanzar()
	for cruce in [1,3,5]:
		assert(juego.s.fase == "ruta" and juego.activo().pos == cruce)
		assert(juego.rutas().size() == 2)
		assert(juego.ejecutar(0,str(cruce+1)))
	assert(juego.activo().pos == 6 and juego.s.pasos == 0)

func objetos():
	var juego = Motor.new()
	juego.iniciar(Motor.NOMBRES,1)
	var j = juego.activo()
	var s = juego.s
	for i in 3: assert(juego.ejecutar(0,"voluntario"))
	assert(not juego.ejecutar(0,"voluntario"))
	assert(not juego.ejecutar(1,"voluntario"))
	assert(j.chupitos == 3 and j.mana == 3 and not juego.ejecutar(0,"magia"))
	assert(juego.ejecutar(1,"registro_0"))
	assert(not juego.ejecutar(1,"registro_0"))
	assert(s.jugadores[1].chupitos == 1 and s.jugadores[1].mana == 0)
	s.pasos = 2
	juego.avanzar()
	assert(s.fase == "tienda" and juego.ejecutar(0,"Botas"))
	assert(j.oro == 2 and not juego.ejecutar(0,"Botas"))
	s.fase = "jefe"
	assert(juego.ejecutar(-1,"ganar"))
	assert(not j.varita and j.mana == 3)
	j.pos = 5
	s.pasos = 1
	juego.avanzar(22)
	assert(j.varita and j.oro >= 2)
	s.fase = "turno"
	assert(juego.ejecutar(0,"magia") and j.mana == 1)
	j.pos = 3
	s.pasos = 1
	juego.avanzar(4)
	assert(juego.ejecutar(0,"brindar"))
	assert(j.mana == 2 and j.chupitos == 4)
	s.fase = "jefe"
	assert(juego.ejecutar(-1,"perder"))
	for mago in s.jugadores: assert(mago.varita)

func reliquias():
	for tipo in Motor.Reliquias.TIPOS:
		var juego = Motor.new()
		juego.iniciar(Motor.NOMBRES,1)
		var s = juego.s
		var j = juego.activo()
		s.tesoros[0] = {"tipo":tipo,"objeto":"Escudo"}
		s.fase = "reliquia"
		assert(not juego.ejecutar(1,"obtener"))
		if tipo in ["Normal","Avariciosa","Sacrificio","Arcana","Viajera"]:
			assert(not juego.ejecutar(0,"obtener"))
		j.oro = 30
		j.bolsa = ["Escudo"]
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
				assert(juego.ejecutar(0,"dar2") and s.jugadores[2].reliquias == 1)
			_: assert(juego.ejecutar(0,"obtener"))
		assert(not s.tesoros.has(0) and j.reliquias == 1)
		assert(j.oro == 30-Motor.Reliquias.PRECIOS.get(tipo,0))
		if tipo == "Sacrificio": assert(j.bolsa.is_empty())
		if tipo == "Borracha": assert(j.chupitos == 3 and j.mana == 6)
		assert(not juego.ejecutar(0,"obtener"))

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
	assert(s.jugadores[2].oro == 4 and s.jugadores[3].oro == 5)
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
