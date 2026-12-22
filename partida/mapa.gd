extends RefCounted

const ACTOS = ["El bajo dormido", "Los portales", "El firmamento roto"]
const LIMITES = [0,40,68,104]
const CENTRO = Vector2(660,355)
const TIPOS = {
	"oro":"Tesoro", "carta":"Pregunta", "tienda":"Tienda", "cruce":"Cruce",
	"salto":"Catapulta", "mal":"Maldición", "doble":"Enlace", "peaje":"Peaje",
	"brindis":"Brindis", "duelo":"Reto"
}
# El recorrido exterior del prado y los caminos del bosque comparten cruces.
const ZONAS = [
	[660,513,"oro"],[578,508,"carta"],[501,493,"tienda"],[431,471,"cruce"],
	[381,438,"duelo"],[348,398,"oro"],[337,352,"mal"],[349,304,"brindis"],
	[382,263,"oro"],[433,232,"carta"],[505,210,"cruce"],[579,197,"tienda"],
	[661,192,"oro"],[743,198,"doble"],[820,213,"duelo"],[890,235,"oro"],
	[943,266,"peaje"],[977,309,"cruce"],[984,355,"tienda"],[969,404,"salto"],
	[935,444,"brindis"],[887,475,"carta"],[816,498,"mal"],[739,509,"oro"],
	[482,429,"oro"],[456,379,"doble"],[467,325,"cruce"],[497,271,"tienda"],
	[566,252,"mal"],[653,258,"duelo"],[744,250,"brindis"],[844,278,"oro"],
	[889,328,"carta"],[864,380,"cruce"],[809,418,"oro"],[751,458,"tienda"],
	[555,348,"peaje"],[642,351,"cruce"],[713,311,"salto"],[788,346,"duelo"],
	# Isla pequeña al oeste.
	[220,403,"oro"],[148,426,"tienda"],[113,350,"duelo"],[149,279,"mal"],[220,302,"carta"],
	# Isla mediana al norte, con un camino que vuelve bajo el arco.
	[540,121,"carta"],[468,73,"cruce"],[526,27,"tienda"],[607,22,"oro"],
	[692,31,"duelo"],[761,76,"doble"],[701,119,"oro"],[560,76,"peaje"],[632,79,"brindis"],
	# Isla oriental con dos circuitos.
	[1070,352,"cruce"],[1065,279,"tienda"],[1086,217,"mal"],[1152,181,"oro"],
	[1224,228,"cruce"],[1249,307,"duelo"],[1250,389,"carta"],[1218,469,"salto"],
	[1147,516,"oro"],[1082,456,"tienda"],[1140,300,"brindis"],[1164,365,"cruce"],
	[1144,431,"doble"],[1072,406,"duelo"]
]
const DESVIOS = {3:24,10:28,17:32,26:36,29:37,33:37,37:0,46:52,54:67,57:64,65:60}
const RETORNOS = {
	23:0,27:9,31:16,35:22,39:32,38:39,
	44:8,51:15,53:49,63:21,66:62,67:65,103:68
}
const PORTALES = {6:40,44:8,12:45,51:15,18:54,63:21}
const PUENTES = {0:68,72:3,42:77,81:9,49:86,90:16,58:95,100:22}
const ROCAS = ["oro","mal","duelo","carta","cruce","tienda","oro","brindis","salto"]
const ANTERIORES = [0,1,2,3,11,6,8,9,12,13,14,15,16,18,19,21,20,22,26,30,33,34,38,42]
const VERSION_DOS = [
	0,1,2,3,7,6,6,11,12,13,21,19,18,18,22,20,16,23,25,24,27,38,
	40,44,41,43,53,48,61,47,57,55,56,66,68,71,73,75,91,95,96,98,86,89,82,79
]

static func posicion(n: int) -> Vector2:
	if n < LIMITES[2]:
		return Vector2(ZONAS[n][0],ZONAS[n][1])
	var angulo = TAU*(n-LIMITES[2])/36.0
	return CENTRO + Vector2(-735*sin(angulo),487*cos(angulo))

static func tipo(n: int) -> String:
	if n >= LIMITES[2]: return ROCAS[(n-LIMITES[2])%ROCAS.size()]
	return ZONAS[n][2]

static func nombre(n: int) -> String:
	return TIPOS[tipo(n)]

static func es_isla(n: int) -> bool:
	return n >= LIMITES[1] and n < LIMITES[2]

static func salidas(pos: int, acto: int) -> Array:
	var rutas = [RETORNOS.get(pos,pos+1)]
	if DESVIOS.has(pos): rutas.append(DESVIOS[pos])
	if acto >= 2 and PORTALES.has(pos) and not RETORNOS.has(pos):
		rutas.append(PORTALES[pos])
	if acto == 3 and PUENTES.has(pos): rutas.append(PUENTES[pos])
	return rutas

static func nombre_ruta(pos: int, destino: int) -> String:
	var etiqueta = nombre(destino)
	if destino == PORTALES.get(pos): etiqueta = "Portal · " + etiqueta
	if destino == PUENTES.get(pos): etiqueta = "Constelación · " + etiqueta
	var delta = posicion(destino)-posicion(pos)
	var flechas = ["→","↘","↓","↙","←","↖","↑","↗"]
	return flechas[posmod(roundi(delta.angle()*8/TAU),8)] + "  " + etiqueta

static func distancia(origen: int, meta: int, acto: int) -> int:
	var pendientes = [origen]
	var pasos = {origen:0}
	while pendientes:
		var actual = pendientes.pop_front()
		if actual == meta: return pasos[actual]
		for vecino in salidas(actual,acto):
			if not pasos.has(vecino):
				pasos[vecino] = pasos[actual]+1
				pendientes.append(vecino)
	return -1
