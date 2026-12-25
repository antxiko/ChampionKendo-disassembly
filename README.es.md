# Champion Kendo - desensamblado comentado

*(Also [in English](README.md).)*

El desensamblado comentado de **Champion Kendo** (Sega / Pony Canyon, 1986) para MSX, un cartucho de 32 KB.

- **100 %** del binario explicado: 14.440 bytes de código y 18.328 de datos con nombre; ni un byte sin asignar.
- **51,6 %** de las instrucciones comentadas, 827 rutinas y etiquetas.
- El listado reensambla en el volcado **byte a byte** (`make verify`).
- A qué distancia puntúa cada golpe y qué gana a qué: [LOS GOLPES](docs/es/LOS-GOLPES.md). Cuánto acierta el ordenador en cada nivel: [EL RIVAL](docs/es/EL-RIVAL.md).
- El ratón, el gato, el perro y el combate a oscuras: [SECRETOS Y FALLOS](docs/es/SECRETOS-Y-FALLOS.md).
- Cada imagen y cada sonido sale de leer la ROM o de ejecutarla en un MSX emulado por nosotros.

La web: <https://antxiko.github.io/ChampionKendo-disassembly/es/>
(en inglés: <https://antxiko.github.io/ChampionKendo-disassembly/>).

## Rehacerlo

La imagen del original no se distribuye. Pon la tuya en la raíz como `kendo.rom` (sha1 `f9e9a6e5...`) y ejecuta `make`. Los detalles están en [POR DENTRO](docs/es/POR-DENTRO.md).

## Legal

El juego es de sus titulares. La licencia de `LICENSE` cubre solo las herramientas, los comentarios, el análisis y la documentación. Lee [AVISO-LEGAL.md](AVISO-LEGAL.md).
