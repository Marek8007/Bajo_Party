extends Control

const Mapa = preload("res://partida/mapa.gd")
const UI = preload("res://interfaz/tema.gd")
const FONDOS = [preload("res://arte/dia.png"),preload("res://arte/noche.png"),preload("res://arte/eclipse.png")]
const PRADERA = preload("res://arte/pradera.png")
const ISLOTE = preload("res://arte/islote.png")
const ROCA = preload("res://arte/roca.png")
const TINTA = Color("201934")
var ascenso = 3.0
var juego
var fichas = []
var animacion: Tween
var segundos = 0.0
var zoom = false
var escala = 1.0
var centro = Mapa.CENTRO
var camara: Camera3D
var mundo: SubViewport

func _ready():
	clip_contents = true
	var marco = SubViewportContainer.new()
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(marco)
	mundo = SubViewport.new()
	mundo.transparent_bg = true
	marco.add_child(mundo)
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.far = 4000
	camara.rotation_degrees.x = -45
	mundo.add_child(camara)
	for i in 4:
		var mago = Sprite3D.new()
		mago.pixel_size = .47
		mago.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mago.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		mundo.add_child(mago)
		fichas.append(mago)
	resized.connect(func():
		marco.size = size
		mundo.size = Vector2i(size))

func punto(n: int) -> Vector2:
	var p = Mapa.posicion(n)
	if n >= Mapa.LIMITES[2]:
		var progreso = clampf((ascenso-(n%6)*.13)/1.4,0,1)
		p.y += (1.0-smoothstep(0,1,progreso))*1150
	return p

func suelo(p: Vector2) -> Vector3:
	return Vector3(p.x,52,p.y*sqrt(2))

func colocar(motor, mover = false):
	juego = motor
	if animacion: animacion.kill()
	var s = juego.s
	for i in 4:
		var j = s.jugadores[i]
		fichas[i].texture = UI.mago(j.modelo,j.color)
		var grupo = []
		for k in 4:
			if s.jugadores[k].pos == j.pos: grupo.append(k)
		var lado = (grupo.find(i) - (grupo.size()-1)*0.5)*43
		var objetivo = suelo(punto(j.pos)+Vector2(lado,5))
		if i == s.turno and mover and not s.camino.is_empty():
			animacion = create_tween()
			var desde = fichas[i].position
			for n in s.camino:
				var hasta = objetivo if n == j.pos else suelo(punto(n))
				var tiempo = clampf(desde.distance_to(hasta)/380,.24,.55)
				animacion.tween_method(saltar.bind(fichas[i],desde,hasta),0.0,1.0,tiempo)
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
	var ultimo = juego.s.acto == 3
	var ajuste = minf((size.x-26)/(1560 if ultimo else 1320),540.0/(1060 if ultimo else 655))
	var objetivo = Mapa.CENTRO if ultimo else Vector2(660,304)
	if zoom:
		var ficha = fichas[juego.s.turno].position
		objetivo = Vector2(ficha.x,ficha.z/sqrt(2))
		ajuste = 1.25
	var mezcla = 1-exp(-delta*8)
	escala = lerpf(escala,ajuste,mezcla)
	centro = centro.lerp(objetivo,mezcla)
	camara.size = size.y/escala
	camara.position = Vector3(centro.x,1200,centro.y*sqrt(2)+1200)
	queue_redraw()

func imagen(nombre: String, p: Vector2, tam: float):
	draw_texture_rect(UI.icono(nombre),Rect2(p-Vector2.ONE*tam/2,Vector2.ONE*tam),false)

func camino(n: int, destino: int):
	var a = punto(n)
	var b = punto(destino)
	var dir = a.direction_to(b)
	if destino == Mapa.PORTALES.get(n):
		var portal = a.lerp(b,.5)
		draw_dashed_line(a,b,Color("d9a9fcac"),3,7,true,true)
		draw_circle(portal,28+sin(segundos*3)*3,Color("d187ff72"),true,-1,true)
		imagen("portal",portal,43+3*sin(segundos*3))
		return
	if destino == Mapa.PUENTES.get(n) or n >= Mapa.LIMITES[2]:
		if ascenso < 2.05: return
		var previo = a
		var cuantos = maxi(2,roundi(a.distance_to(b)/33))
		for i in range(1,cuantos):
			var p = a.lerp(b,float(i)/cuantos)+dir.orthogonal()*sin(i*2.7)*7
			draw_line(previo,p,Color("ffde8a"),2,true)
			imagen("estrella",p,18+3*sin(segundos*3+i))
			previo = p
		draw_line(previo,b,Color("ffde8a"),2,true)
		return
	draw_line(a,b,Color("fff1bfaa"),3,true)
	var medio = a.lerp(b,.54)
	draw_polyline(PackedVector2Array([medio-dir.rotated(.65)*8,medio,medio-dir.rotated(-.65)*8]),Color("ffedbcdf"),3,true)

func isla(textura, pos, tam):
	draw_texture_rect(textura,Rect2(pos-tam/2+Vector2.DOWN*tam.y*.08,tam),false)

func _draw():
	if not juego: return
	var acto = juego.s.acto
	draw_texture_rect(FONDOS[acto-1],Rect2(Vector2.ZERO,size),false)
	draw_set_transform(size/2-centro*escala,0,Vector2.ONE*escala)
	isla(PRADERA,Mapa.CENTRO,Vector2(770,490))
	isla(ISLOTE,Vector2(175,350),Vector2(255,325))
	isla(ISLOTE,Vector2(608,76),Vector2(453,247))
	isla(ISLOTE,Vector2(1148,352),Vector2(334,586))
	if acto == 3:
		for n in range(68,104): isla(ROCA,punto(n),Vector2(89,91))
	var visibles = maxi(Mapa.LIMITES[2],Mapa.LIMITES[acto])
	for n in visibles:
		for destino in Mapa.salidas(n,maxi(2,acto)):
			camino(n,destino)
	for n in visibles:
		var p = punto(n)
		var bloqueada = acto == 1 and Mapa.es_isla(n)
		var joya = juego.s.tesoros.has(n)
		if n == juego.activo().pos:
			draw_circle(p,30+sin(segundos*4),Color("fff2ac"),false,4,true)
		draw_circle(p+Vector2(0,3),23,TINTA,true,-1,true)
		var borde = Color("a99fd7") if bloqueada else Color("ffedc8")
		draw_circle(p,22,UI.ORO if joya else borde,true,-1,true)
		draw_circle(p,19,Color("622759") if joya else Color("35274b"),true,-1,true)
		imagen(Mapa.tipo(n),p,34)
		if joya:
			draw_circle(p,28,Color("ff80a6"),false,3,true)
			imagen("reliquia",p+Vector2(15,-24+4*sin(segundos*3)),41)
	if acto == 1:
		for pos in [Vector2(169,347),Vector2(609,159),Vector2(1221,355)]:
			draw_circle(pos,18,TINTA,true,-1,true)
			draw_arc(pos-Vector2(0,2),7,PI,TAU,18,UI.ORO,4,true)
			draw_rect(Rect2(pos-Vector2(10,2),Vector2(20,12)),UI.ORO)
	if juego.s.fase == "ruta":
		var rutas = juego.rutas()
		for i in rutas.size():
			var p = punto(rutas[i])
			var color = [Color("ffdd68"),Color("7dfcec"),Color("ff95c0")][i]
			draw_circle(p,29+sin(segundos*5)*2,color,false,4,true)
			draw_circle(p+Vector2(23,-23),15,TINTA,true,-1,true)
			draw_string(ThemeDB.fallback_font,p+Vector2(8,-16),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,30,20,color)
	draw_set_transform(Vector2.ZERO)
