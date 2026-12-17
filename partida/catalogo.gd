extends RefCounted

const JUEGOS = [
	["Uno", "Todos", "Jugad hasta que solo quede una persona con cartas. Anotad el orden de salida.", "Puesto"],
	["Mamao", "Todos", "Tras cada mano se retira quien tenga menos puntos. Anotad el orden en que salen.", "Puesto"],
	["Miau", "Todos", "Parad cuando alguien complete MIAU. Gana quien haya acumulado menos letras.", "Letras"],
	["Póker", "Todos", "Cinco manos con fichas. En la última nadie puede retirarse. Anotad las fichas restantes.", "Fichas"],
	["Carrera", "Todos", "Acordad el recorrido y anotad el orden de llegada.", "Puesto"],
	["Gambling", "Todos", "Elegid una carrera de canicas en vídeo y una canica distinta por mago. Anotad las posiciones.", "Puesto"],
	["Hunchdaily", "Todos", "Completad la misma prueba de Hunchdaily. Trasladad la clasificación al portátil.", "Puesto"],
	["Preguntas personales", "Todos", "Cada mago escribe una pregunta sobre sí mismo. Los demás responden en papel. Un punto por acierto.", "Aciertos"],
	["Quién coño ha sido", "Todos", "Por turnos, de espaldas, adivinad quién hizo sonar un objeto. Tras 15 intentos en total o cinco fallos seguidos, el último en adivinar queda cuarto. Los demás empatan en primer lugar.", "Puesto"],
	["Flappy Bird", "Todos", "Jugad una partida cada uno en el mismo dispositivo. Anotad las puntuaciones.", "Puntos"],
	["Mecanografía", "Todos", "Haced el test básico de Monkeytype en español con el mismo límite de tiempo.", "Palabras/min"],
	["Pinturillo", "Todos", "Jugad una partida de Pinturillo y copiad los puntos finales.", "Puntos"],
	["Preguntas al azar", "Todos", "Pedid cinco preguntas de un tema al azar. Contestad en papel antes de revelar las soluciones. Un punto por acierto.", "Aciertos"],
	["Gestos", "2v2", "Dos rondas de gestos. Gana la pareja que acumule más cartas.", "Equipo"],
	["Silencio mortal", "1v3", "El trío prepara tres escenas absurdas de diez segundos. El solista gana si aguanta las tres sin reírse ni hacer ruido.", "Equipo"],
	["Uno", "1v1", "Gana el primero en quedarse sin cartas.", "Equipo"],
	["Mamao", "1v1", "Jugad tres manos. Gana quien sume menos puntos.", "Equipo"],
	["Piedra, papel o tijeras", "1v1", "Al mejor de tres. Repetid los empates.", "Equipo"],
	["Carrera", "1v1", "Acordad un recorrido y elegid a un espectador como árbitro.", "Equipo"],
	["Batalla ninja", "1v1", "Por turnos haced un movimiento para tocar la mano del rival. Puede esquivar con un solo movimiento. Gana el primer toque.", "Equipo"],
	["Miradas sin reírte", "1v1", "Mirada fija durante 20 segundos. Pierde quien se ría antes. Si aguantáis los dos, ambos perdéis.", "Equipo"]
]
const INDIVIDUALES = [
	"Todo es españolo · Habla en inglés.",
	"Speak no evil · Comunícate por gestos.",
	"Hear no evil · Pide las instrucciones por escrito.",
	"See no evil · Juega de espaldas al tablero."
]
const DOBLES = [
	"Me enfado y no respiro · Hablad a través de un tercero.",
	"Juntos de la mano · Saludáos a la vez antes de hablar.",
	"En tus zapatos · Imitad la postura del otro.",
	"La confesión · Inventad juntos una coartada para vuestra última travesura."
]
const GRUPALES = [
	"Consejo real · Usad títulos nobiliarios para dirigiros a los demás.",
	"El eco · Repetid la última palabra de quien os habló.",
	"El conjuro · Cada intervención comienza con «Por las barbas de Merlín».",
	"Mal de nombres · Llamaos por el nombre del mago de la izquierda.",
	"Ópera arcana · Cantad todas las preguntas."
]
const CARTAS = [
	"¿Qué prefieres, poder rebobinar diez segundos o saltarte diez minutos?",
	"¿A quién del grupo confiarías las llaves de un castillo encantado?",
	"¿Qué objeto del bajo sería el peor compañero de piso si cobrase vida?",
	"Si pudieras borrar una moda de vuestra adolescencia, ¿cuál elegirías?",
	"¿Cuál de vosotros acabaría vendiendo la varita para pagar el alquiler?"
]
const JEFES = [
	["El guardián de la puerta", "Contad juntos del 1 al 12. Cualquiera puede decir el siguiente número, sin turnos pactados y sin repetir voz consecutiva. Si dos se pisan, reiniciad. Tenéis tres intentos."],
	["La bibliotecaria", "Construid una cadena de doce ingredientes mágicos. Cada mago repite la lista en orden y añade uno distinto. Si falláis, empezad de cero. Tenéis dos intentos."]
]
