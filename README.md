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

## Reglas de esta versión

- El tablero crece de 40 a 68 y 104 casillas. Las tres islas son visibles durante el día, sus portales se activan al anochecer y el anillo exterior emerge durante el eclipse. Los dados tienen seis, siete y ocho caras respectivamente. Cada cruce ofrece todas sus salidas mientras queden pasos. Los portales y los puentes de constelaciones consumen un paso.
- Cada mago empieza con cinco monedas. Al caer en el bazar elige si quiere entrar y puede comprar un objeto. Las botas suman tres pasos y la brújula añade un paso a la tirada.
- Hay una reliquia en el tablero. Al caer en su casilla puedes intentar conseguirla o dejarla allí. Al conseguirla o fallar el reto se sortea otra ubicación. Gana quien acumule más reliquias. Desempatan las victorias en pruebas.
- Las espadas cruzadas indican un Reto. Elige rival para disputar un duelo de ocho monedas. Si hay empate o pierden ambos, el premio queda desierto. El duelo se resuelve dentro del turno y los castigos duran hasta la prueba de fin de ronda.
- La Normal cuesta 20 monedas y la Avariciosa, 30. La Ludópata requiere predecir el resultado de una moneda real. La Gemela da otra a un mago de tu elección. La Desafiadora requiere ganar un 1v3. Sacrificio consume el objeto indicado. La Arcana cuesta tres de maná y la Viajera requiere haber recorrido doce pasos.
- En el segundo acto, aterriza en cualquiera de las tres islas de portales para obtener la varita de viento. Tras el segundo jefe la recibe quien aún la necesite. El hechizo cuesta dos puntos de maná y suma tres pasos.
- Cada mando lleva el recuento de su mago. Durante tu turno los tres primeros registros voluntarios dan un punto de maná cada uno. Los registros de solo estadística sirven para el resumen. Confirmar un Brindis añade un chupito y un punto de maná. Confirmar la reliquia Borracha añade tres de cada uno. Puedes usar una bebida sin alcohol. Las confirmaciones ya cuentan para el resumen.
- Las casillas de maldición y enlace afectan a la siguiente prueba. Perder un jefe aplica una maldición a todos hasta acabar la siguiente prueba. Los dos jefes se resuelven en grupo y se registra el resultado en el portátil.
- Al final de cada ronda se sortea una prueba de todos contra todos, 2v2 o 1v3. Los duelos tienen su propio sorteo. Cada sorteo agota sus pruebas antes de repetirlas. Las pruebas sustituidas cuentan como vistas. Tras una hora de juego se activa una pausa para agua.
- El guardado local conserva un único progreso en `user://partida-v1.dat`, incluidas las cifras a medio introducir. El resumen final muestra reliquias, victorias, pasos, hechizos, chupitos y jefes vencidos.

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
