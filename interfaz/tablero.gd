extends Control

const Mapa = preload("res://partida/mapa.gd")
const FONDO = preload("res://arte/noche.png")
const PRADERA = preload("res://arte/pradera.png")
const ISLOTE = preload("res://arte/islote.png")
const ROCA = preload("res://arte/roca.png")
const LOSA = preload("res://arte/losa.png")
const ISLAS = [Vector2(198,152), Vector2(457,128), Vector2(721,158)]
const ROCAS = [Vector2(90,364), Vector2(811,370), Vector2(445,563)]
var ascenso = 3.0
const UI = preload("res://interfaz/tema.gd")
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
		mago.pixel_size = 0.23
		mago.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mago.centered = true
		mago.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		mundo.add_child(mago)
		fichas.append(mago)

func punto(n: int) -> Vector2:
	var z = Mapa.ZONAS[n]
	var p = Vector2(z[0],z[1])
	if n >= 34:
		p.y += altura((n-34)/4)
	return p

func suelo(p: Vector2) -> Vector3:
	return Vector3(p.x-450,48,(p.y-360)*sqrt(2))

func colocar(motor, mover = false):
	juego = motor
	if animacion: animacion.kill()
	var s = juego.s
	for i in 4:
		var pos = s.jugadores[i].pos
		var grupo = []
		for k in 4:
			if s.jugadores[k].pos == pos: grupo.append(k)
		var lado = (grupo.find(i) - (grupo.size()-1)*0.5)*35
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

	if ascenso < 3.0: ascenso += delta
	queue_redraw()

func altura(i: int):
	var progreso = clampf((ascenso-i*.31)/1.45,0,1)
	return (1.0-smoothstep(0,1,progreso))*530

func imagen(nombre: String, p: Vector2, tam: float):
	draw_texture_rect(UI.icono(nombre),Rect2(p-Vector2.ONE*tam/2,Vector2.ONE*tam),false)

func camino(n: int, destino: int):
	var a = punto(n)
	var b = punto(destino)
	var dir = a.direction_to(b)
	if destino == Mapa.PORTALES.get(n):
		var centro = a+dir*minf(43,a.distance_to(b)*.48)
		if n == 13: centro = a+Vector2(42,-8)
		if n == 33: centro = a+Vector2(-45,20)
		if n == 5: centro = a+Vector2(-5,-45)
		draw_dashed_line(a,centro,Color("d9a9fc89"),2,5,true,true)
		if a.distance_to(b) < 190:
			draw_dashed_line(centro,b,Color("d9a9fc69"),1.5,6,true,true)
		draw_circle(centro,20+sin(segundos*3)*3,Color("d187ff44"),true,-1,true)
		imagen("portal",centro,36+3*sin(segundos*3))
		return
	if destino == Mapa.PUENTES.get(n):
		if ascenso < 2.05: return
		var previo = a
		for i in range(1,6):
			var p = a.lerp(b,i/6.0)+dir.orthogonal()*sin(i*2.7)*7
			draw_line(previo,p,Color("ffde8a"),1.5,true)
			imagen("estrella",p,13+3*sin(segundos*3+i))
			previo = p
		draw_line(previo,b,Color("ffde8a"),1.5,true)
		return
	draw_line(a,b,Color("fff1bf71"),2,true)
	var medio = a.lerp(b,.55)
	draw_polyline(PackedVector2Array([medio-dir.rotated(.65)*6,medio,medio-dir.rotated(-.65)*6]),Color("ffedbcac"),2,true)

func _draw():
	draw_texture_rect(FONDO,Rect2(0,0,900,720),false)
	draw_rect(Rect2(0,0,900,720),Color("18153267"))
	if not juego: return
	var acto = juego.s.acto
	var ultimo = Mapa.LIMITES[acto]
	for i in 3:
		var color = Color.WHITE if acto >= 2 else Color("9688acab")
		draw_texture_rect(ISLOTE,Rect2(ISLAS[i]-Vector2(153,80),Vector2(306,190)),false,color)
		if acto == 1:
			imagen("portal",ISLAS[i],42)
		elif acto == 2 and not juego.activo().varita:
			imagen("varita",ISLAS[i]+Vector2(0,20+sin(segundos*2)*4),32)
	draw_texture_rect(PRADERA,Rect2(129,185,642,385),false)
	if acto == 3:
		for i in 3:
			var roca = ROCA if i < 2 else LOSA
			var tam = Vector2(181,306) if i < 2 else Vector2(550,167)
			var pos = ROCAS[i]+Vector2.DOWN*altura(i)
			draw_texture_rect(roca,Rect2(pos-tam/2+Vector2(0,15),tam),false)
	for n in ultimo:
		for destino in Mapa.salidas(n,acto):
			camino(n,destino)
	for n in ultimo:
		var p = punto(n)
		var enfocado = juego.s.fase == "ruta" and n in juego.rutas()
		var joya = juego.s.tesoros.has(n)
		if enfocado or n == juego.activo().pos:
			draw_circle(p,25+sin(segundos*4),Color("fff2ac"),false,3,true)
		draw_circle(p+Vector2(0,3),20,TINTA,true,-1,true)
		draw_circle(p,19,Color("ffca6c") if joya else Color("ffedc8"),true,-1,true)
		draw_circle(p,17,Color("5d274c") if joya else Color("35274b"),true,-1,true)
		imagen(Mapa.tipo(n),p,30)
		if joya: imagen("reliquia",p+Vector2(13,-18+2*sin(segundos*3)),26)
		if enfocado:
			var texto = Mapa.nombre(n)
			var inicio = Vector2(clampf(p.x,70,830)-70,p.y+42)
			var fuente = ThemeDB.fallback_font
			draw_string_outline(fuente,inicio,texto,HORIZONTAL_ALIGNMENT_CENTER,140,17,6,TINTA)
			draw_string(fuente,inicio,texto,HORIZONTAL_ALIGNMENT_CENTER,140,17,Color("fff5d5"))
