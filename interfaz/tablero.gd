extends Control

const Mapa = preload("res://partida/mapa.gd")
const UI = preload("res://interfaz/tema.gd")
const FONDOS = [preload("res://arte/dia.png"),preload("res://arte/noche.png"),preload("res://arte/eclipse.png")]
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
		mago.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mago.shaded = false
		mundo.add_child(mago)
		fichas.append(mago)
	resized.connect(func():
		marco.size = size
		mundo.size = Vector2i(size)
		mundo.msaa_3d = Viewport.MSAA_2X)

func punto(n: int) -> Vector2:
	var p = Mapa.posicion(n)
	if n >= Mapa.LIMITES[2]:
		var progreso = clampf((ascenso-(n%6)*.13)/1.4,0,1)
		p.y += (1.0-smoothstep(0,1,progreso))*1150
	return p

func suelo(p: Vector2) -> Vector3:
	return Vector3(p.x,maxf(52,32/escala),p.y*sqrt(2))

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
		var lado = (grupo.find(i) - (grupo.size()-1)*0.5)*(56 if s.acto == 3 else 43)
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
		var tam = maxf(1.0,.73/escala)
		fichas[i].scale = Vector3(tam,tam*(1.0 + amplitud*sin(segundos*3.1+i)),tam)
	if ascenso < 3.0: ascenso += delta
	var ultimo = juego.s.acto == 3
	var ajuste = minf((size.x-26)/(1560 if ultimo else 1320),536.0/(1050 if ultimo else 662))
	var objetivo = Vector2(660,322) if ultimo else Vector2(660,279)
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

func imagen(nombre: String, p: Vector2, tam: float, color = Color.WHITE):
	draw_texture_rect(UI.icono(nombre),Rect2(p-Vector2.ONE*tam/2,Vector2.ONE*tam),false,color)

func camino(n: int, destino: int):
	var a = punto(n)
	var b = punto(destino)
	var dir = a.direction_to(b)
	if destino == Mapa.PORTALES.get(n):
		var portal = a.lerp(b,.5)
		draw_dashed_line(a,b,Color("d9a9fcac"),3,7,true,true)
		draw_circle(portal,28+sin(segundos*3)*3,Color("d187ff72"),true,-1,true)
		draw_set_transform(size/2+(portal-centro)*escala,segundos*1.9,Vector2.ONE*escala)
		imagen("portal",Vector2.ZERO,49+3*sin(segundos*3))
		draw_set_transform(size/2-centro*escala,0,Vector2.ONE*escala)
		return
	if destino == Mapa.PUENTES.get(n) or n >= Mapa.LIMITES[2]:
		if ascenso < 2.05: return
		var previo = a
		var cuantos = maxi(2,roundi(a.distance_to(b)/33))
		for i in range(1,cuantos):
			var p = a.lerp(b,float(i)/cuantos)+dir.orthogonal()*sin(i*2.7)*7
			draw_line(previo,p,Color("ffde8a"),2,true)
			var pulso = sin(segundos*3+i+n)
			imagen("estrella",p,19+4*pulso,Color(1,1,1,.65+.35*pulso))
			previo = p
		draw_line(previo,b,Color("ffde8a"),2,true)
		return
	draw_line(a,b,Color("fff1bfaa"),3,true)
	var medio = a.lerp(b,.54)
	draw_polyline(PackedVector2Array([medio-dir.rotated(.65)*8,medio,medio-dir.rotated(-.65)*8]),Color("ffedbcdf"),3,true)

func isla(textura, pos, tam):
	draw_texture_rect(textura,Rect2(pos-tam/2+Vector2.DOWN*tam.y*.08,tam),false)

# La costa se dibuja en capas para dar volumen a la tierra flotante.
const COSTAS = [
	[[265,357],[286,319],[340,313],[295,265],[330,216],[398,176],[488,154],[551,184],[587,165],[678,151],[755,178],[799,144],[925,150],[1014,217],[998,269],[962,292],[1023,324],[1014,416],[954,452],[877,555],[793,569],[716,529],[677,562],[575,530],[514,567],[408,540],[355,490],[274,447]],
	[[33,371],[75,277],[130,240],[237,208],[263,265],[221,302],[144,341],[162,383],[239,384],[266,446],[150,498],[69,463]],
	[[401,82],[435,-28],[557,-3],[595,-17],[632,4],[704,-32],[827,34],[780,151],[688,161],[621,127],[513,158]],
	[[1037,192],[1153,115],[1278,186],[1255,276],[1302,343],[1286,467],[1192,540],[1136,563],[1035,484],[1052,418],[1029,350],[1069,277]]
]
const SUELOS = ["347667","665194","456394","654879"]
var costas = []

func continente(i):
	if costas.is_empty():
		for contorno in COSTAS:
			var puntos = PackedVector2Array()
			for punto_xy in contorno: puntos.append(Vector2(punto_xy[0],punto_xy[1]))
			costas.append(puntos)
	var p = costas[i]
	for altura in [37,27,18,8,0]:
		var color = [Color(SUELOS[i]),Color("99648e"),Color("59385f"),Color("392448"),TINTA][roundi(altura/9.0)]
		var desplazado = Transform2D(0,Vector2(0,altura))*p
		draw_colored_polygon(desplazado,color)
	var linea = p.duplicate()
	linea.append(p[0])
	draw_polyline(linea,Color("ffdaa2"),4,true)
	var rng = RandomNumberGenerator.new()
	rng.seed = 781+i
	var limites = Rect2(p[0],Vector2.ZERO)
	for v in p: limites = limites.expand(v)
	for k in 160 if i == 0 else 60:
		var pos = limites.position + limites.size * Vector2(rng.randf(),rng.randf())
		if Geometry2D.is_point_in_polygon(pos,p):
			draw_line(pos,pos+Vector2(5,0),Color("fff0ba55"),2,true)
	for k in range(0,p.size(),2):
		var pos = p[k].lerp(p[(k+1)%p.size()],.5)
		draw_line(pos+Vector2(0,12),pos+Vector2(-3,30),Color("35213e"),3,true)

func adornos():
	for pos in [Vector2(353,405),Vector2(535,310),Vector2(605,463),Vector2(756,421),Vector2(876,253),Vector2(830,490)]:
		draw_line(pos,pos-Vector2(0,28),TINTA,7,true)
		for y in [10,23]:
			var punta = pos-Vector2(0,y)
			var copa = PackedVector2Array([punta+Vector2(-15,0),punta+Vector2(0,-29),punta+Vector2(15,0),punta+Vector2(-15,0)])
			draw_colored_polygon(copa,Color("71c894" if y == 23 else "358873"))
			draw_polyline(copa,TINTA,2,true)
	for pos in [Vector2(153,440),Vector2(114,351),Vector2(690,91),Vector2(501,103),Vector2(1201,459),Vector2(1111,324)]:
		for x in [-9,7]:
			var base = pos+Vector2(x,0)
			var punta = base+Vector2(x*.7,-44+x)
			var gema = PackedVector2Array([base,base+Vector2(-10,-20),punta,base+Vector2(10,-20),base])
			draw_colored_polygon(gema,Color("a586f3"))
			draw_polyline(gema,TINTA,2,true)
			draw_line(base,punta,Color("ffe2ee"),2,true)

func ambiente(acto):
	for i in 38:
		var t = segundos+i*35.2
		var p = Vector2(fposmod(i*254.7,size.x),fposmod(i*113.0,size.y))
		match acto:
			1: # Polen al viento.
				p.x = fposmod(p.x+t*22,size.x)
				p.y += 14*sin(t*.9)
				draw_line(p,p+Vector2(4,2*sin(t)),Color("fff4b7aa"),3,true)
			2: # Luciérnagas.
				p += Vector2(12*sin(t),22*cos(.6*t))
				draw_circle(p,6,Color(1,.83,.4,.08+.08*sin(2*t)),true,-1,true)
				draw_circle(p,2,Color(1,.93,.6,.5+.49*sin(2*t)),true,-1,true)
			3: # Estelas fugaces.
				var u = fposmod(t,15.0)
				if u < 1:
					p += Vector2(-210,110)*u
					draw_line(p,p+Vector2(39,-20),Color(.6,.9,1,.55*sin(u*PI)),2,true)
					draw_circle(p,3,Color(1,1,1,sin(u*PI)),true,-1,true)

func _draw():
	if not juego: return
	var acto = juego.s.acto
	draw_texture_rect(FONDOS[acto-1],Rect2(Vector2.ZERO,size),false)
	ambiente(acto)
	draw_set_transform(size/2-centro*escala,0,Vector2.ONE*escala)
	for i in COSTAS.size(): continente(i)
	adornos()
	if acto == 3:
		for n in range(68,104): isla(ROCA,punto(n),Vector2(89,91))
	var visibles = maxi(Mapa.LIMITES[2],Mapa.LIMITES[acto])
	for n in Mapa.LIMITES[acto]:
		for destino in Mapa.salidas(n,acto):
			camino(n,destino)
	for n in visibles:
		var p = punto(n)
		var bloqueada = acto == 1 and Mapa.es_isla(n)
		var joya = juego.s.fase != "fin" and n == juego.Reliquias.meta(juego.s)
		if n == juego.activo().pos:
			draw_circle(p,30+sin(segundos*4),Color("fff2ac"),false,4,true)
		draw_circle(p+Vector2(0,3),23,TINTA,true,-1,true)
		var borde = Color("a99fd7") if bloqueada else Color("ffedc8")
		draw_circle(p,22,UI.ORO if joya else borde,true,-1,true)
		draw_circle(p,19,Color("622759") if joya else Color("35274b"),true,-1,true)
		var tipo = Mapa.tipo(n)
		if tipo in ["oro","roja"]:
			draw_circle(p,19,Color("31d883" if tipo == "oro" else "ed4757"),true,-1,true)
		else:
			imagen(tipo,p,34)
		if joya:
			draw_circle(p,28,Color("ff80a6"),false,3,true)
			imagen("reliquia",p+Vector2(33,-26+4*sin(segundos*3)),50)
	if acto == 1:
		for pos in [Vector2(158,365),Vector2(620,36),Vector2(1210,392)]:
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
