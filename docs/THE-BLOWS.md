# The blows

| | men | do | kote | tsuki |
|---|---|---|---|---|
| Points | 500 | 500 | 300 | **1,000** |
| Energy it takes | 25 | 20 | 15 | **30** |
| Energy a miss costs | 3 | 2 | 1 | 4 |
| Points for blocking it | 200 | 200 | 300 | 100 |

## The distance

**Each blow scores at a single distance.** They are steps of eight pixels, counted just before the sword falls:

| | |
|---|---|
| men, do and kote | 6 steps |
| tsuki | 8 steps |

One step closer, the swords clash and you separate. Further away, you miss and get tired.

![it does not reach](imagenes/golpe_que_no_llega.gif)

*Measured by placing the two fighters in memory.*

## All four, from both sides

![men](imagenes/golpe_men_derecha.gif)

![men, from the left](imagenes/golpe_men_izquierda.gif)

*Men: メーン!*

![do](imagenes/golpe_do_derecha.gif)

![do, from the left](imagenes/golpe_do_izquierda.gif)

*Do: ドーウ!*

![kote](imagenes/golpe_kote_derecha.gif)

![kote, from the left](imagenes/golpe_kote_izquierda.gif)

*Kote: コテ!*

![tsuki](imagenes/golpe_tsuki_derecha.gif)

![tsuki, from the left](imagenes/golpe_tsuki_izquierda.gif)

*Tsuki: ツキ!*

A blow lasts half a second. After the first third, the other can no longer start one: **only guard**.

## Blocking them

**Guarding only works in the same direction as the blow.** The guard lasts a second, and meanwhile you do not walk.

![blocking men](imagenes/parada_men_por_la_derecha.gif)

![blocking men, from the left](imagenes/parada_men_por_la_izquierda.gif)

![blocking do](imagenes/parada_do_por_la_derecha.gif)

![blocking do, from the left](imagenes/parada_do_por_la_izquierda.gif)

![blocking kote](imagenes/parada_kote_por_la_derecha.gif)

![blocking kote, from the left](imagenes/parada_kote_por_la_izquierda.gif)

![blocking tsuki](imagenes/parada_tsuki_por_la_derecha.gif)

![blocking tsuki, from the left](imagenes/parada_tsuki_por_la_izquierda.gif)

## Both at once

![at once](imagenes/los_dos_a_la_vez.gif)

When both strike, it is settled together (`comparan`, 0x7E86):

- Two the same, or men against do, or kote against tsuki, **cancel out**.
- In the other pairings distance decides: **up close men and do win; a little further away, kote and tsuki**.
