# Playground: Física 1.1 — caja de juguetes de física para BeamNG.drive

[Português](README.md) · [English](README.en.md) · **Español** · 🌐 **Sitio y descarga:** https://void3333.github.io/playground-fisica-beamng/

Un panel en español, inglés y portugués para jugar con la física de BeamNG.drive en el **Modo libre**, hecho para que un adulto y un niño jueguen juntos. El niño toca **“Jugar ahora: Bolos en el garaje”**: el mod crea diez barriles de verdad, lanza el auto y cuenta los bolos derribados. Después puede cambiar **una** cosa (velocidad, material, gravedad) e intentarlo otra vez.

Probado en BeamNG.drive **0.40.6.0** (build 312033), Windows 11, i5‑12400F, RTX 2060 6 GB y 16 GB de RAM. Funciona **sin internet**, no usa consola y no cambia archivos del juego.

## Instalar

**Con el instalador (recomendado).** Cierra BeamNG.drive y haz doble clic en `InstalarPlayground.exe`, o en `Instalar Playground.cmd` dentro de `Playground-1.1.0-instalador.zip`. El instalador:

- encuentra `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods`;
- guarda la versión anterior en `%LOCALAPPDATA%\BeamNG\BeamNG.drive\playground_georg_backups\<fecha>`, fuera de `mods`, para que nunca haya dos copias activas;
- mueve al respaldo una copia descomprimida (`mods\unpacked\playground_georg`), si existe, y limpia solo el registro de Playground en `mods\db.json` (también con respaldo).

Windows SmartScreen puede decir “Windows protegió su PC” porque el instalador pequeño no tiene firma: haz clic en **Más información → Ejecutar de todas formas**, o usa el método `.cmd` / manual.

**Manual.** Copia `playground_georg.zip` a `%LOCALAPPDATA%\BeamNG\BeamNG.drive\current\mods\` sin descomprimir. Deja una sola copia: nada en `mods\unpacked\playground_georg`.

## Abrir y usar

1. Abre el juego → **Modo libre** → mapa **Cuadrícula, Pequeña, Pura** (el más plano).
2. **Esc → Aplicaciones de interfaz → Editar → Agregar → “Playground: Física”**.
3. Elige el idioma en 🌐 de la pantalla de inicio (o en Ajustes). La primera vez el panel sigue el idioma del juego.
4. Arrastra el panel por el título, cambia el tamaño desde la esquina naranja y usa **–** para minimizar. El panel se aparta solo del minimapa.

| Sección | Qué hace |
|---|---|
| **Inicio** | Un toque: Bolos en el garaje. También lleva a la Caja de juguetes y al Caos. |
| **Biblioteca** | 50 experimentos con búsqueda por nombre, material, dificultad, mecánica y modo (**Enséñame**, **Prepáralo**, **Ejecutar**). Cada ficha dice qué pasa, qué controlas, qué superar y qué se midió en el juego. |
| **Juguetes** | Los 125 vehículos y objetos reales de esta instalación (oficiales y de mods activos), con vista previa, categorías, crear, duplicar y quitar. |
| **Misiones** | Salto lunar, Freno de precisión y Elevador invertido, con marcador y récord. |
| **Poderes** | 10 modos temáticos, empujones, velocidad objetivo (pedida × alcanzada), cohete, vuelo, giro, congelar, teletransporte, atracción/repulsión, onda expansiva, jabón/superadherencia. |
| **Universo** | Gravedad, tiempo de la simulación, congelar la física y **Restaurar universo** (siempre Tierra -9,81 y 1×). |
| **IA** | Elige participantes y objetivo: perseguir, huir, seguir, pasear*, detener; devuelve el volante. |
| **Caos** | Una semilla + intensidad (1 Tranquilo … 5 Experimental) se vuelve un plan descrito con su costo antes de ejecutarlo. Misma semilla, versión y catálogo = mismo plan. |
| **Manual** | Guía con búsqueda y **tus** atajos de teclado (leídos de la configuración del juego). |
| **Ajustes** | Idioma, límite de objetos, modo rendimiento, confirmación de escenas pesadas, modo experimental (hasta 5.000 km/h), registro de la sesión, limpiar todo. |

\* Pasear y tráfico necesitan mapas con calles (ej.: Cuadrícula, Gigante). Perseguir, huir y seguir funcionan incluso en la Cuadrícula Pequeña.

**Botón DETENER (rojo, siempre visible):** termina el experimento, cancela lo programado, apaga campos, IA y congelamientos y devuelve la gravedad, el tiempo y la fricción que el mod todavía controla. Tus autos nunca se borran; para quitar los objetos del mod usa Ajustes → Limpiar todo.

Los nombres de los objetos de la Caja de juguetes vienen del propio juego, así que siguen el idioma del juego.

## Actualizar y volver a la versión anterior

- **Actualizar:** cierra el juego y ejecuta el instalador nuevo. Con el juego abierto se niega, porque BeamNG sigue leyendo el índice del zip viejo y el panel desaparece hasta reiniciar.
- **Volver:** cierra el juego y ejecuta `Voltar versao anterior.cmd`. Restaura el último respaldo o, si no hay, la **0.4.0** incluida en `reversao-0.4.0\playground_georg.zip`.
- **Desinstalar:** `Desinstalar Playground.cmd`. El respaldo queda guardado.

## Límites honestos

- **Indestructible:** los autos indestructibles no existen en el juego. Lo contrario, “Auto de Papel”, suelta las piezas.
- **Multiplicador de potencia:** en lugar de tocar el motor usamos **fuerzas** (hiperaceleración, cohete).
- **Velocidades experimentales:** llegan al valor pedido (5.000 → 4.972 km/h en 0,5 s), pero el arrastre la baja a ~1.500 km/h en 2 s y el auto despega. “Velocidad de la Luz” es solo un nombre.
- **Tira y afloja:** depende de enganches entre vehículos y no se automatizó.

Detalles (en portugués) en `docs/VERIFICACAO.md`.

## Para desarrolladores

- Fuente del mod: `mod/` (raíz del zip: `lua/` y `ui/`). Traducciones del panel: `mod/ui/modules/apps/PlaygroundGeorg/data/ui.en.json` y `ui.es.json` (frase en portugués → traducción); fichas y manual: `experiencias.<lang>.json`, `manual.<lang>.json`.
- Pruebas: `.\testar.ps1`. Paquetes: `.\empacotar.ps1`.
