# Secretos y fallos

## Los tres animales

![los tres](../imagenes/raton_gato_y_perro.png)

*Los nombres son nuestros, por lo que parecen.*

De vez en cuando, algo cruza la sala. Mientras está ahí, **los puntos se multiplican**.

![el ratón](../imagenes/raton.gif)

**El ratón, por 2.** Puntúa kote, do y kote seguidos, sin que el rival puntúe en medio (`kote_do_kote`, 0x816F).

![el gato](../imagenes/gato.gif)

**El gato, por 3.** Gana con toda la energía cuando queden menos de 1:30. Sale en el combate siguiente, al llegar a 1:00.

![el perro](../imagenes/perro.gif)

**El perro, por 5.** Lo mismo, pero ganando con 1:30 o más.

Por equipos se consiguen **parando golpes** sin que te marquen (`cuenta_paradas`, 0x81CA): con dos, el ratón; con tres, el gato; con cinco, el perro.

![corren](../imagenes/anim_raton.gif)

![corren](../imagenes/anim_gato.gif)

![corren](../imagenes/anim_perro.gif)

## El combate a oscuras

![a oscuras](../imagenes/a_oscuras.gif)

**Gana con entre 1 y 9 segundos por delante**, en individual y contra el ordenador. El combate siguiente será a oscuras, y los puntos **valdrán diez veces más** (`luz`, 0x6B6D).

![la silueta](../imagenes/silueta_a_oscuras.png)

![la sala](../imagenes/sala_a_oscuras.png)

*Del rival solo queda la silueta. Del juez, las banderas.*

![vuelve la luz](../imagenes/vuelve_la_luz.gif)

![perder a oscuras](../imagenes/final_a_oscuras.gif)

## Quién hay debajo del casco

![debajo del casco](../imagenes/debajo_del_casco.png)

Al final, el que gana se quita el casco. Si gana el ordenador, es un chico. **Pero a veces es una chica**:

![la chica](../imagenes/final_chica.gif)

Sale cuando la cifra de los millares de tus puntos es igual que la última de los segundos que quedaban.

**Y hay otra que no sale nunca**: la del jugador 1, de blanco. Está dibujada entera, y ninguna instrucción la pide.

![la que no sale](../imagenes/anim_sin_casco_chica_sin_usar.gif)

![el jugador](../imagenes/anim_sin_casco_chico.gif)

![el rival](../imagenes/anim_sin_casco_rival_chico.gif)

![la rival](../imagenes/anim_sin_casco_rival_chica.gif)

*La que no sale, el jugador, el rival y la rival.*

## Los fallos

- **El freno que no frena.** Si un golpe te lleva más allá del rival, el programa quiere pararte, pero se equivoca de instrucción (`frena`, 0x601E). Lo atraviesas y fallas.
- **Alguna cifra se pierde.** Los puntos se escriben sin tapar las interrupciones. Nos ha pasado tres veces, y no se nota.
- **El byte equivocado.** Al arrancar, el cartucho busca dónde está para encender su otra mitad, y mira los dos bits que no son (en 0x4057). Con el cartucho en una ranura normal no pasa nada; en un ampliador, puede no encontrarse. *Probado simulando las ranuras.*

Ese mismo fallo lo llevan otros seis cartuchos: Bank Panic, Doki Doki Penguin Land, Flicky, Hang-On, Ninja Princess y Champion Ice Hockey. Por eso circulan **copias con ese byte arreglado**. Creemos que el original es el del fallo, el nuestro.

## Las otras copias

![Topia](../imagenes/copia_topia.png)

![el título de Topia](../imagenes/copia_topia_titulo.png)

*La coreana de Topia, con los gritos y los puestos en coreano. Comprueba que nadie le haya borrado su firma.*

![Wooden Sword](../imagenes/copia_cinta.png)

![el título de Wooden Sword](../imagenes/copia_cinta_titulo.png)

*«Wooden Sword», cinta italiana de 1989. Donde decía SEGA pone ED ORA, «y ahora».*
