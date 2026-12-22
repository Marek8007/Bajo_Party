extends Control

const UI = preload("res://interfaz/tema.gd")
const COLORES = ["96517d","7051ae","286b70","bb643e","3d548f","a2405d","4a3881","327478"]
const CENTRO = Vector2(660,337)
var tiempo = 0.0
var duracion = 1.0
var valor = 0
var caras = 6
var sectores = []
var titulo = ""

func _ready():
	size = Vector2(1320,720)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false

func dado(resultado, lados):
	valor = resultado
	caras = lados
	sectores = []
	duracion = 1.8
	tiempo = 0
	show()

func ruleta(encabezado, lista, elegido):
	titulo = encabezado
	sectores = lista.duplicate()
	sectores.erase(elegido)
	sectores.shuffle()
	sectores = sectores.slice(0,7)
	sectores.push_front(elegido)
	duracion = 2.45
	tiempo = 0
	show()

func _process(delta):
	if visible:
		tiempo += delta
		queue_redraw()

func texto(t, pos, tam, color, ancho):
	draw_string(ThemeDB.fallback_font,pos-Vector2(ancho*.5,0),t,HORIZONTAL_ALIGNMENT_CENTER,ancho,tam,color)

func _draw():
	if not visible: return
	var avance = clampf(tiempo/(duracion*(.5 if sectores.is_empty() else .77)),0,1)
	var giro = pow(1.0-avance,2.4)
	if sectores.is_empty():
		draw_rect(Rect2(0,0,1320,720),Color("130e2e8a"))
		var centro = CENTRO-Vector2(0,100*abs(sin(avance*PI*3))*(1-avance))
		draw_set_transform(centro,giro*TAU*1.6,Vector2.ONE*(1+sin(avance*PI)*.22))
		var cara = valor if avance >= .84 else 1+int(avance*16)%caras
		draw_style_box(UI.fondo(UI.TINTA,28),Rect2(-93,-88,186,198))
		draw_style_box(UI.fondo(Color("dd9458"),26),Rect2(-88,-83,176,186))
		draw_style_box(UI.fondo(UI.PAPEL,24),Rect2(-88,-88,176,176))
		for esquina in [Vector2(-65,-65),Vector2(65,65),Vector2(65,-65),Vector2(-65,65)]:
			draw_circle(esquina,5,Color("d9965e"))
		texto(str(cara),Vector2(0,40),114,UI.TINTA,160)
		draw_set_transform(Vector2.ZERO)
		return
	draw_rect(Rect2(0,0,1320,720),Color("171027ef"))
	texto(titulo,Vector2(660,54),31,UI.ORO,1100)
	var paso = TAU/sectores.size()
	draw_circle(CENTRO,245,UI.ORO,true,-1,true)
	draw_circle(CENTRO,239,UI.TINTA,true,-1,true)
	for i in sectores.size():
		var angulo = paso*i - giro*TAU*3
		var puntos = PackedVector2Array([CENTRO])
		for j in 33:
			puntos.append(CENTRO+Vector2.RIGHT.rotated(angulo+paso*(j/32.0-.5))*232)
		draw_colored_polygon(puntos,Color(COLORES[i]))
		draw_set_transform(CENTRO,angulo)
		var nombre = sectores[i].split(" · ")[0]
		if nombre.length() > 15: nombre = nombre.left(14)+"…"
		texto(nombre,Vector2(133,6),17,UI.PAPEL,181)
		draw_set_transform(Vector2.ZERO)
	draw_circle(CENTRO,36,UI.ORO,true,-1,true)
	draw_circle(CENTRO,26,UI.TINTA,true,-1,true)
	draw_colored_polygon(PackedVector2Array([CENTRO+Vector2(208,0),CENTRO+Vector2(265,-22),CENTRO+Vector2(265,22)]),UI.ORO)
	var elegido = roundi(giro*TAU*3/paso)%sectores.size()
	texto(sectores[elegido].split(" · ")[0],Vector2(660,646),32,UI.PAPEL,1260)
