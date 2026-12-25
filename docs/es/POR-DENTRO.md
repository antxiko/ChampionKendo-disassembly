# Por dentro

## Rehacer la ROM

La imagen no se distribuye. Con la tuya en la raíz como `kendo.rom` (32.768 bytes, sha1 `f9e9a6e517ee0b9b3147abb6144b31ed2ca8dbda`):

    make comprueba    # el sha256 del volcado
    make              # el listado, el reensamblado byte a byte y las comprobaciones
    make test         # las pruebas (las del juego necesitan gcc y una BIOS de MSX)
    make web          # las páginas, con Jekyll

## Las cifras

| | |
|---|---|
| bytes | 32.768 |
| de ellos, código | 14.440 |
| y datos, con nombre | 18.328 |
| bytes sin identificar | 0 |
| instrucciones | 6.912 |
| instrucciones comentadas | 3.564 (51,6 %) |
| rutinas y etiquetas | 827 |

## Las comprobaciones

En **trece partidas**, la pantalla pintada desde la ROM y la del cartucho ejecutado: 0 bytes distintos. Solo en la más larga son 346.018 cuadros.

El ritmo está medido en nuestro emulador, no en un MSX.

## Cómo están hechos los luchadores

**No son sprites**: son parte del fondo, de 3 o 4 casillas de ancho por 6 de alto. Solo la espada es un sprite, o dos. La ropa del rival se cambia de color al vuelo, mientras se copia.

## Los parientes

El motor de sonido comparte casi la mitad con Champion Ice Hockey, Doki Doki Penguin Land, Zoom 909 y Bank Panic, todos de Sega. También lleva los cuatro bytes que callan un chip que el MSX no tiene.

## La memoria

| Zona | Qué hay |
|---|---|
| 0xE000 | qué clase de partida es |
| 0xE00A | el nivel |
| 0xE010 | los minutos y los segundos |
| 0xE049 | los rivales vencidos: la ropa |
| 0xE04E | la dureza |
| 0xE058 | si el combate que viene es a oscuras |
| 0xE100 | el luchador de la derecha |
| 0xE140 | el de la izquierda |
| 0xE203 | los puntos |
