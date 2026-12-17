# Bajo Party

Proyecto Godot 4.8 con GDScript. El portátil mostrará el tablero y llevará la partida. Los cuatro mandos podrán combinar Android (APK) e iPhone (Safari en la red local). La escena inicial permite comprobar las dos exportaciones.

Abre `project.godot` con Godot. Desde este directorio puedes generar las compilaciones de desarrollo con los siguientes comandos.

```sh
mkdir -p build
godot --headless --import
godot --headless --export-debug Linux
godot --headless --export-debug Android
```

El diseño inicial está en [docs/diseno-original.txt](docs/diseno-original.txt). Los tres actos compartirán un tablero con bifurcaciones, zonas visibles inicialmente inaccesibles, portales y desplazamientos rápidos. Quedan pendientes los castigos grupales, las situaciones que activan castigos, el catálogo de hechizos y las reglas de las varitas.

## Mando para iPhone

Conecta el portátil y el iPhone al mismo punto de acceso. Ejecuta `./mando-iphone.sh` en el portátil y abre en Safari la dirección de esa red que aparece en la terminal. El servidor sirve la pantalla inicial mientras la terminal está abierta. Puedes detenerlo con Ctrl+C. Los controles de partida y la sincronización están pendientes en ambas plataformas.
