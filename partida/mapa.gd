extends RefCounted

const ACTOS = ["El bajo dormido", "Los portales", "El firmamento roto"]
const LIMITES = [0,22,34,46]
const TIPOS = {
	"oro":"Tesoro", "carta":"Pregunta", "tienda":"Tienda", "cruce":"Cruce",
	"salto":"Catapulta", "mal":"Maldición", "doble":"Enlace", "peaje":"Peaje",
	"brindis":"Brindis"
}
# El circuito, el sendero interior, tres islas de portales y tres rocas ascendentes.
const ZONAS = [
	[450,489,"oro"],[354,482,"carta"],[267,457,"tienda"],[205,417,"cruce"],
	[177,366,"brindis"],[198,312,"oro"],[251,268,"mal"],[324,244,"tienda"],
	[410,232,"oro"],[498,234,"doble"],[583,247,"carta"],[653,276,"salto"],
	[702,322,"tienda"],[723,376,"oro"],[691,426,"mal"],[634,462,"brindis"],
	[568,485,"peaje"],[508,438,"oro"],
	[305,381,"mal"],[402,355,"oro"],[505,350,"tienda"],[599,366,"salto"],
	[100,182,"oro"],[174,138,"carta"],[252,133,"tienda"],[308,167,"doble"],
	[367,135,"brindis"],[431,104,"oro"],[499,111,"salto"],[548,154,"tienda"],
	[628,163,"oro"],[700,123,"tienda"],[777,143,"mal"],[816,196,"brindis"],
	[122,445,"oro"],[66,397,"carta"],[58,326,"tienda"],[116,278,"brindis"],
	[791,281,"tienda"],[846,332,"oro"],[842,403,"doble"],[788,455,"salto"],
	[628,563,"oro"],[506,585,"carta"],[374,582,"tienda"],[259,551,"mal"]
]
const DESVIOS = {3:18}
const PORTALES = {5:22,25:8,9:26,29:12,13:30,33:16}
const PUENTES = {1:34,37:6,11:38,41:15,16:42,45:1}
const RETORNOS = {17:0,21:12,25:8,29:12,33:16,37:6,41:15,45:1}
const ANTERIORES = [0,1,2,3,11,6,8,9,12,13,14,15,16,18,19,21,20,22,26,30,33,34,38,42]

static func tipo(n: int) -> String:
	return ZONAS[n][2]

static func nombre(n: int) -> String:
	return TIPOS[tipo(n)]

static func es_isla(n: int) -> bool:
	return n >= LIMITES[1] and n < LIMITES[2]

static func salidas(pos: int, acto: int) -> Array:
	var rutas = [RETORNOS.get(pos,pos+1)]
	if DESVIOS.has(pos):
		rutas.append(DESVIOS[pos])
	if acto >= 2 and PORTALES.has(pos) and not RETORNOS.has(pos):
		rutas.append(PORTALES[pos])
	if acto >= 3 and PUENTES.has(pos) and not RETORNOS.has(pos):
		rutas.append(PUENTES[pos])
	return rutas

static func nombre_ruta(pos: int, destino: int) -> String:
	if destino == PORTALES.get(pos):
		return "Portal · " + nombre(destino)
	if destino == PUENTES.get(pos):
		return "Constelación · " + nombre(destino)
	return nombre(destino)
