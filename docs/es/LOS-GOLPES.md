# Los golpes

| | men | do | kote | tsuki |
|---|---|---|---|---|
| Puntos | 500 | 500 | 300 | **1.000** |
| Energía que quita | 25 | 20 | 15 | **30** |
| Energía que cuesta fallar | 3 | 2 | 1 | 4 |
| Puntos por pararlo | 200 | 200 | 300 | 100 |

## La distancia

**Cada golpe puntúa a una sola distancia.** Son pasos de ocho puntos de pantalla, contados justo antes de caer la espada:

| | |
|---|---|
| men, do y kote | 6 pasos |
| tsuki | 8 pasos |

Un paso más cerca, las espadas chocan y os separáis. Más lejos, fallas y te cansas.

![no llega](../imagenes/golpe_que_no_llega.gif)

*Medido colocando a los dos luchadores en la memoria.*

## Los cuatro, por los dos lados

![men](../imagenes/golpe_men_derecha.gif)

![men, por la izquierda](../imagenes/golpe_men_izquierda.gif)

*Men: メーン!*

![do](../imagenes/golpe_do_derecha.gif)

![do, por la izquierda](../imagenes/golpe_do_izquierda.gif)

*Do: ドーウ!*

![kote](../imagenes/golpe_kote_derecha.gif)

![kote, por la izquierda](../imagenes/golpe_kote_izquierda.gif)

*Kote: コテ!*

![tsuki](../imagenes/golpe_tsuki_derecha.gif)

![tsuki, por la izquierda](../imagenes/golpe_tsuki_izquierda.gif)

*Tsuki: ツキ!*

Un golpe dura medio segundo. Pasado el primer tercio, el otro ya no puede empezar el suyo: **solo cubrirse**.

## Pararlos

**Solo vale cubrirse en la misma dirección que el golpe.** La guardia dura un segundo, y mientras tanto no andas.

![para el men](../imagenes/parada_men_por_la_derecha.gif)

![para el men, por la izquierda](../imagenes/parada_men_por_la_izquierda.gif)

![para el do](../imagenes/parada_do_por_la_derecha.gif)

![para el do, por la izquierda](../imagenes/parada_do_por_la_izquierda.gif)

![para el kote](../imagenes/parada_kote_por_la_derecha.gif)

![para el kote, por la izquierda](../imagenes/parada_kote_por_la_izquierda.gif)

![para el tsuki](../imagenes/parada_tsuki_por_la_derecha.gif)

![para el tsuki, por la izquierda](../imagenes/parada_tsuki_por_la_izquierda.gif)

## Los dos a la vez

![a la vez](../imagenes/los_dos_a_la_vez.gif)

Cuando los dos golpean, se resuelve junto (`comparan`, 0x7E86):

- Dos iguales, o men contra do, o kote contra tsuki, **se anulan**.
- En los demás cruces decide la distancia: **de cerca ganan men y do; un poco más lejos, kote y tsuki**.
