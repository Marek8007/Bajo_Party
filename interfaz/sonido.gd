extends AudioStreamPlayer

# Campanillas cortas para que el grupo oiga cuándo toca mirar el tablero.
const NOTAS = {
	"turno":[392,523],
	"ruta":[659],
	"casilla":[784,659],
	"prueba":[523,659,784,1047],
	"jefe":[330,294,220],
	"acto":[392,494,587,784],
	"fin":[523,659,784,1047,784,1047]
}
const FRECUENCIA = 22050
var sonidos = {}

func _ready():
	volume_db = -12
	for fase in NOTAS:
		var notas = NOTAS[fase]
		var audio = AudioStreamWAV.new()
		audio.format = AudioStreamWAV.FORMAT_16_BITS
		audio.mix_rate = FRECUENCIA
		var bytes = PackedByteArray()
		for nota in notas:
			for i in int(FRECUENCIA*0.14):
				var t = float(i)/FRECUENCIA
				var amplitud = minf(1.0,t*150)*exp(-32*t)
				var onda = sin(TAU*nota*t)+0.25*sin(TAU*nota*2*t)
				var valor = int(onda*amplitud*21000)
				bytes.append(valor & 255)
				bytes.append((valor >> 8) & 255)
		audio.data = bytes
		sonidos[fase] = audio

func tocar(fase):
	if sonidos.has(fase):
		stream = sonidos[fase]
		play()
