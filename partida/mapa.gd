extends RefCounted

const ACTOS = ["El bajo dormido", "Los portales", "El firmamento roto"]
const LIMITES = [0,40,68,104]
const CENTRO = Vector2(660,355)
const TIPOS = {
	"oro":"Tesoro", "roja":"Pérdida", "carta":"Pregunta", "tienda":"Bazar",
	"salto":"Catapulta", "mal":"Maldición", "doble":"Enlace", "varita":"Varita",
	"brindis":"Brindis", "duelo":"Reto", "academia":"Tienda mágica"
}
const EFECTOS = {
	"oro":"Ganas 4 monedas.", "roja":"Pierdes hasta 3 monedas.",
	"carta":"Responde a una pregunta al azar.", "tienda":"Puedes comprar un objeto.",
	"salto":"Salta a otra zona del mapa.", "mal":"Maldición para la próxima prueba.",
	"doble":"Comparte una maldición con otro mago.", "varita":"Cae aquí para recibir tu varita y Viento.",
	"brindis":"Puedes sumar 1 de maná con tu bebida.", "duelo":"Elige rival y juega por hasta 8 monedas.",
	"academia":"Aprende hechizos a cambio de monedas.",
	"portal":"Conecta las islas desde el acto II.", "estrella":"Cruza el firmamento en el acto III.",
	"reliquia":"Pasa por la copa y protégela hasta tu siguiente turno.",
	"mana":"Al inicio de tu turno puedes sumar 1 de maná por chupito, hasta tres veces. También sin alcohol."
}
# Los índices son estables para conservar partidas. La geometría se comparte
# entre los caminos, el movimiento de fichas y la cámara.
const ZONAS = [
	[661,515,"oro"],[579,492,"oro"],[501,518,"tienda"],[420,496,"oro"],
	[372,453,"duelo"],[316,423,"roja"],[309,358,"mal"],[389,328,"brindis"],
	[342,271,"oro"],[392,212,"carta"],[479,194,"oro"],[566,216,"oro"],
	[660,192,"oro"],[744,218,"doble"],[814,185,"roja"],[906,189,"oro"],
	[970,241,"tienda"],[917,294,"oro"],[986,346,"oro"],[965,411,"salto"],
	[904,462,"roja"],[852,514,"oro"],[774,523,"mal"],[735,471,"oro"],
	[475,445,"oro"],[436,403,"doble"],[497,352,"oro"],[459,279,"roja"],
	[563,273,"mal"],[647,249,"duelo"],[718,292,"brindis"],[829,255,"oro"],
	[852,337,"carta"],[886,403,"oro"],[803,391,"roja"],[795,457,"tienda"],
	[558,390,"oro"],[635,353,"oro"],[712,334,"salto"],[780,315,"oro"],
	# Media luna occidental.
	[229,428,"oro"],[135,450,"roja"],[77,371,"varita"],[121,293,"oro"],[218,252,"duelo"],
	# Corona del norte.
	[533,117,"oro"],[447,74,"oro"],[474,9,"varita"],[587,32,"oro"],
	[690,4,"duelo"],[783,58,"roja"],[734,126,"oro"],[546,70,"carta"],[638,96,"oro"],
	# Dos valles y la escuela oriental.
	[1070,351,"oro"],[1107,271,"academia"],[1078,206,"mal"],[1152,158,"oro"],
	[1240,210,"oro"],[1215,285,"duelo"],[1262,360,"oro"],[1235,461,"salto"],
	[1147,513,"oro"],[1077,467,"roja"],[1157,231,"oro"],[1178,349,"varita"],
	[1153,424,"doble"],[1095,404,"tienda"],
	# El firmamento roto. Seis grupos con atajos y ramales.
	[640,663,"oro"],[552,608,"mal"],[468,675,"oro"],[359,624,"carta"],
	[265,661,"roja"],[137,725,"oro"],[30,659,"tienda"],[86,575,"oro"],
	[-33,523,"duelo"],[-59,410,"oro"],[-5,297,"oro"],[-69,208,"roja"],
	[15,114,"brindis"],[129,128,"oro"],[189,33,"mal"],[136,-73,"oro"],
	[273,-114,"salto"],[362,-39,"oro"],[593,-107,"duelo"],[762,-80,"oro"],
	[905,-120,"oro"],[969,-38,"carta"],[1050,49,"oro"],[1140,-46,"roja"],
	[1272,-9,"tienda"],[1250,91,"oro"],[1366,161,"doble"],[1378,303,"oro"],
	[1328,406,"oro"],[1399,511,"mal"],[1327,615,"roja"],[1193,659,"oro"],
	[1032,592,"duelo"],[950,712,"oro"],[828,643,"oro"],[757,787,"salto"]
]
const DESVIOS = {
	3:24,10:28,17:32,26:36,29:37,33:37,37:0,46:52,54:67,57:64,65:60,
	69:71,72:75,78:80,82:85,88:91,96:98,100:102
}
const RETORNOS = {
	23:0,27:9,31:16,35:22,39:32,38:39,
	44:8,51:15,53:49,63:21,66:62,67:65,103:68
}
const PORTALES = {6:40,44:8,12:45,51:15,18:54,63:21}
const PUENTES = {0:68,72:3,42:77,81:9,49:86,90:16,58:95,100:22}
const ANTERIORES = [0,1,2,3,11,6,8,9,12,13,14,15,16,18,19,21,20,22,26,30,33,34,38,42]
const VERSION_DOS = [
	0,1,2,3,7,6,6,11,12,13,21,19,18,18,22,20,16,23,25,24,27,38,
	40,44,41,43,53,48,61,47,57,55,56,66,68,71,73,75,91,95,96,98,86,89,82,79
]

static func posicion(n: int) -> Vector2:
	return Vector2(ZONAS[n][0],ZONAS[n][1])

static func tipo(n: int) -> String:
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
