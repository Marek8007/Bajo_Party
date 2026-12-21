extends RefCounted

const Mapa = preload("res://partida/mapa.gd")
const Catalogo = preload("res://partida/catalogo.gd")
const TIPOS = ["Normal","Avariciosa","Ludópata","Gemela","Borracha","Desafiadora","Sacrificio","Arcana","Viajera"]
const PRECIOS = {"Normal":20,"Avariciosa":30}
const INFO = {
	"Normal":"Entrega 20 monedas.",
	"Avariciosa":"Entrega 30 monedas.",
	"Ludópata":"Elige cara o cruz. Lanzad una moneda real y registrad el resultado en el portátil.",
	"Gemela":"Elige a otro mago. Los dos recibiréis una reliquia.",
	"Borracha":"Intercambia tres chupitos, también sin alcohol. Al confirmar se registran los tres y sumas tres de maná.",
	"Desafiadora":"Gana un reto contra los otros tres magos.",
	"Arcana":"Entrega tres puntos de maná.",
	"Viajera":"Recógela gratis si has recorrido al menos 12 pasos."
}

static func repartir(s, objetos: Array, evitar = -1):
	var lugares = []
	for n in Mapa.LIMITES[s.acto]:
		if n != evitar and n > 0 and Mapa.tipo(n) in ["oro","carta","peaje"] and not s.tesoros.has(n):
			lugares.append(n)
	lugares.shuffle()
	while s.tesoros.size() < s.acto+2 and lugares:
		if s.mazo.is_empty():
			s.mazo = TIPOS.duplicate()
			s.mazo.shuffle()
		var tipo = s.mazo.pop_back()
		var tesoro = {"tipo":tipo}
		if tipo == "Sacrificio":
			tesoro.objeto = objetos.pick_random()
		s.tesoros[lugares.pop_back()] = tesoro

static func descripcion(tesoro) -> String:
	if tesoro.tipo == "Sacrificio":
		return "Sacrifica el objeto «%s» de tu inventario." % tesoro.objeto
	return INFO[tesoro.tipo]

static func reto() -> String:
	for ficha in Catalogo.JUEGOS:
		if ficha[1] == "1v3":
			return ficha[0] + " · " + ficha[2]
	return ""

static func botones(s) -> Dictionary:
	var j = s.jugadores[s.turno]
	var tesoro = s.tesoros[j.pos]
	var opciones = {}
	match tesoro.tipo:
		"Normal","Avariciosa":
			if j.oro >= PRECIOS[tesoro.tipo]:
				opciones.obtener = "Pagar %d monedas" % PRECIOS[tesoro.tipo]
		"Ludópata":
			opciones.cara = "Apuesto por cara"
			opciones.cruz = "Apuesto por cruz"
		"Gemela":
			for i in 4:
				if i != s.turno:
					opciones["dar"+str(i)] = "Compartir con " + s.jugadores[i].nombre
		"Borracha": opciones.obtener = "Confirmar y anotar los tres"
		"Desafiadora": opciones.reto = "Aceptar el reto"
		"Sacrificio":
			if tesoro.objeto in j.bolsa:
				opciones.obtener = "Entregar " + tesoro.objeto
		"Arcana":
			if j.mana >= 3: opciones.obtener = "Entregar 3 de maná"
		"Viajera":
			if j.pasos >= 12: opciones.obtener = "Recoger"
	opciones.dejar = "Dejar la reliquia"
	return opciones

static func resolver(s, accion: String, objetos: Array):
	var j = s.jugadores[s.turno]
	var tesoro = s.tesoros[j.pos]
	if accion == "dejar":
		s.fase = "casilla"
		return
	if accion in ["cara","cruz","reto"]:
		s.pronostico = accion
		s.fase = "reto" if accion == "reto" else "moneda"
		return
	var victoria = true
	match tesoro.tipo:
		"Normal","Avariciosa": j.oro -= PRECIOS[tesoro.tipo]
		"Ludópata": victoria = accion == "sale_"+s.pronostico
		"Gemela": s.jugadores[int(accion.right(1))].reliquias += 1
		"Desafiadora": victoria = accion == "superado"
		"Sacrificio": j.bolsa.erase(tesoro.objeto)
		"Arcana": j.mana -= 3
		"Borracha":
			j.chupitos += 3
			j.mana += 3
	if victoria:
		j.reliquias += 1
		s.mensaje += "\nReliquia %s conseguida." % tesoro.tipo
	else:
		s.mensaje += "\nIntento fallido. La reliquia cambia de lugar."
	s.tesoros.erase(j.pos)
	repartir(s, objetos, j.pos)
	s.fase = "casilla"
