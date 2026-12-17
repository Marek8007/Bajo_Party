extends SceneTree

const Motor = preload("res://partida/motor.gd")

func _init():
	seed(9214)
	for rondas in [1,3,4]:
		for i in 30:
			simular(rondas)
	resultados()
	print("OK · 90 partidas completas, guardado, turnos y 21 pruebas")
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
				if juego.activo().oro >= 10 and opciones.has("tienda") and juego.activo().compra != s.acto:
					accion = "tienda"
				elif opciones.has("magia"): accion = "magia"
			"tienda": accion = "Reliquia"
			"ruta": accion = opciones.keys().pick_random()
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
			assert(j.oro >= 0 and j.reliquias <= juego.s.acto)
	assert(false,"Partida bloqueada")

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
