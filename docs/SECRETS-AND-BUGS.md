# Secrets and bugs

## The three animals

![all three](imagenes/raton_gato_y_perro.png)

*The names are ours, from what they look like.*

Now and then, something crosses the hall. While it is there, **the points are multiplied**.

![the mouse](imagenes/raton.gif)

**The mouse, by 2.** Score kote, do and kote in a row, without the opponent scoring in between (`kote_do_kote`, 0x816F).

![the cat](imagenes/gato.gif)

**The cat, by 3.** Win with full energy when there is less than 1:30 left. It comes in the next fight, on reaching 1:00.

![the dog](imagenes/perro.gif)

**The dog, by 5.** The same, but winning with 1:30 or more.

By teams you get them **by blocking blows** without being scored on (`cuenta_paradas`, 0x81CA): with two, the mouse; with three, the cat; with five, the dog.

![running](imagenes/anim_raton.gif)

![running](imagenes/anim_gato.gif)

![running](imagenes/anim_perro.gif)

## The fight in the dark

![in the dark](imagenes/a_oscuras.gif)

**Win with between 1 and 9 seconds left**, in the individual game and against the computer. The next fight will be in the dark, and the points **will be worth ten times more** (`luz`, 0x6B6D).

![the outline](imagenes/silueta_a_oscuras.png)

![the hall](imagenes/sala_a_oscuras.png)

*Only the opponent's outline is left. Of the judge, the flags.*

![the light comes back](imagenes/vuelve_la_luz.gif)

![losing in the dark](imagenes/final_a_oscuras.gif)

## Who is under the helmet

![under the helmet](imagenes/debajo_del_casco.png)

At the end, the winner takes off the helmet. If the computer wins, it is a boy. **But sometimes it is a girl**:

![the girl](imagenes/final_chica.gif)

She comes out when the thousands digit of your points is the same as the last digit of the seconds left.

**And there is another who never comes out**: player 1's, in white. She is drawn in full, and no instruction asks for her.

![the one who never comes out](imagenes/anim_sin_casco_chica_sin_usar.gif)

![the player](imagenes/anim_sin_casco_chico.gif)

![the opponent](imagenes/anim_sin_casco_rival_chico.gif)

![the opponent, a girl](imagenes/anim_sin_casco_rival_chica.gif)

*The one who never comes out, the player, the opponent and the opponent when she is a girl.*

## The bugs

- **The brake that does not brake.** If a blow takes you past the opponent, the program wants to stop you, but it gets the instruction wrong (`frena`, 0x601E). You go right through and miss.
- **A digit gets lost now and then.** The points are written without holding off the interrupts. It has happened to us three times, and it does not show.
- **The wrong byte.** At power-up, the cartridge looks for where it is so as to switch on its other half, and looks at the wrong two bits (at 0x4057). With the cartridge in a normal slot nothing happens; in an expander, it may not find itself. *Tested by simulating the slots.*

Six other cartridges carry that same bug: Bank Panic, Doki Doki Penguin Land, Flicky, Hang-On, Ninja Princess and Champion Ice Hockey. That is why there are **copies with that byte put right**. We believe the original is the one with the bug, ours.

## The other copies

![Topia](imagenes/copia_topia.png)

![Topia's title](imagenes/copia_topia_titulo.png)

*The Korean one by Topia, with the shouts and the places in Korean. It checks that nobody has erased its signature.*

![Wooden Sword](imagenes/copia_cinta.png)

![Wooden Sword's title](imagenes/copia_cinta_titulo.png)

*"Wooden Sword", an Italian tape from 1989. Where it said SEGA it says ED ORA, "and now".*
