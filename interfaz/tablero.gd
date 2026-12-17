extends Control

const Mapa = preload("res://partida/mapa.gd")
const FONDO = preload("res://arte/isla.png")
const SIMBOLOS = {
	"oro":["ffcc63","+"], "cruce":["86dacc","Y"], "carta":["93cbef","?"],
	"mal":["dc9af4","!"], "doble":["ff9685","x2"], "salto":["ec975b",">>"],
	"tienda":["f9eba6","$"], "peaje":["ef8174","-"]
}
const TINTA = Color("201934")
var juego
var fichas = []
var animacion: Tween
var segundos = 0.0

func _ready():
	custom_minimum_size = Vector2(900,720)
	var marco = SubViewportContainer.new()
	marco.size = custom_minimum_size
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(marco)
	var mundo = SubViewport.new()
	mundo.size = Vector2i(900,720)
	mundo.transparent_bg = true
	marco.add_child(mundo)
	var camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = 720
	camara.position = Vector3(0,600,600)
	camara.rotation_degrees.x = -45
	mundo.add_child(camara)
	for i in 4:
		var mago = Sprite3D.new()
		mago.texture = load("res://arte/mago%d.png" % i)
		mago.pixel_size = 0.31
		mago.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mago.centered = true
		mago.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		mundo.add_child(mago)
		fichas.append(mago)

func punto(n: int) -> Vector2:
	var z = Mapa.ZONAS[n]
	return Vector2(z[0],z[1])

func suelo(p: Vector2) -> Vector3:
	return Vector3(p.x-450,46,(p.y-360)*sqrt(2))

func colocar(motor, mover = false):
	juego = motor
	if animacion: animacion.kill()
	var s = juego.s
	for i in 4:
		var pos = s.jugadores[i].pos
		var grupo = []
		for k in 4:
			if s.jugadores[k].pos == pos: grupo.append(k)
		var lado = (grupo.find(i) - (grupo.size()-1)*0.5)*45
		var objetivo = suelo(punto(pos)+Vector2(lado,5))
		if i == s.turno and mover and not s.camino.is_empty():
			animacion = create_tween()
			var desde = fichas[i].position
			for n in s.camino:
				var hasta = objetivo if n == pos else suelo(punto(n))
				animacion.tween_method(saltar.bind(fichas[i],desde,hasta),0.0,1.0,0.19)
				desde = hasta
		else:
			fichas[i].position = objetivo
	queue_redraw()

func saltar(t: float, ficha: Sprite3D, desde: Vector3, hasta: Vector3):
	ficha.position = desde.lerp(hasta,t) + Vector3.UP * sin(t*PI)*47

func _process(delta):
	if not juego: return
	segundos += delta
	for i in 4:
		var amplitud = 0.045 if i == juego.s.turno else 0.016
		fichas[i].scale.y = 1.0 + amplitud*sin(segundos*3.1+i)

func _draw():
	draw_texture_rect(FONDO,Rect2(0,0,900,720),false)
	if not juego: return
	var acto = juego.s.acto
	var ultimo = [0,17,21,24][acto]
	for n in ultimo:
		for destino in Mapa.salidas(n,acto):
			var a = punto(n)
			var b = punto(destino)
			var color = Color("edcf9f")
			if destino == Mapa.PORTALES.get(n):
				color = Color("d193ff")
			elif destino == Mapa.ATAJOS.get(n):
				color = Color("ffc249")
			draw_line(a,b,Color("221935a0"),11,true)
			draw_dashed_line(a,b,color,5,8,true,true)
			var medio = a.lerp(b,0.61)
			var dir = (b-a).normalized()
			draw_polyline(PackedVector2Array([medio-dir.rotated(.65)*9,medio,medio-dir.rotated(-.65)*9]),color,4,true)
	for n in (21 if acto < 3 else 24):
		var p = punto(n)
		var simbolo = SIMBOLOS[Mapa.ZONAS[n][3]]
		var enfocado = juego.s.fase == "ruta" and n in juego.rutas()
		var color = Color(simbolo[0]) if n < ultimo else Color("736c8a")
		if enfocado or n == juego.activo().pos:
			draw_circle(p,30,Color("fff1a966"),true,-1,true)
			draw_circle(p,27,Color("fff2ac"),false,3,true)
		draw_circle(p+Vector2(0,4),22,TINTA,true,-1,true)
		draw_circle(p,21,Color("ffe7b5"),true,-1,true)
		draw_circle(p,18,color,true,-1,true)
		var fuente = ThemeDB.fallback_font
		draw_string(fuente,p+Vector2(-20,6),simbolo[1] if n < ultimo else "?",HORIZONTAL_ALIGNMENT_CENTER,40,17,TINTA)
		if enfocado:
			var texto = Mapa.ZONAS[n][2]
			var inicio = p + Vector2(-74,43)
			draw_string_outline(fuente,inicio,texto,HORIZONTAL_ALIGNMENT_CENTER,148,18,6,TINTA)
			draw_string(fuente,inicio,texto,HORIZONTAL_ALIGNMENT_CENTER,148,18,Color("fff5d5"))
