extends RefCounted

const Mapa = preload("res://partida/mapa.gd")
const Catalogo = preload("res://partida/catalogo.gd")
const TIPOS = ["Normal","Avariciosa","Ludópata","Gemela","Borracha","Desafiadora","Sacrificio","Arcana","Viajera"]
const PRECIOS = {"Normal":20,"Avariciosa":30}
const INFO = {
	"Normal":"Entrega 20 monedas.",
	"Avariciosa":"Entrega 30 monedas.",
	"Ludópata":"Elige cara o cruz. Lanzad una moneda real y registrad el resultado en el portátil.",
	"Gemela":"Elige a otro mago. Al asegurarla, los dos recibiréis una reliquia.",
	"Borracha":"Intercambia tres chupitos, también sin alcohol. Al confirmar se registran los tres y sumas tres de maná.",
	"Desafiadora":"Gana un reto contra los otros tres magos.",
	"Arcana":"Entrega tres puntos de maná.",
	"Viajera":"Recógela gratis si has recorrido al menos 12 pasos."
}

static func repartir(s, objetos: Array, evitar = -1):
	if s.portador >= 0 or not s.tesoros.is_empty(): return
	var lugares = []
	for n in Mapa.LIMITES[s.acto]:
		if n != evitar and n > 0 and Mapa.tipo(n) in ["oro","carta","roja"]:
			lugares.append(n)
	lugares.shuffle()
	if lugares:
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
		s.fase = "avanzar"
		return
	if accion in ["cara","cruz","reto"]:
		s.pronostico = accion
		s.fase = "reto" if accion == "reto" else "moneda"
		return
	var victoria = true
	match tesoro.tipo:
		"Normal","Avariciosa": j.oro -= PRECIOS[tesoro.tipo]
		"Ludópata": victoria = accion == "sale_"+s.pronostico
		"Gemela": tesoro.pareja = int(accion.right(1))
		"Desafiadora": victoria = accion == "superado"
		"Sacrificio": j.bolsa.erase(tesoro.objeto)
		"Arcana": j.mana -= 3
		"Borracha":
			j.chupitos += 3
			j.mana += 3
	s.tesoros.clear()
	if victoria:
		s.portador = s.turno
		s.pendiente = tesoro
		s.evento = "¡%s lleva la copa %s! Protégela hasta tu siguiente turno." % [j.nombre,tesoro.tipo]
	else:
		s.evento = "Intento fallido. La reliquia cambia de lugar."
		repartir(s, objetos, j.pos)
	s.fase = "avanzar"

static func meta(s) -> int:
	if s.portador >= 0: return s.jugadores[s.portador].pos
	return s.tesoros.keys()[0]

static func informacion(s) -> String:
	if s.portador >= 0:
		var j = s.jugadores[s.portador]
		var texto = "%s · La lleva %s. Pasa por su casilla antes de su turno para robarla." % [s.pendiente.tipo,j.nombre]
		if s.pendiente.has("pareja"): texto += " Gemela de " + s.jugadores[s.pendiente.pareja].nombre + "."
		return texto
	var tesoro = s.tesoros[meta(s)]
	return tesoro.tipo + " · " + descripcion(tesoro) + " Protégela hasta tu siguiente turno."

static func interceptar(s) -> bool:
	var j = s.jugadores[s.turno]
	if s.portador == s.turno or j.pos != meta(s): return false
	if s.portador < 0:
		s.fase = "reliquia"
		return true
	var anterior = s.portador
	if s.pendiente.get("pareja",-1) == s.turno: s.pendiente.pareja = anterior
	s.evento = "¡%s roba la copa a %s! Debe conservarla hasta su turno." % [j.nombre,s.jugadores[anterior].nombre]
	s.portador = s.turno
	return false

static func asegurar(s, objetos):
	var j = s.jugadores[s.portador]
	j.reliquias += 1
	s.evento = "¡%s asegura la reliquia %s!" % [j.nombre,s.pendiente.tipo]
	if s.pendiente.has("pareja"):
		var pareja = s.jugadores[s.pendiente.pareja]
		pareja.reliquias += 1
		s.evento += " %s recibe la gemela." % pareja.nombre
	s.portador = -1
	s.pendiente = {}
	if s.fase != "fin": repartir(s,objetos,j.pos)
