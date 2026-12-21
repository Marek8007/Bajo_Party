extends Control

signal entrar
const UI = preload("res://interfaz/tema.gd")
const CIELO = preload("res://arte/noche.png")
const LOGO = preload("res://arte/titulo.png")
var magos = []
var tiempo = 0.0

func _ready():
	size = Vector2(1320,720)
	for i in 4:
		magos.append(load("res://arte/mago%d.png" % i))
	var boton = UI.boton(self,"Entrar en la sala",entrar.emit,true)
	boton.add_theme_font_size_override("font_size",25)
	boton.position = Vector2(485,593)
	boton.size = Vector2(350,65)
	boton.grab_focus()

func _process(delta):
	tiempo += delta
	queue_redraw()

func _draw():
	draw_texture_rect(CIELO,Rect2(-24+18*sin(tiempo*.22),-10,1370,748),false)
	for i in 66:
		var t = tiempo+i*34.8
		var p = Vector2(fposmod(i*187.7+24*sin(t),1320),720-fposmod(i*63.1 + tiempo*(11+i%6*4),720))
		draw_circle(p,1.9+sin(t),Color(1,.87,.49,.59+.38*sin(t)))
	draw_texture_rect(LOGO,Rect2(280,44+7*sin(tiempo*1.6),760,310),false)
	for i in 4:
		var p = Vector2(449+141*i,450+9*sin(tiempo*2.7+i))
		draw_set_transform(p,.07*sin(tiempo*2+i))
		draw_texture_rect(magos[i],Rect2(-73,-87,146,174),false)
	draw_set_transform(Vector2.ZERO)
