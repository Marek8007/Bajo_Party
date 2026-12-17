extends RefCounted

const ACTOS = ["El bajo dormido", "Los portales", "Los tejados"]
const ZONAS = [
	[430,610,"Plaza","oro"], [273,588,"Huerto","carta"], [142,530,"Mercado","tienda"],
	[92,428,"Curva","cruce"], [132,323,"Trampolín","salto"], [249,268,"Arco","oro"],
	[383,249,"Patio","cruce"], [530,263,"Jardín","doble"], [666,290,"Bazar","tienda"],
	[777,355,"Mirador","cruce"], [807,462,"Niebla","mal"], [742,556,"Muelle","oro"],
	[592,595,"Peaje","peaje"], [258,440,"Puente","mal"], [408,414,"Fuente","oro"],
	[568,449,"Pozo","salto"], [701,451,"Pasadizo","carta"],
	[210,156,"Campanario","oro"], [397,130,"Cúpula","tienda"], [584,143,"Observatorio","oro"],
	[738,187,"Balcón","doble"], [317,345,"Aguja","oro"], [480,331,"Azotea","tienda"],
	[622,361,"Chimenea","carta"]
]
const RUTAS = [
	[1], [2], [3], [4,13], [5], [6], [7,14], [8], [9], [10,16], [11], [12], [0],
	[14,1], [15,0], [16,12], [10,8], [18], [19], [20], [9], [22], [23,0], [9]
]
const PORTALES = {5:17, 17:5, 9:20, 20:9, 18:14, 14:18}
const ATAJOS = {0:22, 3:21, 6:22, 11:23, 21:3, 23:11}
const EFECTOS = {
	"oro":"Tesoro", "carta":"Pregunta", "tienda":"Tienda", "cruce":"Cruce",
	"salto":"Catapulta", "mal":"Maldición", "doble":"Enlace", "peaje":"Peaje"
}

static func salidas(pos: int, acto: int) -> Array:
	var rutas = RUTAS[pos].duplicate()
	if acto >= 2 and PORTALES.has(pos):
		rutas.append(PORTALES[pos])
	if acto == 3 and ATAJOS.has(pos):
		rutas.append(ATAJOS[pos])
	return rutas

static func nombre_ruta(pos: int, destino: int) -> String:
	var zona = ZONAS[destino]
	var tipo = EFECTOS[zona[3]]
	if destino == PORTALES.get(pos):
		tipo = "Portal"
	if destino == ATAJOS.get(pos):
		tipo = "Atajo"
	return zona[2] + "  ·  " + tipo
