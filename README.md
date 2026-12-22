# Bajo Party

Juego de tablero para cuatro personas. El portátil Linux dirige la partida en Godot 4.8 y los móviles funcionan como mandos. El [documento de diseño](docs/diseno-original.txt) recoge las ideas iniciales.

## Probar la partida

1. Conecta el portátil y los móviles al mismo punto de acceso y abre `build/BajoParty.x86_64`. Pulsa **Entrar en la sala**. También se puede jugar con el ratón del portátil.
2. Escribe los nombres en el portátil. Elige entre seis colores y cuatro sombreros en la sala o desde el mando de cada mago. Los puestos se reservan al desconectarse. Usa **Liberar** u **Olvidar** para cambiar de dispositivo.
3. En iPhone, escanea el QR con la cámara o abre en Safari la dirección HTTP del portátil e introduce el código. En Android usa la misma web o instala `build/BajoParty.apk` y escribe la IP y el código de seis cifras. Si hay varias direcciones, elige la del punto de acceso.
4. Elige **Prueba** para jugar una ronda por acto, o tres, cuatro o seis rondas por acto para una partida larga. **Continuar** recupera la última partida. Al reiniciar el programa se genera un nuevo código de sala.
5. Cada mago usa objetos y tira desde su mando. Al jugar con móviles, pulsa **Ocultar menú** para ampliar el tablero y **Acercar** para seguir al mago activo. Las decisiones de ruta están numeradas igual en la pantalla y en el mando. El número junto a la reliquia indica la distancia mínima en pasos por esa salida.
6. Jugad la prueba fuera de la aplicación. En el portátil, anotad las cifras indicadas o seleccionad el equipo ganador. Revisad el reparto antes de confirmarlo. En duelos los espectadores pueden apostar una moneda desde su mando. Cambiar la prueba descarta las apuestas de esa prueba.

El servidor arranca con el juego. La web utiliza TCP 8765 y los mandos se comunican por WebSocket en TCP 8766. Si un teléfono no conecta, comprobad que la red permite comunicación entre dispositivos y que el cortafuegos permite ambos puertos en esa red. Se puede volver a la sala para revisar el QR y los mandos. La generación del QR utiliza `qrencode` en el portátil.

## Mandos y turnos

- **Turno** reúne las acciones disponibles. **Mochila** muestra objetos y hechizos, **Magos** permite consultar a los cuatro jugadores y **Guía** explica los iconos. Puedes consultar estas pestañas mientras juegan los demás. Cuando tienes una acción pendiente aparece un aviso en Turno.
- Cada mago empieza con 10 monedas. Antes de tirar puedes usar un objeto, lanzar un hechizo y pulsar la poción hasta tres veces. Cada pulsación registra un chupito y suma 1 de maná. También puedes usar una bebida sin alcohol. El Brindis y la copa Borracha se registran al confirmarlos.
- El dado siempre va del 1 al 10. Tras resolver la casilla, el turno pasa automáticamente al siguiente jugador. Después del cuarto turno aparece el anuncio del minijuego de grupo, seguido de la ruleta. El anfitrión confirma los resultados y pulsa **Continuar** tras ver el podio.

## Tablero

- Hay 40 casillas en el acto I, 68 en el II y 104 en el III. Las bifurcaciones permiten elegir camino mientras queden pasos. Las islas se ven desde el principio. Sus caminos y portales aparecen en el segundo acto. Las constelaciones conectan las rocas del tercer acto. Un portal o puente cuesta un paso.
- Las 50 casillas verdes dan 4 monedas y las 12 rojas quitan hasta 3. Las otras 42 tienen efectos especiales. Tomamos como referencia la frecuencia de casillas de monedas de [Wiggler’s Garden](https://www.mariowiki.com/Wiggler%27s_Garden) y [Toadette’s Music Room](https://www.mariowiki.com/Toadette%27s_Music_Room).
- Al caer en el bazar puedes comprar botas para sumar tres pasos o una brújula para sumar uno. Los bonos de movimiento se excluyen entre sí.
- Cada isla de portal tiene una casilla de varita. Cae en ella para conseguir la varita y aprender **Viento**, que suma tres pasos por 1 de maná. Si ya tienes varita, recargas 1 de maná.
- En la isla oriental está la tienda mágica. **Vendaval** cuesta 12 monedas y suma cinco pasos por 2 de maná. **Alquimia** cuesta 8 monedas y convierte 2 de maná en 6 monedas. Los hechizos aprendidos se conservan. Puedes aprenderlos antes de conseguir la varita, que necesitas para lanzarlos.
- Las espadas cruzadas indican un reto. Elige rival para disputar un duelo. El perdedor entrega al ganador 8 monedas o todas las que tenga si tiene menos. Si hay empate o pierden ambos, no hay transferencia. El duelo se resuelve dentro del turno.
- Las casillas de maldición y enlace afectan a la siguiente prueba de grupo. Perder un jefe aplica una maldición a todos hasta acabar la siguiente prueba. Los dos jefes se resuelven en grupo y se registra el resultado en el portátil.
- Los duelos y las pruebas de grupo tienen sorteos separados. Cada sorteo agota sus pruebas antes de repetirlas. Las pruebas sustituidas cuentan como vistas. Tras una hora de juego se activa una pausa para agua.

## Copas y victoria

Solo hay una copa en juego. Al pasar por ella puedes cumplir la condición o dejarla y continuar con los pasos restantes. Si te la llevas, debes conservarla hasta el inicio de tu próximo turno. Otro mago que pase por tu casilla te la roba y tiene que protegerla hasta el suyo. Al asegurarla, se suma a tu marcador y aparece otra en el tablero. La última copa en manos de un mago se asegura al cerrar la partida.

- La primera es siempre **Normal** y cuesta 20 monedas. La Avariciosa cuesta 30.
- La Ludópata requiere predecir el resultado de una moneda real. La Desafiadora requiere ganar un 1v3.
- La Gemela da otra copa al mago elegido cuando se asegura. Si la roba el compañero elegido, el anterior portador pasa a ser su pareja.
- Sacrificio consume el objeto indicado. La Arcana cuesta tres de maná y la Viajera requiere haber recorrido doce pasos. La Borracha registra tres chupitos y suma tres de maná al confirmarla.

Al final se concede una copa extra por cada récord de pasos, monedas restantes, chupitos, victorias y hechizos lanzados. Si hay empate, cada líder recibe una. Se omiten categorías con el marcador a cero. Gana quien tenga más copas y la victoria puede ser compartida.

El guardado local conserva un único progreso en `user://partida-v1.dat`, incluidas las cifras a medio introducir y los pasos pendientes al encontrar una copa. Las partidas terminadas con reglas anteriores mantienen su puntuación original.

## Desarrollo

El catálogo y las maldiciones están en [catalogo.gd](partida/catalogo.gd), la red de casillas en [mapa.gd](partida/mapa.gd) y las reglas en [motor.gd](partida/motor.gd). El anfitrión valida las acciones de cada jugador y su número de revisión. Los mandos reciben los botones disponibles, las fichas y los inventarios.

Desde la raíz del proyecto, con Godot 4.8 y sus plantillas de exportación, el SDK de Android y JDK 17 configurados en el editor, se pueden ejecutar las pruebas y generar los binarios.

```sh
mkdir -p build
touch build/.gdignore
godot --headless --import
godot --headless --script pruebas/partida.gd
godot --headless --export-debug Linux
godot --headless --export-debug Android
```

Para abrir el mando de Godot en una segunda ventana del equipo usa `godot --resolution 400x780 -- --mando`. Conecta a `127.0.0.1` con el código de la sala. El mando web se sirve también en `http://127.0.0.1:8765/`.
