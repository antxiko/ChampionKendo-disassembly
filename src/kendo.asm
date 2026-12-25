; ==========================================================================
; Champion Kendo - ROM de 32 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: "AB" e INIT en 0x4010
;   0x4000..0x4010  (16 bytes)

; ----------------------------------------------------------------------
; =====  Cabecera del cartucho y arranque  =====
; ----------------------------------------------------------------------
DATA_cabecera:
	defb 041h,042h,010h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB.@............

; ======================================================================
; CODIGO 0x4010..0x4066  (86 bytes)
; ======================================================================


arranque:		; INIT: pila, gancho de la interrupcion, variables, VDP y la otra mitad del cartucho
	di			;4010   ; nada de interrupciones hasta tener la pantalla
	ld sp,0e100h		;4011   ; la pila, justo debajo de las fichas de los luchadores
	im 1		;4014   ; la BIOS atiende la interrupcion en 0x38
	ld a,0c3h		;4016   ; 0xC3 es jp
	ld (0fd9ah),a		;4018   ; el gancho H.TIMI, que la BIOS llama en cada cuadro
	ld hl,04555h		;401b   ; a donde salta
	ld (0fd9bh),hl		;401e   ; el salto entero
	ld hl,0e000h		;4021   ; el modo
	ld de,0e001h		;4024   ; el byte siguiente
	ld bc,001ffh		;4027   ; 512 bytes
	ld (hl),l			;402a   ; L vale cero: se borra con el mismo
	ldir		;402b   ; y se borra lo demas
	call de_fabrica		;402d   ; los valores de fabrica
	call puerto_vdp		;4030   ; el puerto del VDP que dice la BIOS
	ld b,00ah		;4033   ; 60 cuadros, mas o menos
	call espera_b		;4035   ; una espera: casi un segundo
	call vdp_listo		;4038   ; C, el puerto de ordenes
	ld b,010h		;403b   ; ocho parejas de valor y registro
	ld hl,04066h		;403d   ; datos: valores vdp
	otir		;4040   ; al VDP
	call 00138h		;4042   ; BIOS RSLREG - Reads the primary slot register | que ranura hay puesta en cada pagina
	rrca			;4045   ; los bits 2 y 3, los de la pagina 1: la del cartucho
	rrca			;4046   ; dos veces: a los bits 0 y 1
	and 003h		;4047   ; se quedan en 0 a 3
	ld c,a			;4049   ; para buscar en la tabla
	ld b,000h		;404a
	ld hl,0fcc1h		;404c   ; EXPTBL: el bit 7 dice si esa ranura esta ampliada
	add hl,bc			;404f   ; la entrada de esa ranura
	or (hl)			;4050   ; la ranura, con ese bit
	ld c,a			;4051   ; a C
	inc hl			;4052   ; cuatro mas alla: SLTTBL, el registro de subranuras
	inc hl			;4053
	inc hl			;4054
	inc hl			;4055
	ld a,(hl)			;4056   ; las cuatro subranuras puestas, dos bits por pagina
	and 0c0h		;4057   ; FALLO: los bits 6 y 7 son la subranura de la pagina 3; la de la 1 va en el 2 y el 3 (0x0C)
	or c			;4059   ; ENASLT solo mira los bits 2 y 3, asi que pide siempre la subranura 0
	ld hl,08000h		;405a   ; la mitad de arriba del cartucho, 0x8000
	call 00024h		;405d   ; BIOS ENASLT - Switches to specified slot and page definitively
	call silencio		;4060   ; el PSG, mudo
	jp enciende_interrupciones		;4063   ; al rotulo de Sega

; ----------------------------------------------------------------------
; DATOS valores_vdp: Ocho parejas (valor, 0x80 + registro): SCREEN 2, nombres
;   en 0x3800, patrones en 0, colores en 0x2000, atributos de sprite en
;   0x3B00, patrones de sprite en 0x1800 y borde negro; sprites de 16 x 16
;   0x4066..0x4076  (16 bytes)
DATA_valores_vdp:
	defb 002h,080h	; 4066
	defb 082h,081h	; 4068
	defb 00eh,082h	; 406a
	defb 0ffh,083h	; 406c
	defb 003h,084h	; 406e
	defb 076h,085h	; 4070
	defb 003h,086h	; 4072
	defb 001h,087h	; 4074

; ======================================================================
; CODIGO 0x4076..0x541a  (5028 bytes)
; ======================================================================


cambia_pausa:		; STOP: si no hay pausa, la pone; si la hay, la quita
	push af			;4076
	ld a,(0e04ah)		;4077   ; la pausa: 80 mas, recien puesta
	or 000h		;407a   ; no cambia A: deja Z segun valga
	jr z,L_4089		;407c   ; no habia: a ponerla
	bit 7,a		;407e   ; bit 7: acaba de ponerse y aun no la ha visto la interrupcion
	jr nz,L_4089		;4080   ; aun no la ha visto
	ld a,000h		;4082   ; se quita
	ld (0e04ah),a		;4084   ; la pausa: 80 mas, recien puesta
	jr L_408E		;4087
L_4089:
	ld a,0ffh		;4089   ; bit 7 y los demas: recien puesta
	ld (0e04ah),a		;408b   ; la pausa: 80 mas, recien puesta
L_408E:
	pop af			;408e
	ret			;408f

; ----------------------------------------------------------------------
; =====  La vuelta de fuera: rotulo de Sega, titulo, eleccion o muestra, y partida  =====
; ----------------------------------------------------------------------
enciende_interrupciones:		; Bit 5 del registro 1 y a la vuelta de fuera
	call vdp_listo		;4090
	ld hl,0e031h		;4093   ; el registro 1 del VDP
	set 5,(hl)		;4096   ; bit 5: el VDP pide la interrupcion
	ld a,(hl)			;4098
	out (c),a		;4099   ; el valor
	ld a,081h		;409b   ; el registro 1
	out (c),a		;409d   ; al registro 1
	ld ix,0e100h		;409f   ; IX apunta siempre a las fichas de los luchadores: la de la derecha en +00 y la de la izquierda en +40
	ld a,001h		;40a3   ; la ronda que se ensena en las muestras
	ld (0e20bh),a		;40a5   ; la ronda de la ultima partida, para la muestra
vuelve_al_rotulo:		; Aqui se vuelve al acabar una partida o una muestra
	call silencio		;40a8   ; sin musica
	call apaga_pantalla		;40ab   ; sin pantalla
	ei			;40ae
	halt			;40af   ; se espera a que la interrupcion la apague
	di			;40b0
	call carga_dibujos		;40b1   ; letras, sprites, barras y puestos
	call borra_pantalla		;40b4   ; en blanco
	call presentacion		;40b7   ; rotulo de Sega, titulo y eleccion; Z si nadie ha tocado nada
	jr z,vuelve_al_rotulo		;40ba   ; entonces, otra vez
	call silencio		;40bc   ; empieza una partida: silencio
	call apaga_pantalla		;40bf
	ei			;40c2
	halt			;40c3   ; hasta el cuadro siguiente
	di			;40c4
	ld a,001h		;40c5   ; que no se anime el rotulo
	ld (0e040h),a		;40c7   ; la animacion del rotulo: 0, empezar; 1, terminada
	call borra_fichas		;40ca   ; fichas a cero
	call dibujos_sala		;40cd   ; los dibujos de la sala
	call borra_pantalla		;40d0
	call puntos_a_cero		;40d3   ; los puntos de los dos, a cero
	call pinta_sala		;40d6   ; la pared, el suelo y los rotulos
	call pon_juez		;40d9   ; el juez
	call reloj_a_2_00		;40dc   ; el reloj a 2:00
	xor a			;40df
	ld (0e009h),a		;40e0   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	ld (0e048h),a		;40e3   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ld (0e04ch),a		;40e6   ; se estan contando puntos: el reloj no corre ni suena el aviso
	ld a,081h		;40e9   ; sonido 81: la musica del combate
	ld (0e300h),a		;40eb
	ld hl,0e000h		;40ee   ; el modo
	ld a,(hl)			;40f1   ; lo que se ha elegido
	and 00eh		;40f2   ; la clase de combate y los jugadores
	or 041h		;40f4   ; bit 0, hay partida; bit 6, en marcha
	ld (hl),a			;40f6   ; en marcha
	and 00ch		;40f7   ; los bits 2 (un jugador) y 3 (individual)
	rrca			;40f9   ; a los bits 0 y 1
	rrca			;40fa
	ld hl,05479h		;40fb   ; cuatro partidas distintas
	call palabra_de_tabla		;40fe   ; A x 2 en la tabla
	ld a,(0e00ah)		;4101   ; el nivel elegido, del 0 al 10 de dos en dos
	ld (0e04eh),a		;4104   ; es la dureza del ordenador
	push hl			;4107   ; donde empieza la partida
	xor a			;4108
	ld (0e00eh),a		;4109   ; ronda cero
	call escribe_ronda		;410c   ; escribe la ronda, si juega uno
	pop hl			;410f
	jp (hl)			;4110   ; a la partida

; ----------------------------------------------------------------------
; =====  Un jugador, individual: se sigue mientras se gana  =====
; ----------------------------------------------------------------------
partida_1_individual:		; Combates contra el ordenador, uno detras de otro
	ld (ix+00fh),000h		;4111   ; los combates ganados
	call pinta_record		;4115
	call reloj_2_00		;4118
	call pinta_barras		;411b
	ld (ix+000h),020h		;411e   ; fuera de la pantalla, por la derecha
otro_combate_1i:		; Entra otro rival
	call publico_sentado		;4122
	ld a,(ix+00fh)		;4125   ; los combates que lleva, en BCD
	add a,001h		;4128   ; el siguiente
	daa			;412a   ; en BCD
	ld (ix+00fh),a		;412b   ; los combates ganados, a la derecha
	call entran		;412e   ; entran, saludan y "hajime"
vuelta_1i:		; El combate; Z si ha acabado
	call vuelta_de_combate		;4131
	jr nz,vuelta_1i		;4134   ; sigue
	ld a,(0e011h)		;4136   ; los segundos que quedan
	and 00fh		;4139   ; la cifra de abajo
	ld (0e24fh),a		;413b   ; se guarda: decide quien hay debajo del casco (0x6227)
	call nadie_se_cubre		;413e   ; nadie se cubre
	ld a,08ah		;4141   ; sonido 8A: se acabo
	ld (0e300h),a		;4143
	call quien_gana		;4146   ; quien gana, a 0xE00D
	call bandera_del_ganador		;4149
	call se_va_el_perdedor		;414c   ; el perdedor se va
	ld a,(0e00dh)		;414f   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;4152   ; si gana el ordenador, se quita la espada del que se ha ido
	call z,quita_espada_der		;4154
	call silencio		;4157
	call juez_quieto		;415a   ; el juez, de pie
	ld a,(0e00dh)		;415d   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;4160   ; 1: gana el jugador
	jr nz,fin_de_partida		;4161   ; ha perdido: se acabo la partida
	ld a,(0e010h)		;4163   ; queda un minuto o mas?
	or a			;4166   ; los minutos
	jr nz,premio_1i		;4167   ; si: nada
	ld a,(0e011h)		;4169   ; los segundos, en BCD
	ld b,a			;416c
	and 0f0h		;416d   ; quedan diez segundos o mas?
	jr nz,premio_1i		;416f   ; si: nada
	ld a,b			;4171   ; solo queda la cifra de abajo
	and 00fh		;4172   ; la ultima cifra
	jr z,premio_1i		;4174   ; a 0:00 tampoco cuenta
	ld a,080h		;4176   ; SECRETO: ganar con 1 a 9 segundos por delante: el combate que viene es a oscuras
	ld (0e058h),a		;4178   ; el combate siguiente, a oscuras
premio_1i:		; Puntos por ganar, un nivel mas y otro rival
	ld a,0ffh		;417b   ; parado mientras se cuentan puntos
	ld (0e04ch),a		;417d   ; el reloj no corre mientras se cuentan
	call premio_individual		;4180   ; tiempo, energia y rondas
	xor a			;4183
	ld (0e04ch),a		;4184   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call espera_al_animal		;4187   ; si algo cruza la sala, se espera a que se vaya
	ld hl,0e00ah		;418a   ; el nivel
	call sube_hasta_10		;418d   ; uno mas, hasta 10
	ld (0e04eh),a		;4190   ; mas duro
	ld hl,0e049h		;4193   ; los rivales ganados: la ropa
	inc (hl)			;4196   ; otra ropa para el rival
	ei			;4197
	halt			;4198   ; hasta el cuadro siguiente
	di			;4199
	call reloj_a_2_00		;419a   ; el reloj a 2:00
	call reloj_2_00		;419d
	call pinta_barras		;41a0   ; las barras, llenas
	call silencio		;41a3
	ei			;41a6
	halt			;41a7   ; hasta el cuadro siguiente
	di			;41a8
	call ropa_del_rival		;41a9   ; los colores de la ropa nueva
	ld hl,0e000h		;41ac   ; el modo
	set 6,(hl)		;41af   ; en marcha
	res 5,(hl)		;41b1   ; pero el reloj, parado
	ld bc,00000h		;41b3   ; los dos mandos
	ld (0e020h),bc		;41b6   ; sin teclas viejas
	ld a,081h		;41ba   ; sonido 81: la musica del combate
	ld (0e300h),a		;41bc
	xor a			;41bf   ; kote, do, kote: desde el principio
	ld (0e24eh),a		;41c0   ; por donde va kote, do, kote
	ld a,(0e00eh)		;41c3   ; la ronda
	call suma_ronda		;41c6   ; suma 1 a la ronda y la escribe
	jp otro_combate_1i		;41c9
fin_de_partida:		; El rotulo del ganador, y vuelta al rotulo de Sega
	ld a,(0e00eh)		;41cc   ; la ronda a la que se ha llegado
	ld (0e20bh),a		;41cf   ; se vera en las muestras
	call silencio		;41d2
	ei			;41d5
	halt			;41d6   ; hasta el cuadro siguiente
	di			;41d7
	call vencedor		;41d8   ; "SHOUBU ARI!!": hay vencedor
	ld a,082h		;41db   ; sonido 82: la musica del final
	ld (0e300h),a		;41dd
	ei			;41e0
	halt			;41e1   ; hasta el cuadro siguiente
	di			;41e2
	call ensena_ganador		;41e3   ; quien ha ganado se quita el casco
	ld hl,0e000h		;41e6   ; el modo
	ld a,(hl)			;41e9   ; el modo
	ld (0e1ffh),a		;41ea   ; lo que habia en juego, para la muestra que venga
	set 2,(hl)		;41ed   ; la muestra es siempre de un jugador
	ld hl,05447h		;41ef   ; los valores de fabrica, menos el record
	ld de,0e00bh		;41f2   ; los que ha perdido el equipo de la derecha
	ld bc,0002dh		;41f5   ; 45 bytes, desde 0xE00B
	ldir		;41f8   ; y se copia
	ld hl,0e049h		;41fa   ; la ropa del rival, la primera
	ld (hl),000h		;41fd   ; vuelta a la ropa blanca
	ei			;41ff
	halt			;4200   ; hasta el cuadro siguiente
	di			;4201
	xor a			;4202
	ld (0e058h),a		;4203   ; el combate siguiente, a oscuras
	ld (0e052h),a		;4206   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	call fuera_todos		;4209   ; nada cruza la sala
	jp vuelve_al_rotulo		;420c

; ----------------------------------------------------------------------
; =====  Dos jugadores, individual: un solo combate  =====
; ----------------------------------------------------------------------
partida_2_individual:		; Un combate a energia
	call reloj_2_00		;420f
	call pinta_barras		;4212
	call publico_sentado		;4215
	ld (ix+000h),020h		;4218   ; fuera de la pantalla
	call entran		;421c
vuelta_2i:		; El combate
	call vuelta_de_combate		;421f
	jr nz,vuelta_2i		;4222   ; sigue
	call nadie_se_cubre		;4224
	ld a,08ah		;4227   ; sonido 8A: fin del combate
	ld (0e300h),a		;4229
	call quien_gana		;422c
	ld a,(0e00dh)		;422f   ; quien gana
	or a			;4232   ; empate?
	jr nz,gana_uno_2i		;4233   ; 0, empate: hay prorroga
	ld a,081h		;4235   ; sonido 81: la musica del combate
	ld (0e300h),a		;4237
	call dos_puntos		;423a   ; dos puntos en el reloj
	ld bc,00000h		;423d
	ld (0e020h),bc		;4240   ; las teclas del jugador 1
	call saluda_y_empieza		;4244   ; a sus sitios otra vez
	jr vuelta_2i		;4247
gana_uno_2i:		; Hay ganador
	call bandera_del_ganador		;4249
	call se_va_el_perdedor		;424c
	ld a,(0e00dh)		;424f   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;4252   ; el de la izquierda?
	call z,quita_espada_der		;4254
	call silencio		;4257
	call pon_juez		;425a
	ld a,0ffh		;425d
	ld (0e04ch),a		;425f   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call premio_dos		;4262   ; los puntos del tiempo y de la energia
	xor a			;4265
	ld (0e04ch),a		;4266   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call espera_al_animal		;4269
	jp fin_de_partida		;426c

; ----------------------------------------------------------------------
; =====  Un jugador, por equipos: cinco contra cinco  =====
; ----------------------------------------------------------------------
partida_1_equipos:		; Cada equipo, cinco luchadores; el que pierde se va y entra otro
	ld a,(0e00ah)		;426f   ; el nivel
	ld (0e00eh),a		;4272   ; es la ronda
	call pinta_record		;4275
otro_equipo:		; Un equipo nuevo del ordenador
	call color_puestos		;4278   ; los puestos, en negro sobre blanco
	call empieza_equipos		;427b   ; los cinco de cada lado, a cero
otro_combate_1e:		; Un combate a dos puntos
	call borra_circulos		;427e   ; sin circulos ni cruces
	call publico_sentado		;4281
	call entran_equipos		;4284
sigue_1e:		; A sus sitios y "hajime"
	ld bc,00000h		;4287
	ld (0e020h),bc		;428a   ; las teclas del jugador 1
	call saluda_y_empieza		;428e
vuelta_1e:		; El combate
	call vuelta_de_combate		;4291
	jr nz,vuelta_1e		;4294   ; sigue
	call nadie_se_cubre		;4296
	ld a,08ah		;4299   ; sonido 8A: fin del combate
	ld (0e300h),a		;429b
	call quien_gana		;429e
	ld a,(0e00dh)		;42a1   ; 0, empate
	or a			;42a4
	jr nz,acaba_1e		;42a5
	ld a,081h		;42a7   ; otra vez la musica: prorroga hasta el primer punto
	ld (0e300h),a		;42a9
	call dos_puntos		;42ac
	jr sigue_1e		;42af
acaba_1e:		; Hay ganador
	ld a,(0e011h)		;42b1   ; los segundos que quedan
	and 00fh		;42b4   ; la ultima cifra
	ld (0e24fh),a		;42b6   ; la ultima cifra de los segundos al acabar
	call bandera_del_ganador		;42b9   ; el juez levanta la bandera de quien gana
	call se_va_el_perdedor		;42bc
	ld a,(0e00dh)		;42bf   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;42c2   ; el de la izquierda?
	call z,quita_espada_der		;42c4
	call silencio		;42c7
	call pon_juez		;42ca
	ld a,0ffh		;42cd
	ld (0e04ch),a		;42cf   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call premio_equipo_1		;42d2   ; puntos por ganar, solo si gana el jugador
	xor a			;42d5
	ld (0e04ch),a		;42d6   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call espera_al_animal		;42d9
	ld a,(0e00dh)		;42dc   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 001h		;42df   ; el jugador?
	jr nz,pierde_uno_1e		;42e1   ; ha ganado el ordenador
	ld hl,0e00ah		;42e3   ; el nivel
	call sube_hasta_10		;42e6
	ld (0e04eh),a		;42e9   ; cada rival ganado, el siguiente es mas duro
	ei			;42ec
	halt			;42ed   ; hasta el cuadro siguiente
	di			;42ee
	call quita_puntos		;42ef
	ld hl,0e00ch		;42f2   ; un luchador menos en el equipo del ordenador
	inc (hl)			;42f5   ; otro rival fuera
	ld a,(hl)			;42f6
	inc (ix+00fh)		;42f7   ; los combates seguidos del jugador
	ld (ix+04fh),001h		;42fa   ; el que entra empieza de cero
	cp 005h		;42fe   ; los cinco: equipo ganado
	jr z,gana_al_equipo		;4300   ; el quinto
	ld a,081h		;4302   ; sonido 81: la musica del combate
	ld (0e300h),a		;4304
	xor a			;4307
	ld (0e028h),a		;4308   ; los puestos no parpadean
	ld (0e24ch),a		;430b   ; las paradas, a cero
	jp otro_combate_1e		;430e
gana_al_equipo:		; Premio por el equipo, y otro mas duro
	ld a,0ffh		;4311
	ld (0e04ch),a		;4313   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call premio_por_equipo		;4316   ; segun cuantos ha perdido el jugador
	xor a			;4319
	ld (0e04ch),a		;431a   ; se estan contando puntos: el reloj no corre ni suena el aviso
	ld hl,0e00eh		;431d   ; la ronda sube uno, hasta 10
	call sube_hasta_10		;4320
	ld (0e04eh),a		;4323   ; y es la dureza con la que empieza el equipo siguiente
	ld (0e00ah),a		;4326   ; el nivel
	call se_va_el_ganador		;4329   ; el jugador se va
	call silencio		;432c
	ei			;432f
	halt			;4330   ; hasta el cuadro siguiente
	di			;4331
	ld b,00ah		;4332   ; 60 cuadros, mas o menos
	call espera_b		;4334   ; una espera
	ld hl,0e049h		;4337   ; los rivales ganados: la ropa
	inc (hl)			;433a   ; otra ropa
	ei			;433b
	halt			;433c   ; hasta el cuadro siguiente
	di			;433d
	call ropa_del_rival		;433e
	ld a,081h		;4341   ; sonido 81: la musica del combate
	ld (0e300h),a		;4343
	xor a			;4346
	ld (0e028h),a		;4347   ; los puestos no parpadean
	ld a,(0e00eh)		;434a   ; la ronda
	call suma_ronda		;434d   ; una ronda mas en la pantalla
	jp otro_equipo		;4350
pierde_uno_1e:		; Pierde el jugador
	call silencio		;4353
	ei			;4356
	halt			;4357   ; hasta el cuadro siguiente
	di			;4358
	call quita_puntos		;4359
	ld a,081h		;435c   ; sonido 81: la musica del combate
	ld (0e300h),a		;435e
	ld hl,0e00bh		;4361   ; los que ha perdido el equipo de la derecha
	inc (hl)			;4364   ; un luchador menos en el suyo
	ld a,(hl)			;4365   ; los que lleva
	inc (ix+04fh)		;4366   ; los combates ganados, a la izquierda
	ld (ix+00fh),001h		;4369   ; los combates ganados, a la derecha
	cp 005h		;436d   ; los cinco: fin
	jr z,pierde_equipo		;436f   ; el quinto
	ld a,(0e00ah)		;4371   ; el nivel
	ld (0e04eh),a		;4374   ; el rival vuelve a la dureza de su primer luchador
	xor a			;4377
	ld (0e028h),a		;4378   ; los puestos no parpadean
	ld (0e24ch),a		;437b   ; las paradas seguidas, por equipos
	ld a,081h		;437e   ; sonido 81: la musica del combate
	ld (0e300h),a		;4380
	jp otro_combate_1e		;4383
pierde_equipo:		; Se acabo
	call silencio		;4386
	jp fin_de_partida		;4389

; ----------------------------------------------------------------------
; =====  Dos jugadores, por equipos  =====
; ----------------------------------------------------------------------
partida_2_equipos:		; Cinco contra cinco
	call empieza_equipos		;438c
otro_combate_2e:		; Un combate a dos puntos
	call borra_circulos		;438f
	call publico_sentado		;4392
	call entran_equipos		;4395
sigue_2e:		; A sus sitios y "hajime"
	ld bc,00000h		;4398
	ld (0e020h),bc		;439b   ; las teclas del jugador 1
	call saluda_y_empieza		;439f
vuelta_2e:		; El combate
	call vuelta_de_combate		;43a2
	jr nz,vuelta_2e		;43a5   ; sigue
	call nadie_se_cubre		;43a7
	ld a,08ah		;43aa   ; sonido 8A: fin del combate
	ld (0e300h),a		;43ac
	call quien_gana		;43af
	ld a,(0e00dh)		;43b2   ; quien ha ganado: 1, derecha; 2, izquierda
	or a			;43b5   ; empate?
	jr nz,acaba_2e		;43b6   ; hay ganador
	ld a,081h		;43b8   ; sonido 81: la musica del combate
	ld (0e300h),a		;43ba
	call dos_puntos		;43bd
	jr sigue_2e		;43c0
acaba_2e:		; Hay ganador
	call bandera_del_ganador		;43c2
	call se_va_el_perdedor		;43c5
	ld a,(0e00dh)		;43c8   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;43cb   ; el de la izquierda?
	call z,quita_espada_der		;43cd
	call silencio		;43d0
	call pon_juez		;43d3
	ld a,0ffh		;43d6
	ld (0e04ch),a		;43d8   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call premio_equipo_2		;43db   ; puntos por ganar
	xor a			;43de
	ld (0e04ch),a		;43df   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call espera_al_animal		;43e2
	call quita_puntos		;43e5
	ld a,081h		;43e8   ; sonido 81: la musica del combate
	ld (0e300h),a		;43ea
	ld a,(0e00dh)		;43ed   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 001h		;43f0   ; ha ganado el de la derecha?
	jr nz,gana_izq_2e		;43f2   ; no
	ld hl,0e00ch		;43f4   ; los que ha perdido el de la izquierda
	inc (hl)			;43f7   ; uno menos en el equipo de la izquierda
	ld a,(hl)			;43f8
	inc (ix+00fh)		;43f9   ; los combates ganados, a la derecha
	ld (ix+04fh),001h		;43fc   ; los combates ganados, a la izquierda
	jr queda_gente		;4400
gana_izq_2e:		; Ha ganado el de la izquierda
	ld hl,0e00bh		;4402   ; los que ha perdido el equipo de la derecha
	inc (hl)			;4405   ; uno menos en el de la derecha
	ld a,(hl)			;4406
	inc (ix+04fh)		;4407   ; los combates ganados, a la izquierda
	ld (ix+00fh),001h		;440a   ; los combates ganados, a la derecha
queda_gente:		; Al quinto se acaba
	cp 005h		;440e   ; los cinco?
	jr z,gana_equipo_2e		;4410
	ld a,081h		;4412   ; sonido 81: la musica del combate
	ld (0e300h),a		;4414
	xor a			;4417
	ld (0e028h),a		;4418   ; los puestos no parpadean
	jp otro_combate_2e		;441b
gana_equipo_2e:		; Premio por el equipo y final
	call silencio		;441e
	ld a,0ffh		;4421
	ld (0e04ch),a		;4423   ; se estan contando puntos: el reloj no corre ni suena el aviso
	call premio_por_equipo		;4426
	ld b,00ah		;4429   ; 60 cuadros, mas o menos
	call espera_b		;442b
	jp fin_de_partida		;442e

; ----------------------------------------------------------------------
; =====  Una vuelta del combate  =====
; ----------------------------------------------------------------------
vuelta_de_combate:		; Espera un cuadro, mira las teclas y mueve a los dos. NZ si sigue
	xor a			;4431
	ld hl,0e023h		;4432   ; a cero: el reloj corre
	ld (hl),a			;4435   ; la interrupcion puede contar
	ld d,a			;4436
	ld e,a			;4437
	ld (0e020h),de		;4438   ; lo que traia el cuadro anterior, fuera
	ei			;443c
	halt			;443d   ; un cuadro: la interrupcion lee el teclado
	di			;443e
	ld a,(0e050h)		;443f   ; las teclas del jugador 1, del cuadro anterior
	ld b,a			;4442   ; lo del cuadro anterior
	ld a,(0e020h)		;4443   ; las del jugador 1
	cp b			;4446   ; han cambiado?
	jr nz,cambia_1		;4447   ; si: se atiende
	xor a			;4449   ; no: como si no se tocase nada
	ld (0e020h),a		;444a   ; las teclas del jugador 1
	jr mira_2		;444d
cambia_1:		; Solo cuentan en el cuadro en que cambian
	ld (0e050h),a		;444f   ; las teclas del jugador 1, del cuadro anterior
	call mira_stop		;4452   ; STOP: la pausa
mira_2:		; Lo mismo con las del jugador 2
	ld a,(0e000h)		;4455   ; el modo
	bit 2,a		;4458   ; un jugador: ese lado lo lleva el ordenador
	jr nz,mueve		;445a   ; de ese no se leen teclas
	ld a,(0e051h)		;445c   ; las del jugador 2
	ld b,a			;445f   ; lo del cuadro anterior
	ld a,(0e021h)		;4460   ; las del jugador 2, o lo que decide el ordenador
	cp b			;4463   ; han cambiado?
	jr nz,cambia_2		;4464   ; si: se atiende
	xor a			;4466
	ld (0e021h),a		;4467   ; las del jugador 2, o lo que decide el ordenador
	jr mueve		;446a
cambia_2:		; Teclas nuevas
	ld (0e051h),a		;446c   ; las del jugador 2
mueve:		; La interrupcion puede tocar el reloj solo mientras se espera
	ld (hl),001h		;446f   ; el reloj, quieto hasta la vuelta que viene
	ld a,(0e000h)		;4471   ; el modo
	bit 0,a		;4474   ; hay partida: se sigue
	jr nz,mira_pausa		;4476
	ld hl,(0e020h)		;4478   ; en las muestras
	ld a,l			;447b   ; cualquiera de los dos mandos
	or h			;447c   ; cualquiera de los dos
	and 030h		;447d   ; un boton
	jr z,muestra		;447f   ; nadie toca nada
	pop hl			;4481   ; fuera las dos direcciones de vuelta
	pop hl			;4482
	call apaga_pantalla		;4483   ; y a la eleccion
	ei			;4486
	halt			;4487   ; hasta el cuadro siguiente
	di			;4488
	call de_fabrica_combate		;4489   ; los valores de fabrica
	call borra_pantalla		;448c
	call carga_dibujos		;448f
	jp titulo		;4492   ; al titulo
muestra:		; En las muestras tambien el de la derecha lo lleva el programa
	call piensa_por_el_otro		;4495
mira_pausa:		; Con la pausa puesta no se hace nada mas
	ld a,(0e04ah)		;4498   ; la pausa: 80 mas, recien puesta
	or a			;449b   ; hay pausa?
	jr z,mueve_a_los_dos		;449c
	ld a,(0e000h)		;449e   ; el modo
	bit 0,a		;44a1   ; hay partida?
	jp nz,vuelta_de_combate		;44a3   ; otra vuelta sin mover a nadie
mueve_a_los_dos:		; El ordenador, el paso, los golpes y como se resuelven
	call piensa		;44a6   ; lo que decide el ordenador
	call mueve_luchadores		;44a9   ; andar, atacar y cubrirse
	call golpe_de_der		;44ac   ; el golpe de la derecha
	call golpe_de_izq		;44af   ; el de la izquierda
	call resuelve		;44b2   ; se tocan?
	jp ha_acabado		;44b5   ; ha acabado?
sube_hasta_10:		; Suma 1 a (HL), con 10 de tope
	ld a,00ah		;44b8   ; el tope
	inc (hl)			;44ba   ; una mas
	cp (hl)			;44bb   ; se ha pasado?
	jr nc,L_44BF		;44bc
	ld (hl),a			;44be   ; se queda en 10
L_44BF:
	ld a,(hl)			;44bf
	ret			;44c0
quita_puntos:		; Los puntos de los dos a cero, con el reloj parado
	ld hl,0e000h		;44c1   ; el modo
	set 6,(hl)		;44c4   ; en marcha
	res 5,(hl)		;44c6   ; el combate no corre
	ld a,001h		;44c8   ; parado
	ld (0e023h),a		;44ca   ; distinto de cero: el reloj no cuenta
	ld (ix+010h),000h		;44cd   ; los puntos del combate, a la derecha
	ld (ix+050h),000h		;44d1   ; los puntos del combate, a la izquierda
	ret			;44d5
entran:		; Entran, saludan y "hajime": combate individual
	ld a,001h		;44d6   ; parado
	ld (0e023h),a		;44d8   ; distinto de cero: el reloj no cuenta
	ld hl,0e01ah		;44db   ; bit 6, pintar las barras; bit 7, ya llenas
	ld (hl),000h		;44de   ; las barras, por llenar
	ei			;44e0
	halt			;44e1   ; hasta el cuadro siguiente
	set 6,(hl)		;44e2   ; que se pinten las dos barras
	ld (ix+040h),0fch		;44e4   ; a la izquierda de la pantalla
	call luz		;44e8   ; si toca, se apaga la luz
	call entran_andando		;44eb   ; andan hasta su sitio
	jp saluda_y_empieza		;44ee   ; saludo y "hajime"
empieza_equipos:		; Los dos equipos enteros
	ld (ix+000h),020h		;44f1   ; fuera, a la derecha
	ld (ix+040h),0fch		;44f5   ; fuera, a la izquierda
	xor a			;44f9
	ld (0e00bh),a		;44fa   ; luchadores perdidos por el de la derecha
	ld (0e00ch),a		;44fd   ; y por el de la izquierda
	ld (ix+001h),a		;4500   ; el paso: el bit 0 es medio paso, a la derecha
	ld (ix+041h),a		;4503   ; el paso: el bit 0 es medio paso, a la izquierda
	ld (ix+011h),a		;4506   ; los puntos del encuentro, a la derecha
	ld (ix+051h),a		;4509   ; los puntos del encuentro, a la izquierda
	inc a			;450c   ; uno
	ld (ix+00fh),a		;450d   ; el primer combate de cada uno
	ld (ix+04fh),a		;4510   ; los combates ganados, a la izquierda
	ld (0e023h),a		;4513   ; distinto de cero: el reloj no cuenta
	ret			;4516
entran_equipos:		; Reloj a 2:00 y entran los que faltan
	call reloj_a_2_00		;4517
	call reloj_2_00		;451a
	call entran_andando		;451d
	ld hl,0e000h		;4520   ; el modo
	res 7,(hl)		;4523   ; sin prorroga
	ret			;4525
nadie_se_cubre:		; Quita las dos paradas
	ld (ix+007h),000h		;4526   ; la parada: por que cuadro va, a la derecha
	ld (ix+047h),000h		;452a   ; la parada: por que cuadro va, a la izquierda
	ret			;452e
de_fabrica:		; 56 variables con su valor inicial
	ld hl,0543ch		;452f   ; datos: valores de fabrica
	ld de,0e000h		;4532   ; el modo
	ld bc,00038h		;4535
	ldir		;4538   ; y se copia
	ret			;453a
borra_fichas:		; Las de los luchadores y las variables de detras de los puntos
	ld hl,0e100h		;453b   ; la ficha del de la derecha
	ld de,0e101h		;453e   ; el siguiente
	ld (hl),l			;4541   ; a cero
	ld bc,000feh		;4542   ; las dos fichas
	ldir		;4545   ; y se copia
	ld hl,0e20ch		;4547   ; desde aqui, lo que se borra en cada partida
	ld de,0e20dh		;454a   ; el byte siguiente
	ld (hl),000h		;454d
	ld bc,001f3h		;454f   ; 499 bytes, desde 0xE20C
	ldir		;4552   ; y se copia
	ret			;4554

; ----------------------------------------------------------------------
; =====  La interrupcion: 60 veces por segundo  =====
; ----------------------------------------------------------------------
interrupcion:		; H.TIMI: teclado, reloj, lo que cruza la sala, barras, estrella, rotulo, puestos, pantalla y musica
	ld a,(0e001h)		;4555   ; el puerto del VDP
	or a			;4558   ; aun no se sabe el puerto
	jr z,L_45B3		;4559   ; aun no se sabe el puerto: solo se vuelve
	inc a			;455b
	jr z,vuelta_corta		;455c   ; FF: el puerto se ha dado por malo
	ld c,a			;455e   ; el puerto del VDP
	ld hl,0e031h		;455f   ; el registro 1 del VDP
	res 5,(hl)		;4562   ; bit 5 fuera: que no haya otra dentro de esta
	ld a,(hl)			;4564   ; el valor que habia
	out (c),a		;4565   ; el valor
	ld a,081h		;4567
	out (c),a		;4569   ; al registro 1
	call vdp_listo		;456b   ; se lee el estado del VDP: si no, no vuelve a avisar
	ld a,(0e000h)		;456e   ; el modo
	or a			;4571   ; cero: alguien esta montando algo
	jr z,pantalla_y_musica		;4572   ; en la VRAM trabaja alguien: solo pantalla y musica
	ld a,(0e04ah)		;4574   ; la pausa: 80 mas, recien puesta
	or a			;4577   ; no hay pausa
	jr z,sin_pausa		;4578
	res 7,a		;457a   ; ya la ha visto
	ld (0e04ah),a		;457c   ; la pausa: 80 mas, recien puesta
	call calla_psg		;457f   ; PSG mudo
	call lee_mandos		;4582   ; y solo el teclado
	jr cierra		;4585
sin_pausa:		; Lo de siempre
	call lee_mandos		;4587
	call cuenta_cuadro		;458a   ; el reloj
	call mueve_animales		;458d   ; el animal
	call barras_de_energia		;4590   ; las barras de energia
	call colores_estrella		;4593   ; los colores de la estrella
	call anima_rotulo		;4596   ; el rotulo de Sega
	call parpadea_puesto		;4599   ; el puesto que parpadea
pantalla_y_musica:		; La pantalla se enciende aqui, tras apagarla 0x581D
	call enciende_pantalla		;459c
	call suena		;459f
cierra:		; Y se vuelve a pedir la interrupcion
	di			;45a2
	call vdp_listo		;45a3
	ld hl,0e031h		;45a6   ; el registro 1 del VDP
	set 5,(hl)		;45a9
	ld a,(hl)			;45ab   ; el valor
	out (c),a		;45ac   ; el valor
	ld a,081h		;45ae
	out (c),a		;45b0   ; al registro 1
vuelta_corta:		; Quita lo que la BIOS ha guardado y vuelve al programa: no se ejecuta el resto de la interrupcion de la BIOS
	pop af			;45b2
L_45B3:
	pop ix		;45b3
	pop iy		;45b5
	pop af			;45b7
	pop bc			;45b8
	pop de			;45b9
	pop hl			;45ba
	ex af,af'			;45bb   ; el juego de registros de repuesto
	exx			;45bc   ; el otro juego de registros
	pop af			;45bd
	pop bc			;45be
	pop de			;45bf
	pop hl			;45c0
	ei			;45c1
	ret			;45c2

; ----------------------------------------------------------------------
; =====  Dibujos a la VRAM  =====
; ----------------------------------------------------------------------
carga_dibujos:		; Sprites, letras en los tres tercios, barras y puestos
	call carga_sprites		;45c3
	call letras_1		;45c6
	call letras_2		;45c9
	call letras_3		;45cc
	jp carga_barras		;45cf
letras_1:		; Tercio de arriba
	ld hl,00000h		;45d2
	ld bc,0021fh		;45d5   ; 67 caracteres y pico
	ld de,087d6h		;45d8   ; datos: letras
	call copia		;45db
	ld hl,02000h		;45de   ; colores, tercio 1, caracter 00
	ld a,0f1h		;45e1   ; blanco sobre negro
	jp llena		;45e3
letras_2:		; El de en medio
	ld hl,00800h		;45e6   ; dibujos, tercio 2, caracter 00
	ld bc,0021fh		;45e9   ; 543 bytes
	ld de,087d6h		;45ec   ; datos: letras
	call copia		;45ef
	ld hl,02800h		;45f2   ; colores, tercio 2, caracter 00
	ld a,0f1h		;45f5   ; blanco sobre negro
	jp llena		;45f7
letras_3:		; El de abajo, solo cifras y letras
	ld hl,01000h		;45fa   ; dibujos, tercio 3, caracter 00
	ld bc,00180h		;45fd   ; 48 caracteres
	ld de,087d6h		;4600   ; datos: letras
	call copia		;4603
	ld hl,03000h		;4606   ; colores, tercio 3, caracter 00
	ld a,0f1h		;4609   ; blanco sobre negro
	jp llena		;460b
carga_sprites:		; Los dibujos de la espada, la estrella y las banderas
	ld bc,00040h		;460e   ; dos sprites de 16 x 16: las banderas
	ld de,0b815h		;4611   ; datos: sprites banderas
	ld hl,01800h		;4614   ; dibujo de sprite 00
	call copia		;4617
	ld c,002h		;461a   ; los mismos, vueltos: dos por llamada
	ld de,0b815h		;461c   ; datos: sprites banderas
	ld hl,01840h		;461f   ; dibujo de sprite 08
	call vuelve_sprites		;4622
	ld bc,00060h		;4625   ; tres sprites
	ld de,0b855h		;4628   ; datos: sprites varios
	ld hl,018e0h		;462b   ; dibujo de sprite 1C
	call copia		;462e
	ld bc,002c0h		;4631   ; veintidos: la espada en todas las posturas
	ld de,0b8b5h		;4634   ; datos: sprites espada
	ld hl,01980h		;4637   ; dibujo de sprite 30
	call copia		;463a
	ld hl,01c40h		;463d   ; la estrella
	ld de,0bb75h		;4640   ; datos: sprites espada por pasos
	ld bc,00040h		;4643   ; 64 bytes
	call copia		;4646
	ld hl,01c80h		;4649   ; dibujo de sprite 90
	ld de,0bb75h		;464c   ; datos: sprites espada por pasos
	ld c,002h		;464f   ; y vuelta
	call vuelve_sprites		;4651
	ld hl,03b00h		;4654   ; sprite 0
	ld bc,00500h		;4657   ; los colores, en la zona de atributos
	ld a,0f0h		;465a   ; fuera de la pantalla y transparentes
	jp llena		;465c
dibujos_pared:		; La pared, las esquinas y el suelo, en los tres tercios
	ld hl,00740h		;465f   ; dibujos, tercio 1, caracter E8
	ld de,08c8ch		;4662   ; datos: dibujos pared
	call copia_rep		;4665
	ld hl,00f40h		;4668   ; dibujos, tercio 2, caracter E8
	ld de,08c8ch		;466b   ; datos: dibujos pared
	call copia_rep		;466e
	ld hl,01740h		;4671   ; dibujos, tercio 3, caracter E8
	ld de,08c8ch		;4674   ; datos: dibujos pared
	call copia_rep		;4677
	ld hl,02740h		;467a   ; colores, tercio 1, caracter E8
	ld de,08d03h		;467d   ; datos: colores pared
	call copia_rep		;4680
	ld hl,02f40h		;4683   ; colores, tercio 2, caracter E8
	ld de,08d03h		;4686   ; datos: colores pared
	call copia_rep		;4689
	ld hl,03740h		;468c   ; colores, tercio 3, caracter E8
	ld de,08d03h		;468f   ; datos: colores pared
	jp copia_rep		;4692
carga_barras:		; La barra de energia de cada uno y los rotulos de los puestos
	ld hl,01180h		;4695   ; dibujos, tercio 3, caracter 30
	ld bc,00048h		;4698   ; nueve caracteres: de vacio a lleno
	ld de,089f4h		;469b   ; datos: dibujos barra
	call copia		;469e
	ld hl,03180h		;46a1   ; colores, tercio 3, caracter 30
	ld a,051h		;46a4   ; azul claro sobre negro
	ld (ix+004h),a		;46a6   ; el color de su barra, a la derecha
	call llena		;46a9
	ld hl,01200h		;46ac   ; dibujos, tercio 3, caracter 40
	ld bc,00048h		;46af   ; 72 bytes
	ld de,089f4h		;46b2   ; datos: dibujos barra
	call copia		;46b5
	ld hl,03200h		;46b8   ; colores, tercio 3, caracter 40
	ld a,051h		;46bb   ; azul claro sobre negro
	ld (ix+044h),a		;46bd   ; el color de su barra, a la izquierda
	call llena		;46c0
	ld hl,01280h		;46c3   ; dibujos, tercio 3, caracter 50
	ld b,002h		;46c6   ; un juego para cada equipo
puestos_de_un_equipo:		; Diez dibujos de 16 x 16
	push bc			;46c8
	xor a			;46c9
un_puesto:		; Cinco puestos, dos caracteres japoneses cada uno
	push af			;46ca
	push hl			;46cb
	ld hl,0553ch		;46cc   ; donde esta cada dibujo
	call palabra_de_tabla		;46cf
	ex de,hl			;46d2
	pop hl			;46d3
	ld bc,00020h		;46d4   ; cuatro caracteres
	call copia		;46d7
	add hl,bc			;46da   ; 32 bytes mas alla
	pop af			;46db
	inc a			;46dc   ; el puesto siguiente
	cp 00ah		;46dd   ; diez
	jr nz,un_puesto		;46df
	pop bc			;46e1
	djnz puestos_de_un_equipo		;46e2
color_puestos:		; Todos en negro sobre blanco
	ld hl,03280h		;46e4   ; colores, tercio 3, caracter 50
	ld bc,00280h		;46e7   ; 640 bytes
	ld a,01fh		;46ea   ; negro sobre blanco
	jp llena		;46ec
dibujos_titulo:		; Las letras grandes del titulo, en dos tercios
	ld hl,00180h		;46ef   ; dibujos, tercio 1, caracter 30
	ld de,09416h		;46f2   ; datos: dibujos titulo letras
	call copia_rep		;46f5
	ld hl,00980h		;46f8   ; dibujos, tercio 2, caracter 30
	ld de,09416h		;46fb   ; datos: dibujos titulo letras
	call copia_rep		;46fe
	ld hl,02300h		;4701   ; colores, tercio 1, caracter 60
	ld bc,00168h		;4704   ; 360 bytes
	ld a,090h		;4707   ; color de repuesto
	call llena		;4709
	ld hl,02c68h		;470c   ; colores, tercio 2, caracter 8D
	ld bc,002d0h		;470f   ; 720 bytes
	ld a,090h		;4712   ; rosa sobre transparente
	jp llena		;4714
dibujos_juez:		; El juez y su espejo
	ld hl,00600h		;4717   ; dibujos, tercio 1, caracter C0
	ld bc,00078h		;471a   ; 120 bytes
	ld de,09210h		;471d   ; datos: dibujos juez cabeza
	call copia		;4720
	ld de,09230h		;4723   ; datos: dibujos juez
	ld b,00bh		;4726   ; once caracteres, vueltos
	call copia_vuelto_seguido		;4728
	ld hl,006d0h		;472b   ; dibujos, tercio 1, caracter DA
	ld de,09288h		;472e   ; datos: dibujos juez piernas
	ld bc,00018h		;4731   ; 24 bytes
	call copia		;4734
	ld hl,00e00h		;4737   ; dibujos, tercio 2, caracter C0
	ld bc,00078h		;473a   ; 120 bytes
	ld de,09210h		;473d   ; datos: dibujos juez cabeza
	call copia		;4740
	ld de,09230h		;4743   ; datos: dibujos juez
	ld b,00bh		;4746
	call copia_vuelto_seguido		;4748
	ld hl,00ed0h		;474b   ; dibujos, tercio 2, caracter DA
	ld de,09288h		;474e   ; datos: dibujos juez piernas
	ld bc,00018h		;4751   ; 24 bytes
	call copia		;4754
	ld hl,02600h		;4757   ; colores, tercio 1, caracter C0
	ld de,092a0h		;475a   ; datos: colores juez
	call copia_rep		;475d
	ld hl,02e00h		;4760   ; colores, tercio 2, caracter C0
	ld de,092a0h		;4763   ; datos: colores juez
	jp copia_rep		;4766
dibujos_sala:		; Todo lo de la sala
	ld hl,00180h		;4769   ; dibujos, tercio 1, caracter 30
	ld de,08d36h		;476c   ; datos: dibujos bocadillo
	ld bc,00148h		;476f   ; 41 caracteres: el bocadillo de los gritos
	call copia		;4772
	call colores_gritos		;4775
	call dibujos_juez		;4778
	call dibujos_pared		;477b
	call dibujos_der		;477e   ; el luchador de la derecha
	jp dibujos_izq		;4781   ; el de la izquierda
colores_gritos:		; Los del bocadillo
	ld hl,02180h		;4784   ; colores, tercio 1, caracter 30
	ld de,08e7eh		;4787   ; datos: colores bocadillo
	jp copia_rep		;478a
espera_b:		; B vueltas de unos seis cuadros sin hacer nada
	ld de,0ffffh		;478d
L_4790:
	ld hl,039deh		;4790   ; fila 14, columna 30
L_4793:
	add hl,de			;4793   ; resta uno 14.814 veces
	jr c,L_4793		;4794   ; mientras no pase por cero
	djnz L_4790		;4796
	ret			;4798

; ----------------------------------------------------------------------
; =====  Rotulo de Sega, titulo y eleccion  =====
; ----------------------------------------------------------------------
presentacion:		; Devuelve Z si hay que hacer la muestra; NZ, a jugar
	ld hl,0e000h		;4799   ; el modo
	ld a,(hl)			;479c
	and 002h		;479d   ; se queda quien jugaba
	or 05ch		;479f   ; bits 6, 4 y 3: en marcha, en el titulo
	ld (hl),a			;47a1   ; guardado
	call borra_pantalla		;47a2
	xor a			;47a5
	ld (0e040h),a		;47a6   ; 0: el rotulo se anima desde el principio
	call rotulo_sega		;47a9   ; las letras de Sega
	xor a			;47ac
	ld (0e048h),a		;47ad   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ld a,083h		;47b0   ; sonido 83: la musica del titulo
	ld (0e300h),a		;47b2
	ld a,(0e020h)		;47b5   ; las teclas del jugador 1
	and 030h		;47b8   ; los dos botones del jugador 1
	ld e,a			;47ba
	ld a,(0e021h)		;47bb   ; las del jugador 2, o lo que decide el ordenador
	and 030h		;47be   ; sus dos botones
	ld d,a			;47c0
	ld (0e050h),de		;47c1   ; para saber cuando se aprieta uno nuevo
	ld hl,0e021h		;47c5   ; las del jugador 2, o lo que decide el ordenador
espera_rotulo:		; Mientras cambia de color
	ei			;47c8
	halt			;47c9   ; hasta el cuadro siguiente
	di			;47ca
	dec hl			;47cb   ; los del jugador 1
	ld bc,(0e050h)		;47cc   ; las teclas del jugador 1, del cuadro anterior
	ld a,(hl)			;47d0
	and 030h		;47d1   ; sus dos botones
	ld e,a			;47d3
	inc hl			;47d4
	ld a,(hl)			;47d5
	and 030h		;47d6   ; sus dos botones
	ld d,a			;47d8
	ld (0e050h),de		;47d9   ; las teclas del jugador 1, del cuadro anterior
	or e			;47dd   ; hay un boton apretado?
	jr z,rotulo_sigue		;47de
	ld a,c			;47e0   ; y ya lo estaba?
	and e			;47e1   ; apretados ahora y antes
	ld c,a			;47e2
	ld a,b			;47e3
	and d			;47e4
	or c			;47e5   ; de uno o de otro
	jp z,titulo		;47e6   ; uno nuevo: al titulo
rotulo_sigue:		; 0xE040 vale 1 a los 128 cuadros
	ld a,(0e040h)		;47e9   ; la animacion del rotulo: 0, empezar; 1, terminada
	cp 001h		;47ec   ; ha terminado?
	jr nz,espera_rotulo		;47ee
titulo:		; El titulo
	call silencio		;47f0
	call apaga_pantalla		;47f3
	ei			;47f6
	halt			;47f7   ; hasta el cuadro siguiente
	di			;47f8
	xor a			;47f9
	ld (0e04ch),a		;47fa   ; se estan contando puntos: el reloj no corre ni suena el aviso
	ld hl,0e000h		;47fd   ; el modo
	ld a,(hl)			;4800
	and 002h		;4801   ; lo mismo que arriba
	or 05ch		;4803   ; en marcha y en el titulo
	ld (hl),a			;4805
	call pinta_titulo		;4806   ; lo pinta
	ld b,003h		;4809   ; 18 cuadros, mas o menos
	call espera_b		;480b
	ld a,001h		;480e
	ld (0e040h),a		;4810   ; la animacion del rotulo: 0, empezar; 1, terminada
	xor a			;4813
	ld (0e048h),a		;4814   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ld a,083h		;4817   ; otra vez la musica
	ld (0e300h),a		;4819
	ld a,(0e020h)		;481c   ; las teclas del jugador 1
	and 030h		;481f   ; sus dos botones
	ld e,a			;4821
	ld a,(0e021h)		;4822   ; las del jugador 2, o lo que decide el ordenador
	and 030h		;4825   ; sus dos botones
	ld d,a			;4827
	ld (0e050h),de		;4828   ; las teclas del jugador 1, del cuadro anterior
espera_titulo:		; 1 o un boton del mando 1, un jugador; 2 o uno del mando 2, dos
	ld hl,0e021h		;482c   ; las del jugador 2, o lo que decide el ordenador
	ei			;482f
	halt			;4830   ; hasta el cuadro siguiente
	di			;4831
	ld bc,(0e050h)		;4832   ; las teclas del jugador 1, del cuadro anterior
	dec hl			;4836
	ld a,(hl)			;4837
	and 030h		;4838   ; sus dos botones
	ld e,a			;483a
	inc hl			;483b
	ld a,(hl)			;483c
	and 030h		;483d   ; sus dos botones
	ld d,a			;483f
	ld (0e050h),de		;4840   ; las teclas del jugador 1, del cuadro anterior
	or e			;4844   ; alguien aprieta?
	jr z,titulo_sigue		;4845
	ld a,c			;4847   ; los del jugador 1 que siguen apretados
	and e			;4848   ; apretados ahora y antes
	ld c,a			;4849
	ld a,b			;484a   ; los del 2
	and d			;484b
	or c			;484c   ; de uno o de otro
	jp nz,titulo_sigue		;484d   ; aun no ha soltado
	ld a,d			;4850   ; ha sido el 2?
	or a			;4851
	jp nz,elige_2		;4852   ; dos jugadores
	jr elige_1		;4855
titulo_sigue:		; Los colores del titulo y el tiempo
	call color_titulo		;4857
	ld a,(0e000h)		;485a   ; el modo
	bit 4,a		;485d   ; el reloj baja el bit 4 a los diez segundos
	jr nz,espera_titulo		;485f   ; aun queda tiempo
	call hace_muestra		;4861   ; una muestra
	xor a			;4864
	ret			;4865   ; Z
elige_1:		; Eleccion para un jugador
	ld a,003h		;4866   ; quedan siete segundos para elegir
	ld (0e011h),a		;4868   ; los segundos, en BCD
	call luz_nivel_apagada		;486b   ; los niveles, apagados todavia
	call silencio		;486e
	call apaga_pantalla		;4871
	ei			;4874
	halt			;4875   ; hasta el cuadro siguiente
	di			;4876
	ld a,001h		;4877
	ld (0e040h),a		;4879   ; la animacion del rotulo: 0, empezar; 1, terminada
	call borra_pantalla		;487c
	ld b,005h		;487f   ; 30 cuadros, mas o menos
	call espera_b		;4881
	xor a			;4884
	ld (0e009h),a		;4885   ; el combate por equipos
	ld (0e00ah),a		;4888   ; el primer nivel
	call menu_de_uno		;488b   ; pinta el menu
	xor a			;488e
	ld (0e048h),a		;488f   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ld a,083h		;4892   ; sonido 83: la del titulo
	ld (0e300h),a		;4894
	ld a,(0e020h)		;4897   ; las teclas del jugador 1
	and 030h		;489a   ; sus dos botones
	ld e,a			;489c
	ld a,(0e021h)		;489d   ; las del jugador 2, o lo que decide el ordenador
	and 030h		;48a0   ; sus dos botones
	ld d,a			;48a2
	ld (0e050h),de		;48a3   ; las teclas del jugador 1, del cuadro anterior
	ei			;48a7
vuelta_del_menu:		; Arriba y abajo cambian; un boton confirma
	halt			;48a8   ; hasta el cuadro siguiente
	ld bc,(0e050h)		;48a9   ; las teclas del jugador 1, del cuadro anterior
	ld a,(0e020h)		;48ad   ; las teclas del jugador 1
	and 030h		;48b0   ; sus dos botones
	ld e,a			;48b2
	ld a,(0e021h)		;48b3   ; las del jugador 2, o lo que decide el ordenador
	and 030h		;48b6   ; sus dos botones
	ld d,a			;48b8
	ld (0e050h),de		;48b9   ; las teclas del jugador 1, del cuadro anterior
	ld hl,0e000h		;48bd   ; el modo
	bit 4,(hl)		;48c0   ; bit 4: se ha acabado el tiempo
	jp z,se_acaba_el_tiempo		;48c2   ; tiempo: vale lo que marque la flecha
	bit 2,(hl)		;48c5   ; un jugador
	jr z,menu_de_dos		;48c7
	ld a,(0e020h)		;48c9   ; las del jugador 1
	or a			;48cc   ; algo apretado?
	jr z,vuelta_del_menu		;48cd   ; nada
	jr hay_teclas		;48cf
menu_de_dos:		; A dos jugadores manda cualquiera
	ld a,(0e020h)		;48d1   ; las teclas del jugador 1
	ld l,a			;48d4   ; juntas con las del 2
	ld a,(0e021h)		;48d5   ; las del jugador 2, o lo que decide el ordenador
	or l			;48d8
	jr z,vuelta_del_menu		;48d9   ; nada
hay_teclas:		; Alguna direccion o boton
	ld l,a			;48db
	and 030h		;48dc   ; un boton
	jp nz,boton_del_menu		;48de
arriba_o_abajo:		; Los dos hacen lo mismo en la clase de combate
	ld a,l			;48e1
	and 003h		;48e2   ; izquierda y derecha no cuentan
	jr z,vuelta_del_menu		;48e4
	ld a,(0e009h)		;48e6   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	bit 7,a		;48e9   ; bit 7: ya se esta eligiendo el nivel
	jr nz,otro_nivel		;48eb
	inc a			;48ed   ; solo hay dos clases
	and 001h		;48ee   ; 0 o 1
	ld (0e009h),a		;48f0   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
mueve_flecha_clase:		; La flecha de arriba
	xor a			;48f3
mueve_flecha:		; A dice cual, y espera un poco
	call pinta_flecha		;48f4
	ld b,005h		;48f7   ; medio segundo sin mirar el teclado
	call espera_b		;48f9
	jr vuelta_del_menu		;48fc
otro_nivel:		; Del 1 al 6, y da la vuelta
	ld a,(0e00ah)		;48fe   ; el nivel
	bit 0,l		;4901   ; arriba
	jr z,nivel_abajo		;4903
	dec a			;4905
	cp 0ffh		;4906   ; menos uno?
	jr nz,pon_nivel		;4908   ; por encima del 1
	ld a,005h		;490a   ; esta el 6
pon_nivel:		; Lo guarda y mueve la flecha
	ld (0e00ah),a		;490c   ; el nivel
	ld a,001h		;490f   ; distinto de cero: la flecha pequena
	jr mueve_flecha		;4911
nivel_abajo:		; El siguiente
	inc a			;4913   ; el siguiente
	cp 006h		;4914   ; detras del 6, el 1
	jr nz,pon_nivel		;4916
	xor a			;4918
	jr pon_nivel		;4919
boton_del_menu:		; Confirma
	ld a,b			;491b
	or c			;491c   ; lo que habia antes
	jp nz,arriba_o_abajo		;491d   ; seguia apretado: no vale
	ld l,000h		;4920   ; 0xE000: L se habia perdido
	bit 2,(hl)		;4922   ; dos jugadores: no hay nivel que elegir
	jp z,clase_elegida_2		;4924   ; dos jugadores
	ld a,(0e009h)		;4927   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	bit 7,a		;492a   ; ya habia elegido la clase: a jugar
	jr nz,nivel_elegido		;492c
a_elegir_nivel:		; Fijada la clase, se enciende la lista de niveles
	set 7,a		;492e   ; bit 7
	ld (0e009h),a		;4930   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	call luz_clase		;4933   ; la clase, en rojo
	call luz_nivel_encendida		;4936   ; los niveles, en blanco
	ld a,003h		;4939   ; otros siete segundos
	ld (0e011h),a		;493b   ; los segundos, en BCD
	jp mueve_flecha_clase		;493e
elige_2:		; Eleccion para dos jugadores
	ld a,003h		;4941
	ld (0e011h),a		;4943   ; los segundos, en BCD
	call silencio		;4946
	call apaga_pantalla		;4949
	ei			;494c
	halt			;494d   ; hasta el cuadro siguiente
	di			;494e
	ld a,001h		;494f
	ld (0e040h),a		;4951   ; la animacion del rotulo: 0, empezar; 1, terminada
	call borra_pantalla		;4954
	ld b,005h		;4957   ; 30 cuadros, mas o menos
	call espera_b		;4959
	ld hl,0e000h		;495c   ; el modo
	res 2,(hl)		;495f   ; bit 2 a cero: dos jugadores
	xor a			;4961
	ld (0e009h),a		;4962   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	call menu_de_dos_jugadores		;4965
	xor a			;4968
	ld (0e048h),a		;4969   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ld a,083h		;496c   ; sonido 83: la del titulo
	ld (0e300h),a		;496e
	ld a,(0e020h)		;4971   ; las teclas del jugador 1
	and 030h		;4974   ; sus dos botones
	ld e,a			;4976
	ld a,(0e021h)		;4977   ; las del jugador 2, o lo que decide el ordenador
	and 030h		;497a   ; sus dos botones
	ld d,a			;497c
	ld (0e050h),de		;497d   ; las teclas del jugador 1, del cuadro anterior
	ei			;4981
	jp vuelta_del_menu		;4982
se_acaba_el_tiempo:		; Se queda con lo que marca la flecha
	bit 2,(hl)		;4985   ; un jugador?
	jr z,clase_elegida_2		;4987
	ld a,(0e009h)		;4989   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	bit 7,a		;498c
	jr nz,nivel_elegido		;498e
	set 4,(hl)		;4990   ; otra cuenta
	jp a_elegir_nivel		;4992
nivel_elegido:		; La clase al bit 3 de 0xE000
	and 001h		;4995   ; equipos o individual?
	jr z,por_equipos_1		;4997
	set 3,(hl)		;4999   ; individual
	jr luz_y_nivel		;499b
por_equipos_1:		; Por equipos
	res 3,(hl)		;499d   ; equipos
luz_y_nivel:		; El nivel elegido cambia de color
	push hl			;499f
	call luz_nivel_elegido		;49a0
	ld b,005h		;49a3   ; 30 cuadros, mas o menos
	call espera_b		;49a5
	pop hl			;49a8
	ld a,(0e00ah)		;49a9   ; el nivel
	and 007h		;49ac
	add a,a			;49ae   ; el nivel 1 es la dureza 0; el 6, la 10
	ld (0e00ah),a		;49af   ; el nivel
	or 001h		;49b2   ; NZ: a jugar
	ret			;49b4
clase_elegida_2:		; Dos jugadores: con la clase basta
	push hl			;49b5
	call luz_clase		;49b6
	ld b,005h		;49b9   ; 30 cuadros, mas o menos
	call espera_b		;49bb
	pop hl			;49be
	ld a,(0e009h)		;49bf   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	and 001h		;49c2   ; equipos o individual?
	jr z,por_equipos_2		;49c4
	set 3,(hl)		;49c6   ; individual
	jr a_jugar		;49c8
por_equipos_2:		; Por equipos
	res 3,(hl)		;49ca
a_jugar:		; NZ
	or 001h		;49cc   ; distinto de cero
	ret			;49ce
luz_clase:		; La flecha y la clase, en rojo claro
	ld hl,02060h		;49cf   ; colores, tercio 1, caracter 0C
	ld bc,00010h		;49d2   ; 16 bytes
	ld a,090h		;49d5   ; rosa sobre transparente
	call llena		;49d7
	ld hl,02860h		;49da   ; colores, tercio 2, caracter 0C
	ld bc,00010h		;49dd   ; 16 bytes
	ld a,090h		;49e0   ; rosa sobre transparente
	jp llena		;49e2
luz_nivel_elegido:		; Magenta
	ld a,0d0h		;49e5   ; magenta sobre transparente
	jr luz_nivel		;49e7
luz_nivel_apagada:		; Invisible
	ld a,000h		;49e9
	jr luz_nivel		;49eb
luz_nivel_encendida:		; Blanco
	ld a,0f0h		;49ed   ; blanco sobre transparente
luz_nivel:		; El color de la flecha pequena
	push af			;49ef
	ld hl,02970h		;49f0   ; colores, tercio 2, caracter 2E
	ld bc,00008h		;49f3   ; 8 bytes
	push bc			;49f6
	call llena		;49f7
	pop bc			;49fa
	pop af			;49fb
	ld hl,03170h		;49fc   ; colores, tercio 3, caracter 2E
	jp llena		;49ff
pinta_flecha:		; A = 0, la de la clase; si no, la del nivel
	push af			;4a02
	ld hl,038c9h		;4a03   ; fila 6, columna 9
	ld b,005h		;4a06   ; cinco filas
	or a			;4a08   ; cual
	jr z,borra_flechas		;4a09
	ld hl,039cah		;4a0b   ; la de los niveles
	ld b,006h		;4a0e   ; seis filas
borra_flechas:		; Quita la que hubiera
	ld de,00020h		;4a10   ; una fila de pantalla
borra_una:		; Un blanco en cada fila
	push bc			;4a13
	ld a,02fh		;4a14   ; el caracter 2F, en blanco
	ld bc,00001h		;4a16   ; 1 byte
	call llena		;4a19
	add hl,de			;4a1c   ; la de debajo
	pop bc			;4a1d
	djnz borra_una		;4a1e
	pop af			;4a20
	or a			;4a21   ; cual era?
	jr nz,flecha_nivel		;4a22
	ld hl,038c9h		;4a24   ; fila 6, columna 9
	ld a,(0e009h)		;4a27   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	ld e,060h		;4a2a   ; tres filas mas abajo: la segunda clase
	and 001h		;4a2c   ; la segunda clase?
	jr z,flecha_clase		;4a2e
	add hl,de			;4a30   ; tres filas mas
flecha_clase:		; Dos filas de un caracter
	ld bc,00201h		;4a31   ; 2 filas de 1
	ld de,05532h		;4a34   ; datos: nombres flecha
	jp bloque		;4a37
flecha_nivel:		; La fila del nivel
	ld hl,039cah		;4a3a   ; fila 14, columna 10
	ld e,020h		;4a3d   ; una fila
	ld a,(0e00ah)		;4a3f   ; el nivel
	and 007h		;4a42
baja_filas:		; Tantas como el nivel
	or a			;4a44   ; ya esta en la suya?
	jr z,pon_flecha		;4a45
	add hl,de			;4a47   ; una mas abajo
	dec a			;4a48
	jr baja_filas		;4a49
pon_flecha:		; El caracter 2E
	ld bc,00001h		;4a4b   ; 1 byte
	ld a,02eh		;4a4e   ; la flecha
	jp llena		;4a50

; ----------------------------------------------------------------------
; =====  La muestra: dos luchadores del programa  =====
; ----------------------------------------------------------------------
hace_muestra:		; Combate de demostracion, hasta que acabe o alguien toque un boton
	ld a,001h		;4a53
	ld (0e040h),a		;4a55   ; la animacion del rotulo: 0, empezar; 1, terminada
	ld a,0ffh		;4a58
	ld (0e048h),a		;4a5a   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ei			;4a5d
	halt			;4a5e   ; hasta el cuadro siguiente
	di			;4a5f
	call borra_pantalla		;4a60   ; en blanco
	call borra_fichas		;4a63
	call dibujos_sala		;4a66
	call pinta_sala_de_muestra		;4a69
	call pon_juez		;4a6c
	call reloj_a_2_00		;4a6f   ; reloj a 2:00
	call pinta_barras		;4a72
	ld a,(0e20bh)		;4a75   ; la ronda a la que se llego en la ultima partida
	ld (0e00eh),a		;4a78   ; la ronda
	or a			;4a7b   ; alguna?
	call nz,escribe_ronda		;4a7c
	xor a			;4a7f
	ld (0e009h),a		;4a80   ; la clase elegida: 0, equipos; 1, individual; bit 7, ya fijada
	ld (0e012h),a		;4a83   ; los cuadros del segundo
	ld (0e048h),a		;4a86   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ld hl,0e000h		;4a89   ; el modo
	res 4,(hl)		;4a8c   ; sin partida
	ld (ix+00fh),000h		;4a8e   ; los combates ganados, a la derecha
	call reloj_2_00		;4a92
	call azar		;4a95   ; al azar
	and 003h		;4a98   ; 0 a 3
	ld (0e045h),a		;4a9a   ; la dureza de uno
	call azar		;4a9d
	and 003h		;4aa0
	add a,007h		;4aa2   ; 7 a 10
	ld (0e046h),a		;4aa4   ; la del otro
	ld (ix+000h),020h		;4aa7   ; la columna, a la derecha
	call publico_sentado		;4aab
	call entran		;4aae
vuelta_de_muestra:		; Tras cada punto se cambian los papeles
	ld a,(0e047h)		;4ab1   ; cambiar los papeles de la muestra
	or a			;4ab4   ; ha habido un punto?
	jr z,muestra_sigue		;4ab5
	xor a			;4ab7
	ld (0e047h),a		;4ab8   ; cambiar los papeles de la muestra
	ld bc,(0e045h)		;4abb   ; las dos durezas
	ld a,c			;4abf   ; se cambian
	ld c,b			;4ac0   ; cambiadas
	ld b,a			;4ac1
	ld (0e045h),bc		;4ac2   ; la dureza de la izquierda en la muestra
muestra_sigue:		; Hasta que acabe
	call vuelta_de_combate		;4ac6
	jr nz,vuelta_de_muestra		;4ac9
de_fabrica_combate:		; 40 variables de una partida, con su valor inicial
	ld hl,0544ch		;4acb
	ld de,0e010h		;4ace   ; los minutos del reloj
	ld bc,00028h		;4ad1   ; 40 bytes
	ldir		;4ad4   ; y se copia
	ret			;4ad6

; ----------------------------------------------------------------------
; =====  El reloj  =====
; ----------------------------------------------------------------------
cuenta_cuadro:		; Un cuadro mas; cada 60, un segundo
	ld hl,0e013h		;4ad7   ; la cuenta general de cuadros
	inc (hl)			;4ada   ; la cuenta general
	ld a,(0e023h)		;4adb   ; distinto de cero: el reloj no cuenta
	or a			;4ade   ; el combate no esta en marcha
	ret nz			;4adf   ; parado
	ld a,(0e04ch)		;4ae0   ; se estan contando puntos: el reloj no corre ni suena el aviso
	or a			;4ae3   ; se estan contando puntos
	ret nz			;4ae4   ; se cuentan puntos
	ld hl,0e012h		;4ae5   ; los cuadros del segundo
	inc (hl)			;4ae8
	ld a,03ch		;4ae9   ; sesenta
	cp (hl)			;4aeb   ; sesenta cuadros
	ret nz			;4aec
	ld (hl),000h		;4aed   ; otra vez desde cero
	ld hl,0e000h		;4aef   ; el modo
	bit 0,(hl)		;4af2   ; hay partida
	jp nz,un_segundo		;4af4   ; en partida
	bit 4,(hl)		;4af7   ; en las muestras, tambien
	jp z,un_segundo		;4af9   ; en la muestra
	ld hl,0e011h		;4afc   ; los segundos, en BCD
	inc (hl)			;4aff   ; en el titulo: segundos que lleva sin que nadie toque nada
	ld a,009h		;4b00   ; hasta diez
	cp (hl)			;4b02
	ret nc			;4b03   ; aun no
	ld hl,0e000h		;4b04   ; el modo
	ld a,(hl)			;4b07
	and 007h		;4b08   ; fuera el bit 4: se acabo el tiempo
	or 048h		;4b0a   ; fuera del titulo, en marcha
	ld (hl),a			;4b0c
	ret			;4b0d
reloj_parado:		; El reloj no corre: se prepara a 2:00, o a 0:00 en la prorroga
	bit 7,(hl)		;4b0e   ; bit 7: prorroga
	ld hl,0e010h		;4b10   ; los minutos del reloj
	jr z,dos_minutos		;4b13
	xor a			;4b15
	jr pon_reloj		;4b16
dos_minutos:		; Lo que dura un combate
	ld a,002h		;4b18
pon_reloj:		; Minutos, segundos y cuadros
	ld (hl),a			;4b1a
	inc hl			;4b1b
	ld (hl),000h		;4b1c   ; cero segundos
	inc hl			;4b1e
	ld (hl),001h		;4b1f
	ret			;4b21
descansa:		; Cada cinco segundos los dos recuperan 2 de energia
	ld a,002h		;4b22   ; el de la derecha
	call da_energia		;4b24
	ld a,082h		;4b27   ; bit 7: el de la izquierda
	call da_energia		;4b29
	jr corre		;4b2c
un_segundo:		; Ha pasado un segundo
	ld a,(0e011h)		;4b2e   ; los segundos, en BCD
	and 00fh		;4b31   ; la cifra de abajo
	jr z,descansa		;4b33   ; un cero
	cp 005h		;4b35   ; en los 5 y en los 0 se descansa
	jr z,descansa		;4b37   ; un cinco
corre:		; Baja el reloj, o sube en la prorroga
	bit 5,(hl)		;4b39   ; bit 5: el combate esta en marcha
	jr z,reloj_parado		;4b3b   ; parado
	ld a,(0e012h)		;4b3d   ; los cuadros del segundo
	or a			;4b40   ; justo al cumplir el segundo
	ret nz			;4b41
	bit 7,(hl)		;4b42
	jr nz,prorroga		;4b44   ; el reloj sube
	ld a,(0e011h)		;4b46   ; los segundos, en BCD
	or a			;4b49   ; quedan segundos?
	jr nz,baja_segundo		;4b4a   ; quedan segundos
	ld a,(0e010h)		;4b4c   ; los minutos del reloj
	or a			;4b4f
	jp z,tiempo_acabado		;4b50   ; 0:00
	dec a			;4b53   ; uno menos
	ld (0e010h),a		;4b54   ; los minutos del reloj
	ld a,060h		;4b57   ; un minuto son sesenta
baja_segundo:		; En BCD
	sub 001h		;4b59
	daa			;4b5b   ; en BCD
	ld (0e011h),a		;4b5c   ; los segundos, en BCD
	or a			;4b5f
	call z,a_mitad_de_combate		;4b60   ; justo a 1:00 puede salir el gato o el perro (0x5327)
	ld a,(0e010h)		;4b63   ; los minutos del reloj
	or a			;4b66   ; queda algun minuto?
	jr nz,escribe_reloj		;4b67
	ld a,(0e011h)		;4b69   ; los segundos, en BCD
	cp 020h		;4b6c   ; los pitidos del final
	jr z,L_4B7C		;4b6e
	cp 010h		;4b70   ; diez
	jr z,L_4B7C		;4b72
	cp 005h		;4b74   ; cinco
	jr z,L_4B7C		;4b76
	cp 002h		;4b78   ; dos
	jr nz,escribe_reloj		;4b7a
L_4B7C:
	ld a,089h		;4b7c   ; sonido 89
	ld (0e300h),a		;4b7e
	jr escribe_reloj		;4b81
prorroga:		; El reloj sube
	ld a,(0e011h)		;4b83   ; los segundos, en BCD
	add a,001h		;4b86   ; uno mas
	daa			;4b88   ; en BCD
	cp 060h		;4b89   ; sesenta?
	jr nz,pon_segundos		;4b8b
	xor a			;4b8d
pon_segundos:		; Y al llegar a sesenta, un minuto mas
	ld (0e011h),a		;4b8e   ; los segundos, en BCD
	or a			;4b91   ; minuto justo?
	jr nz,escribe_reloj		;4b92
	ld a,(0e010h)		;4b94   ; los minutos del reloj
	add a,001h		;4b97   ; un minuto mas
	daa			;4b99   ; en BCD
	ld (0e010h),a		;4b9a   ; los minutos del reloj

; ----------------------------------------------------------------------
; =====  Escribir en el marcador  =====
; ----------------------------------------------------------------------
escribe_reloj:		; Minutos y segundos
	ld de,0e010h		;4b9d   ; los minutos del reloj
	ld hl,03896h		;4ba0   ; fila 4, columna 22
	ld bc,00001h		;4ba3
	ld a,(de)			;4ba6
	and 0f0h		;4ba7   ; la decena de los minutos, si la hay
	jr z,minutos		;4ba9
	rrca			;4bab   ; la cifra alta, abajo
	rrca			;4bac
	rrca			;4bad
	rrca			;4bae
	call llena		;4baf
minutos:		; La unidad
	inc hl			;4bb2
	ld bc,00001h		;4bb3   ; 1 byte
	ld a,(de)			;4bb6
	and 00fh		;4bb7   ; la unidad
	call llena		;4bb9
	inc hl			;4bbc   ; por encima de los dos puntos
	inc hl			;4bbd
	inc de			;4bbe   ; los segundos
	ld bc,00001h		;4bbf
	ld a,(de)			;4bc2
	and 0f0h		;4bc3
	rrca			;4bc5   ; la cifra alta, abajo
	rrca			;4bc6
	rrca			;4bc7
	rrca			;4bc8
	call llena		;4bc9
	inc hl			;4bcc
	ld bc,00001h		;4bcd   ; 1 byte
	ld a,(de)			;4bd0
	and 00fh		;4bd1   ; la unidad
	jp llena		;4bd3
tiempo_acabado:		; Fuera los bits 5 y 6
	ld a,(0e000h)		;4bd6   ; el modo
	and 09fh		;4bd9   ; fuera el 5 y el 6
	ld (0e000h),a		;4bdb   ; el modo
	ret			;4bde
pinta_titulo:		; Champion Kendo en japones, como empezar y la firma
	ld a,02fh		;4bdf   ; el caracter 2F, en blanco
	ld hl,03920h		;4be1   ; donde estaba el rotulo de Sega
	ld bc,00060h		;4be4   ; 96 bytes
	call llena		;4be7
	xor a			;4bea   ; colores a cero: las letras se encienden despues
	ld hl,02180h		;4beb   ; colores, tercio 1, caracter 30
	ld bc,00180h		;4bee   ; 384 bytes
	call llena		;4bf1
	call dibujos_titulo		;4bf4
	ld hl,03826h		;4bf7   ; fila 1, columna 6
	ld de,0934eh		;4bfa   ; datos: nombres titulo 1
	ld bc,0050dh		;4bfd   ; "CHAMPION", en katakana
	call bloque		;4c00
	ld hl,038abh		;4c03   ; fila 5, columna 11
	ld de,0938fh		;4c06   ; datos: nombres titulo 2
	ld bc,0090fh		;4c09   ; "KENDO", en dos caracteres
	call bloque		;4c0c
	ld hl,0b14eh		;4c0f   ; los tres textos
	jp pinta_textos		;4c12
menu_de_uno:		; "1 PLAY SELECT", los seis niveles y la firma
	ld hl,00180h		;4c15   ; dibujos, tercio 1, caracter 30
	ld de,08955h		;4c18   ; datos: dibujos clases
	ld bc,000a0h		;4c1b   ; veinte caracteres
	call copia		;4c1e
	ld hl,00980h		;4c21   ; dibujos, tercio 2, caracter 30
	call copia		;4c24
	push bc			;4c27
	ld hl,02180h		;4c28   ; colores, tercio 1, caracter 30
	ld a,0f1h		;4c2b   ; blanco sobre negro
	call llena		;4c2d
	pop bc			;4c30
	ld a,0f1h		;4c31   ; blanco sobre negro
	ld hl,02980h		;4c33   ; colores, tercio 2, caracter 30
	call llena		;4c36
	ld hl,0b185h		;4c39   ; datos: textos un jugador
	call pinta_textos		;4c3c
	jp nombres_de_clases		;4c3f   ; las dos clases de combate
menu_de_dos_jugadores:		; "2 PLAY SELECT" y la firma
	ld hl,00180h		;4c42   ; dibujos, tercio 1, caracter 30
	ld de,08955h		;4c45   ; datos: dibujos clases
	ld bc,000a0h		;4c48   ; 160 bytes
	call copia		;4c4b
	ld hl,00980h		;4c4e   ; dibujos, tercio 2, caracter 30
	call copia		;4c51
	push bc			;4c54
	ld hl,02180h		;4c55   ; colores, tercio 1, caracter 30
	ld a,0f1h		;4c58   ; blanco sobre negro
	call llena		;4c5a
	pop bc			;4c5d
	ld a,0f1h		;4c5e   ; blanco sobre negro
	ld hl,02980h		;4c60   ; colores, tercio 2, caracter 30
	call llena		;4c63
	ld hl,0b1f1h		;4c66   ; datos: textos dos jugadores
	call pinta_textos		;4c69
	jp nombres_de_clases		;4c6c
pinta_sala:		; La sala vacia
	call pared		;4c6f
publico_y_rotulos:		; El publico y el marcador
	ld hl,03b68h		;4c72   ; sprite 26
	ld de,05534h		;4c75   ; datos: listones
	ld bc,00008h		;4c78   ; dos sprites fijos: los que hacen de listones de la bandera
	call copia		;4c7b
	ld hl,01500h		;4c7e   ; dibujos, tercio 3, caracter A0
	ld de,08f64h		;4c81   ; datos: dibujos publico
	ld bc,00188h		;4c84   ; 49 caracteres: las cabezas del publico
	call copia		;4c87
	ld hl,03500h		;4c8a   ; colores, tercio 3, caracter A0
	ld de,090ech		;4c8d   ; datos: colores publico
	call copia_rep		;4c90
	call rotulos		;4c93
	ld a,(0e000h)		;4c96   ; el modo
	bit 3,a		;4c99   ; individual: sin puestos
	ret nz			;4c9b
	jp rotulos_equipos		;4c9c
sala_de_fabrica:		; La primera muestra: nadie ha jugado
	pop af			;4c9f
	jr publico_y_rotulos		;4ca0
pinta_sala_de_muestra:		; La de la ultima partida, con sus puntos
	call pared		;4ca2
	ld hl,03b68h		;4ca5   ; sprite 26
	ld de,05534h		;4ca8   ; datos: listones
	ld bc,00008h		;4cab   ; 8 bytes
	call copia		;4cae
	ld hl,01500h		;4cb1   ; dibujos, tercio 3, caracter A0
	ld de,08f64h		;4cb4   ; datos: dibujos publico
	ld bc,00188h		;4cb7   ; 392 bytes
	call copia		;4cba
	ld hl,03500h		;4cbd   ; colores, tercio 3, caracter A0
	ld de,090ech		;4cc0   ; datos: colores publico
	call copia_rep		;4cc3
	ld a,(0e000h)		;4cc6   ; el modo
	push af			;4cc9
	ld a,(0e1ffh)		;4cca   ; como era
	or a			;4ccd   ; ninguna
	jr z,sala_de_fabrica		;4cce
	ld (0e000h),a		;4cd0   ; el modo
	call rotulos		;4cd3
	call pinta_puntos_der		;4cd6   ; los puntos
	ld a,(0e000h)		;4cd9   ; el modo
	bit 2,a		;4cdc   ; un jugador: el record; dos, los puntos del 2
	call record_o_puntos		;4cde
	pop af			;4ce1
	ld (0e000h),a		;4ce2   ; el modo
	ret			;4ce5
record_o_puntos:		; Lo de la izquierda
	jp z,pinta_puntos_izq		;4ce6
	jp pinta_record		;4ce9
reloj_2_00:		; Escribe "2:00"
	ld hl,03897h		;4cec   ; fila 4, columna 23
	ld de,05485h		;4cef   ; datos: texto reloj
	ld bc,00104h		;4cf2   ; 1 fila de 4
	jp bloque		;4cf5
dos_puntos:		; Solo los dos puntos
	ld hl,03897h		;4cf8   ; fila 4, columna 23
	ld de,05488h		;4cfb
	ld bc,00101h		;4cfe   ; 1 fila de 1
	jp bloque		;4d01
rotulos:		; "TIME", los nombres y dos ceros
	ld hl,03877h		;4d04   ; fila 3, columna 23
	ld de,05481h		;4d07   ; datos: texto time
	ld bc,00104h		;4d0a   ; 1 fila de 4
	call bloque		;4d0d
	call reloj_2_00		;4d10
	ld hl,03828h		;4d13   ; fila 1, columna 8
	ld de,05488h		;4d16
	ld bc,00101h		;4d19   ; 1 fila de 1
	call bloque		;4d1c
	ld hl,0383ch		;4d1f   ; fila 1, columna 28
	ld de,05488h		;4d22
	ld bc,00101h		;4d25   ; 1 fila de 1
	call bloque		;4d28   ; el cero de detras de los puntos, que no cambia
	ld a,(0e000h)		;4d2b   ; el modo
	bit 2,a		;4d2e   ; un jugador?
	jr z,rotulos_de_dos		;4d30
	ld hl,03802h		;4d32   ; "HI-"
	ld de,0548eh		;4d35   ; datos: texto hi
	ld bc,00103h		;4d38   ; 1 fila de 3
	call bloque		;4d3b
	ld hl,03805h		;4d3e   ; "SCORE"
	ld de,05489h		;4d41   ; datos: texto score
	ld bc,00105h		;4d44   ; 1 fila de 5
	call bloque		;4d47
	ld hl,03817h		;4d4a   ; "SCORE"
	ld de,05489h		;4d4d   ; datos: texto score
	ld bc,00105h		;4d50   ; 1 fila de 5
	jp bloque		;4d53
rotulos_de_dos:		; "PLAYER 2" y "PLAYER 1"
	ld hl,03802h		;4d56   ; fila 0, columna 2
	ld de,05522h		;4d59   ; datos: texto player 2
	ld bc,00108h		;4d5c   ; 1 fila de 8
	call bloque		;4d5f
	ld hl,03816h		;4d62   ; fila 0, columna 22
	ld de,0551ah		;4d65   ; datos: texto player 1
	ld bc,00108h		;4d68   ; 1 fila de 8
	jp bloque		;4d6b
rotulos_equipos:		; "2UP" y "1UP", encima de los circulos
	bit 2,a		;4d6e
	jr nz,rotulos_equipos_1		;4d70
	ld hl,0380ch		;4d72   ; fila 0, columna 12
	ld de,05498h		;4d75   ; datos: texto 2up
	ld bc,00103h		;4d78   ; 1 fila de 3
	call bloque		;4d7b
	ld hl,03811h		;4d7e   ; fila 0, columna 17
	ld de,05495h		;4d81   ; datos: texto 1up
	ld bc,00103h		;4d84   ; 1 fila de 3
	jp bloque		;4d87
rotulos_equipos_1:		; "CPU" y "PLYR"
	ld hl,0380ch		;4d8a   ; fila 0, columna 12
	ld de,0549bh		;4d8d   ; datos: texto cpu
	ld bc,00103h		;4d90   ; 1 fila de 3
	call bloque		;4d93
	ld hl,03811h		;4d96   ; fila 0, columna 17
	ld de,05491h		;4d99   ; datos: texto plyr
	ld bc,00104h		;4d9c   ; 1 fila de 4
	jp bloque		;4d9f
pared:		; La pared, los ventanales y el suelo
	ld a,0f7h		;4da2   ; el friso
	ld hl,03840h		;4da4   ; fila 2, columna 0
	ld bc,00020h		;4da7   ; 32 bytes
	call llena		;4daa
	ld a,0ech		;4dad   ; el fondo rojo
	ld hl,03860h		;4daf   ; fila 3, columna 0
	ld bc,00080h		;4db2   ; 128 bytes
	call llena		;4db5
	ld a,0eah		;4db8   ; el suelo
	ld hl,038e0h		;4dba   ; fila 7, columna 0
	ld bc,00120h		;4dbd   ; 288 bytes
	call llena		;4dc0
	ld a,0efh		;4dc3   ; la raya de atras
	ld hl,03900h		;4dc5   ; fila 8, columna 0
	ld bc,00020h		;4dc8   ; 32 bytes
	call llena		;4dcb
	ld a,0efh		;4dce   ; la raya de delante
	ld hl,03a00h		;4dd0   ; fila 16, columna 0
	ld bc,00020h		;4dd3   ; 32 bytes
	call llena		;4dd6
	ld a,0f4h		;4dd9   ; lo verde de abajo
	ld hl,03a60h		;4ddb   ; fila 19, columna 0
	ld bc,000a0h		;4dde   ; 160 bytes
	call llena		;4de1
	ld hl,03840h		;4de4   ; la esquina
	ld bc,00602h		;4de7   ; 6 filas de 2
	ld de,0549eh		;4dea   ; datos: nombres esquina
	call bloque		;4ded
	ld hl,038feh		;4df0   ; fila 7, columna 30
	ld bc,00102h		;4df3   ; 1 fila de 2
	ld de,054aah		;4df6   ; datos: nombres esquina der
	call bloque		;4df9
	ld hl,03843h		;4dfc   ; tres ventanales
	ld bc,00206h		;4dff   ; 2 filas de 6
	ld de,054ach		;4e02   ; datos: nombres ventanal
	call bloque		;4e05
	ld hl,0384dh		;4e08   ; fila 2, columna 13
	ld bc,00206h		;4e0b   ; 2 filas de 6
	ld de,054ach		;4e0e   ; datos: nombres ventanal
	call bloque		;4e11
	ld hl,03857h		;4e14   ; fila 2, columna 23
	ld bc,00206h		;4e17   ; 2 filas de 6
	ld de,054ach		;4e1a   ; datos: nombres ventanal
	call bloque		;4e1d
	call esquina_izq		;4e20
	call esquina_der		;4e23
	ld a,(0e000h)		;4e26   ; el modo
	bit 3,a		;4e29   ; individual: sin puestos
	ret nz			;4e2b
	ld hl,03a81h		;4e2c   ; taishou, el quinto, de la izquierda
	ld de,054cah		;4e2f   ; datos: nombres puestos
	ld bc,00402h		;4e32   ; 4 filas de 2
	call bloque		;4e35
	ld hl,03a9dh		;4e38   ; y de la derecha
	ld de,054f2h		;4e3b
	ld bc,00402h		;4e3e   ; 4 filas de 2
	call bloque		;4e41
	ld hl,03a84h		;4e44   ; fukushou
	ld de,054d2h		;4e47
	ld bc,00402h		;4e4a   ; 4 filas de 2
	call bloque		;4e4d
	ld hl,03a9ah		;4e50   ; fila 20, columna 26
	ld de,054fah		;4e53
	ld bc,00402h		;4e56   ; 4 filas de 2
	call bloque		;4e59
	ld hl,03a87h		;4e5c   ; chuuken
	ld de,054dah		;4e5f
	ld bc,00402h		;4e62   ; 4 filas de 2
	call bloque		;4e65
	ld hl,03a97h		;4e68   ; fila 20, columna 23
	ld de,05502h		;4e6b
	ld bc,00402h		;4e6e   ; 4 filas de 2
	call bloque		;4e71
	ld hl,03a8ah		;4e74   ; jihou
	ld de,054e2h		;4e77
	ld bc,00402h		;4e7a   ; 4 filas de 2
	call bloque		;4e7d
	ld hl,03a94h		;4e80   ; fila 20, columna 20
	ld de,0550ah		;4e83
	ld bc,00402h		;4e86   ; 4 filas de 2
	call bloque		;4e89
	ld hl,03a8dh		;4e8c   ; senpou, el que sale primero
	ld de,054eah		;4e8f
	ld bc,00402h		;4e92   ; 4 filas de 2
	call bloque		;4e95
	ld hl,03a91h		;4e98   ; fila 20, columna 17
	ld de,05512h		;4e9b
	ld bc,00402h		;4e9e   ; 4 filas de 2
	jp bloque		;4ea1
esquina_izq:		; La raya blanca de la izquierda, que el luchador tapa al entrar
	ld hl,03900h		;4ea4   ; fila 8, columna 0
	ld bc,00303h		;4ea7   ; 3 filas de 3
	ld de,054b8h		;4eaa   ; datos: nombres raya izq
	jp bloque		;4ead
esquina_der:		; La de la derecha
	ld hl,0391dh		;4eb0   ; fila 8, columna 29
	ld bc,00303h		;4eb3   ; 3 filas de 3
	ld de,054c1h		;4eb6   ; datos: nombres raya der
	jp bloque		;4eb9

; ----------------------------------------------------------------------
; =====  Cuando acaba un combate  =====
; ----------------------------------------------------------------------
fin_de_muestra:		; La muestra acaba a los 31 segundos... o sin energia
	ld a,(0e011h)		;4ebc   ; los segundos, en BCD
	or a			;4ebf   ; 0:00?
	jr z,sin_energia		;4ec0
	cp 031h		;4ec2   ; a los 31 segundos del reloj
	jr z,sin_energia		;4ec4
	ret nc			;4ec6   ; aun no
	xor a			;4ec7
	ret			;4ec8
sin_energia:		; Z si a alguno no le queda
	xor a			;4ec9
	cp (ix+003h)		;4eca   ; la energia, a la derecha
	ret z			;4ecd   ; si
	cp (ix+043h)		;4ece   ; la energia, a la izquierda
	ret			;4ed1
ha_acabado:		; Z si el combate ha acabado
	ld a,(0e000h)		;4ed2   ; el modo
	bit 0,a		;4ed5   ; hay partida?
	jr z,fin_de_muestra		;4ed7   ; en las muestras
	bit 7,a		;4ed9   ; bit 7: prorroga
	jp nz,fin_de_prorroga		;4edb
	bit 3,a		;4ede   ; por equipos
	jr z,dos_puntos_ganan		;4ee0
	xor a			;4ee2
	cp (ix+003h)		;4ee3   ; la energia, a la derecha
	jr z,acaba		;4ee6   ; si
	cp (ix+043h)		;4ee8   ; uno de los dos, sin energia
	jr z,acaba		;4eeb
sin_tiempo:		; O el reloj a 0:00
	ld a,(0e010h)		;4eed   ; los minutos del reloj
	or a			;4ef0   ; quedan minutos?
	ret nz			;4ef1
	ld a,(0e011h)		;4ef2   ; los segundos, en BCD
	or a			;4ef5   ; quedan segundos?
	ret nz			;4ef6
acaba:		; "Sore made": a sus sitios
	ld hl,0e000h		;4ef7   ; el modo
	res 5,(hl)		;4efa   ; el combate no corre
	res 6,(hl)		;4efc   ; ni esta en marcha
	call grita_sore_made		;4efe   ; el juez grita
	call a_sus_sitios		;4f01   ; los dos vuelven andando
	ld a,(0e000h)		;4f04   ; el modo
	bit 7,a		;4f07   ; prorroga?
	ret z			;4f09   ; Z: ha acabado
	xor a			;4f0a
	ld (0e010h),a		;4f0b   ; la prorroga siguiente, desde 0:00
	ret			;4f0e
dos_puntos_ganan:		; Por equipos gana quien haga dos puntos
	ld a,002h		;4f0f
	cp (ix+010h)		;4f11   ; los puntos del combate, a la derecha
	jr z,acaba		;4f14   ; si
	cp (ix+050h)		;4f16   ; los puntos del combate, a la izquierda
	jr z,acaba		;4f19
	jr sin_tiempo		;4f1b
fin_de_prorroga:		; La prorroga
	bit 3,a		;4f1d
	jr nz,prorroga_individual		;4f1f
	ld a,(ix+010h)		;4f21   ; los puntos del combate, a la derecha
	cp (ix+050h)		;4f24   ; por equipos: el primero que puntue
	jr nz,acaba		;4f27   ; ya no van iguales
prorroga_larga:		; A los dos minutos se para y empieza otra
	ld a,(0e010h)		;4f29   ; los minutos del reloj
	cp 002h		;4f2c   ; dos minutos?
	jr z,acaba		;4f2e
	ld a,001h		;4f30   ; NZ: sigue
	or a			;4f32   ; NZ
	ret			;4f33
prorroga_individual:		; Sin energia
	call sin_energia		;4f34
	jr z,acaba		;4f37
	jr prorroga_larga		;4f39

; ----------------------------------------------------------------------
; =====  Saludo, "hajime" y "sore made"  =====
; ----------------------------------------------------------------------
saluda:		; De pie, media reverencia y de pie
	ld (ix+00ah),002h		;4f3b   ; postura 2: el saludo
	ld (ix+04ah),002h		;4f3f   ; la postura, a la izquierda
	call un_respiro		;4f43
	call borra_a_los_dos		;4f46
	xor a			;4f49
	ld (ix+001h),a		;4f4a   ; el paso: el bit 0 es medio paso, a la derecha
	ld (ix+041h),a		;4f4d   ; el paso: el bit 0 es medio paso, a la izquierda
	call pinta_a_los_dos		;4f50
	call un_respiro		;4f53
	call borra_a_los_dos		;4f56
	inc (ix+001h)		;4f59   ; el otro dibujo de la postura
	dec (ix+041h)		;4f5c   ; el paso: el bit 0 es medio paso, a la izquierda
	call pinta_a_los_dos		;4f5f
	ld b,00ah		;4f62   ; un segundo inclinados
	ei			;4f64
	call espera_b		;4f65
	di			;4f68
	call borra_a_los_dos		;4f69   ; y de pie
	inc (ix+001h)		;4f6c   ; el paso: el bit 0 es medio paso, a la derecha
	dec (ix+041h)		;4f6f   ; el paso: el bit 0 es medio paso, a la izquierda
	jp pinta_a_los_dos		;4f72
saluda_y_empieza:		; Saludo, "hajime" y en guardia
	call saluda		;4f75
	call grita_hajime		;4f78   ; el juez: "hajime"
	ld a,(0e000h)		;4f7b   ; el modo
	bit 3,a		;4f7e   ; por equipos no hay energia
	jr z,en_guardia_los_dos		;4f80   ; por equipos
	bit 7,a		;4f82   ; en la prorroga se sigue con la que habia
	jr nz,en_guardia_los_dos		;4f84   ; en la prorroga
	ld (ix+003h),050h		;4f86   ; 80: la energia entera
	ld (ix+043h),050h		;4f8a   ; la energia, a la izquierda
en_guardia_los_dos:		; Postura 3
	ld (ix+00ah),003h		;4f8e   ; la postura, a la derecha
	ld (ix+04ah),003h		;4f92   ; la postura, a la izquierda
	call un_respiro		;4f96
	ld hl,0e000h		;4f99   ; el modo
	set 5,(hl)		;4f9c   ; el reloj corre
	ld b,00ah		;4f9e   ; 60 cuadros, mas o menos
espera_y_calla:		; Un rato con el bocadillo, y se quita
	ei			;4fa0
	call espera_b		;4fa1
	di			;4fa4
	jp borra_gritos		;4fa5
grita_hajime:		; Palabra 5
	ld a,005h		;4fa8   ; la palabra 5
	jp grita_ahi		;4faa
grita_sore_made:		; Palabra 4
	ld a,004h		;4fad   ; la palabra 4
	call grita_ahi		;4faf
	ld b,014h		;4fb2
	jr espera_y_calla		;4fb4
reloj_a_2_00:		; El reloj a 2:00, sin escribirlo
	ld a,0ech		;4fb6   ; tapa el que habia
	ld bc,00004h		;4fb8   ; 4 bytes
	ld hl,03896h		;4fbb   ; fila 4, columna 22
	call llena		;4fbe
	ld a,002h		;4fc1   ; dos minutos
	ld (0e010h),a		;4fc3   ; los minutos del reloj
	xor a			;4fc6
	ld (0e011h),a		;4fc7   ; los segundos, en BCD
	inc a			;4fca   ; un cuadro: el primer segundo, casi entero
	ld (0e012h),a		;4fcb   ; los cuadros del segundo
	ret			;4fce
pinta_barras:		; Las dos barras de energia y sus nombres
	ld hl,03000h		;4fcf   ; los colores de los caracteres de las barras
	ld bc,00180h		;4fd2   ; 384 bytes
	ld a,0f2h		;4fd5   ; blanco sobre verde
	call llena		;4fd7
	ld b,051h		;4fda   ; la de la derecha, azul
	call pon_color_der		;4fdc
	ld b,051h		;4fdf   ; la de la izquierda
	call pon_color_izq		;4fe1
	ld hl,03ad2h		;4fe4   ; fila 22, columna 18
	ld bc,0000ah		;4fe7   ; diez caracteres llenos
	ld a,038h		;4fea   ; el caracter 38
	call llena		;4fec
	ld hl,03ac4h		;4fef   ; fila 22, columna 4
	ld bc,0000ah		;4ff2   ; 10 bytes
	ld a,048h		;4ff5   ; el caracter 48
	call llena		;4ff7
	ld hl,03a93h		;4ffa   ; "PLAYER 1"
	ld de,0551ah		;4ffd   ; datos: texto player 1
	ld bc,00008h		;5000   ; 8 bytes
	call copia		;5003
	ld a,(0e000h)		;5006   ; el modo
	ld hl,03a85h		;5009   ; fila 20, columna 5
	ld bc,00008h		;500c   ; 8 bytes
	ld de,05522h		;500f   ; "PLAYER 2"
	bit 2,a		;5012
	jr z,L_5019		;5014
	ld de,0552ah		;5016   ; "COMPUTER"
L_5019:
	jp copia		;5019
colores_estrella:		; Los dos sprites de la estrella cambian de color al azar en cada cuadro
	ld hl,03b23h		;501c   ; sprite 8: color
	call direccion_vram		;501f
	call azar		;5022
L_5025:
	and 00fh		;5025   ; del 1 al 15
	jr nz,color_estrella_1		;5027   ; el 0 no se veria
	dec a			;5029
	jr L_5025		;502a
color_estrella_1:		; Al primer sprite
	push af			;502c
	call puerto_en_c		;502d
	pop af			;5030
	out (c),a		;5031   ; a la VRAM
	ld hl,03b27h		;5033   ; sprite 9: color
	call direccion_vram		;5036
	call azar		;5039
	and 00fh		;503c   ; del 1 al 15
	jr nz,color_estrella_2		;503e
	inc a			;5040
	inc a			;5041
color_estrella_2:		; Al segundo
	push af			;5042
	call puerto_en_c		;5043
	pop af			;5046
	out (c),a		;5047   ; a la VRAM
	ret			;5049

; ----------------------------------------------------------------------
; =====  Los puntos de ganar un combate  =====
; ----------------------------------------------------------------------
premio_individual:		; Tiempo, energia y mil puntos por ronda, a la vez que se ven bajar
	ei			;504a   ; con las interrupciones abiertas: por aqui puede perderse una cifra (vease 0x5A1C)
	call cuenta_tiempo		;504b   ; cien puntos por segundo que quede
	ld hl,0e000h		;504e   ; el modo
	set 5,(hl)		;5051   ; corre el combate
	call cuenta_energia		;5053   ; cincuenta por cada punto de energia
	ld hl,0e000h		;5056   ; el modo
	res 5,(hl)		;5059   ; el combate no corre
	call multiplicador		;505b   ; 1, 2, 3, 5 o 10 veces, segun lo que cruce la sala
	ld b,(ix+00fh)		;505e   ; los combates ganados, en BCD
	ld c,000h		;5061   ; a la centena: mil puntos cada uno
suma_rondas:		; Tantas veces como diga el multiplicador
	push af			;5063
	xor a			;5064
	push bc			;5065
	call suma_puntos		;5066
	pop bc			;5069
	pop af			;506a
	dec a			;506b   ; una vuelta menos
	ret z			;506c   ; ya estan todas
	jr suma_rondas		;506d
premio_dos:		; A dos jugadores no hay premio por la ronda
	ei			;506f
	call cuenta_tiempo		;5070
	ld hl,0e000h		;5073   ; el modo
	set 5,(hl)		;5076   ; corre el combate
	call cuenta_energia		;5078
	ld hl,0e000h		;507b   ; el modo
	res 5,(hl)		;507e   ; el combate no corre
	ret			;5080
premio_equipo_1:		; Un jugador: solo cobra si gana el
	ld a,(0e00dh)		;5081   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;5084   ; gana el ordenador?
	ret z			;5086
premio_equipo_der:		; Gana el de la derecha
	call cuenta_tiempo		;5087
	ex af,af'			;508a
	xor a			;508b
	ex af,af'			;508c   ; marcador 0: el de la derecha
	ld a,(ix+010h)		;508d   ; los puntos del combate, a la derecha
	ld d,a			;5090   ; sus puntos
	sub (ix+050h)		;5091   ; la diferencia de puntos
premio_por_puntos:		; 3.000 por ganar 2 a 0, 2.000 por 2 a 1 y 1.000 en la prorroga
	ld bc,00300h		;5094   ; 300 decenas
	sub 002h		;5097   ; 2 a 0
	jr z,paga_premio		;5099
	dec b			;509b   ; 200
	ld a,d			;509c
	sub 002h		;509d   ; ha hecho dos
	jr z,paga_premio		;509f
	dec b			;50a1   ; 100
paga_premio:		; Por el multiplicador
	push bc			;50a2
	call multiplicador		;50a3
	pop bc			;50a6
paga_una_vez:		; Y repite
	push af			;50a7
	ex af,af'			;50a8   ; a quien
	push af			;50a9
	push bc			;50aa
	call suma_puntos		;50ab
	pop bc			;50ae
	pop af			;50af
	ex af,af'			;50b0
	pop af			;50b1
	dec a			;50b2   ; una vuelta menos
	jr nz,paga_una_vez		;50b3
	ret			;50b5
premio_equipo_2:		; Dos jugadores
	ld a,(0e00dh)		;50b6   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;50b9   ; gana el de la derecha?
	jr z,premio_equipo_der		;50ba
	call cuenta_tiempo		;50bc
	ex af,af'			;50bf
	ld a,001h		;50c0   ; marcador 1: el de la izquierda
	ex af,af'			;50c2
	ld a,(ix+050h)		;50c3   ; los puntos del combate, a la izquierda
	ld d,a			;50c6   ; sus puntos
	sub (ix+010h)		;50c7   ; los puntos del combate, a la derecha
	jr premio_por_puntos		;50ca
premio_por_equipo:		; Por acabar con los cinco: mas cuantos menos se han perdido
	ld a,(0e00dh)		;50cc   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;50cf   ; gana el de la derecha?
	jr nz,premio_equipo_izq		;50d0
	ld a,(0e00bh)		;50d2   ; los que ha perdido el equipo de la derecha
	jr cuanto_por_equipo		;50d5
premio_equipo_izq:		; Los que ha perdido el de la izquierda
	ld a,(0e00ch)		;50d7   ; los que ha perdido el de la izquierda
cuanto_por_equipo:		; La tabla, en miles de puntos y BCD
	ld hl,05474h		;50da   ; datos: premios por equipo
	ld b,000h		;50dd
	ld c,a			;50df
	add hl,bc			;50e0
	ld b,(hl)			;50e1   ; los miles
	ld c,000h		;50e2
	ld a,(0e00dh)		;50e4   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;50e7   ; gana el de la derecha?
	jr nz,puntos_en_contra_der		;50e8
	ld a,(ix+051h)		;50ea   ; los puntos del encuentro, a la izquierda
	jr sin_un_punto		;50ed
puntos_en_contra_der:		; Los que le han hecho
	ld a,(ix+011h)		;50ef   ; los puntos del encuentro, a la derecha
sin_un_punto:		; 20.000 si no le han hecho ninguno
	or a			;50f2   ; alguno?
	jr nz,paga_equipo		;50f3
	ld b,020h		;50f5   ; veinte mil
paga_equipo:		; Al que ha ganado
	ld a,(0e00dh)		;50f7   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;50fa
	jp suma_puntos		;50fb
cuenta_energia:		; La energia que le queda al ganador, a puntos
	ei			;50fe
	ld a,(0e000h)		;50ff   ; el modo
	bit 2,a		;5102   ; un jugador?
	jr z,gasta_energia		;5104
	ld a,(0e00dh)		;5106   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;5109   ; si gana el ordenador no se cuenta
	ret z			;510b
gasta_energia:		; De uno en uno
	ld a,(0e00dh)		;510c   ; quien ha ganado: 1, derecha; 2, izquierda
	ld b,a			;510f
	cp 002h		;5110   ; gana el de la izquierda?
	jr z,energia_izq		;5112
	ld a,(ix+003h)		;5114   ; la energia, a la derecha
	jr queda_energia		;5117
energia_izq:		; La de la izquierda
	ld a,(ix+043h)		;5119   ; la energia, a la izquierda
queda_energia:		; Cero: ya esta
	or a			;511c   ; queda algo?
	ret z			;511d
	ld a,b			;511e
	cp 002h		;511f   ; el de la izquierda?
	jr z,gasta_izq		;5121
	ld a,001h		;5123   ; un punto menos de barra
	jr paga_energia		;5125
gasta_izq:		; Bit 7: la de la izquierda
	ld a,081h		;5127
paga_energia:		; Cinco cuadros por punto
	call quita_energia		;5129
	halt			;512c   ; hasta el cuadro siguiente
	ld a,(0e00dh)		;512d   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;5130   ; a quien se le apuntan
	ld bc,00005h		;5131   ; cincuenta puntos
	push af			;5134
	call por_el_multiplicador		;5135   ; por lo que cruce la sala
	pop af			;5138
	call suma_puntos		;5139
	halt			;513c   ; hasta el cuadro siguiente
	halt			;513d   ; hasta el cuadro siguiente
	halt			;513e   ; hasta el cuadro siguiente
	halt			;513f   ; hasta el cuadro siguiente
	jr gasta_energia		;5140
cuenta_tiempo:		; El tiempo que sobra, a puntos
	ld a,(0e000h)		;5142   ; el modo
	bit 7,a		;5145   ; prorroga?
	ret nz			;5147   ; en la prorroga no cuenta
	bit 2,a		;5148   ; un jugador?
	jr z,gasta_tiempo		;514a
	ld a,(0e00dh)		;514c   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 002h		;514f   ; ni si gana el ordenador
	ret z			;5151
gasta_tiempo:		; Cinco cuadros por segundo
	call quita_segundo		;5152
	ret z			;5155   ; no queda tiempo
	ld a,(0e00dh)		;5156   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;5159   ; a quien se le apuntan
	ld bc,00010h		;515a   ; cien puntos
	ei			;515d
	push af			;515e
	call por_el_multiplicador		;515f
	pop af			;5162
	call suma_puntos		;5163
	halt			;5166   ; hasta el cuadro siguiente
	halt			;5167   ; hasta el cuadro siguiente
	halt			;5168   ; hasta el cuadro siguiente
	halt			;5169   ; hasta el cuadro siguiente
	di			;516a
	jr gasta_tiempo		;516b
quita_segundo:		; Uno menos; Z si no queda nada
	ld a,(0e011h)		;516d   ; los segundos, en BCD
	or a			;5170   ; quedan segundos?
	jr z,quedan_minutos		;5171
resta_en_bcd:		; Y a la pantalla
	sub 001h		;5173   ; uno menos
	daa			;5175   ; en BCD
	cp 099h		;5176   ; ha pasado por debajo de cero?
	jr z,quita_minuto		;5178
segundo_escrito:		; NZ: aun quedaba
	ld (0e011h),a		;517a   ; los segundos, en BCD
	call escribe_reloj		;517d
	ld a,001h		;5180   ; NZ: queda
	or a			;5182
	ret			;5183
quita_minuto:		; Un minuto menos
	ld a,(0e010h)		;5184   ; los minutos del reloj
	sub 001h		;5187   ; un minuto menos
	daa			;5189   ; en BCD
	ld (0e010h),a		;518a   ; los minutos del reloj
	ld a,059h		;518d   ; 59 segundos
	jr segundo_escrito		;518f
quedan_minutos:		; Si hay minutos, los segundos pasan a 59
	ld a,(0e010h)		;5191   ; los minutos del reloj
	or a			;5194   ; queda algun minuto?
	ret z			;5195
	xor a			;5196
	jr resta_en_bcd		;5197
borra_circulos:		; Las ocho casillas de aciertos, encima del juez
	ld hl,0382ch		;5199   ; fila 1, columna 12
	ld (0e007h),hl		;519c   ; por donde se empieza a apuntar
	ld bc,00009h		;519f   ; 9 bytes
	ld a,02fh		;51a2   ; el caracter 2F, en blanco
	jp llena		;51a4
juez_quieto:		; Las banderas abajo; a oscuras, sin cuerpo
	ld hl,03b40h		;51a7   ; sprite 16
	ld bc,00010h		;51aa   ; 16 bytes
	ld de,0542ch		;51ad   ; cuatro sprites: las dos banderas y sus palos
	call copia		;51b0
	ld a,(0e052h)		;51b3   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;51b6   ; a oscuras
	jr nz,cuerpo_del_juez		;51b8   ; no
juez_a_oscuras:		; Solo se ven las banderas
	ld hl,0388eh		;51ba   ; fila 4, columna 14
	ld bc,00503h		;51bd   ; 5 filas de 3
	ld de,09201h		;51c0   ; datos: nombres juez a oscuras
	jp bloque		;51c3
pon_juez:		; Con luz
	ld hl,03b40h		;51c6   ; sprite 16
	ld bc,00010h		;51c9   ; 16 bytes
	ld de,0542ch		;51cc   ; datos: banderas quietas
	call copia		;51cf
cuerpo_del_juez:		; Cinco filas de tres
	ld hl,0388eh		;51d2   ; fila 4, columna 14
	ld bc,00503h		;51d5   ; 5 filas de 3
	ld de,091d4h		;51d8   ; datos: nombres juez quieto
	jp bloque		;51db
color_titulo:		; Cada diez cuadros las letras del titulo cambian de color
	ld a,(0e012h)		;51de   ; los cuadros del segundo
	or a			;51e1   ; a cero
	jr z,otro_color		;51e2
	cp 00ah		;51e4   ; a diez
	jr z,otro_color		;51e6
	cp 014h		;51e8   ; a veinte
	jr z,otro_color		;51ea
	cp 01eh		;51ec   ; a treinta
	jr z,otro_color		;51ee
	cp 028h		;51f0   ; a cuarenta
	jr z,otro_color		;51f2
	cp 032h		;51f4   ; y a cincuenta
	ret nz			;51f6
otro_color:		; Cuatro, por turno
	ld a,(0e02ch)		;51f7   ; por que color va el titulo
	inc a			;51fa   ; el siguiente
	ld (0e02ch),a		;51fb   ; por que color va el titulo
	and 003h		;51fe   ; uno de cuatro
	ld hl,05428h		;5200   ; datos: colores titulo
	ld c,a			;5203
	ld b,000h		;5204
	add hl,bc			;5206
	ld a,(hl)			;5207   ; el color
	ld hl,02180h		;5208   ; colores, tercio 1, caracter 30
	ld bc,00180h		;520b   ; 384 bytes
	jp llena		;520e
parpadea_puesto:		; El puesto de los dos que luchan se invierte cada segundo
	ld a,(0e000h)		;5211   ; el modo
	bit 3,a		;5214   ; individual?
	ret nz			;5216   ; individual: no hay
	ld a,(0e028h)		;5217   ; los puestos no parpadean
	or a			;521a   ; ya se han ido?
	ret nz			;521b   ; ya se han ido
	ld a,(0e012h)		;521c   ; los cuadros del segundo
	or a			;521f   ; en el cuadro cero del segundo
	ret nz			;5220   ; solo una vez por segundo
	ld a,(0e011h)		;5221   ; los segundos, en BCD
	and 001h		;5224   ; un segundo si y otro no
	jr z,puesto_normal		;5226
	ld a,0f1h		;5228   ; blanco sobre negro
	jr color_del_puesto		;522a
puesto_normal:		; Negro sobre blanco
	ld a,01fh		;522c   ; negro sobre blanco
color_del_puesto:		; 64 bytes de color por puesto, en orden inverso
	push af			;522e
	ld a,004h		;522f   ; el quinto es el primero de la tabla
	ld hl,0e00ch		;5231   ; los que ha perdido el de la izquierda
	sub (hl)			;5234   ; del ultimo al primero
	ld l,a			;5235
	ld h,000h		;5236
	add hl,hl			;5238   ; por 64
	add hl,hl			;5239
	add hl,hl			;523a
	add hl,hl			;523b
	add hl,hl			;523c
	add hl,hl			;523d
	ld de,03280h		;523e   ; colores, tercio 3, caracter 50
	add hl,de			;5241
	ld bc,00040h		;5242   ; 64 bytes
	pop af			;5245
	push af			;5246
	call llena		;5247
	ld a,004h		;524a   ; lo mismo con el equipo de la derecha
	ld hl,0e00bh		;524c   ; los que ha perdido el equipo de la derecha
	sub (hl)			;524f   ; del ultimo al primero
	ld l,a			;5250
	ld h,000h		;5251
	add hl,hl			;5253   ; por 64
	add hl,hl			;5254
	add hl,hl			;5255
	add hl,hl			;5256
	add hl,hl			;5257
	add hl,hl			;5258
	ld de,033c0h		;5259   ; colores, tercio 3, caracter 78
	add hl,de			;525c
	ld bc,00040h		;525d   ; 64 bytes
	pop af			;5260
	jp llena		;5261
quita_espada_der:		; Dos sprites fuera
	ld hl,03b00h		;5264   ; sprite 0
	ld bc,00008h		;5267   ; 8 bytes
	ld a,0f0h		;526a   ; fuera de la pantalla
	jp llena		;526c
quita_espada_izq:		; Dos sprites fuera
	ld hl,03b08h		;526f   ; sprite 2
	ld bc,00008h		;5272   ; 8 bytes
	ld a,0f0h		;5275   ; fuera de la pantalla
	jp llena		;5277
nombres_de_clases:		; Combate por equipos y combate individual, en japones
	ld hl,038c9h		;527a   ; fila 6, columna 9
	ld de,0b21ch		;527d   ; datos: nombres equipos
	ld bc,00208h		;5280   ; 2 filas de 8
	call bloque		;5283
	ld hl,0392bh		;5286   ; fila 9, columna 11
	ld de,0b210h		;5289   ; datos: nombres individual
	ld bc,00206h		;528c   ; 2 filas de 6
	jp bloque		;528f
puntos_a_cero:		; Los dos marcadores
	ld de,0e204h		;5292   ; sus millares
	ld hl,0e203h		;5295   ; los puntos del de la derecha
	ld (hl),000h		;5298
	ld bc,00008h		;529a   ; ocho bytes mas
	ldir		;529d   ; y se copia
	ret			;529f
vencedor:		; "SHOUBU ARI!!" en el lado que queda libre
	ld a,(0e00dh)		;52a0   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 001h		;52a3   ; gana el de la derecha
	jp z,vencedor_izq		;52a5   ; gana el de la derecha
	ld hl,00800h		;52a8   ; dibujos, tercio 2, caracter 00
	ld de,08b84h		;52ab   ; datos: dibujos vencedor
	ld bc,00108h		;52ae   ; 264 bytes
	call copia		;52b1
	ld hl,02800h		;52b4   ; colores, tercio 2, caracter 00
	ld a,(0e052h)		;52b7   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;52ba
	jr z,vencedor_a_oscuras		;52bc   ; a oscuras, sobre negro
	ld a,07eh		;52be   ; celeste sobre gris
	jr pon_vencedor		;52c0
vencedor_a_oscuras:		; Azul claro
	ld a,071h		;52c2   ; celeste sobre negro
pon_vencedor:		; Tres filas de trece
	call llena		;52c4
	ld hl,0396fh		;52c7   ; fila 11, columna 15
	ld bc,0030dh		;52ca   ; 3 filas de 13
	ld de,08b36h		;52cd   ; datos: nombres vencedor der
	jp bloque		;52d0
vencedor_izq:		; Lo mismo, a la izquierda
	ld hl,00b08h		;52d3   ; dibujos, tercio 2, caracter 61
	ld de,08b84h		;52d6   ; datos: dibujos vencedor
	ld bc,00108h		;52d9   ; 264 bytes
	call copia		;52dc
	ld hl,02b08h		;52df   ; colores, tercio 2, caracter 61
	ld a,(0e052h)		;52e2   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;52e5   ; a oscuras?
	jr z,vencedor_izq_a_oscuras		;52e7
	ld a,07eh		;52e9   ; celeste sobre gris
	jr pon_vencedor_izq		;52eb
vencedor_izq_a_oscuras:		; Azul claro
	ld a,071h		;52ed   ; celeste sobre negro
pon_vencedor_izq:		; Tres filas de trece
	call llena		;52ef
	ld hl,03963h		;52f2   ; fila 11, columna 3
	ld bc,0030dh		;52f5   ; 3 filas de 13
	ld de,08b5dh		;52f8   ; datos: nombres vencedor izq
	jp bloque		;52fb
espera_al_animal:		; Si algo cruza la sala, que salga antes de seguir
	ld a,(0e052h)		;52fe   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	or a			;5301   ; hay alguien?
	ret z			;5302
	cp 004h		;5303   ; a oscuras no hay nadie
	ret z			;5305
	dec a			;5306   ; que variable lleva a cada uno
	ld hl,0541dh		;5307   ; datos: lista animales
	call palabra_de_tabla		;530a
	set 5,(hl)		;530d   ; bit 5: al llegar al borde, fuera
que_se_vaya:		; La interrupcion lo mueve
	ei			;530f
	halt			;5310   ; hasta el cuadro siguiente
	di			;5311
	ld a,(0e052h)		;5312   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	or a			;5315   ; se ha ido ya?
	ret z			;5316
	jr que_se_vaya		;5317
multiplicador:		; 1, 2, 3, 5 o 10
	push hl			;5319
	ld hl,05423h		;531a   ; datos: multiplicadores
	ld a,(0e052h)		;531d   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld b,000h		;5320
	ld c,a			;5322
	add hl,bc			;5323
	ld a,(hl)			;5324   ; por cuanto
	pop hl			;5325
	ret			;5326

; ----------------------------------------------------------------------
; =====  Lo que cruza la sala y multiplica los puntos  =====
; ----------------------------------------------------------------------
a_mitad_de_combate:		; Justo a 1:00: segun como se gano el combate anterior
	ld a,(0e010h)		;5327   ; los minutos del reloj
	cp 001h		;532a   ; queda un minuto
	ret nz			;532c
	bit 3,(hl)		;532d   ; solo individual
	ret z			;532f
	bit 2,(hl)		;5330   ; y un jugador
	ret z			;5332
	ld a,(0e24dh)		;5333   ; 1, ganado con toda la energia; 2, con 1:30 o mas
	or a			;5336   ; algo que premiar?
	ret z			;5337
	ld b,a			;5338
	ld a,(0e052h)		;5339   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;533c   ; a oscuras se queda sin premio
	jr nz,cual_cruza		;533e
	xor a			;5340
	ld (0e24dh),a		;5341   ; como se gano el anterior: 1, con toda la energia; 2, con 1:30 o mas
	ret			;5344
cual_cruza:		; El gato o el perro
	ld a,b			;5345
	cp 001h		;5346   ; con toda la energia
	jr z,sale_el_gato		;5348
	cp 002h		;534a   ; con 1:30 o mas
	ret nz			;534c
sale_el_perro:		; Vale por 5
	ld a,(0e052h)		;534d   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;5350   ; a oscuras, nadie
	ret z			;5352
	call azar		;5353
	bit 0,a		;5356   ; a cara o cruz
	jr z,perro_por_la_derecha		;5358
	ld a,080h		;535a   ; por la izquierda
	jr perro_en_marcha		;535c
perro_por_la_derecha:		; Bit 6: hacia la izquierda
	ld a,0c0h		;535e   ; por la derecha
perro_en_marcha:		; Bit 7: cruzando
	ld (0e248h),a		;5360   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	ret			;5363
sale_el_gato:		; Vale por 3
	ld a,(0e052h)		;5364   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;5367   ; a oscuras, nadie
	ret z			;5369
	ld a,(0e248h)		;536a   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	or a			;536d   ; hay perro?
	ret nz			;536e   ; ya hay otro mejor
	call azar		;536f
	bit 0,a		;5372   ; a cara o cruz
	jr z,gato_por_la_derecha		;5374
	ld a,080h		;5376   ; por la izquierda
	jr gato_en_marcha		;5378
gato_por_la_derecha:		; Hacia la izquierda
	ld a,0c0h		;537a   ; por la derecha
gato_en_marcha:		; Cruzando
	ld (0e249h),a		;537c   ; el gato, con los mismos bits
	ret			;537f
sale_el_raton:		; Vale por 2
	ld a,(0e052h)		;5380   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;5383   ; a oscuras, nadie
	ret z			;5385
	ld a,(0e248h)		;5386   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	or a			;5389   ; hay perro?
	ret nz			;538a
	ld a,(0e249h)		;538b   ; el gato, con los mismos bits
	or a			;538e   ; hay gato?
	ret nz			;538f   ; ya hay otro mejor
	ld a,(0e24ah)		;5390   ; el raton, con los mismos bits
	bit 7,a		;5393   ; cruza ya?
	jr z,raton_nuevo		;5395   ; si ya cruzaba, que no se vaya
	res 5,a		;5397   ; ya no se va
	res 4,a		;5399   ; ni ha salido
	ld (0e24ah),a		;539b   ; el raton, con los mismos bits
	ret			;539e
raton_nuevo:		; De que lado
	call azar		;539f
	bit 0,a		;53a2   ; a cara o cruz
	jr z,raton_por_la_derecha		;53a4
	ld a,080h		;53a6   ; por la izquierda
	jr raton_en_marcha		;53a8
raton_por_la_derecha:		; Hacia la izquierda
	ld a,0c0h		;53aa   ; por la derecha
raton_en_marcha:		; Cruzando
	ld (0e24ah),a		;53ac   ; el raton, con los mismos bits
	ret			;53af
publico_sentado:		; Dos filas de publico
	di			;53b0
	ld hl,03a20h		;53b1   ; fila 17, columna 0
	ld bc,00220h		;53b4   ; 2 filas de 32
	ld de,08ea4h		;53b7   ; datos: publico quieto
	call bloque		;53ba
	ei			;53bd
	ret			;53be
escribe_ronda:		; La ronda es la dureza mas uno
	ld a,(0e000h)		;53bf   ; el modo
	bit 0,a		;53c2   ; hay partida?
	jr z,pinta_ronda		;53c4   ; en las muestras, la que hubiera
	bit 2,a		;53c6   ; un jugador?
	ret z			;53c8   ; dos jugadores: no hay rondas
	ld a,(0e00ah)		;53c9   ; el nivel
	cp 00ah		;53cc   ; 10: en BCD
	jr c,suma_ronda		;53ce
	sub 00ah		;53d0   ; fuera diez
	add a,010h		;53d2   ; y un diez en BCD
suma_ronda:		; En BCD: de 99 pasa a 0
	add a,001h		;53d4   ; la siguiente
	daa			;53d6   ; en BCD
	ld (0e00eh),a		;53d7   ; la ronda
pinta_ronda:		; "RD." y dos cifras
	ld hl,03864h		;53da   ; fila 3, columna 4
	ld de,0541ah		;53dd   ; datos: texto ronda
	ld bc,00003h		;53e0   ; 3 bytes
	call copia		;53e3
	ld a,(0e00eh)		;53e6   ; la ronda
	and 0f0h		;53e9
	rrca			;53eb   ; la cifra alta, abajo
	rrca			;53ec
	rrca			;53ed
	rrca			;53ee
	or a			;53ef   ; alguna decena?
	jr nz,cifras_de_ronda		;53f0
	ld a,02fh		;53f2   ; sin cero delante
cifras_de_ronda:		; Las dos
	ld hl,03867h		;53f4   ; fila 3, columna 7
	ld bc,00001h		;53f7   ; 1 byte
	call llena		;53fa
	ld a,(0e00eh)		;53fd   ; la ronda
	and 00fh		;5400   ; la unidad
	inc hl			;5402
	ld bc,00001h		;5403   ; 1 byte
	jp llena		;5406
mira_stop:		; STOP recien apretada: pausa
	push hl			;5409
	ld hl,0e000h		;540a   ; el modo
	bit 0,(hl)		;540d   ; solo en partida
	jr z,L_5418		;540f   ; no hay partida
	bit 7,a		;5411   ; STOP?
	jr z,L_5418		;5413
	call cambia_pausa		;5415
L_5418:
	pop hl			;5418
	ret			;5419

; ----------------------------------------------------------------------
; DATOS texto_ronda: "RD."
;   0x541a..0x541d  (3 bytes)
DATA_texto_ronda:
	defb 022h,014h,00fh	; 541a

; ----------------------------------------------------------------------
; DATOS lista_animales: Donde esta cada uno: el raton en 0xE24A, el gato en
;   0xE249 y el perro en 0xE248
;   0x541d..0x5423  (6 bytes)
DATA_lista_animales:
	defw 0e24ah,0e249h,0e248h	; 541d

; ----------------------------------------------------------------------
; DATOS multiplicadores: Segun 0xE052: 1, 2, 3, 5 y 10
;   0x5423..0x5428  (5 bytes)
DATA_multiplicadores:
	defb 001h,002h,003h,005h,00ah	; 5423

; ----------------------------------------------------------------------
; DATOS colores_titulo: Rosa, rojo claro, blanco y verde
;   0x5428..0x542c  (4 bytes)
DATA_colores_titulo:
	defb 0b0h,0d0h,030h,0f0h	; 5428

; ----------------------------------------------------------------------
; DATOS banderas_quietas: Cuatro sprites: linea, columna, dibujo y color.
;   Bandera blanca, bandera roja y los dos palos
;   0x542c..0x543c  (16 bytes)
DATA_banderas_quietas:
	defb 038h,065h,004h,00fh	; 542c
	defb 038h,081h,00ch,008h	; 5430
	defb 036h,064h,000h,00ah	; 5434
	defb 036h,082h,008h,00ah	; 5438

; ----------------------------------------------------------------------
; DATOS valores_de_fabrica: Los 56 primeros bytes de las variables. El record
;   empieza en 0. Desde 0x5447 se repone al acabar cada partida y desde 0x544C
;   al dejar una muestra
;   0x543c..0x5474  (56 bytes)
DATA_valores_de_fabrica:
	defb 000h,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 543c  ...........
	defb 000h,000h,000h,000h,000h	; 5447
	defb 002h,000h,000h,050h,050h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 544c  ...PP...........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 545c  ................
	defb 002h,0a2h,00eh,0ffh,003h,076h,003h,001h	; 546c  .....v..

; ----------------------------------------------------------------------
; DATOS premios_por_equipo: Miles de puntos, en BCD, segun los luchadores
;   perdidos: 10.000, 8.000, 7.000, 6.000 y 5.000
;   0x5474..0x5479  (5 bytes)
DATA_premios_por_equipo:
	defb 010h,008h,007h,006h,005h	; 5474

; ----------------------------------------------------------------------
; DATOS tabla_partidas: Donde empieza cada partida: dos jugadores por equipos,
;   uno por equipos, dos individual y uno individual
;   0x5479..0x5481  (8 bytes)
DATA_tabla_partidas:
	defw 0438ch,0426fh,0420fh,04111h	; 5479  -> partida_2_equipos partida_1_equipos partida_2_individual partida_1_individual

; ----------------------------------------------------------------------
; DATOS texto_time: "TIME"
;   0x5481..0x5485  (4 bytes)
DATA_texto_time:
	defb 024h,019h,01dh,015h	; 5481

; ----------------------------------------------------------------------
; DATOS texto_reloj: "2:00"
;   0x5485..0x5489  (4 bytes)
DATA_texto_reloj:
	defb 002h,02ch,000h,000h	; 5485

; ----------------------------------------------------------------------
; DATOS texto_score: "SCORE"
;   0x5489..0x548e  (5 bytes)
DATA_texto_score:
	defb 023h,013h,01fh,022h,015h	; 5489

; ----------------------------------------------------------------------
; DATOS texto_hi: "HI-", seguido de SCORE
;   0x548e..0x5491  (3 bytes)
DATA_texto_hi:
	defb 018h,019h,010h	; 548e

; ----------------------------------------------------------------------
; DATOS texto_plyr: "PLYR"
;   0x5491..0x5495  (4 bytes)
DATA_texto_plyr:
	defb 020h,01ch,029h,022h	; 5491

; ----------------------------------------------------------------------
; DATOS texto_1up: "1UP"
;   0x5495..0x5498  (3 bytes)
DATA_texto_1up:
	defb 001h,025h,020h	; 5495

; ----------------------------------------------------------------------
; DATOS texto_2up: "2UP"
;   0x5498..0x549b  (3 bytes)
DATA_texto_2up:
	defb 002h,025h,020h	; 5498

; ----------------------------------------------------------------------
; DATOS texto_cpu: "CPU"
;   0x549b..0x549e  (3 bytes)
DATA_texto_cpu:
	defb 013h,020h,025h	; 549b

; ----------------------------------------------------------------------
; DATOS nombres_esquina: Los caracteres de la esquina izquierda de la pared,
;   seis filas de dos
;   0x549e..0x54aa  (12 bytes)
DATA_nombres_esquina:
	defb 0f5h,0f6h	; 549e
	defb 0e8h,0f6h	; 54a0
	defb 0e8h,0f6h	; 54a2
	defb 0e8h,0f6h	; 54a4
	defb 0e8h,0f6h	; 54a6
	defb 0e8h,0e9h	; 54a8

; ----------------------------------------------------------------------
; DATOS nombres_esquina_der: Y los de la derecha
;   0x54aa..0x54ac  (2 bytes)
DATA_nombres_esquina_der:
	defb 0ebh,0ech	; 54aa

; ----------------------------------------------------------------------
; DATOS nombres_ventanal: Un ventanal, dos filas de seis
;   0x54ac..0x54b8  (12 bytes)
DATA_nombres_ventanal:
	defb 0f8h,0f9h,0f9h,0f9h,0f9h,0fah	; 54ac
	defb 0fbh,0fch,0fch,0fch,0fch,0fdh	; 54b2

; ----------------------------------------------------------------------
; DATOS nombres_raya_izq: La raya del suelo, a la izquierda
;   0x54b8..0x54c1  (9 bytes)
DATA_nombres_raya_izq:
	defb 0e9h,0edh,0eeh	; 54b8
	defb 0edh,0f2h,0eah	; 54bb
	defb 0f2h,0eah,0eah	; 54be

; ----------------------------------------------------------------------
; DATOS nombres_raya_der: Y a la derecha
;   0x54c1..0x54ca  (9 bytes)
DATA_nombres_raya_der:
	defb 0f0h,0f1h,0ebh	; 54c1
	defb 0eah,0f3h,0f1h	; 54c4
	defb 0eah,0eah,0f3h	; 54c7

; ----------------------------------------------------------------------
; DATOS nombres_puestos: Los puestos de los dos equipos, cuatro filas de dos
;   cada uno: taishou, fukushou, chuuken, jihou y senpou
;   0x54ca..0x551a  (80 bytes)
DATA_nombres_puestos:
	defb 050h,051h,052h,053h,054h,055h,056h,057h	; 54ca  PQRSTUVW
	defb 058h,059h,05ah,05bh,05ch,05dh,05eh,05fh	; 54d2  XYZ[\]^_
	defb 060h,061h,062h,063h,064h,065h,066h,067h	; 54da  `abcdefg
	defb 068h,069h,06ah,06bh,06ch,06dh,06eh,06fh	; 54e2  hijklmno
	defb 070h,071h,072h,073h,074h,075h,076h,077h	; 54ea  pqrstuvw
	defb 078h,079h,07ah,07bh,07ch,07dh,07eh,07fh	; 54f2  xyz{|}~.
	defb 080h,081h,082h,083h,084h,085h,086h,087h	; 54fa  ........
	defb 088h,089h,08ah,08bh,08ch,08dh,08eh,08fh	; 5502  ........
	defb 090h,091h,092h,093h,094h,095h,096h,097h	; 550a  ........
	defb 098h,099h,09ah,09bh,09ch,09dh,09eh,09fh	; 5512  ........

; ----------------------------------------------------------------------
; DATOS texto_player_1: "PLAYER 1"
;   0x551a..0x5522  (8 bytes)
DATA_texto_player_1:
	defb 020h,01ch,011h,029h,015h,022h,02fh,001h	; 551a   ..)."/.

; ----------------------------------------------------------------------
; DATOS texto_player_2: "PLAYER 2"
;   0x5522..0x552a  (8 bytes)
DATA_texto_player_2:
	defb 020h,01ch,011h,029h,015h,022h,02fh,002h	; 5522   ..)."/.

; ----------------------------------------------------------------------
; DATOS texto_computer: "COMPUTER"
;   0x552a..0x5532  (8 bytes)
DATA_texto_computer:
	defb 013h,01fh,01dh,020h,025h,024h,015h,022h	; 552a  ... %$."

; ----------------------------------------------------------------------
; DATOS nombres_flecha: La flecha del menu, dos filas
;   0x5532..0x5534  (2 bytes)
DATA_nombres_flecha:
	defb 00ch,00dh	; 5532

; ----------------------------------------------------------------------
; DATOS listones: Dos sprites blancos delante de la pared
;   0x5534..0x553c  (8 bytes)
DATA_listones:
	defb 027h,030h,01ch,001h	; 5534
	defb 027h,098h,01ch,001h	; 5538

; ----------------------------------------------------------------------
; DATOS dibujos_puestos: Los diez caracteres japoneses de los puestos; el
;   segundo se repite en taishou y fukushou, y el ultimo en jihou y senpou
;   0x553c..0x5550  (20 bytes)
DATA_dibujos_puestos:
	defw 08a3ch,08a5bh	; 553c  -> DATA_kanji_tai DATA_kanji_shou
	defw 08a7ah,08a5bh	; 5540  -> DATA_kanji_fuku DATA_kanji_shou
	defw 08a9ah,08ab9h	; 5544  -> DATA_kanji_chuu DATA_kanji_ken
	defw 08ad8h,08af7h	; 5548  -> DATA_kanji_ji DATA_kanji_hou
	defw 08b17h,08af7h	; 554c  -> DATA_kanji_sen DATA_kanji_hou

; ======================================================================
; CODIGO 0x5550..0x662a  (4314 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El azar  =====
; ----------------------------------------------------------------------
azar:		; Un byte al azar: revuelve 0xE01E y le mezcla el registro R
	push hl			;5550
	ld hl,(0e01eh)		;5551   ; la semilla
	ld a,h			;5554   ; el byte alto: se revuelve y se mezcla con el bajo
	rrca			;5555
	rrca			;5556
	xor h			;5557
	rrca			;5558
	xor l			;5559   ; con el bajo
	rrca			;555a
	rrca			;555b
	rrca			;555c
	rrca			;555d
	xor l			;555e
	rrca			;555f
	adc hl,hl		;5560   ; y la desplaza con el acarreo
	jr nz,con_r		;5562   ; no es cero
	ld hl,0733ch		;5564   ; cero se quedaria en cero
con_r:		; El contador de refresco del Z80
	ld a,r		;5567
	xor l			;5569   ; mezclado con la semilla
	ld (0e01eh),hl		;556a   ; la semilla no lleva el R
	pop hl			;556d
	ret			;556e
palabra_de_tabla:		; HL = (HL + 2 x A)
	ld c,a			;556f
	ld b,000h		;5570
	add hl,bc			;5572   ; dos bytes por entrada
	add hl,bc			;5573
	ld a,(hl)			;5574   ; la palabra de la tabla, a HL
	inc hl			;5575   ; y el alto
	ld h,(hl)			;5576
	ld l,a			;5577
	ret			;5578
direccion_vram:		; HL a la VRAM, para escribir
	push bc			;5579
	call vdp_listo		;557a   ; lee el estado para empezar de cero
	out (c),l		;557d   ; el byte bajo
	ld a,040h		;557f
	or h			;5581   ; el bit 6: escribir
	out (c),a		;5582   ; a la VRAM
	pop bc			;5584
	ret			;5585
escribe_registro:		; Escribe B en el registro C del VDP y lo apunta en 0xE030 + C. No la llama nadie
	push de			;5586
	ld e,c			;5587   ; el registro
	call vdp_listo		;5588
	out (c),b		;558b   ; el valor
	ld a,080h		;558d
	or e			;558f   ; con el bit 7
	out (c),a		;5590   ; a la VRAM
	ld c,e			;5592
	pop de			;5593
	push hl			;5594
	push bc			;5595
	ld b,000h		;5596
	ld hl,0e030h		;5598   ; copia de los registros del VDP
	add hl,bc			;559b
	pop bc			;559c
	ld (hl),b			;559d   ; la copia
	pop hl			;559e
	ret			;559f

; ----------------------------------------------------------------------
; =====  Escribir en la VRAM  =====
; ----------------------------------------------------------------------
copia:		; BC bytes de DE a la VRAM HL; no toca los registros
	call direccion_vram		;55a0
	push hl			;55a3
	push de			;55a4
	push bc			;55a5
	ld h,b			;55a6   ; la cuenta, a HL
	ld l,c			;55a7
	call puerto_en_c		;55a8
copia_byte:		; Uno
	ld a,(de)			;55ab   ; el byte
	inc de			;55ac
	out (c),a		;55ad   ; a la VRAM
	dec hl			;55af   ; uno menos
	ld a,l			;55b0
	or h			;55b1
	jr nz,copia_byte		;55b2
	pop bc			;55b4
	pop de			;55b5
	pop hl			;55b6
	ret			;55b7
copia_rep:		; Datos con repeticiones: n y dos bytes, n veces; o 0x80 + n y uno, 2n veces; 0 acaba
	call direccion_vram		;55b8
	call puerto_en_c		;55bb
otra_tanda:		; Cuantas
	ld a,(de)			;55be   ; cuantas veces
	inc de			;55bf
	or a			;55c0   ; cero: se acabo
	ret z			;55c1
	bit 7,a		;55c2   ; bit 7: un solo valor
	jr nz,tanda_de_uno		;55c4
	ld b,a			;55c6   ; las veces
	ld a,(de)			;55c7   ; el primero
	inc de			;55c8
	ld h,a			;55c9
	ld a,(de)			;55ca   ; el segundo
	ld l,a			;55cb
	inc de			;55cc
	jr repite		;55cd
tanda_de_uno:		; El mismo en los dos
	res 7,a		;55cf   ; fuera el bit 7
	ld b,a			;55d1
	ld a,(de)			;55d2   ; el unico
	inc de			;55d3
	ld h,a			;55d4
	ld l,a			;55d5
repite:		; Pareja a pareja
	out (c),h		;55d6   ; el primero
	ex (sp),hl			;55d8   ; tiempo para el VDP
	ex (sp),hl			;55d9
	out (c),l		;55da   ; el segundo
	ex (sp),hl			;55dc
	ex (sp),hl			;55dd
	djnz repite		;55de
	jr otra_tanda		;55e0
copia_rep_rival:		; Lo mismo, con la ropa del rival: la cifra F cambia segun las victorias
	call direccion_vram		;55e2
	call puerto_en_c		;55e5
	ld a,(0e049h)		;55e8   ; los rivales ganados: la ropa
	and 003h		;55eb   ; cuatro ropas
	jr nz,ropa_2		;55ed
	ld l,0ffh		;55ef   ; blanca
	jr con_ropa		;55f1
ropa_2:		; Magenta
	cp 001h		;55f3
	jr nz,ropa_3		;55f5
	ld l,0ddh		;55f7   ; magenta
	jr con_ropa		;55f9
ropa_3:		; Amarilla
	cp 002h		;55fb
	jr nz,ropa_4		;55fd
	ld l,0bbh		;55ff   ; amarillo claro
	jr con_ropa		;5601
ropa_4:		; Verde claro
	ld l,033h		;5603   ; verde claro
con_ropa:		; El color, al otro juego de registros
	ex af,af'			;5605
	ld a,l			;5606
	ex af,af'			;5607
rival_tanda:		; Como 0x55BE
	ld a,(de)			;5608   ; cuantas veces
	inc de			;5609
	or a			;560a   ; cero: se acabo
	ret z			;560b
	bit 7,a		;560c   ; bit 7: un valor para los dos
	jr nz,rival_de_uno		;560e
	ld b,a			;5610   ; las veces
	ld a,(de)			;5611   ; el primero
	inc de			;5612
	ld h,a			;5613
	ld a,(de)			;5614   ; el segundo
	ld l,a			;5615
	inc de			;5616
	jr rival_cambia		;5617
rival_de_uno:		; El mismo en los dos
	res 7,a		;5619   ; fuera el bit 7
	ld b,a			;561b
	ld a,(de)			;561c   ; el unico
	inc de			;561d
	ld h,a			;561e
	ld l,a			;561f
rival_cambia:		; Mira las cuatro cifras de la pareja
	push bc			;5620
	ld a,h			;5621   ; el primer byte
	and 0f0h		;5622   ; su cifra alta
	ld b,a			;5624
	cp 0f0h		;5625   ; F: blanco
	jr nz,rival_cifra_2		;5627   ; esta se queda como esta
	ex af,af'			;5629
	ld b,a			;562a   ; el color que toca
	ex af,af'			;562b
	ld a,b			;562c
	and 0f0h		;562d
	ld b,a			;562f
rival_cifra_2:		; La baja del primer byte
	ld a,h			;5630
	and 00fh		;5631   ; su cifra baja
	ld c,a			;5633
	cp 00fh		;5634
	jr nz,rival_cifra_3		;5636   ; esta tambien
	ex af,af'			;5638
	ld c,a			;5639   ; el color que toca
	ex af,af'			;563a
	ld a,c			;563b
	and 00fh		;563c
	ld c,a			;563e
rival_cifra_3:		; La alta del segundo
	ld a,b			;563f
	or c			;5640   ; las dos juntas
	ld h,a			;5641
	ld a,l			;5642   ; el segundo byte
	and 0f0h		;5643   ; su cifra alta
	ld b,a			;5645
	cp 0f0h		;5646
	jr nz,rival_cifra_4		;5648
	ex af,af'			;564a
	ld b,a			;564b   ; el color que toca
	ex af,af'			;564c
	ld a,b			;564d
	and 0f0h		;564e
	ld b,a			;5650
rival_cifra_4:		; La baja del segundo
	ld a,l			;5651
	and 00fh		;5652   ; su cifra baja
	ld c,a			;5654
	cp 00fh		;5655
	jr nz,rival_junta		;5657
	ex af,af'			;5659
	ld c,a			;565a   ; el color que toca
	ex af,af'			;565b
	ld a,c			;565c
	and 00fh		;565d
	ld c,a			;565f
rival_junta:		; La pareja ya cambiada
	ld a,b			;5660
	or c			;5661   ; las dos juntas
	ld l,a			;5662
	pop bc			;5663
rival_repite:		; A la VRAM
	out (c),h		;5664   ; el primero
	ex (sp),hl			;5666
	ex (sp),hl			;5667
	out (c),l		;5668   ; el segundo
	ex (sp),hl			;566a
	ex (sp),hl			;566b
	djnz rival_repite		;566c
	jr rival_tanda		;566e
copia_rep_a_oscuras:		; Lo mismo, y la E (gris, el suelo) pasa a 1 (negro)
	call direccion_vram		;5670
	call puerto_en_c		;5673
	ld l,011h		;5676   ; negro
	ex af,af'			;5678
	ld a,l			;5679
	ex af,af'			;567a
oscuras_tanda:		; Como 0x55BE
	ld a,(de)			;567b   ; cuantas veces
	inc de			;567c
	or a			;567d   ; cero: se acabo
	ret z			;567e
	bit 7,a		;567f   ; bit 7: un valor para los dos
	jr nz,oscuras_de_uno		;5681
	ld b,a			;5683   ; las veces
	ld a,(de)			;5684   ; el primero
	inc de			;5685
	ld h,a			;5686
	ld a,(de)			;5687   ; el segundo
	ld l,a			;5688
	inc de			;5689
	jr oscuras_cambia		;568a
oscuras_de_uno:		; El mismo en los dos
	res 7,a		;568c   ; fuera el bit 7
	ld b,a			;568e
	ld a,(de)			;568f   ; el unico
	inc de			;5690
	ld h,a			;5691
	ld l,a			;5692
oscuras_cambia:		; Las cuatro cifras
	push bc			;5693
	ld a,h			;5694   ; el primer byte
	and 0f0h		;5695   ; su cifra alta
	ld b,a			;5697
	cp 0e0h		;5698   ; E: gris
	jr nz,oscuras_cifra_2		;569a   ; esta se queda como esta
	ex af,af'			;569c
	ld b,a			;569d   ; el color que toca
	ex af,af'			;569e
	ld a,b			;569f
	and 0f0h		;56a0
	ld b,a			;56a2
oscuras_cifra_2:		; La baja del primero
	ld a,h			;56a3
	and 00fh		;56a4   ; su cifra baja
	ld c,a			;56a6
	cp 00eh		;56a7
	jr nz,oscuras_cifra_3		;56a9   ; esta tambien
	ex af,af'			;56ab
	ld c,a			;56ac   ; el color que toca
	ex af,af'			;56ad
	ld a,c			;56ae
	and 00fh		;56af
	ld c,a			;56b1
oscuras_cifra_3:		; La alta del segundo
	ld a,b			;56b2
	or c			;56b3   ; las dos juntas
	ld h,a			;56b4
	ld a,l			;56b5   ; el segundo byte
	and 0f0h		;56b6   ; su cifra alta
	ld b,a			;56b8
	cp 0e0h		;56b9
	jr nz,oscuras_cifra_4		;56bb
	ex af,af'			;56bd
	ld b,a			;56be   ; el color que toca
	ex af,af'			;56bf
	ld a,b			;56c0
	and 0f0h		;56c1
	ld b,a			;56c3
oscuras_cifra_4:		; La baja del segundo
	ld a,l			;56c4
	and 00fh		;56c5   ; su cifra baja
	ld c,a			;56c7
	cp 00eh		;56c8
	jr nz,oscuras_junta		;56ca
	ex af,af'			;56cc
	ld c,a			;56cd   ; el color que toca
	ex af,af'			;56ce
	ld a,c			;56cf
	and 00fh		;56d0
	ld c,a			;56d2
oscuras_junta:		; La pareja
	ld a,b			;56d3
	or c			;56d4   ; las dos juntas
	ld l,a			;56d5
	pop bc			;56d6
oscuras_repite:		; A la VRAM
	out (c),h		;56d7   ; el primero
	ex (sp),hl			;56d9
	ex (sp),hl			;56da
	out (c),l		;56db   ; el segundo
	ex (sp),hl			;56dd
	ex (sp),hl			;56de
	djnz oscuras_repite		;56df
	jr oscuras_tanda		;56e1
copia_rep_blanco:		; Lo mismo, y todo lo que no es blanco pasa a negro: los bocadillos a oscuras
	call direccion_vram		;56e3
	call puerto_en_c		;56e6
	ld l,011h		;56e9   ; negro
	ex af,af'			;56eb
	ld a,l			;56ec
	ex af,af'			;56ed
blanco_tanda:		; Como 0x55BE
	ld a,(de)			;56ee   ; cuantas veces
	inc de			;56ef
	or a			;56f0   ; cero: se acabo
	ret z			;56f1
	bit 7,a		;56f2   ; bit 7: un valor para los dos
	jr nz,blanco_de_uno		;56f4
	ld b,a			;56f6   ; las veces
	ld a,(de)			;56f7   ; el primero
	inc de			;56f8
	ld h,a			;56f9
	ld a,(de)			;56fa   ; el segundo
	ld l,a			;56fb
	inc de			;56fc
	jr blanco_cambia		;56fd
blanco_de_uno:		; El mismo en los dos
	res 7,a		;56ff   ; fuera el bit 7
	ld b,a			;5701
	ld a,(de)			;5702   ; el unico
	inc de			;5703
	ld h,a			;5704
	ld l,a			;5705
blanco_cambia:		; Las cuatro cifras
	push bc			;5706
	ld a,h			;5707   ; el primer byte
	and 0f0h		;5708   ; su cifra alta
	ld b,a			;570a
	cp 0f0h		;570b   ; F: se queda
	jr z,blanco_cifra_2		;570d   ; esta se queda como esta
	ex af,af'			;570f
	ld b,a			;5710   ; el color que toca
	ex af,af'			;5711
	ld a,b			;5712
	and 0f0h		;5713
	ld b,a			;5715
blanco_cifra_2:		; La baja del primero
	ld a,h			;5716
	and 00fh		;5717   ; su cifra baja
	ld c,a			;5719
	cp 00fh		;571a
	jr z,blanco_cifra_3		;571c   ; esta tambien
	ex af,af'			;571e
	ld c,a			;571f   ; el color que toca
	ex af,af'			;5720
	ld a,c			;5721
	and 00fh		;5722
	ld c,a			;5724
blanco_cifra_3:		; La alta del segundo
	ld a,b			;5725
	or c			;5726   ; las dos juntas
	ld h,a			;5727
	ld a,l			;5728   ; el segundo byte
	and 0f0h		;5729   ; su cifra alta
	ld b,a			;572b
	cp 0f0h		;572c
	jr z,blanco_cifra_4		;572e
	ex af,af'			;5730
	ld b,a			;5731   ; el color que toca
	ex af,af'			;5732
	ld a,b			;5733
	and 0f0h		;5734
	ld b,a			;5736
blanco_cifra_4:		; La baja del segundo
	ld a,l			;5737
	and 00fh		;5738   ; su cifra baja
	ld c,a			;573a
	cp 00fh		;573b
	jr z,blanco_junta		;573d
	ex af,af'			;573f
	ld c,a			;5740   ; el color que toca
	ex af,af'			;5741
	ld a,c			;5742
	and 00fh		;5743
	ld c,a			;5745
blanco_junta:		; La pareja
	ld a,b			;5746
	or c			;5747   ; las dos juntas
	ld l,a			;5748
	pop bc			;5749
blanco_repite:		; A la VRAM
	out (c),h		;574a   ; el primero
	ex (sp),hl			;574c
	ex (sp),hl			;574d
	out (c),l		;574e   ; el segundo
	ex (sp),hl			;5750
	ex (sp),hl			;5751
	djnz blanco_repite		;5752
	jr blanco_tanda		;5754
bloque:		; B filas de C caracteres, de DE a la pantalla HL
	push bc			;5756
	ld b,000h		;5757
	call copia		;5759
	ex de,hl			;575c
	add hl,bc			;575d   ; lo que sigue
	ex de,hl			;575e
	ld bc,00020h		;575f   ; la fila de debajo
	add hl,bc			;5762   ; 32 mas
	pop bc			;5763
	djnz bloque		;5764
	ret			;5766
llena:		; BC veces A en la VRAM HL
	push de			;5767
	ld d,b			;5768   ; la cuenta, a DE
	ld e,c			;5769
	ld b,a			;576a   ; el valor
	call direccion_vram		;576b
	call puerto_en_c		;576e
llena_byte:		; Uno
	out (c),b		;5771
	dec de			;5773   ; uno menos
	ld a,e			;5774
	or d			;5775
	jp nz,llena_byte		;5776
	pop de			;5779
	ret			;577a
llena_filas:		; B filas de C caracteres con A
	ld de,00020h		;577b   ; una fila de pantalla
llena_fila:		; Una
	push af			;577e
	push bc			;577f
	ld b,000h		;5780
	call llena		;5782
	pop bc			;5785
	pop af			;5786
	dec b			;5787   ; una menos
	ret z			;5788
	add hl,de			;5789   ; la de debajo
	jr llena_fila		;578a
copia_vuelto:		; B caracteres mirando al otro lado
	call direccion_vram		;578c
copia_vuelto_seguido:		; Donde estuviera la VRAM: HL se ha quedado sin poner (0x4728, 0x4748)
	call puerto_en_c		;578f
vuelto_caracter:		; Ocho lineas
	push bc			;5792
	ld b,008h		;5793   ; ocho lineas
vuelto_linea:		; Los bits, al reves
	ld a,(de)			;5795   ; la linea
	inc de			;5796
	ld hl,00800h		;5797   ; dibujos, tercio 2, caracter 00
vuelto_bit:		; Uno
	rrca			;579a   ; un bit sale por la derecha
	rl l		;579b   ; y entra por la izquierda
	dec h			;579d   ; ocho veces
	jr nz,vuelto_bit		;579e
	out (c),l		;57a0   ; ya vuelta
	djnz vuelto_linea		;57a2
	pop bc			;57a4
	djnz vuelto_caracter		;57a5
	ret			;57a7
sprite_segun:		; El primer byte dice si va vuelto; despues, la direccion
	ld a,(de)			;57a8
	inc de			;57a9
	or a			;57aa   ; cero: tal cual
	jr nz,sprite_vuelto		;57ab   ; vuelto
	ex de,hl			;57ad
	ld b,(hl)			;57ae   ; la direccion
	inc hl			;57af
	ld h,(hl)			;57b0
	ex de,hl			;57b1
	ld e,b			;57b2
copia_sprites:		; C sprites de 32 bytes
	ld a,c			;57b3
	ld c,020h		;57b4   ; uno
	cp 001h		;57b6
	jr z,L_57BC		;57b8
	ld c,040h		;57ba   ; dos
L_57BC:
	ld b,000h		;57bc
	jp copia		;57be
sprite_vuelto:		; Lee la direccion
	ex de,hl			;57c1
	ld b,(hl)			;57c2   ; la direccion
	inc hl			;57c3
	ld h,(hl)			;57c4
	ld l,b			;57c5
	ex de,hl			;57c6
vuelve_sprites:		; C sprites de DE, mirando al otro lado: cambia las mitades y da la vuelta a los bits
	push hl			;57c7
	push bc			;57c8
	ld hl,0e270h		;57c9   ; la mitad izquierda, a la derecha
	call vuelve_mitad		;57cc
	ld hl,0e260h		;57cf   ; donde se da la vuelta a los sprites
	call vuelve_mitad		;57d2
	pop bc			;57d5
	ld a,c			;57d6   ; cuantos
	cp 001h		;57d7   ; solo uno
	jr z,a_la_vram		;57d9
	push bc			;57db
	ld hl,0e290h		;57dc   ; el segundo
	call vuelve_mitad		;57df
	ld hl,0e280h		;57e2   ; el segundo sprite
	call vuelve_mitad		;57e5
	pop bc			;57e8
a_la_vram:		; Desde 0xE260
	pop hl			;57e9
	ld de,0e260h		;57ea   ; donde se da la vuelta a los sprites
	jp copia_sprites		;57ed
vuelve_mitad:		; Dieciseis lineas
	ld b,010h		;57f0   ; dieciseis lineas
vuelve_linea:		; Una
	ld a,(de)			;57f2   ; la linea
	inc de			;57f3
	exx			;57f4   ; el otro juego de registros
	ld h,008h		;57f5   ; ocho bits
	ld l,000h		;57f7
vuelve_bit:		; Un bit
	rrca			;57f9   ; un bit sale por la derecha
	rl l		;57fa   ; y entra por la izquierda
	dec h			;57fc
	jr nz,vuelve_bit		;57fd
	ld a,l			;57ff
	exx			;5800   ; el otro juego de registros
	ld (hl),a			;5801   ; ya vuelta
	inc hl			;5802
	djnz vuelve_linea		;5803
	ret			;5805
borra_pantalla:		; Sprites fuera y todo en blanco
	ld hl,03b00h		;5806   ; sprite 0
	ld bc,00100h		;5809   ; 256 bytes de atributos
	ld a,0f0h		;580c   ; fuera de la pantalla
	call llena		;580e
	ld hl,03800h		;5811   ; fila 0, columna 0
	ld bc,00300h		;5814   ; 768 bytes
	ld a,02fh		;5817   ; el caracter 2F, en blanco
	call llena		;5819
	ret			;581c
apaga_pantalla:		; Bit 6 del registro 1 a cero
	push bc			;581d
	call vdp_listo		;581e
	ld a,0a2h		;5821   ; bits 7, 5 y 1: apagada, con interrupcion
	out (c),a		;5823   ; a la VRAM
	ld (0e031h),a		;5825   ; el registro 1 del VDP
	ld a,081h		;5828   ; el registro 1
	out (c),a		;582a   ; al registro 1
	pop bc			;582c
	ld a,0ffh		;582d   ; la interrupcion no la enciende
	ld (0e048h),a		;582f   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ret			;5832
enciende_pantalla:		; Cuando 0xE048 llega a cero
	ld a,(0e048h)		;5833   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	or a			;5836
	ret nz			;5837   ; aun no
	push bc			;5838
	call vdp_listo		;5839
	ld a,0e2h		;583c   ; lo mismo y el bit 6
	out (c),a		;583e   ; a la VRAM
	ld (0e031h),a		;5840   ; el registro 1 del VDP
	ld a,081h		;5843   ; el registro 1
	out (c),a		;5845   ; al registro 1
	pop bc			;5847
	ld a,001h		;5848   ; ya esta
	ld (0e048h),a		;584a   ; 1, la pantalla ya esta encendida; FF, que no se encienda
	ret			;584d
puerto_vdp:		; El puerto de escritura del VDP, de la BIOS
	ld a,(00006h)		;584e   ; la BIOS dice cual es
	ld (0e001h),a		;5851   ; el puerto del VDP
	ret			;5854
pinta_textos:		; Lista de textos: cuantos, y de cada uno donde, cuantas letras y las letras
	ld b,(hl)			;5855   ; cuantos textos
	inc hl			;5856
un_texto:		; Uno
	push bc			;5857
	ld e,(hl)			;5858   ; donde, el byte bajo
	inc hl			;5859
	ld d,(hl)			;585a
	inc hl			;585b
	ld b,001h		;585c   ; una fila
	ld c,(hl)			;585e   ; cuantas letras
	inc hl			;585f
	ex de,hl			;5860
	call bloque		;5861
	ex de,hl			;5864
	pop bc			;5865
	djnz un_texto		;5866
	ret			;5868

; ----------------------------------------------------------------------
; =====  Teclado y mandos  =====
; ----------------------------------------------------------------------
lee_mandos:		; A 0xE020 lo del jugador 1 y a 0xE021 lo del 2
	ld a,(0e001h)		;5869   ; el puerto del VDP
	inc a			;586c   ; sin puerto no hay nada
	ret z			;586d
	call lee_teclas		;586e
	ld a,(0e000h)		;5871   ; el modo
	ld d,a			;5874
	and 011h		;5875   ; bits 4 y 0: en el titulo, y sin partida
	cp 010h		;5877
	jr z,guarda_2		;5879   ; en el titulo
	or a			;587b
	jr z,guarda_2		;587c   ; en ninguna parte
	bit 5,d		;587e   ; el combate no ha empezado: no se tocan
	ret z			;5880
	bit 2,d		;5881   ; un jugador: el 2 lo escribe el ordenador
	jr nz,guarda_1		;5883
guarda_2:		; Los del jugador 2
	ld a,c			;5885
	ld (0e021h),a		;5886   ; las del jugador 2, o lo que decide el ordenador
guarda_1:		; Los del jugador 1
	ld a,b			;5889
	ld (0e020h),a		;588a   ; las teclas del jugador 1
	ret			;588d
lee_teclas:		; B, jugador 1; C, jugador 2. Bits 0 a 3, arriba, abajo, izquierda y derecha; 4, cubrirse; 5, atacar; 7, STOP
	ld de,00000h		;588e   ; nada apretado
	ld a,008h		;5891   ; la fila 8 del teclado
	call 00141h		;5893   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	di			;5896
	bit 7,a		;5897   ; flecha derecha
	jr nz,tecla_abajo		;5899
	set 3,d		;589b   ; bit 3: derecha
tecla_abajo:		; Flecha abajo
	bit 6,a		;589d
	jr nz,tecla_arriba		;589f
	set 1,d		;58a1   ; bit 1: abajo
tecla_arriba:		; Flecha arriba
	bit 5,a		;58a3
	jr nz,tecla_izquierda		;58a5
	set 0,d		;58a7   ; bit 0: arriba
tecla_izquierda:		; Flecha izquierda
	bit 4,a		;58a9
	jr nz,tecla_espacio		;58ab
	set 2,d		;58ad   ; bit 2: izquierda
tecla_espacio:		; Espacio: atacar
	bit 0,a		;58af
	jr nz,fila_7		;58b1
	set 5,d		;58b3   ; bit 5: atacar
fila_7:		; La fila 7
	ld a,007h		;58b5   ; la fila 7
	call 00141h		;58b7   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	di			;58ba
	bit 4,a		;58bb   ; STOP
	jr nz,tecla_tab		;58bd
	set 7,d		;58bf   ; bit 7: STOP
tecla_tab:		; TAB: atacar el jugador 2
	bit 3,a		;58c1
	jr nz,fila_6		;58c3
	set 5,e		;58c5   ; bit 5: atacar
fila_6:		; La fila 6
	ld a,006h		;58c7   ; la fila 6
	call 00141h		;58c9   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	di			;58cc
	bit 2,a		;58cd   ; GRAPH: cubrirse
	jr nz,tecla_ctrl		;58cf
	set 4,d		;58d1   ; bit 4: cubrirse
tecla_ctrl:		; CTRL: cubrirse el jugador 2
	bit 1,a		;58d3
	jr nz,fila_5		;58d5
	set 4,e		;58d7   ; bit 4: cubrirse
fila_5:		; La fila 5
	ld a,005h		;58d9   ; la fila 5
	call 00141h		;58db   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	di			;58de
	bit 5,a		;58df   ; X: abajo
	jr nz,tecla_s		;58e1
	set 1,e		;58e3   ; bit 1: abajo
tecla_s:		; S: izquierda
	bit 0,a		;58e5
	jr nz,fila_3		;58e7
	set 2,e		;58e9   ; bit 2: izquierda
fila_3:		; La fila 3
	ld a,003h		;58eb   ; la fila 3
	call 00141h		;58ed   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	di			;58f0
	bit 3,a		;58f1   ; F: derecha
	jr nz,tecla_e		;58f3
	set 3,e		;58f5   ; bit 3: derecha
tecla_e:		; E: arriba
	bit 2,a		;58f7
	jr nz,mando_1		;58f9
	set 0,e		;58fb   ; bit 0: arriba
mando_1:		; El mando del puerto 1, por el PSG
	ld c,e			;58fd
	ld e,08fh		;58fe   ; registro 15: puerto 1
	ld a,00fh		;5900
	call 00093h		;5902   ; BIOS WRTPSG - Writes data to PSG-register
	di			;5905
	ld a,00eh		;5906   ; registro 14: lo que hay apretado, a cero
	call 00096h		;5908   ; BIOS RDPSG - Reads value from PSG-register
	or 0c0h		;590b   ; solo seis bits
	cpl			;590d   ; al reves
	or d			;590e   ; junto con las teclas
	ld b,a			;590f
	ld d,a			;5910
	ld e,0cfh		;5911   ; y el puerto 2
	ld a,00fh		;5913
	call 00093h		;5915   ; BIOS WRTPSG - Writes data to PSG-register
	di			;5918
	ld a,00eh		;5919   ; el registro 14
	call 00096h		;591b   ; BIOS RDPSG - Reads value from PSG-register
	or 0c0h		;591e
	cpl			;5920
	or c			;5921   ; junto con las teclas
	ld c,a			;5922
	ld e,a			;5923
	ld a,(0e000h)		;5924   ; el modo
	bit 0,a		;5927   ; hay partida?
	ret nz			;5929   ; en partida, nada mas
	xor a			;592a   ; la fila 0
	call 00141h		;592b   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	di			;592e
	bit 2,a		;592f   ; tecla 2: como los dos botones del jugador 2
	jr nz,tecla_1		;5931
	set 4,e		;5933   ; los dos botones
	set 5,e		;5935
tecla_1:		; Tecla 1: como los dos botones del 1
	bit 1,a		;5937
	jr nz,teclas_listas		;5939
	set 4,d		;593b   ; los dos botones
	set 5,d		;593d
teclas_listas:		; Lo que ha salido
	ld b,d			;593f
	ld c,e			;5940
	ret			;5941

; ----------------------------------------------------------------------
; =====  Puntos  =====
; ----------------------------------------------------------------------
suma_puntos:		; BC (BCD, en decenas) al marcador A: 0, el de la derecha; 1, el de la izquierda. Y el record
	ld hl,0e000h		;5942   ; el modo
	bit 0,(hl)		;5945   ; hay partida?
	ret z			;5947   ; en las muestras no
	or a			;5948   ; cual de los dos
	jr z,suma_a		;5949
	bit 2,(hl)		;594b   ; un jugador?
	ret nz			;594d   ; el ordenador no tiene marcador
suma_a:		; A cual
	push af			;594e
	ld a,08bh		;594f   ; sonido 8B: el pitido
	ld (0e300h),a		;5951
	pop af			;5954
	ld e,a			;5955
	ld hl,0e203h		;5956   ; los puntos del de la derecha
	or a			;5959
	jr z,suma_bcd		;595a
	ld hl,0e207h		;595c   ; los puntos del de la izquierda
suma_bcd:		; Tres bytes
	ld a,c			;595f   ; lo que se suma
	add a,(hl)			;5960   ; decenas y centenas
	daa			;5961   ; en BCD
	ld (hl),a			;5962
	inc hl			;5963
	ld a,b			;5964   ; y la parte alta
	adc a,(hl)			;5965   ; millares
	daa			;5966   ; en BCD
	ld (hl),a			;5967
	inc hl			;5968
	ld a,000h		;5969   ; el byte de arriba, solo lo que se lleve
	adc a,(hl)			;596b   ; y lo que se lleva; pasado de 9.999.990 vuelve a cero
	daa			;596c   ; en BCD
	ld (hl),a			;596d
	ld a,e			;596e
	push af			;596f
	or a			;5970   ; cual de los dos
	jr z,pinta_der		;5971
	call pinta_puntos_izq		;5973
	jr mira_record		;5976
pinta_der:		; El de la derecha
	call pinta_puntos_der		;5978
mira_record:		; Se compara de arriba abajo
	pop af			;597b
	ld hl,0e205h		;597c   ; el byte alto de sus puntos
	or a			;597f   ; cual de los dos
	jr z,L_5985		;5980
	ld hl,0e209h		;5982   ; el byte alto
L_5985:
	ld de,0e005h		;5985   ; el byte alto del record
	ld a,(de)			;5988   ; el del record
	cp (hl)			;5989
	jr c,record_nuevo		;598a   ; mejor
	jr z,igual_arriba		;598c
	ret			;598e   ; peor
igual_arriba:		; El segundo byte
	dec hl			;598f
	dec de			;5990
	ld a,(de)			;5991
	cp (hl)			;5992   ; el segundo
	jr c,L_59A1		;5993
	jr z,igual_en_medio		;5995
	ret			;5997
igual_en_medio:		; El tercero
	dec hl			;5998
	dec de			;5999
	ld a,(de)			;599a
	cp (hl)			;599b   ; el ultimo
	jr c,copia_record		;599c
	ret			;599e
record_nuevo:		; El marcador pasa a ser el record
	dec hl			;599f
	dec de			;59a0
L_59A1:
	dec hl			;59a1
	dec de			;59a2
copia_record:		; Tres bytes
	ld bc,00003h		;59a3   ; tres bytes
	ldir		;59a6   ; y se copia
	ld a,(0e000h)		;59a8   ; el modo
	bit 2,a		;59ab   ; un jugador?
	ret z			;59ad   ; a dos jugadores no se ensena
pinta_record:		; A la izquierda, cuando juega uno
	ld de,0e003h		;59ae   ; el record, tres bytes en BCD
	ld hl,03827h		;59b1   ; fila 1, columna 7
	jp seis_cifras		;59b4
pinta_puntos_der:		; Los del jugador 1
	ld de,0e203h		;59b7   ; los puntos del de la derecha
	ld hl,0383bh		;59ba   ; fila 1, columna 27
	jp seis_cifras		;59bd
pinta_puntos_izq:		; Los del jugador 2
	ld de,0e207h		;59c0   ; los puntos del de la izquierda
	ld hl,03827h		;59c3   ; fila 1, columna 7
seis_cifras:		; Tres bytes BCD, de la ultima cifra a la primera
	ex af,af'			;59c6
	ld a,003h		;59c7   ; tres bytes
	ex af,af'			;59c9
	call hay_puntos		;59ca
	ret z			;59cd   ; cero: se queda el cero que hay
dos_cifras:		; Un byte
	ld a,(de)			;59ce
	and 00fh		;59cf   ; la cifra baja
	ld bc,00001h		;59d1   ; 1 byte
	call llena		;59d4
	dec hl			;59d7
	ld a,(de)			;59d8
	rrca			;59d9   ; la cifra alta, abajo
	rrca			;59da
	rrca			;59db
	rrca			;59dc
	and 00fh		;59dd
	ld bc,00001h		;59df   ; 1 byte
	call llena		;59e2
	inc de			;59e5   ; el byte siguiente
	dec hl			;59e6
	ex af,af'			;59e7
	dec a			;59e8   ; uno menos
	jr z,L_59EF		;59e9
	ex af,af'			;59eb
	jp dos_cifras		;59ec
L_59EF:
	ex af,af'			;59ef
quita_ceros:		; Los de delante
	inc hl			;59f0
	dec de			;59f1
	ld a,(de)			;59f2
	and 0f0h		;59f3   ; la cifra de la izquierda
	ret nz			;59f5   ; no es cero: ya esta
	call un_blanco		;59f6
	inc hl			;59f9
	ld a,(de)			;59fa
	and 00fh		;59fb   ; la otra
	ret nz			;59fd   ; no es cero: ya esta
	call un_blanco		;59fe
	jr quita_ceros		;5a01
un_blanco:		; En su sitio
	ld bc,00001h		;5a03   ; 1 byte
	ld a,02fh		;5a06   ; el blanco
	jp llena		;5a08
hay_puntos:		; Z si los tres bytes son cero
	push de			;5a0b
	ex de,hl			;5a0c
	ld a,(hl)			;5a0d   ; los tres bytes
	inc hl			;5a0e
	or (hl)			;5a0f
	inc hl			;5a10
	or (hl)			;5a11
	ex de,hl			;5a12
	pop de			;5a13
	ret			;5a14
vdp_listo:		; C, el puerto de ordenes; lee el estado para que la proxima direccion empiece bien
	call puerto_en_c		;5a15
	inc c			;5a18   ; el puerto de ordenes es el siguiente
	in a,(c)		;5a19   ; el estado del VDP
	ret			;5a1b
puerto_en_c:		; C, el puerto de datos. FALLO: quien escribe puntos lo hace con las interrupciones abiertas; si llega una aqui, la direccion que se acababa de dar se pierde y la cifra cae en otro sitio
	ld a,(0e001h)		;5a1c   ; el puerto del VDP
	ld c,a			;5a1f
	ret			;5a20

; ----------------------------------------------------------------------
; =====  Entrar, irse y borrar a los luchadores  =====
; ----------------------------------------------------------------------
entran_andando:		; Los dos a la vez, hasta las columnas 21 y 8
	ld (ix+00ah),001h		;5a21   ; postura 1: andar hacia dentro
	ld (ix+04ah),001h		;5a25   ; la postura, a la izquierda
	ld (ix+002h),000h		;5a29   ; 0: no ha llegado
	ld (ix+042h),000h		;5a2d   ; FF, ha llegado a su sitio, a la izquierda
	ei			;5a31
	halt			;5a32   ; hasta el cuadro siguiente
	di			;5a33
entra_un_paso:		; Un paso cada ocho cuadros
	ld a,(0e013h)		;5a34   ; la cuenta general de cuadros
	and 007h		;5a37   ; uno de cada ocho cuadros
	jr nz,espera_entrar		;5a39
	call borra_a_los_dos		;5a3b
	ld a,(ix+000h)		;5a3e   ; ha llegado el de la derecha?
	cp 015h		;5a41   ; la columna 21
	jr z,llega_der		;5a43
	ld hl,0e101h		;5a45   ; su paso
	call paso_atras_en_columna		;5a48
	jr pinta_entra_der		;5a4b
llega_der:		; Ya esta
	ld (ix+002h),0ffh		;5a4d   ; FF, ha llegado a su sitio, a la derecha
pinta_entra_der:		; Y el otro
	call pinta_figura_der		;5a51
	ld a,(ix+040h)		;5a54   ; la columna, a la izquierda
	cp 008h		;5a57   ; la columna 8
	jr z,llega_izq		;5a59
	ld hl,0e141h		;5a5b   ; su paso
	call paso_a_la_derecha		;5a5e
	jr pinta_entra_izq		;5a61
llega_izq:		; Ya esta
	ld (ix+042h),0ffh		;5a63   ; FF, ha llegado a su sitio, a la izquierda
pinta_entra_izq:		; A la pantalla
	call pinta_izq		;5a67
espera_entrar:		; Hasta que lleguen los dos
	ei			;5a6a
	halt			;5a6b   ; hasta el cuadro siguiente
	di			;5a6c
	ld a,(ix+002h)		;5a6d   ; FF, ha llegado a su sitio, a la derecha
	cp 0ffh		;5a70   ; el de la derecha, en su sitio?
	jp nz,entra_un_paso		;5a72
	cp (ix+042h)		;5a75   ; FF, ha llegado a su sitio, a la izquierda
	jr nz,entra_un_paso		;5a78   ; y el otro?
	ld a,(0e013h)		;5a7a   ; la cuenta general de cuadros
	and 007h		;5a7d   ; uno de cada ocho cuadros
	jr nz,espera_entrar		;5a7f
	call borra_a_los_dos		;5a81
	xor a			;5a84
	ld (ix+001h),a		;5a85   ; el paso: el bit 0 es medio paso, a la derecha
	ld (ix+041h),a		;5a88   ; el paso: el bit 0 es medio paso, a la izquierda
pinta_a_los_dos:		; Derecha e izquierda
	call pinta_figura_der		;5a8b
	jp pinta_izq		;5a8e
borra_a_los_dos:		; Derecha e izquierda
	call borra_der		;5a91
	jp borra_izq		;5a94
borra_izq:		; Suelo donde estaba el de la izquierda
	ld a,(ix+040h)		;5a97   ; la columna, a la izquierda
	bit 0,(ix+041h)		;5a9a   ; en medio paso ocupa una columna mas
	ld c,004h		;5a9e   ; cuatro columnas
	jr nz,recorta_izq		;5aa0
	dec c			;5aa2   ; tres
recorta_izq:		; Lo que esta fuera de la pantalla no se borra
	bit 7,a		;5aa3   ; una columna negativa?
	jr z,borra_izq_visible		;5aa5
	dec c			;5aa7   ; una menos
	inc a			;5aa8
	jr recorta_izq		;5aa9
borra_izq_visible:		; Columnas a la vista
	bit 7,c		;5aab   ; nada a la vista
	ret nz			;5aad
	ld b,a			;5aae
	ld a,c			;5aaf
	or a			;5ab0
	ret z			;5ab1
	bit 7,b		;5ab2
	ret nz			;5ab4
	ld e,b			;5ab5
	ld d,000h		;5ab6
	ld hl,03800h		;5ab8   ; fila 0, columna 0
	add hl,de			;5abb   ; la columna
	ld de,00120h		;5abc   ; dibujos, tercio 1, caracter 24
	add hl,de			;5abf   ; nueve filas mas abajo
	ld b,006h		;5ac0   ; seis filas de alto
	ld a,0eah		;5ac2   ; el suelo
	call llena_filas		;5ac4
	ld a,(ix+040h)		;5ac7   ; la columna, a la izquierda
	bit 7,a		;5aca
	jp nz,esquina_izq		;5acc   ; si tapaba la raya de la izquierda, se repone
	cp 002h		;5acf   ; la raya blanca
	ret nc			;5ad1
	jp esquina_izq		;5ad2
borra_der:		; Lo mismo con el de la derecha
	ld a,(ix+000h)		;5ad5   ; la columna, a la derecha
	cp 020h		;5ad8   ; esta fuera del todo
	ret nc			;5ada
	ld b,a			;5adb
	bit 0,(ix+001h)		;5adc   ; el paso: el bit 0 es medio paso, a la derecha
	ld c,004h		;5ae0   ; cuatro columnas
	jr nz,recorta_der		;5ae2
	dec c			;5ae4   ; tres
recorta_der:		; Por la derecha
	add a,c			;5ae5
	cp 021h		;5ae6   ; cabe?
	jr c,borra_der_visible		;5ae8
	dec c			;5aea   ; una menos
	ld a,b			;5aeb
	jr recorta_der		;5aec
borra_der_visible:		; Columnas a la vista
	bit 7,c		;5aee   ; nada a la vista
	ret nz			;5af0
	ld a,c			;5af1
	or a			;5af2
	ret z			;5af3
	ld e,b			;5af4
	ld d,000h		;5af5
	ld hl,03800h		;5af7   ; fila 0, columna 0
	add hl,de			;5afa   ; la columna
	ld de,00120h		;5afb   ; dibujos, tercio 1, caracter 24
	add hl,de			;5afe   ; nueve filas mas abajo
	ld b,006h		;5aff   ; 6 filas
	ld a,0eah		;5b01   ; el suelo
	call llena_filas		;5b03
	ld a,(ix+000h)		;5b06   ; la columna, a la derecha
	cp 01ah		;5b09   ; la raya blanca
	ret c			;5b0b
	jp esquina_der		;5b0c   ; repone la raya de la derecha
fuera:		; No se ve nada
	pop hl			;5b0f
	ret			;5b10
figura_entera:		; Seis filas
	ld b,006h		;5b11   ; seis filas
	jp bloque		;5b13

; ----------------------------------------------------------------------
; =====  Pintar a los luchadores  =====
; ----------------------------------------------------------------------
pinta_izq:		; La espada en dos sprites y el cuerpo en caracteres
	ld a,(ix+047h)		;5b16   ; la parada: por que cuadro va, a la izquierda
	or a			;5b19   ; se esta cubriendo?
	push af			;5b1a
	call nz,espada_guardia_izq		;5b1b   ; cubriendose, la espada es otra
	pop af			;5b1e
	jr nz,cuerpo_izq		;5b1f
	call espada_izq		;5b21
cuerpo_izq:		; Que dibujo: dos por postura
	ld a,(0e052h)		;5b24   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;5b27   ; a oscuras, solo la silueta
	jr z,cuerpo_izq_a_oscuras		;5b29
	ld a,(ix+04ah)		;5b2b   ; la postura, a la izquierda
	dec a			;5b2e
	add a,a			;5b2f   ; dos dibujos por postura
	ld b,a			;5b30
	ld a,(ix+041h)		;5b31   ; el paso: el bit 0 es medio paso, a la izquierda
	and 001h		;5b34   ; el paso
	add a,b			;5b36
	ld hl,06722h		;5b37   ; datos: tabla figuras izq
	jr elige_dibujo_izq		;5b3a
cuerpo_izq_a_oscuras:		; Las posturas de la silueta
	ld a,(ix+04ah)		;5b3c   ; la postura, a la izquierda
	dec a			;5b3f
	add a,a			;5b40   ; dos dibujos por postura
	ld b,a			;5b41
	ld a,(ix+041h)		;5b42   ; el paso: el bit 0 es medio paso, a la izquierda
	and 001h		;5b45   ; el paso
	add a,b			;5b47
	ld hl,06752h		;5b48   ; datos: tabla figuras a oscuras
elige_dibujo_izq:		; El de esta postura y este paso
	call palabra_de_tabla		;5b4b
figura_izq:		; HL: ancho y direccion de los nombres
	push hl			;5b4e
	ld a,(ix+040h)		;5b4f   ; la columna, a la izquierda
	ld c,004h		;5b52   ; cuatro columnas
recorta_figura_izq:		; Las columnas que no han entrado
	bit 7,a		;5b54   ; una columna negativa?
	jr z,figura_izq_visible		;5b56
	inc a			;5b58
	dec c			;5b59   ; una menos
	jr recorta_figura_izq		;5b5a
figura_izq_visible:		; Donde va
	ld b,a			;5b5c
	ld a,c			;5b5d
	bit 7,a		;5b5e   ; nada a la vista
	jp nz,fuera		;5b60
	or a			;5b63
	jp z,fuera		;5b64
	ld e,b			;5b67
	ld d,000h		;5b68
	ld hl,03800h		;5b6a   ; fila 0, columna 0
	add hl,de			;5b6d   ; la columna
	ld de,00120h		;5b6e   ; dibujos, tercio 1, caracter 24
	add hl,de			;5b71   ; nueve filas mas abajo
	pop de			;5b72
	ld a,(de)			;5b73   ; el ancho
	ld b,004h		;5b74
	cp b			;5b76   ; cuatro?
	jr z,ancho_izq		;5b77
	dec b			;5b79
	dec c			;5b7a   ; no: una menos
	ret z			;5b7b
ancho_izq:		; Las que faltan por la izquierda
	push bc			;5b7c   ; tres o cuatro columnas
	inc de			;5b7d
	ld a,(de)			;5b7e   ; donde estan los nombres
	ld b,a			;5b7f
	inc de			;5b80
	ld a,(de)			;5b81
	ld d,a			;5b82
	ld e,b			;5b83
	pop bc			;5b84
	ld a,b			;5b85
	sub c			;5b86   ; lo que no se ve
	jp z,figura_entera		;5b87
	ld b,006h		;5b8a   ; seis filas
fila_izq:		; Una fila
	push bc			;5b8c
	ld b,000h		;5b8d
	push bc			;5b8f
	ex de,hl			;5b90
	ld c,a			;5b91
	add hl,bc			;5b92   ; se salta lo que no se ve
	ex de,hl			;5b93
	pop bc			;5b94
	push af			;5b95
	call copia		;5b96
	ex de,hl			;5b99
	add hl,bc			;5b9a   ; y la fila
	ex de,hl			;5b9b
	ld bc,00020h		;5b9c
	add hl,bc			;5b9f   ; la de debajo
	pop af			;5ba0
	pop bc			;5ba1
	djnz fila_izq		;5ba2
	ret			;5ba4
pinta_figura_der:		; Lo mismo con el de la derecha
	ld a,(ix+007h)		;5ba5   ; la parada: por que cuadro va, a la derecha
	or a			;5ba8   ; se esta cubriendo?
	push af			;5ba9
	call nz,espada_guardia_der		;5baa
	pop af			;5bad
	jr nz,cuerpo_der		;5bae
	call espada_der		;5bb0
cuerpo_der:		; Que dibujo
	ld a,(ix+00ah)		;5bb3   ; la postura, a la derecha
	dec a			;5bb6
	add a,a			;5bb7   ; dos dibujos por postura
	ld b,a			;5bb8
	ld a,(ix+001h)		;5bb9   ; el paso: el bit 0 es medio paso, a la derecha
	and 001h		;5bbc   ; el paso
	add a,b			;5bbe
	ld hl,06772h		;5bbf   ; datos: tabla figuras der
	call palabra_de_tabla		;5bc2
figura_der:		; HL: ancho y direccion de los nombres
	push hl			;5bc5
	ld a,(ix+000h)		;5bc6   ; la columna, a la derecha
	cp 020h		;5bc9   ; la columna 32
	jp nc,fuera		;5bcb   ; esta fuera
	ld b,a			;5bce
	ld c,004h		;5bcf   ; cuatro columnas
recorta_figura_der:		; Cuenta como si todos fueran de cuatro columnas
	add a,c			;5bd1
	cp 021h		;5bd2   ; cabe?
	jr c,figura_der_visible		;5bd4
	dec c			;5bd6   ; una menos
	ld a,b			;5bd7
	jr recorta_figura_der		;5bd8
figura_der_visible:		; Donde va
	bit 7,c		;5bda   ; nada a la vista
	jp nz,fuera		;5bdc
	ld a,c			;5bdf
	or a			;5be0
	jp z,fuera		;5be1
	ld e,b			;5be4
	ld d,000h		;5be5
	ld hl,03800h		;5be7   ; fila 0, columna 0
	add hl,de			;5bea   ; la columna
	ld de,00120h		;5beb   ; dibujos, tercio 1, caracter 24
	add hl,de			;5bee   ; nueve filas mas abajo
	pop de			;5bef
	ld a,(de)			;5bf0   ; el ancho
	ld b,004h		;5bf1
	cp b			;5bf3   ; cuatro?
	jr z,ancho_der		;5bf4
	dec b			;5bf6   ; por eso los de tres pierden una columna de mas al salir
	dec c			;5bf7   ; no: una menos
	ret z			;5bf8
ancho_der:		; Las que sobran por la derecha
	push bc			;5bf9
	inc de			;5bfa
	ld a,(de)			;5bfb   ; donde estan los nombres
	ld b,a			;5bfc
	inc de			;5bfd
	ld a,(de)			;5bfe
	ld d,a			;5bff
	ld e,b			;5c00
	pop bc			;5c01
	ld a,b			;5c02
	sub c			;5c03   ; lo que no se ve
	jp z,figura_entera		;5c04
	ld b,006h		;5c07   ; seis filas
fila_der:		; Una fila
	push bc			;5c09
	ld b,000h		;5c0a
	push bc			;5c0c
	push af			;5c0d
	call copia		;5c0e
	pop af			;5c11
	ex de,hl			;5c12
	ld c,a			;5c13
	add hl,bc			;5c14   ; la fila
	pop bc			;5c15
	add hl,bc			;5c16   ; y lo que no se ve
	ex de,hl			;5c17
	ld bc,00020h		;5c18
	add hl,bc			;5c1b   ; la de debajo
	pop bc			;5c1c
	djnz fila_der		;5c1d
	ret			;5c1f

; ----------------------------------------------------------------------
; =====  Andar solos, atacar y cubrirse  =====
; ----------------------------------------------------------------------
mueve_luchadores:		; Primero el de la izquierda y luego el de la derecha
	call mueve_izq		;5c20
	ld a,(ix+005h)		;5c23   ; el golpe: por que cuadro va, a la derecha
	or a			;5c26
	ret nz			;5c27   ; ya esta atacando
	ld a,(0e020h)		;5c28   ; las teclas del jugador 1
	and 030h		;5c2b   ; sus dos botones
	jp nz,boton_der		;5c2d   ; un boton: atacar o cubrirse
anda_der:		; Nadie los lleva: andan solos, un paso cada ocho cuadros
	ld a,(ix+045h)		;5c30   ; el golpe: por que cuadro va, a la izquierda
	cp 01dh		;5c33   ; el otro da en el cuadro siguiente: quieto
	jp z,junta_pies_der		;5c35
	ld a,(0e013h)		;5c38   ; la cuenta general de cuadros
	and 007h		;5c3b   ; uno de cada ocho cuadros
	ret nz			;5c3d
	ld a,(ix+007h)		;5c3e   ; la parada: por que cuadro va, a la derecha
	or a			;5c41   ; se esta cubriendo?
	ret nz			;5c42   ; cubriendose no se anda
	call borra_der		;5c43
	ld b,(ix+040h)		;5c46   ; la columna, a la izquierda
	ld a,(ix+000h)		;5c49   ; la columna, a la derecha
	cp 009h		;5c4c   ; cerca del borde izquierdo
	jr c,retrocede_der		;5c4e
	cp 01ah		;5c50   ; cerca del derecho
	jr nc,avanza_der		;5c52
	sub b			;5c54   ; la distancia
	cp 00ah		;5c55   ; diez columnas o mas: se acerca
	jr c,duda_der		;5c57
avanza_der:		; Hacia la izquierda
	ld hl,0e101h		;5c59   ; su paso
	call paso_atras_en_columna		;5c5c
	jp pinta_figura_der		;5c5f
duda_der:		; A media distancia, al azar
	cp 006h		;5c62   ; menos de seis: se aparta
	jr c,retrocede_der		;5c64   ; menos de seis
	call azar		;5c66
	ld b,a			;5c69
	and 007h		;5c6a   ; cuantas vueltas
	ld c,a			;5c6c
	ld a,b			;5c6d
	inc c			;5c6e
	ld b,c			;5c6f
sortea_der:		; Un bit cualquiera del numero
	rlca			;5c70
	djnz sortea_der		;5c71
	jr c,avanza_der		;5c73   ; uno: se acerca
retrocede_der:		; Hacia la derecha
	ld hl,0e101h		;5c75   ; su paso
	call paso_a_la_derecha		;5c78
	jp pinta_figura_der		;5c7b
junta_pies_der:		; El dibujo entero, para el momento del golpe
	call borra_der		;5c7e
	res 0,(ix+001h)		;5c81   ; el paso: el bit 0 es medio paso, a la derecha
	jp pinta_figura_der		;5c85
junta_pies_izq:		; Lo mismo a la izquierda
	call borra_izq		;5c88
	res 0,(ix+041h)		;5c8b   ; el paso: el bit 0 es medio paso, a la izquierda
	jp pinta_izq		;5c8f
mueve_izq:		; El de la izquierda
	ld a,(ix+045h)		;5c92   ; el golpe: por que cuadro va, a la izquierda
	or a			;5c95   ; esta dando?
	ret nz			;5c96
	ld a,(0e021h)		;5c97   ; las del jugador 2, o lo que decide el ordenador
	and 030h		;5c9a   ; sus dos botones
	jp nz,boton_izq		;5c9c
anda_izq:		; Solo
	ld a,(ix+005h)		;5c9f   ; el golpe: por que cuadro va, a la derecha
	cp 01dh		;5ca2   ; cuadro 29
	jr z,junta_pies_izq		;5ca4
	ld a,(0e013h)		;5ca6   ; la cuenta general de cuadros
	and 007h		;5ca9   ; uno de cada ocho cuadros
	ret nz			;5cab
	ld a,(ix+047h)		;5cac   ; la parada: por que cuadro va, a la izquierda
	or a			;5caf   ; se esta cubriendo?
	ret nz			;5cb0
	call borra_izq		;5cb1
	ld hl,0e025h		;5cb4   ; la distancia entre los dos
	ld a,004h		;5cb7   ; pegados: se aparta
	cp (hl)			;5cb9   ; cuatro o menos
	jp nc,retrocede_izq		;5cba
	ld a,008h		;5cbd   ; nueve o mas: se acerca
	cp (hl)			;5cbf   ; nueve o mas
	jr c,avanza_izq		;5cc0
	ld a,(ix+040h)		;5cc2   ; a media distancia manda donde este en la sala
	cp 003h		;5cc5   ; a la izquierda del todo
	jr c,junto_al_borde		;5cc7
	cp 009h		;5cc9   ; hasta la 8
	jr c,a_la_izquierda		;5ccb
	cp 00eh		;5ccd   ; hasta la 13
	jr c,en_el_centro		;5ccf
	cp 015h		;5cd1   ; hasta la 20
	jr c,a_la_derecha		;5cd3
	jr muy_a_la_derecha		;5cd5
junto_al_borde:		; Diez pasos empujando hacia dentro
	ld hl,0e149h		;5cd7   ; cuanto lleva junto a un borde
	inc (hl)			;5cda   ; lo que lleva alli
	ld a,(hl)			;5cdb
	cp 00ah		;5cdc   ; diez veces
	jr c,avanza_izq		;5cde
harto_del_borde:		; Bit 7: ya no insiste
	set 7,(hl)		;5ce0   ; harto
	jr avanza_izq		;5ce2
a_la_izquierda:		; Entre la 3 y la 8
	ld hl,0e149h		;5ce4   ; cuanto lleva junto a un borde
	bit 7,(hl)		;5ce7   ; harto?
	jr nz,avanza_izq		;5ce9
	inc (hl)			;5ceb   ; lo que lleva alli
	ld a,(hl)			;5cec
	cp 00ah		;5ced
	jr nc,harto_del_borde		;5cef
	jr duda_izq		;5cf1
en_el_centro:		; Entre la 9 y la 13
	ld (ix+049h),000h		;5cf3   ; cuanto lleva junto a un borde, a la izquierda
duda_izq:		; Al azar
	call azar		;5cf7
	ld b,a			;5cfa
	and 007h		;5cfb   ; cuantas vueltas
	ld c,a			;5cfd
	ld a,b			;5cfe
	inc c			;5cff
	ld b,c			;5d00
sortea_izq:		; Un bit cualquiera
	rrca			;5d01
	djnz sortea_izq		;5d02
	jr c,avanza_izq		;5d04   ; uno: se acerca
	jr retrocede_izq		;5d06
a_la_derecha:		; Entre la 14 y la 20
	ld hl,0e149h		;5d08   ; cuanto lleva junto a un borde
	bit 7,(hl)		;5d0b   ; harto?
	jr nz,retrocede_izq		;5d0d
	inc (hl)			;5d0f   ; lo que lleva alli
	ld a,(hl)			;5d10
	cp 00ah		;5d11
	jr c,duda_izq		;5d13
harto_de_la_derecha:		; Ya no insiste
	set 7,(hl)		;5d15   ; harto
	jr retrocede_izq		;5d17
muy_a_la_derecha:		; Mas alla
	ld hl,0e149h		;5d19   ; cuanto lleva junto a un borde
	inc (hl)			;5d1c   ; lo que lleva alli
	ld a,(hl)			;5d1d
	cp 00ah		;5d1e
	jr c,avanza_izq		;5d20
	jr harto_de_la_derecha		;5d22
avanza_izq:		; Hacia la derecha, si no esta en la 21
	ld hl,0e140h		;5d24   ; la ficha del de la izquierda
	ld a,(hl)			;5d27
	cp 015h		;5d28   ; la columna 21
	jr nc,retrocede_izq		;5d2a
	call azar		;5d2c   ; cuanto mas nivel, mas veces se queda quieto
	and 00fh		;5d2f   ; de 0 a 15
	ld b,a			;5d31
	ld a,(0e00ah)		;5d32   ; el nivel
	rrca			;5d35
	and 003h		;5d36   ; la dureza, entre dos
	cp b			;5d38
	jp nc,pinta_izq		;5d39   ; se queda quieto
	inc hl			;5d3c
	call paso_a_la_derecha		;5d3d
	jp pinta_izq		;5d40
retrocede_izq:		; Hacia la izquierda, si no esta en la 2
	ld hl,0e140h		;5d43   ; la ficha del de la izquierda
	ld a,(hl)			;5d46
	cp 002h		;5d47   ; la columna 2
	jr c,avanza_izq		;5d49
	inc hl			;5d4b
	call paso_atras_en_columna		;5d4c
	jp pinta_izq		;5d4f
boton_der:		; Que ha apretado el jugador 1
	ld a,(ix+005h)		;5d52   ; el golpe: por que cuadro va, a la derecha
	or a			;5d55   ; ya esta dando?
	ret nz			;5d56
	ld a,(0e020h)		;5d57   ; las teclas del jugador 1
	ld b,a			;5d5a
	and 00fh		;5d5b   ; las direcciones
	jp z,anda_der		;5d5d   ; sin direccion no hay golpe
	ld a,(ix+006h)		;5d60   ; el otro esta dando: solo puede cubrirse
	or a			;5d63   ; puede atacar?
	jr z,ataca_der		;5d64
cubre_der:		; Bit 4: cubrirse
	bit 4,b		;5d66
	jp z,anda_der		;5d68
	ld a,b			;5d6b
	ld b,000h		;5d6c
que_guardia_der:		; La primera direccion apretada
	rrca			;5d6e   ; la direccion apretada
	jr c,guardia_der		;5d6f
	inc b			;5d71
	jr que_guardia_der		;5d72
guardia_der:		; 0 a 3, con el bit 6
	ld a,b			;5d74
	set 6,a		;5d75   ; bit 6: parada
	ld c,a			;5d77
	ld b,(ix+008h)		;5d78   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	xor b			;5d7b   ; ha cambiado?
	ret z			;5d7c   ; ya la tenia
	ld (ix+007h),001h		;5d7d   ; la parada: por que cuadro va, a la derecha
	ld (ix+008h),c		;5d81   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	jp espada_guardia_der		;5d84
ataca_der:		; Con los dos botones, se cubre
	bit 4,b		;5d87
	jr nz,cubre_der		;5d89
	bit 5,b		;5d8b   ; el boton de atacar
	jp z,anda_der		;5d8d
	ld (ix+007h),000h		;5d90   ; la parada: por que cuadro va, a la derecha
	ld a,b			;5d94
	ld b,000h		;5d95
que_golpe_der:		; La primera direccion apretada
	rrca			;5d97   ; la direccion apretada
	jr c,golpe_der		;5d98
	inc b			;5d9a
	jr que_golpe_der		;5d9b
golpe_der:		; 0, men; 1, do; 2, kote; 3, tsuki; con el bit 7
	ld a,b			;5d9d
	set 7,a		;5d9e   ; bit 7: golpe
	ld (ix+008h),a		;5da0   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	ld a,004h		;5da3   ; posturas 4 a 7
	add a,b			;5da5
	ld (ix+00ah),a		;5da6   ; la postura, a la derecha
	ld (ix+005h),080h		;5da9   ; empieza
	ret			;5dad
boton_izq:		; Lo mismo con el jugador 2 o el ordenador
	ld a,(ix+045h)		;5dae   ; el golpe: por que cuadro va, a la izquierda
	or a			;5db1   ; ya esta dando?
	ret nz			;5db2
	ld a,(0e021h)		;5db3   ; las del jugador 2, o lo que decide el ordenador
	ld b,a			;5db6
	and 00fh		;5db7   ; las direcciones
	jp z,anda_izq		;5db9
	ld a,(ix+046h)		;5dbc   ; bit 7: no puede empezar un golpe, a la izquierda
	or a			;5dbf   ; puede atacar?
	jr z,ataca_izq		;5dc0
cubre_izq:		; Bit 4
	bit 4,b		;5dc2
	jp z,anda_izq		;5dc4
	ld a,b			;5dc7
	ld b,000h		;5dc8
que_guardia_izq:		; La primera direccion
	rrca			;5dca   ; la direccion apretada
	jr c,guardia_izq		;5dcb
	inc b			;5dcd
	jr que_guardia_izq		;5dce
guardia_izq:		; 0 a 3, con el bit 6
	ld a,b			;5dd0
	set 6,a		;5dd1   ; bit 6: parada
	ld c,a			;5dd3
	ld b,(ix+048h)		;5dd4   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	xor b			;5dd7   ; ha cambiado?
	ret z			;5dd8
	ld (ix+047h),001h		;5dd9   ; la parada: por que cuadro va, a la izquierda
	ld (ix+048h),c		;5ddd   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	jp espada_guardia_izq		;5de0
ataca_izq:		; Con los dos botones, se cubre
	bit 4,b		;5de3
	jr nz,cubre_izq		;5de5
	bit 5,b		;5de7   ; el boton de atacar
	jp z,anda_izq		;5de9
	ld (ix+047h),000h		;5dec   ; la parada: por que cuadro va, a la izquierda
	ld a,b			;5df0
	ld b,000h		;5df1
que_golpe_izq:		; La primera direccion
	rrca			;5df3   ; la direccion apretada
	jr c,golpe_izq		;5df4
	inc b			;5df6
	jr que_golpe_izq		;5df7
golpe_izq:		; 0 a 3, con el bit 7
	ld a,b			;5df9
	set 7,a		;5dfa   ; bit 7: golpe
	ld (ix+048h),a		;5dfc   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	ld a,004h		;5dff   ; posturas 4 a 7
	add a,b			;5e01
	ld (ix+04ah),a		;5e02   ; la postura, a la izquierda
	ld (ix+045h),080h		;5e05   ; el golpe: por que cuadro va, a la izquierda
	ret			;5e09
paso_atras_en_columna:		; Medio paso a la izquierda: HL apunta al paso; la columna va delante
	dec (hl)			;5e0a   ; medio paso
	bit 0,(hl)		;5e0b
	ret nz			;5e0d
	dec hl			;5e0e
	dec (hl)			;5e0f   ; una columna a la izquierda
	ret			;5e10
paso_a_la_izquierda:		; Lo mismo, cambiando de columna en el otro medio
	dec (hl)			;5e11   ; medio paso
	bit 0,(hl)		;5e12
	ret z			;5e14
	dec hl			;5e15
	dec (hl)			;5e16   ; una columna a la izquierda
	ret			;5e17
paso_a_la_derecha:		; Medio paso a la derecha
	inc (hl)			;5e18   ; medio paso
	bit 0,(hl)		;5e19
	ret nz			;5e1b
	dec hl			;5e1c
	inc (hl)			;5e1d   ; una columna a la derecha
	ret			;5e1e

; ----------------------------------------------------------------------
; =====  Volver a su sitio e irse  =====
; ----------------------------------------------------------------------
a_sus_sitios:		; Tras "sore made", andando a las columnas 21 y 8
	ld a,(ix+00ah)		;5e1f   ; la postura, a la derecha
	cp 004h		;5e22   ; estaba dando un men?
	call z,dibujos_der		;5e24   ; el men lleva dibujos aparte: se reponen
	ld a,(ix+04ah)		;5e27   ; la postura, a la izquierda
	cp 004h		;5e2a   ; estaba dando un men?
	call z,repone_izq		;5e2c
	ld (ix+042h),000h		;5e2f   ; FF, ha llegado a su sitio, a la izquierda
	ld (ix+002h),000h		;5e33   ; FF, ha llegado a su sitio, a la derecha
	ld (ix+00ah),008h		;5e37   ; postura 8
	ld (ix+04ah),008h		;5e3b   ; la postura, a la izquierda
	ei			;5e3f
	halt			;5e40   ; hasta el cuadro siguiente
	di			;5e41
vuelve_un_paso:		; Uno cada ocho cuadros
	ld a,(0e013h)		;5e42   ; la cuenta general de cuadros
	and 007h		;5e45   ; uno de cada ocho cuadros
	jr nz,espera_volver		;5e47
	call borra_a_los_dos		;5e49
	ld a,(ix+000h)		;5e4c   ; la columna, a la derecha
	cp 015h		;5e4f   ; la columna 21
	jr z,en_su_sitio_der		;5e51
	ld hl,0e101h		;5e53   ; su paso
	jr c,vuelve_der_por_la_izquierda		;5e56
	call paso_atras_en_columna		;5e58
	jr pinta_vuelve_der		;5e5b
vuelve_der_por_la_izquierda:		; Se habia quedado corto
	call paso_a_la_derecha		;5e5d
	jr pinta_vuelve_der		;5e60
en_su_sitio_der:		; Ya esta
	ld (ix+002h),0ffh		;5e62   ; FF, ha llegado a su sitio, a la derecha
pinta_vuelve_der:		; Y el otro
	call pinta_figura_der		;5e66
	ld a,(ix+040h)		;5e69   ; la columna, a la izquierda
	cp 008h		;5e6c   ; la columna 8
	jr z,en_su_sitio_izq		;5e6e
	ld hl,0e141h		;5e70   ; su paso
	jr c,vuelve_izq_por_la_izquierda		;5e73
	call paso_atras_en_columna		;5e75
	jr pinta_vuelve_izq		;5e78
vuelve_izq_por_la_izquierda:		; Se habia quedado corto
	call paso_a_la_derecha		;5e7a
	jr pinta_vuelve_izq		;5e7d
en_su_sitio_izq:		; Ya esta
	ld (ix+042h),0ffh		;5e7f   ; FF, ha llegado a su sitio, a la izquierda
pinta_vuelve_izq:		; A la pantalla
	call pinta_izq		;5e83
espera_volver:		; Hasta que lleguen los dos
	ei			;5e86
	halt			;5e87   ; hasta el cuadro siguiente
	di			;5e88
	ld a,(ix+002h)		;5e89   ; FF, ha llegado a su sitio, a la derecha
	cp 0ffh		;5e8c   ; el de la derecha, en su sitio?
	jp nz,vuelve_un_paso		;5e8e
	cp (ix+042h)		;5e91   ; FF, ha llegado a su sitio, a la izquierda
	jr nz,vuelve_un_paso		;5e94
	ld a,(0e013h)		;5e96   ; la cuenta general de cuadros
	and 007h		;5e99   ; uno de cada ocho cuadros
	jr nz,espera_volver		;5e9b
	call borra_a_los_dos		;5e9d
	xor a			;5ea0
	ld (ix+001h),a		;5ea1   ; el paso: el bit 0 es medio paso, a la derecha
	ld (ix+041h),a		;5ea4   ; el paso: el bit 0 es medio paso, a la izquierda
	jp pinta_a_los_dos		;5ea7
se_va_el_ganador:		; El jugador ha ganado al equipo entero: se va andando
	ld a,085h		;5eaa   ; sonido 85: se va el perdedor
	ld (0e300h),a		;5eac
	ld hl,dibujos_der		;5eaf   ; al acabar, los dibujos de siempre
	push hl			;5eb2
	ld (ix+00ah),00ah		;5eb3   ; la postura, a la derecha
	ei			;5eb7
	halt			;5eb8   ; hasta el cuadro siguiente
	halt			;5eb9   ; hasta el cuadro siguiente
	di			;5eba
	call dibujos_se_va_der		;5ebb
	jr sale_der_paso		;5ebe
se_va_el_perdedor:		; Saludan y el que ha perdido se marcha; el publico salta
	call saluda		;5ec0
	ld a,(0e00dh)		;5ec3   ; quien ha ganado: 1, derecha; 2, izquierda
	dec a			;5ec6
	ld b,a			;5ec7
	xor a			;5ec8
	ld (ix+042h),a		;5ec9   ; FF, ha llegado a su sitio, a la izquierda
	ld (ix+002h),a		;5ecc   ; FF, ha llegado a su sitio, a la derecha
	or b			;5ecf   ; quien se va
	jr z,sale_izq		;5ed0   ; ha perdido el de la izquierda
	ld hl,dibujos_der		;5ed2
	push hl			;5ed5
	ld (ix+00ah),009h		;5ed6   ; postura 9
	ld (ix+04ah),001h		;5eda   ; la postura, a la izquierda
	ld a,(0e000h)		;5ede   ; el modo
	bit 2,a		;5ee1   ; si gana el ordenador, sin musica
	ld a,085h		;5ee3
	jr nz,sale_der		;5ee5
	ld (0e300h),a		;5ee7   ; la peticion de sonido
sale_der:		; Por la derecha
	ei			;5eea
	halt			;5eeb   ; hasta el cuadro siguiente
	halt			;5eec   ; hasta el cuadro siguiente
	di			;5eed
	call dibujos_se_va_der		;5eee
sale_der_paso:		; Hasta salir de la pantalla
	bit 0,(ix+001h)		;5ef1   ; el paso: el bit 0 es medio paso, a la derecha
	jr nz,sale_der_anda		;5ef5
	ld a,(ix+000h)		;5ef7   ; la columna, a la derecha
	cp 020h		;5efa   ; fuera de la pantalla
	jr z,puestos_tras_perder_der		;5efc
sale_der_anda:		; Un paso
	call borra_der		;5efe
	ld hl,0e101h		;5f01   ; su paso
	call paso_a_la_derecha		;5f04
	call pinta_figura_der		;5f07
	call publico_salta		;5f0a   ; el publico
	call un_respiro		;5f0d
	jr sale_der_paso		;5f10
sale_izq:		; Por la izquierda
	ld a,085h		;5f12   ; sonido 85: se va el perdedor
	ld (0e300h),a		;5f14
	ld hl,dibujos_izq		;5f17
	push hl			;5f1a
	ld (ix+04ah),009h		;5f1b   ; la postura, a la izquierda
	ld (ix+00ah),001h		;5f1f   ; la postura, a la derecha
	ld a,(0e052h)		;5f23   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;5f26   ; a oscuras?
	jp z,desaparece_izq		;5f28   ; a oscuras desaparece de golpe
	ei			;5f2b
	halt			;5f2c   ; hasta el cuadro siguiente
	halt			;5f2d   ; hasta el cuadro siguiente
	di			;5f2e
	call dibujos_se_va_izq		;5f2f
sale_izq_paso:		; Hasta la columna -4
	bit 0,(ix+041h)		;5f32   ; el paso: el bit 0 es medio paso, a la izquierda
	jr nz,sale_izq_anda		;5f36
	ld a,(ix+040h)		;5f38   ; la columna, a la izquierda
	cp 0fch		;5f3b   ; la columna -4
	jr z,puestos_tras_perder_izq		;5f3d
sale_izq_anda:		; Un paso
	call borra_izq		;5f3f
	ld hl,0e141h		;5f42   ; su paso
	call paso_a_la_izquierda		;5f45
	call pinta_izq		;5f48
	call publico_dos		;5f4b
	call un_respiro		;5f4e
	jr sale_izq_paso		;5f51
puestos_tras_perder_der:		; Fuera de la sala: su puesto se apaga y se enciende el que entra
	call borra_der		;5f53
	ld a,(0e000h)		;5f56   ; el modo
	bit 3,a		;5f59   ; individual?
	ret nz			;5f5b
	ld a,(0e00ch)		;5f5c   ; los que ha perdido el de la izquierda
	cp 005h		;5f5f   ; era el ultimo
	ret z			;5f61   ; era el ultimo
	ld a,0ffh		;5f62   ; que no parpadee
	ld (0e028h),a		;5f64   ; los puestos no parpadean
	ld a,(0e00bh)		;5f67   ; los que ha perdido el equipo de la derecha
	ld l,a			;5f6a
	ld h,000h		;5f6b
	ld a,01dh		;5f6d   ; magenta: ha perdido
	call color_puesto_der		;5f6f
	ld a,(0e00ch)		;5f72   ; los que ha perdido el de la izquierda
	ld l,a			;5f75
	ld h,000h		;5f76
	ld a,01fh		;5f78   ; blanco sobre negro: sigue
	jp color_puesto_izq		;5f7a
puestos_tras_perder_izq:		; Lo mismo a la izquierda
	call borra_izq		;5f7d
	ld a,(0e000h)		;5f80   ; el modo
	bit 3,a		;5f83   ; individual?
	ret nz			;5f85
	ld a,(0e00bh)		;5f86   ; los que ha perdido el equipo de la derecha
	cp 005h		;5f89   ; era el ultimo
	ret z			;5f8b
	ld a,0ffh		;5f8c
	ld (0e028h),a		;5f8e   ; los puestos no parpadean
	ld a,(0e00ch)		;5f91   ; los que ha perdido el de la izquierda
	ld l,a			;5f94
	ld h,000h		;5f95
	ld a,01dh		;5f97   ; magenta: ha perdido
	call color_puesto_izq		;5f99
	ld a,(0e00bh)		;5f9c   ; los que ha perdido el equipo de la derecha
	ld l,a			;5f9f
	ld h,000h		;5fa0
	ld a,01fh		;5fa2   ; blanco sobre negro: sigue
	jp color_puesto_der		;5fa4
color_puesto_der:		; El puesto L, de color A
	call por_64		;5fa7
	ex de,hl			;5faa
	ld hl,034c0h		;5fab   ; colores, tercio 3, caracter 98
	sbc hl,de		;5fae   ; hacia atras: el quinto es el primero
	ld bc,00040h		;5fb0   ; 64 bytes
	jp llena		;5fb3
color_puesto_izq:		; El puesto L, de color A
	call por_64		;5fb6
	ex de,hl			;5fb9
	ld hl,03380h		;5fba   ; colores, tercio 3, caracter 70
	sbc hl,de		;5fbd   ; hacia atras
	ld bc,00040h		;5fbf   ; 64 bytes
	jp llena		;5fc2
por_64:		; Los bytes de color de un puesto
	add hl,hl			;5fc5   ; por 64
	add hl,hl			;5fc6
	add hl,hl			;5fc7
	add hl,hl			;5fc8
	add hl,hl			;5fc9
	add hl,hl			;5fca
	ret			;5fcb
desaparece_izq:		; A oscuras se quita sin mas
	call borra_izq		;5fcc
	call quita_espada_izq		;5fcf
	jp puestos_tras_perder_izq		;5fd2

; ----------------------------------------------------------------------
; =====  El golpe: treinta cuadros  =====
; ----------------------------------------------------------------------
golpe_de_der:		; El de la derecha
	ld a,(ix+005h)		;5fd5   ; el golpe: por que cuadro va, a la derecha
	or a			;5fd8   ; hay golpe?
	jp z,parada_de_der		;5fd9
	and 07fh		;5fdc
	jr z,empieza_golpe_der		;5fde   ; acaba de empezar
	inc a			;5fe0   ; un cuadro mas
	ld (ix+005h),a		;5fe1   ; el golpe: por que cuadro va, a la derecha
	cp 00fh		;5fe4   ; cuadro 15: el grito
	jp z,grita_der		;5fe6
	cp 01eh		;5fe9   ; cuadro 30: el golpe
	ret nz			;5feb
	call borra_der		;5fec
	ld a,(ix+00ah)		;5fef   ; la postura, a la derecha
	cp 004h		;5ff2   ; el men lleva dibujos aparte
	call z,dibujos_der		;5ff4
	ld (ix+001h),001h		;5ff7   ; el segundo dibujo, con el pie adelantado
	ld b,(ix+000h)		;5ffb   ; la columna, a la derecha
	ld hl,0670eh		;5ffe   ; cuantas columnas avanza cada golpe
	ld a,(ix+008h)		;6001   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	and 003h		;6004   ; que golpe
	ld e,a			;6006
	ld d,000h		;6007
	add hl,de			;6009
	ld c,(hl)			;600a   ; cuantas columnas
	ld a,b			;600b
	sub c			;600c   ; hacia la izquierda
	ld b,a			;600d
	ld d,(ix+040h)		;600e   ; la columna, a la izquierda
no_atraviesa:		; Si se ha pasado de largo, tendria que retroceder; no lo hace (vease 0x601F)
	sub d			;6011   ; lo que se ha pasado, con el signo cambiado
	neg		;6012
	cp 004h		;6014   ; de una a tres columnas al otro lado
	jr c,frena		;6016
pinta_golpe_der:		; En su sitio nuevo
	ld (ix+000h),b		;6018   ; la columna, a la derecha
	jp pinta_figura_der		;601b
frena:		; Quiso ser una columna menos de avance
	dec c			;601e   ; una columna menos de avance
	jr c,pinta_golpe_der		;601f   ; FALLO: dec no toca el acarreo, que el cp 04 acaba de dejar a uno; salta siempre y no frena nunca
	inc b			;6021
	ld a,b			;6022
	jr no_atraviesa		;6023
empieza_golpe_der:		; El primer dibujo: la espada arriba
	inc a			;6025   ; el primer cuadro
	ld (ix+005h),a		;6026   ; el golpe: por que cuadro va, a la derecha
	call borra_der		;6029
	ld (ix+001h),000h		;602c   ; el paso: el bit 0 es medio paso, a la derecha
	ld a,(ix+00ah)		;6030   ; la postura, a la derecha
	cp 004h		;6033   ; men
	jp nz,pinta_figura_der		;6035
	ld de,0b22ch		;6038   ; datos: dibujos men
	ld hl,00800h		;603b   ; dibujos, tercio 2, caracter 00
	ld b,012h		;603e   ; 18 caracteres
	call copia_vuelto		;6040
	ld hl,02800h		;6043   ; colores, tercio 2, caracter 00
	ld de,0b2bch		;6046   ; datos: colores men
	call colores_der		;6049
	ld de,0b310h		;604c   ; datos: colores men der
	ld hl,02848h		;604f   ; colores, tercio 2, caracter 09
	call colores_der		;6052
	jp pinta_figura_der		;6055
parada_de_der:		; Cubrirse dura sesenta cuadros
	ld a,(ix+007h)		;6058   ; la parada: por que cuadro va, a la derecha
	or a			;605b   ; se esta cubriendo?
	ret z			;605c
	inc a			;605d   ; un cuadro mas
	cp 03ch		;605e   ; se acabo
	jr nz,sigue_parada_der		;6060
	xor a			;6062
	ld (ix+008h),a		;6063   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	ld (ix+007h),a		;6066   ; la parada: por que cuadro va, a la derecha
	ret			;6069
sigue_parada_der:		; Mueve los pies cada ocho
	ld (ix+007h),a		;606a   ; la parada: por que cuadro va, a la derecha
	ld a,(0e013h)		;606d   ; la cuenta general de cuadros
	and 007h		;6070   ; uno de cada ocho cuadros
	ret nz			;6072
	bit 6,(ix+008h)		;6073   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	ret z			;6077
	call borra_der		;6078
	inc (ix+001h)		;607b   ; el paso: el bit 0 es medio paso, a la derecha
	jp pinta_figura_der		;607e
golpe_de_izq:		; El de la izquierda
	ld a,(ix+045h)		;6081   ; el golpe: por que cuadro va, a la izquierda
	or a			;6084   ; hay golpe?
	jp z,parada_de_izq		;6085
	and 07fh		;6088
	jp z,empieza_golpe_izq		;608a
	inc a			;608d   ; un cuadro mas
	ld (ix+045h),a		;608e   ; el golpe: por que cuadro va, a la izquierda
	cp 00fh		;6091   ; cuadro 15: el grito
	jp z,grita_izq		;6093
	cp 01eh		;6096   ; cuadro 30: el golpe
	ret nz			;6098
	call borra_izq		;6099
	ld a,(ix+04ah)		;609c   ; el men
	cp 004h		;609f
	call z,repone_izq		;60a1
	ld (ix+041h),001h		;60a4   ; el paso: el bit 0 es medio paso, a la izquierda
	ld b,(ix+040h)		;60a8   ; la columna, a la izquierda
	ld hl,06712h		;60ab   ; datos: avance izq
	ld a,(ix+048h)		;60ae   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	and 003h		;60b1   ; que golpe
	ld e,a			;60b3
	ld d,000h		;60b4
	add hl,de			;60b6
	ld c,(hl)			;60b7   ; cuantas columnas
	ld a,b			;60b8
	cp 015h		;60b9   ; en la columna 21 no avanza mas
	jr nc,pinta_golpe_izq		;60bb
	add a,c			;60bd   ; hacia la derecha
pinta_golpe_izq:		; En su sitio nuevo
	ld (ix+040h),a		;60be   ; la columna, a la izquierda
	call pinta_izq		;60c1
	ld hl,0e000h		;60c4   ; el modo
	bit 2,(hl)		;60c7   ; juegan dos
	ret z			;60c9
	xor a			;60ca   ; el ordenador, sin teclas
	ld (0e021h),a		;60cb   ; las del jugador 2, o lo que decide el ordenador
	ret			;60ce
empieza_golpe_izq:		; El primer dibujo
	inc a			;60cf   ; el primer cuadro
	ld (ix+045h),a		;60d0   ; el golpe: por que cuadro va, a la izquierda
	call borra_izq		;60d3
	ld (ix+041h),000h		;60d6   ; el paso: el bit 0 es medio paso, a la izquierda
	ld a,(ix+04ah)		;60da   ; men
	cp 004h		;60dd
	jp nz,pinta_izq		;60df
	ld a,(0e052h)		;60e2   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;60e5   ; a oscuras?
	jr z,men_a_oscuras		;60e7
	ld de,0b22ch		;60e9   ; datos: dibujos men
	ld hl,00b08h		;60ec   ; dibujos, tercio 2, caracter 61
	ld bc,00090h		;60ef   ; 144 bytes
	call copia		;60f2
	ld hl,02b08h		;60f5   ; colores, tercio 2, caracter 61
	ld de,0b2bch		;60f8   ; datos: colores men
	call copia_rep_rival		;60fb
	jp pinta_izq		;60fe
men_a_oscuras:		; La silueta
	ld hl,00b08h		;6101   ; dibujos, tercio 2, caracter 61
	ld de,0b338h		;6104   ; datos: dibujos men silueta
	ld bc,00088h		;6107   ; 136 bytes
	call copia		;610a
	jp pinta_izq		;610d
parada_de_izq:		; Sesenta cuadros
	ld a,(ix+047h)		;6110   ; la parada: por que cuadro va, a la izquierda
	or a			;6113   ; se esta cubriendo?
	ret z			;6114
	inc a			;6115   ; un cuadro mas
	cp 03ch		;6116   ; sesenta
	jr nz,sigue_parada_izq		;6118
	xor a			;611a
	ld (ix+048h),a		;611b   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	ld (ix+047h),a		;611e   ; la parada: por que cuadro va, a la izquierda
	ret			;6121
sigue_parada_izq:		; Mueve los pies cada ocho
	ld (ix+047h),a		;6122   ; la parada: por que cuadro va, a la izquierda
	ld a,(0e013h)		;6125   ; la cuenta general de cuadros
	and 007h		;6128   ; uno de cada ocho cuadros
	ret nz			;612a
	bit 6,(ix+048h)		;612b   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	ret z			;612f
	call borra_izq		;6130
	dec (ix+041h)		;6133   ; el paso: el bit 0 es medio paso, a la izquierda
	call pinta_izq		;6136
	ld hl,0e000h		;6139   ; el modo
	bit 2,(hl)		;613c   ; un jugador?
	ret z			;613e
	xor a			;613f
	ld (0e021h),a		;6140   ; las del jugador 2, o lo que decide el ordenador
	ret			;6143

; ----------------------------------------------------------------------
; =====  El final: quien habia debajo del casco  =====
; ----------------------------------------------------------------------
ensena_ganador:		; Espera y se quita el casco, con el rotulo cambiando de color
	ld a,(0e052h)		;6144   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;6147   ; a oscuras no se quita el casco nadie
	jp nz,casco_fuera		;6149
	ld a,0ffh		;614c   ; 128 cuadros de rotulo
	ld (0e013h),a		;614e   ; la cuenta general de cuadros
brilla_a_oscuras:		; A oscuras no se ve a nadie
	ei			;6151
	halt			;6152   ; hasta el cuadro siguiente
	di			;6153
	ld a,(0e013h)		;6154   ; la cuenta general de cuadros
	cp 0ffh		;6157   ; se ha acabado este rato?
	jr z,brilla_mas		;6159
	ld b,a			;615b
	and 007h		;615c   ; uno de cada ocho cuadros
	jr nz,brilla_a_oscuras		;615e
	ld a,b			;6160
	rrca			;6161   ; cada ocho cuadros, un color
	rrca			;6162   ; un color cada ocho cuadros
	rrca			;6163
	and 003h		;6164   ; cuatro colores
	ld c,a			;6166
	ld b,000h		;6167
	ld hl,069d7h		;6169   ; datos: colores final a oscuras
	add hl,bc			;616c
	ld a,(hl)			;616d   ; el que toca
	call color_rotulo_der		;616e
	jr brilla_a_oscuras		;6171
brilla_mas:		; Otros 128
	ld a,07fh		;6173
	ld (0e013h),a		;6175   ; la cuenta general de cuadros
brilla_mas_a_oscuras:		; Lo mismo
	ei			;6178
	halt			;6179   ; hasta el cuadro siguiente
	di			;617a
	ld a,(0e013h)		;617b   ; la cuenta general de cuadros
	cp 0ffh		;617e   ; se ha acabado este rato?
	ret z			;6180
	ld b,a			;6181
	and 007h		;6182   ; uno de cada ocho cuadros
	jr nz,brilla_mas_a_oscuras		;6184
	ld a,b			;6186
	rrca			;6187   ; cada ocho cuadros, un color
	rrca			;6188
	rrca			;6189
	and 003h		;618a   ; cuatro colores
	ld c,a			;618c
	ld b,000h		;618d
	ld hl,069d7h		;618f   ; datos: colores final a oscuras
	add hl,bc			;6192
	ld a,(hl)			;6193   ; el que toca
	call color_rotulo_der		;6194
	jr brilla_mas_a_oscuras		;6197
color_rotulo_der:		; 33 caracteres
	ld hl,02800h		;6199   ; colores, tercio 2, caracter 00
	ld bc,00108h		;619c   ; 264 bytes
	jp llena		;619f
color_rotulo_izq:		; 33 caracteres
	ld hl,02b08h		;61a2   ; colores, tercio 2, caracter 61
	ld bc,00108h		;61a5   ; 264 bytes
	jp llena		;61a8
casco_fuera:		; Los dibujos del que se quita el casco
	ld hl,01880h		;61ab   ; dibujo de sprite 10
	ld de,0be43h		;61ae   ; medio sprite de la espada
	ld bc,00020h		;61b1   ; 32 bytes
	call copia		;61b4
	ld a,(0e00dh)		;61b7   ; quien ha ganado: 1, derecha; 2, izquierda
	cp 001h		;61ba   ; el de la derecha
	jp z,gana_der		;61bc
	call borra_izq		;61bf
	ld hl,00b08h		;61c2   ; dibujos, tercio 2, caracter 61
	ld de,0ab8ch		;61c5   ; datos: dibujos sin casco
	ld bc,00170h		;61c8   ; 368 bytes
	call copia		;61cb
	ld hl,gana_izq		;61ce   ; a donde sigue despues de pintar los colores
	push hl			;61d1
	ld hl,02b08h		;61d2   ; colores, tercio 2, caracter 61
	ld de,0acfch		;61d5   ; datos: colores sin casco
	call copia_rep		;61d8
	ld a,(0e000h)		;61db   ; el modo
	bit 2,a		;61de   ; un jugador?
	ret z			;61e0   ; dos jugadores: ropa blanca
	ld hl,02be0h		;61e1   ; colores, tercio 2, caracter 7C
	ld de,0ad86h		;61e4   ; datos: colores sin casco rival
	jp copia_rep_rival		;61e7   ; la ropa del rival
gana_izq:		; El de la izquierda: de frente, con el casco
	ld (ix+04ah),00ah		;61ea   ; la postura, a la izquierda
	call pinta_izq		;61ee
	ld a,0ffh		;61f1
	ld (0e013h),a		;61f3   ; la cuenta general de cuadros
gana_izq_espera:		; 128 cuadros
	ei			;61f6
	halt			;61f7   ; hasta el cuadro siguiente
	di			;61f8
	ld a,(0e013h)		;61f9   ; la cuenta general de cuadros
	cp 07fh		;61fc   ; se ha acabado este rato?
	jr z,quien_es		;61fe
	ld b,a			;6200
	and 007h		;6201   ; uno de cada ocho cuadros
	jr nz,gana_izq_espera		;6203
	ld a,b			;6205
	rrca			;6206   ; cada ocho cuadros, un color
	rrca			;6207
	rrca			;6208
	and 003h		;6209   ; cuatro colores
	ld c,a			;620b
	ld b,000h		;620c
	ld hl,069dbh		;620e   ; datos: colores final
	add hl,bc			;6211
	ld a,(hl)			;6212   ; el que toca
	call color_rotulo_der		;6213
	jr gana_izq_espera		;6216
quien_es:		; Chico o chica
	ld a,(0e000h)		;6218   ; el modo
	bit 2,a		;621b   ; dos jugadores: siempre chico
	ld a,00bh		;621d
	jr z,sin_casco_izq		;621f
	ld a,(0e204h)		;6221   ; los millares de los puntos del jugador
	and 00fh		;6224   ; la cifra de los millares
	ld b,a			;6226
	ld a,(0e24fh)		;6227   ; la ultima cifra de los segundos que quedaban en el combate
	cp b			;622a   ; son la misma?
	jr z,es_ella		;622b   ; SECRETO: si coinciden, una chica
	ld a,00bh		;622d
	jr sin_casco_izq		;622f
es_ella:		; Postura 12
	ld a,00ch		;6231   ; la chica
sin_casco_izq:		; Postura 11 o 12
	ld (ix+04ah),a		;6233   ; la postura, a la izquierda
sonrie_izq:		; Dos dibujos cada 16 cuadros
	ei			;6236
	halt			;6237   ; hasta el cuadro siguiente
	di			;6238
	ld a,(0e013h)		;6239   ; la cuenta general de cuadros
	cp 0ffh		;623c   ; se ha acabado este rato?
	jr z,otros_128_izq		;623e
	ld b,a			;6240
	and 007h		;6241   ; uno de cada ocho cuadros
	jr nz,sonrie_izq		;6243
	ld a,b			;6245
	rrca			;6246   ; cada ocho cuadros, un color
	rrca			;6247
	rrca			;6248
	and 003h		;6249   ; cuatro colores
	ld c,a			;624b
	ld b,000h		;624c
	ld hl,069dbh		;624e   ; datos: colores final
	add hl,bc			;6251
	ld a,(hl)			;6252   ; el que toca
	call color_rotulo_der		;6253
	ld a,(0e013h)		;6256   ; la cuenta general de cuadros
	and 00fh		;6259   ; uno de cada dieciseis
	jr nz,sonrie_izq		;625b
	call borra_izq		;625d
	inc (ix+041h)		;6260   ; el paso: el bit 0 es medio paso, a la izquierda
	call pinta_izq		;6263
	jr sonrie_izq		;6266
otros_128_izq:		; Mas tiempo
	ld a,07fh		;6268
	ld (0e013h),a		;626a   ; la cuenta general de cuadros
sonrie_izq_mas:		; Hasta el final
	ei			;626d
	halt			;626e   ; hasta el cuadro siguiente
	di			;626f
	ld a,(0e013h)		;6270   ; la cuenta general de cuadros
	cp 0ffh		;6273   ; se ha acabado este rato?
	ret z			;6275
	ld b,a			;6276
	and 007h		;6277   ; uno de cada ocho cuadros
	jr nz,sonrie_izq_mas		;6279
	ld a,b			;627b
	rrca			;627c   ; cada ocho cuadros, un color
	rrca			;627d
	rrca			;627e
	and 003h		;627f   ; cuatro colores
	ld c,a			;6281
	ld b,000h		;6282
	ld hl,069dbh		;6284   ; datos: colores final
	add hl,bc			;6287
	ld a,(hl)			;6288   ; el que toca
	call color_rotulo_der		;6289
	ld a,(0e013h)		;628c   ; la cuenta general de cuadros
	and 00fh		;628f   ; uno de cada dieciseis
	jr nz,sonrie_izq_mas		;6291
	call borra_izq		;6293
	inc (ix+041h)		;6296   ; el paso: el bit 0 es medio paso, a la izquierda
	call pinta_izq		;6299
	jr sonrie_izq_mas		;629c
gana_der:		; El de la derecha: siempre chico
	call borra_der		;629e
	ld hl,00800h		;62a1   ; dibujos, tercio 2, caracter 00
	ld de,0ab8ch		;62a4   ; datos: dibujos sin casco
	ld bc,00170h		;62a7   ; 368 bytes
	call copia		;62aa
	ld hl,02800h		;62ad   ; colores, tercio 2, caracter 00
	ld de,0acfch		;62b0   ; datos: colores sin casco
	call copia_rep		;62b3
	ld hl,02930h		;62b6   ; colores, tercio 2, caracter 26
	ld de,0ab70h		;62b9   ; datos: colores chica der
	call copia_rep		;62bc
	ld (ix+00ah),00bh		;62bf   ; la postura, a la derecha
	call pinta_figura_der		;62c3
	ld a,0ffh		;62c6
	ld (0e013h),a		;62c8   ; la cuenta general de cuadros
gana_der_espera:		; De frente, con el casco
	ei			;62cb
	halt			;62cc   ; hasta el cuadro siguiente
	di			;62cd
	ld a,(0e013h)		;62ce   ; la cuenta general de cuadros
	cp 07fh		;62d1   ; se ha acabado este rato?
	jr z,sin_casco_der		;62d3
	ld b,a			;62d5
	and 007h		;62d6   ; uno de cada ocho cuadros
	jr nz,gana_der_espera		;62d8
	ld a,b			;62da
	rrca			;62db   ; cada ocho cuadros, un color
	rrca			;62dc
	rrca			;62dd
	and 003h		;62de   ; cuatro colores
	ld c,a			;62e0
	ld b,000h		;62e1
	ld hl,069dbh		;62e3   ; datos: colores final
	add hl,bc			;62e6
	ld a,(hl)			;62e7   ; el que toca
	call color_rotulo_izq		;62e8
	jr gana_der_espera		;62eb
sin_casco_der:		; Postura 12
	ld a,00ch		;62ed
	ld (ix+00ah),a		;62ef   ; la postura, a la derecha
sonrie_der:		; Dos dibujos cada 16 cuadros
	ei			;62f2
	halt			;62f3   ; hasta el cuadro siguiente
	di			;62f4
	ld a,(0e013h)		;62f5   ; la cuenta general de cuadros
	cp 0ffh		;62f8   ; se ha acabado este rato?
	jr z,otros_128_der		;62fa
	ld b,a			;62fc
	and 007h		;62fd   ; uno de cada ocho cuadros
	jr nz,sonrie_der		;62ff
	ld a,b			;6301
	rrca			;6302   ; cada ocho cuadros, un color
	rrca			;6303
	rrca			;6304
	and 003h		;6305   ; cuatro colores
	ld c,a			;6307
	ld b,000h		;6308
	ld hl,069dbh		;630a   ; datos: colores final
	add hl,bc			;630d
	ld a,(hl)			;630e   ; el que toca
	call color_rotulo_izq		;630f
	ld a,(0e013h)		;6312   ; la cuenta general de cuadros
	and 00fh		;6315   ; uno de cada dieciseis
	jr nz,sonrie_der		;6317
	call borra_der		;6319
	inc (ix+001h)		;631c   ; el paso: el bit 0 es medio paso, a la derecha
	call pinta_figura_der		;631f
	jr sonrie_der		;6322
otros_128_der:		; Mas tiempo
	ld a,07fh		;6324
	ld (0e013h),a		;6326   ; la cuenta general de cuadros
sonrie_der_mas:		; Hasta el final
	ei			;6329
	halt			;632a   ; hasta el cuadro siguiente
	di			;632b
	ld a,(0e013h)		;632c   ; la cuenta general de cuadros
	cp 0ffh		;632f   ; se ha acabado este rato?
	ret z			;6331
	ld b,a			;6332
	and 007h		;6333   ; uno de cada ocho cuadros
	jr nz,sonrie_der_mas		;6335
	ld a,b			;6337
	rrca			;6338   ; cada ocho cuadros, un color
	rrca			;6339
	rrca			;633a
	and 003h		;633b   ; cuatro colores
	ld c,a			;633d
	ld b,000h		;633e
	ld hl,069dbh		;6340   ; datos: colores final
	add hl,bc			;6343
	ld a,(hl)			;6344   ; el que toca
	call color_rotulo_izq		;6345
	ld a,(0e013h)		;6348   ; la cuenta general de cuadros
	and 00fh		;634b   ; uno de cada dieciseis
	jr nz,sonrie_der_mas		;634d
	call borra_der		;634f
	inc (ix+001h)		;6352   ; el paso: el bit 0 es medio paso, a la derecha
	call pinta_figura_der		;6355
	jr sonrie_der_mas		;6358

; ----------------------------------------------------------------------
; =====  Gritos  =====
; ----------------------------------------------------------------------
grita_der:		; El nombre del golpe, en un bocadillo a la derecha
	ld a,(ix+008h)		;635a   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	and 003h		;635d   ; que golpe
	ld de,038b3h		;635f   ; fila 5, columna 19
	jr pinta_grito		;6362
grita_izq:		; A la izquierda
	ld a,(ix+048h)		;6364   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	and 003h		;6367   ; que golpe
grita_ahi:		; La palabra A
	ld de,038a6h		;6369   ; fila 5, columna 6
pinta_grito:		; Tres filas de siete
	ld hl,06716h		;636c   ; datos: tabla gritos
	call palabra_de_tabla		;636f
	ex de,hl			;6372
	ld bc,00307h		;6373   ; 3 filas de 7
	jp bloque		;6376
tras_un_punto:		; Vuelven a la distancia de empezar
	ld a,(0e000h)		;6379   ; el modo
	bit 3,a		;637c   ; individual?
	jp z,a_su_sitio_y_en_guardia		;637e   ; por equipos vuelven a su sitio
se_separan:		; Andando, hasta que haya nueve columnas
	xor a			;6381
	ld (0e023h),a		;6382   ; un cuadro de reloj
	ei			;6385
	halt			;6386   ; hasta el cuadro siguiente
	di			;6387
	ld a,001h		;6388
	ld (0e023h),a		;638a   ; distinto de cero: el reloj no cuenta
	ld a,(ix+000h)		;638d   ; la columna, a la derecha
	cp 018h		;6390   ; la columna 24
	jp nc,al_borde_derecho		;6392   ; uno esta contra la derecha
	ld a,(ix+040h)		;6395   ; la columna, a la izquierda
	cp 005h		;6398   ; la columna 5
	jp c,al_borde_izquierdo		;639a   ; o contra la izquierda
	bit 7,a		;639d
	jp nz,al_borde_izquierdo		;639f
se_apartan_los_dos:		; Cada uno hacia su lado
	ld a,(0e013h)		;63a2   ; la cuenta general de cuadros
	and 007h		;63a5   ; uno de cada ocho cuadros
	jr nz,espera_apartar		;63a7
	call borra_der		;63a9
	call borra_izq		;63ac
	ld hl,0e101h		;63af   ; su paso
	ld a,(ix+000h)		;63b2   ; la columna, a la derecha
	cp 01bh		;63b5   ; la 27: no puede mas
	call c,paso_a_la_derecha		;63b7
	ld hl,0e141h		;63ba   ; su paso
	ld a,(ix+040h)		;63bd   ; la columna, a la izquierda
	cp 002h		;63c0   ; la 2: no puede mas
	jr z,a_nueve_columnas		;63c2
	call nc,paso_atras_en_columna		;63c4
a_nueve_columnas:		; Ya hay bastante
	call pinta_a_los_dos		;63c7
	ld a,(ix+000h)		;63ca   ; la columna, a la derecha
	ld b,(ix+040h)		;63cd   ; la columna, a la izquierda
	sub b			;63d0
	cp 009h		;63d1   ; nueve columnas
	ret nc			;63d3
espera_apartar:		; Un cuadro
	xor a			;63d4
	ld (0e023h),a		;63d5   ; distinto de cero: el reloj no cuenta
	ei			;63d8
	halt			;63d9   ; hasta el cuadro siguiente
	di			;63da
	ld a,001h		;63db
	ld (0e023h),a		;63dd   ; distinto de cero: el reloj no cuenta
	jr se_apartan_los_dos		;63e0
al_borde_derecho:		; Los dos hacia la izquierda
	ld a,(0e013h)		;63e2   ; la cuenta general de cuadros
	and 007h		;63e5   ; uno de cada ocho cuadros
	jr nz,espera_borde_derecho		;63e7
	call borra_a_los_dos		;63e9
	ld hl,0e101h		;63ec   ; su paso
	ld a,(ix+000h)		;63ef   ; la columna, a la derecha
	cp 018h		;63f2   ; la 24
	call nz,paso_atras_en_columna		;63f4
	ld hl,0e141h		;63f7   ; su paso
	ld a,(ix+040h)		;63fa   ; la columna, a la izquierda
	call paso_atras_en_columna		;63fd
	call pinta_a_los_dos		;6400
	ld a,(ix+000h)		;6403   ; la columna, a la derecha
	ld b,(ix+040h)		;6406   ; la columna, a la izquierda
	sub b			;6409
	cp 009h		;640a   ; nueve columnas
	ret nc			;640c
espera_borde_derecho:		; Un cuadro
	xor a			;640d
	ld (0e023h),a		;640e   ; distinto de cero: el reloj no cuenta
	ei			;6411
	halt			;6412   ; hasta el cuadro siguiente
	di			;6413
	ld a,001h		;6414
	ld (0e023h),a		;6416   ; distinto de cero: el reloj no cuenta
	jr al_borde_derecho		;6419
al_borde_izquierdo:		; Los dos hacia la derecha
	ld a,(0e013h)		;641b   ; la cuenta general de cuadros
	and 007h		;641e   ; uno de cada ocho cuadros
	jr nz,espera_borde_izquierdo		;6420
	call borra_a_los_dos		;6422
	ld hl,0e101h		;6425   ; su paso
	ld a,(ix+000h)		;6428   ; la columna, a la derecha
	call paso_a_la_derecha		;642b
	ld hl,0e141h		;642e   ; su paso
	ld a,(ix+040h)		;6431   ; la columna, a la izquierda
	cp 005h		;6434   ; la 5
	call nz,paso_a_la_derecha		;6436
	call pinta_a_los_dos		;6439
	ld a,(ix+000h)		;643c   ; la columna, a la derecha
	ld b,(ix+040h)		;643f   ; la columna, a la izquierda
	sub b			;6442
	cp 009h		;6443   ; nueve columnas
	ret nc			;6445
espera_borde_izquierdo:		; Un cuadro
	xor a			;6446
	ld (0e023h),a		;6447   ; distinto de cero: el reloj no cuenta
	ei			;644a
	halt			;644b   ; hasta el cuadro siguiente
	di			;644c
	ld a,001h		;644d
	ld (0e023h),a		;644f   ; distinto de cero: el reloj no cuenta
	jr al_borde_izquierdo		;6452
a_su_sitio_y_en_guardia:		; Por equipos, tras cada punto
	call a_sus_sitios		;6454
	ld (ix+00ah),003h		;6457   ; la postura, a la derecha
	ld (ix+04ah),003h		;645b   ; la postura, a la izquierda
un_respiro:		; Seis cuadros
	ei			;645f
	ld b,001h		;6460   ; 6 cuadros, mas o menos
	call espera_b		;6462
	di			;6465
	ret			;6466

; ----------------------------------------------------------------------
; =====  La espada, en sprites  =====
; ----------------------------------------------------------------------
espada_der:		; La de la postura y el paso
	ld hl,067a6h		;6467   ; datos: tabla espadas der
	ld a,(ix+00ah)		;646a   ; la postura, a la derecha
	or a			;646d
	ret z			;646e
	dec a			;646f
	rlca			;6470   ; dos por postura
	ld c,a			;6471
	ld a,(ix+001h)		;6472   ; el paso: el bit 0 es medio paso, a la derecha
	and 001h		;6475   ; el paso
	add a,c			;6477
	call palabra_de_tabla		;6478
	ld a,(hl)			;647b   ; el primer byte
	inc hl			;647c
	or a			;647d   ; 0: hay que subir el dibujo
	call z,sube_espada		;647e
	ex de,hl			;6481
	ld hl,03b00h		;6482   ; sprite 0
	ld b,(ix+000h)		;6485   ; la columna, a la derecha
dos_sprites:		; B, la columna del luchador; DE, los datos; HL, donde: linea, columna, dibujo y color, dos veces
	call direccion_vram		;6488
	ex de,hl			;648b
	call puerto_en_c		;648c
	ld a,b			;648f
	ex (sp),hl			;6490
	ex (sp),hl			;6491
	outi		;6492   ; la linea
	ex de,hl			;6494
	ld l,a			;6495
	ld h,000h		;6496   ; nueve bits: puede salirse
	bit 7,a		;6498   ; a la izquierda del cero?
	jr z,columna_a_puntos		;649a
	dec h			;649c   ; negativa
columna_a_puntos:		; Por ocho
	add hl,hl			;649d   ; por ocho
	add hl,hl			;649e
	add hl,hl			;649f
	push hl			;64a0
	push bc			;64a1
	ld a,(de)			;64a2
	ld b,000h		;64a3
	ld c,a			;64a5
	bit 7,a		;64a6   ; negativa?
	jr z,primer_sprite		;64a8
	dec b			;64aa
primer_sprite:		; La columna
	add hl,bc			;64ab   ; la columna del sprite
	pop bc			;64ac
	ex de,hl			;64ad
	ld a,d			;64ae   ; se sale?
	or a			;64af   ; fuera de la pantalla
	jr nz,primero_fuera		;64b0
	out (c),e		;64b2
	inc hl			;64b4
	ex (sp),hl			;64b5
	ex (sp),hl			;64b6
	outi		;64b7   ; el dibujo
	ex (sp),hl			;64b9
	ex (sp),hl			;64ba
	outi		;64bb   ; el color
linea_del_segundo:		; La linea del segundo
	ex (sp),hl			;64bd
	ex (sp),hl			;64be
	outi		;64bf
	ex de,hl			;64c1
	pop hl			;64c2
	push bc			;64c3
	ld a,(de)			;64c4
	ld b,000h		;64c5
	ld c,a			;64c7
	bit 7,a		;64c8   ; negativa?
	jr z,segundo_sprite		;64ca
	dec b			;64cc
segundo_sprite:		; Lo mismo
	add hl,bc			;64cd   ; la columna del segundo
	pop bc			;64ce
	ex de,hl			;64cf
	ld a,d			;64d0
	or a			;64d1   ; se sale?
	jr nz,segundo_fuera		;64d2
	out (c),e		;64d4
dibujo_y_color:		; Los dos ultimos bytes
	inc hl			;64d6
	ex (sp),hl			;64d7
	ex (sp),hl			;64d8
	outi		;64d9   ; el dibujo
	ex (sp),hl			;64db
	ex (sp),hl			;64dc
	outi		;64dd   ; el color
	ret			;64df
primero_fuera:		; Transparente
	push hl			;64e0
	ld hl,0670ah		;64e1   ; datos: sprite fuera
	xor a			;64e4
	out (c),a		;64e5   ; a la VRAM
	call dibujo_y_color		;64e7
	pop hl			;64ea
	inc hl			;64eb
	inc hl			;64ec
	inc hl			;64ed
	jr linea_del_segundo		;64ee
segundo_fuera:		; Transparente
	ld hl,0670ah		;64f0   ; datos: sprite fuera
	xor a			;64f3
	out (c),a		;64f4   ; a la VRAM
	jr dibujo_y_color		;64f6
espada_izq:		; La del de la izquierda
	ld hl,067dah		;64f8   ; datos: tabla espadas izq
	ld a,(ix+04ah)		;64fb   ; la postura, a la izquierda
	or a			;64fe
	ret z			;64ff
	dec a			;6500
	rlca			;6501   ; dos por postura
	ld c,a			;6502
	ld a,(ix+041h)		;6503   ; el paso: el bit 0 es medio paso, a la izquierda
	and 001h		;6506   ; el paso
	add a,c			;6508
	call palabra_de_tabla		;6509
	ld a,(hl)			;650c
	inc hl			;650d
	or a			;650e   ; hay que subirlo?
	call z,sube_espada		;650f
	ex de,hl			;6512
	ld hl,03b08h		;6513   ; sprite 2
	ld b,(ix+040h)		;6516   ; la columna, a la izquierda
	jp dos_sprites		;6519

; ----------------------------------------------------------------------
; =====  Los dibujos de los luchadores  =====
; ----------------------------------------------------------------------
dibujos_der:		; 97 caracteres, del 00 al 60
	ld hl,00800h		;651c   ; dibujos, tercio 2, caracter 00
	ld de,09d9eh		;651f   ; datos: dibujos luchador der
	ld bc,00308h		;6522   ; 776 bytes
	call copia		;6525
	ld hl,02800h		;6528   ; colores, tercio 2, caracter 00
	ld de,0a386h		;652b   ; datos: colores luchador der
colores_der:		; A oscuras, sobre negro
	ld a,(0e052h)		;652e   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;6531   ; a oscuras?
	jp z,copia_rep_a_oscuras		;6533
	jp copia_rep		;6536
repone_izq:		; Tras el men
	ld a,(0e052h)		;6539   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;653c   ; a oscuras?
	jp nz,dibujos_izq		;653e
	jp silueta		;6541   ; a oscuras, la silueta
dibujos_izq:		; 92 caracteres, desde el 61
	ld hl,00b08h		;6544   ; dibujos, tercio 2, caracter 61
	ld de,0a0a6h		;6547   ; datos: dibujos luchador izq
	ld bc,002e0h		;654a   ; 736 bytes
	call copia		;654d
ropa_del_rival:		; Solo los colores
	ld hl,02b08h		;6550   ; colores, tercio 2, caracter 61
	ld de,0a573h		;6553   ; datos: colores luchador izq
	jp copia_rep_rival		;6556
dibujos_se_va_der:		; Marchandose: 34 vueltos y 35 suyos
	ld hl,00800h		;6559   ; dibujos, tercio 2, caracter 00
	ld de,0a75fh		;655c   ; datos: dibujos se va izq
	ld b,022h		;655f   ; 34 caracteres
	call copia_vuelto		;6561
	ld hl,00910h		;6564   ; dibujos, tercio 2, caracter 22
	ld de,0a910h		;6567   ; datos: dibujos se va der 2
	ld bc,00118h		;656a   ; 280 bytes
	call copia		;656d
	ld hl,02800h		;6570   ; colores, tercio 2, caracter 00
	ld de,0aa28h		;6573   ; datos: colores se va der
	ld a,(0e052h)		;6576   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;6579   ; a oscuras?
	jp nz,copia_rep		;657b
	jp copia_rep_a_oscuras		;657e
dibujos_se_va_izq:		; 34 caracteres
	ld hl,00b08h		;6581   ; dibujos, tercio 2, caracter 61
	ld de,0a75fh		;6584   ; datos: dibujos se va izq
	ld bc,00110h		;6587   ; 272 bytes
	call copia		;658a
	ld hl,02b08h		;658d   ; colores, tercio 2, caracter 61
	ld de,0a86fh		;6590   ; datos: colores se va izq
	jp copia_rep_rival		;6593
espada_guardia_der:		; Cubriendose
	ld a,(ix+008h)		;6596   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	bit 6,a		;6599   ; bit 6: parada
	ret z			;659b   ; no se cubre
	ld hl,0662ah		;659c   ; datos: tabla guardia der
	ld de,03b00h		;659f   ; sprite 0
	ld bc,(0e100h)		;65a2   ; paso y columna
	jr espada_de_tabla		;65a6
espada_guardia_izq:		; Cubriendose
	ld a,(ix+048h)		;65a8   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	bit 6,a		;65ab   ; bit 6: parada
	ret z			;65ad
	ld hl,0669ah		;65ae   ; datos: tabla guardia izq
	ld de,03b08h		;65b1   ; sprite 2
	ld bc,(0e140h)		;65b4   ; la ficha del de la izquierda
espada_de_tabla:		; A, la guardia; B, el paso; C, la columna; DE, donde
	and 003h		;65b8   ; que golpe para
	add a,a			;65ba
	push bc			;65bb
	ld c,a			;65bc
	ld a,b			;65bd
	and 001h		;65be   ; el paso
	add a,c			;65c0
	call palabra_de_tabla		;65c1
	push de			;65c4
	call sube_espada		;65c5   ; sube el dibujo
	pop de			;65c8
	pop bc			;65c9
	ld b,c			;65ca
	ex de,hl			;65cb
	jp dos_sprites		;65cc
publico_salta:		; Salta el publico cuando se va el perdedor
	ld a,(ix+00ah)		;65cf   ; la postura, a la derecha
	cp 00ah		;65d2   ; el jugador, tras ganar a un equipo
	jr z,publico_dos		;65d4
	ld a,(0e000h)		;65d6   ; el modo
	bit 2,a		;65d9   ; un jugador?
	ret nz			;65db   ; si gana el ordenador, no
publico_dos:		; Uno de los dos dibujos
	ld a,(0e250h)		;65dc   ; cual de los dos dibujos del publico
	inc a			;65df
	ld (0e250h),a		;65e0   ; cual de los dos dibujos del publico
	ld hl,03a20h		;65e3   ; fila 17, columna 0
	ld bc,00220h		;65e6   ; 2 filas de 32
	ld de,08ee4h		;65e9   ; datos: publico salta 1
	bit 0,a		;65ec   ; par o impar
	jr nz,pon_publico		;65ee
	ld de,08f24h		;65f0   ; datos: publico salta 2
pon_publico:		; Dos filas de 32
	jp bloque		;65f3
sube_espada:		; 0 o 1 (vuelta), el dibujo y que pareja de sprites
	ld a,(hl)			;65f6   ; tal cual o vuelta
	inc hl			;65f7
	or a			;65f8   ; tal cual
	jr z,espada_tal_cual		;65f9
	ld e,(hl)			;65fb   ; el dibujo
	inc hl			;65fc
	ld d,(hl)			;65fd
	inc hl			;65fe
	ld a,(hl)			;65ff   ; que pareja
	inc hl			;6600
	push hl			;6601
	ld hl,01cc0h		;6602   ; los sprites 98 y 9C
	or a			;6605
	jr z,espada_vuelta		;6606
	ld hl,01d00h		;6608   ; los A0 y A4
espada_vuelta:		; Dos sprites
	ld c,002h		;660b
	call vuelve_sprites		;660d
	pop hl			;6610
	ret			;6611
espada_tal_cual:		; Lo mismo, sin volver
	ld e,(hl)			;6612   ; el dibujo
	inc hl			;6613
	ld d,(hl)			;6614
	inc hl			;6615
	ld a,(hl)			;6616   ; que pareja
	inc hl			;6617
	push hl			;6618
	ld hl,01cc0h		;6619   ; dibujo de sprite 98
	or a			;661c
	jr z,copia_espada		;661d
	ld hl,01d00h		;661f   ; dibujo de sprite A0
copia_espada:		; 64 bytes
	ld bc,00040h		;6622   ; 64 bytes
	call copia		;6625
	pop hl			;6628
	ret			;6629

; ----------------------------------------------------------------------
; DATOS tabla_guardia_der: La espada de quien se cubre, a la derecha: por
;   golpe parado y paso
;   0x662a..0x663a  (16 bytes)
DATA_tabla_guardia_der:
	defw 0663ah,06646h	; 662a  -> DATA_guardia_der_men_0 DATA_guardia_der_men_1
	defw 06652h,0665eh	; 662e  -> DATA_guardia_der_do_0 DATA_guardia_der_do_1
	defw 0666ah,06676h	; 6632  -> DATA_guardia_der_kote_0 DATA_guardia_der_kote_1
	defw 06682h,0668eh	; 6636  -> DATA_guardia_der_tsuki_0 DATA_guardia_der_tsuki_1

; ----------------------------------------------------------------------
; DATOS guardia_der_men_0: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x663a..0x6646  (12 bytes)
DATA_guardia_der_men_0:
	defb 000h	; 663a
	defw 0bc20h	; 663b
	defb 000h	; 663d
	defb 038h,0f8h,098h,00bh	; 663e
	defb 048h,0f8h,09ch,00bh	; 6642

; ----------------------------------------------------------------------
; DATOS guardia_der_men_1: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x6646..0x6652  (12 bytes)
DATA_guardia_der_men_1:
	defb 000h	; 6646
	defw 0bc20h	; 6647
	defb 000h	; 6649
	defb 036h,0fch,098h,00bh	; 664a
	defb 046h,0fch,09ch,00bh	; 664e

; ----------------------------------------------------------------------
; DATOS guardia_der_do_0: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x6652..0x665e  (12 bytes)
DATA_guardia_der_do_0:
	defb 001h	; 6652
	defw 0bc9ch	; 6653
	defb 000h	; 6655
	defb 057h,0f8h,098h,00bh	; 6656
	defb 057h,0e8h,09ch,00bh	; 665a

; ----------------------------------------------------------------------
; DATOS guardia_der_do_1: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x665e..0x666a  (12 bytes)
DATA_guardia_der_do_1:
	defb 001h	; 665e
	defw 0bc9ch	; 665f
	defb 000h	; 6661
	defb 052h,0fdh,098h,00bh	; 6662
	defb 052h,0edh,09ch,00bh	; 6666

; ----------------------------------------------------------------------
; DATOS guardia_der_kote_0: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x666a..0x6676  (12 bytes)
DATA_guardia_der_kote_0:
	defb 000h	; 666a
	defw 0bc60h	; 666b
	defb 000h	; 666d
	defb 053h,0e8h,098h,00bh	; 666e
	defb 053h,0f0h,09ch,00bh	; 6672

; ----------------------------------------------------------------------
; DATOS guardia_der_kote_1: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x6676..0x6682  (12 bytes)
DATA_guardia_der_kote_1:
	defb 000h	; 6676
	defw 0bc60h	; 6677
	defb 000h	; 6679
	defb 04eh,0edh,098h,00bh	; 667a
	defb 04eh,0f5h,09ch,00bh	; 667e

; ----------------------------------------------------------------------
; DATOS guardia_der_tsuki_0: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x6682..0x668e  (12 bytes)
DATA_guardia_der_tsuki_0:
	defb 000h	; 6682
	defw 0bba5h	; 6683
	defb 000h	; 6685
	defb 03ch,0f6h,098h,00bh	; 6686
	defb 048h,0f6h,09ch,00bh	; 668a

; ----------------------------------------------------------------------
; DATOS guardia_der_tsuki_1: Vuelta o no, dibujo, pareja de sprites; y dos
;   sprites: linea, columna, dibujo y color
;   0x668e..0x669a  (12 bytes)
DATA_guardia_der_tsuki_1:
	defb 000h	; 668e
	defw 0bba5h	; 668f
	defb 000h	; 6691
	defb 03ah,0fah,098h,00bh	; 6692
	defb 046h,0fah,09ch,00bh	; 6696

; ----------------------------------------------------------------------
; DATOS tabla_guardia_izq: Lo mismo a la izquierda
;   0x669a..0x66aa  (16 bytes)
DATA_tabla_guardia_izq:
	defw 066aah,066b6h	; 669a  -> DATA_guardia_izq_men_0 DATA_guardia_izq_men_1
	defw 066c2h,066ceh	; 669e  -> DATA_guardia_izq_do_0 DATA_guardia_izq_do_1
	defw 066dah,066e6h	; 66a2  -> DATA_guardia_izq_kote_0 DATA_guardia_izq_kote_1
	defw 066f2h,066feh	; 66a6  -> DATA_guardia_izq_tsuki_0 DATA_guardia_izq_tsuki_1

; ----------------------------------------------------------------------
; DATOS guardia_izq_men_0: Como las de la derecha
;   0x66aa..0x66b6  (12 bytes)
DATA_guardia_izq_men_0:
	defb 001h	; 66aa
	defw 0bc20h	; 66ab
	defb 001h	; 66ad
	defb 038h,012h,0a0h,00bh	; 66ae
	defb 048h,012h,0a4h,00bh	; 66b2

; ----------------------------------------------------------------------
; DATOS guardia_izq_men_1: Como las de la derecha
;   0x66b6..0x66c2  (12 bytes)
DATA_guardia_izq_men_1:
	defb 001h	; 66b6
	defw 0bc20h	; 66b7
	defb 001h	; 66b9
	defb 036h,014h,0a0h,00bh	; 66ba
	defb 046h,014h,0a4h,00bh	; 66be

; ----------------------------------------------------------------------
; DATOS guardia_izq_do_0: Como las de la derecha
;   0x66c2..0x66ce  (12 bytes)
DATA_guardia_izq_do_0:
	defb 000h	; 66c2
	defw 0bc9ch	; 66c3
	defb 001h	; 66c5
	defb 059h,010h,0a0h,00bh	; 66c6
	defb 059h,020h,0a4h,00bh	; 66ca

; ----------------------------------------------------------------------
; DATOS guardia_izq_do_1: Como las de la derecha
;   0x66ce..0x66da  (12 bytes)
DATA_guardia_izq_do_1:
	defb 000h	; 66ce
	defw 0bc9ch	; 66cf
	defb 001h	; 66d1
	defb 054h,014h,0a0h,00bh	; 66d2
	defb 054h,024h,0a4h,00bh	; 66d6

; ----------------------------------------------------------------------
; DATOS guardia_izq_kote_0: Como las de la derecha
;   0x66da..0x66e6  (12 bytes)
DATA_guardia_izq_kote_0:
	defb 001h	; 66da
	defw 0bc60h	; 66db
	defb 001h	; 66dd
	defb 053h,018h,0a0h,00bh	; 66de
	defb 053h,020h,0a4h,00bh	; 66e2

; ----------------------------------------------------------------------
; DATOS guardia_izq_kote_1: Como las de la derecha
;   0x66e6..0x66f2  (12 bytes)
DATA_guardia_izq_kote_1:
	defb 001h	; 66e6
	defw 0bc60h	; 66e7
	defb 001h	; 66e9
	defb 04eh,01ah,0a0h,00bh	; 66ea
	defb 04eh,022h,0a4h,00bh	; 66ee

; ----------------------------------------------------------------------
; DATOS guardia_izq_tsuki_0: Como las de la derecha
;   0x66f2..0x66fe  (12 bytes)
DATA_guardia_izq_tsuki_0:
	defb 000h	; 66f2
	defw 0bba5h	; 66f3
	defb 001h	; 66f5
	defb 03ch,008h,0a0h,00bh	; 66f6
	defb 048h,008h,0a4h,00bh	; 66fa

; ----------------------------------------------------------------------
; DATOS guardia_izq_tsuki_1: Como las de la derecha
;   0x66fe..0x670a  (12 bytes)
DATA_guardia_izq_tsuki_1:
	defb 000h	; 66fe
	defw 0bba5h	; 66ff
	defb 001h	; 6701
	defb 03ah,00bh,0a0h,00bh	; 6702
	defb 046h,00bh,0a4h,00bh	; 6706

; ----------------------------------------------------------------------
; DATOS sprite_fuera: Lo que se escribe del sprite que se sale: nada
;   0x670a..0x670e  (4 bytes)
DATA_sprite_fuera:
	defb 000h,000h,000h,000h	; 670a

; ----------------------------------------------------------------------
; DATOS avance_der: Columnas que avanza cada golpe del de la derecha: men 2,
;   do 2, kote 1 y tsuki 3
;   0x670e..0x6712  (4 bytes)
DATA_avance_der:
	defb 002h,002h,001h,003h	; 670e

; ----------------------------------------------------------------------
; DATOS avance_izq: Y del de la izquierda: 1, 1, 0 y 2
;   0x6712..0x6716  (4 bytes)
DATA_avance_izq:
	defb 001h,001h,000h,002h	; 6712

; ----------------------------------------------------------------------
; DATOS tabla_gritos: Men, do, kote, tsuki, sore made y hajime
;   0x6716..0x6722  (12 bytes)
DATA_tabla_gritos:
	defw 06959h,0696eh,06983h,06998h,069adh,069c2h	; 6716

; ----------------------------------------------------------------------
; DATOS tabla_figuras_izq: Que figura toca: doce posturas de dos pasos, a la
;   izquierda
;   0x6722..0x6752  (48 bytes)
DATA_tabla_figuras_izq:
	defw 098cdh,098d0h	; 6722
	defw 098d3h,098d6h	; 6726
	defw 098d9h,098dch	; 672a
	defw 098dfh,098e2h	; 672e
	defw 098e5h,098e8h	; 6732
	defw 098ebh,098eeh	; 6736
	defw 098f1h,098f4h	; 673a
	defw 098f7h,098fah	; 673e
	defw 098fdh,09900h	; 6742
	defw 09903h,09903h	; 6746
	defw 09906h,09909h	; 674a
	defw 0990ch,0990fh	; 674e

; ----------------------------------------------------------------------
; DATOS tabla_figuras_a_oscuras: Las ocho posturas de la silueta
;   0x6752..0x6772  (32 bytes)
DATA_tabla_figuras_a_oscuras:
	defw 09912h,09915h	; 6752
	defw 09918h,0991bh	; 6756
	defw 0991eh,09921h	; 675a
	defw 09924h,09927h	; 675e
	defw 0992ah,0992dh	; 6762
	defw 09930h,09933h	; 6766
	defw 09936h,09939h	; 676a
	defw 0993ch,0993fh	; 676e

; ----------------------------------------------------------------------
; DATOS tabla_figuras_der: Trece posturas a la derecha; la 13, la chica del
;   jugador, no la pide nadie
;   0x6772..0x67a6  (52 bytes)
DATA_tabla_figuras_der:
	defw 09882h,09885h	; 6772  -> DATA_fichas_de_figura 0x9885
	defw 09888h,0988bh	; 6776
	defw 0988eh,09891h	; 677a
	defw 09894h,09897h	; 677e
	defw 0989ah,0989dh	; 6782
	defw 098a0h,098a3h	; 6786
	defw 098a6h,098a9h	; 678a
	defw 098ach,098afh	; 678e
	defw 098b2h,098b5h	; 6792
	defw 098b8h,098bbh	; 6796
	defw 098beh,098beh	; 679a
	defw 098c1h,098c4h	; 679e
	defw 098c7h,098cah	; 67a2

; ----------------------------------------------------------------------
; DATOS tabla_espadas_der: La espada de cada postura y paso, a la derecha
;   0x67a6..0x67da  (52 bytes)
DATA_tabla_espadas_der:
	defw 06813h,0681ch	; 67a6  -> DATA_espada_der_entra_0 DATA_espada_der_entra_1
	defw 06825h,0682eh	; 67aa  -> DATA_espada_der_saluda_0 DATA_espada_der_saluda_1
	defw 06837h,06840h	; 67ae  -> DATA_espada_der_en_guardia_0 DATA_espada_der_en_guardia_1
	defw 06849h,06856h	; 67b2  -> DATA_espada_der_men_0 DATA_espada_der_men_1
	defw 06863h,06870h	; 67b6  -> DATA_espada_der_do_0 DATA_espada_der_do_1
	defw 0687dh,0688ah	; 67ba  -> DATA_espada_der_kote_0 DATA_espada_der_kote_1
	defw 0687dh,06897h	; 67be  -> DATA_espada_der_kote_0 DATA_espada_der_tsuki_1
	defw 06813h,0681ch	; 67c2  -> DATA_espada_der_entra_0 DATA_espada_der_entra_1
	defw 068a4h,068adh	; 67c6  -> DATA_espada_der_se_va_0 DATA_espada_der_se_va_1
	defw 068b6h,068bfh	; 67ca  -> DATA_espada_der_se_va_ganando_0 DATA_espada_der_se_va_ganando_1
	defw 0680ah,0680ah	; 67ce  -> DATA_espada_der_de_frente_0 DATA_espada_der_de_frente_0
	defw 0680ah,0680ah	; 67d2  -> DATA_espada_der_de_frente_0 DATA_espada_der_de_frente_0
	defw 0680ah,0680ah	; 67d6  -> DATA_espada_der_de_frente_0 DATA_espada_der_de_frente_0

; ----------------------------------------------------------------------
; DATOS tabla_espadas_izq: Y a la izquierda
;   0x67da..0x680a  (48 bytes)
DATA_tabla_espadas_izq:
	defw 068b6h,068bfh	; 67da  -> DATA_espada_der_se_va_ganando_0 DATA_espada_der_se_va_ganando_1
	defw 068c8h,068d1h	; 67de  -> DATA_espada_izq_saluda_0 DATA_espada_izq_saluda_1
	defw 068dah,068e3h	; 67e2  -> DATA_espada_izq_en_guardia_0 DATA_espada_izq_en_guardia_1
	defw 068ech,068f9h	; 67e6  -> DATA_espada_izq_men_0 DATA_espada_izq_men_1
	defw 06906h,06913h	; 67ea  -> DATA_espada_izq_do_0 DATA_espada_izq_do_1
	defw 06920h,0692dh	; 67ee  -> DATA_espada_izq_kote_0 DATA_espada_izq_kote_1
	defw 06920h,0693ah	; 67f2  -> DATA_espada_izq_kote_0 DATA_espada_izq_tsuki_1
	defw 068b6h,068bfh	; 67f6  -> DATA_espada_der_se_va_ganando_0 DATA_espada_der_se_va_ganando_1
	defw 06947h,06950h	; 67fa  -> DATA_espada_izq_se_va_0 DATA_espada_izq_se_va_1
	defw 0680ah,0680ah	; 67fe  -> DATA_espada_der_de_frente_0 DATA_espada_der_de_frente_0
	defw 0680ah,0680ah	; 6802  -> DATA_espada_der_de_frente_0 DATA_espada_der_de_frente_0
	defw 0680ah,0680ah	; 6806  -> DATA_espada_der_de_frente_0 DATA_espada_der_de_frente_0

; ----------------------------------------------------------------------
; DATOS espada_der_de_frente_0: Dos sprites: linea, columna, dibujo y color
;   0x680a..0x6813  (9 bytes)
DATA_espada_der_de_frente_0:
	defb 001h	; 680a
	defb 060h,010h,010h,00bh	; 680b
	defb 060h,010h,010h,00bh	; 680f

; ----------------------------------------------------------------------
; DATOS espada_der_entra_0: Dos sprites: linea, columna, dibujo y color
;   0x6813..0x681c  (9 bytes)
DATA_espada_der_entra_0:
	defb 001h	; 6813
	defb 058h,002h,050h,00bh	; 6814
	defb 060h,012h,054h,00bh	; 6818

; ----------------------------------------------------------------------
; DATOS espada_der_entra_1: Dos sprites: linea, columna, dibujo y color
;   0x681c..0x6825  (9 bytes)
DATA_espada_der_entra_1:
	defb 001h	; 681c
	defb 058h,00bh,058h,00bh	; 681d
	defb 058h,01bh,05ch,00bh	; 6821

; ----------------------------------------------------------------------
; DATOS espada_der_saluda_0: Dos sprites: linea, columna, dibujo y color
;   0x6825..0x682e  (9 bytes)
DATA_espada_der_saluda_0:
	defb 001h	; 6825
	defb 060h,004h,030h,00bh	; 6826
	defb 060h,014h,034h,00bh	; 682a

; ----------------------------------------------------------------------
; DATOS espada_der_saluda_1: Dos sprites: linea, columna, dibujo y color
;   0x682e..0x6837  (9 bytes)
DATA_espada_der_saluda_1:
	defb 001h	; 682e
	defb 060h,00bh,038h,00bh	; 682f
	defb 060h,01bh,03ch,00bh	; 6833

; ----------------------------------------------------------------------
; DATOS espada_der_en_guardia_0: Dos sprites: linea, columna, dibujo y color
;   0x6837..0x6840  (9 bytes)
DATA_espada_der_en_guardia_0:
	defb 001h	; 6837
	defb 04ch,0e9h,088h,00bh	; 6838
	defb 054h,0f9h,08ch,00bh	; 683c

; ----------------------------------------------------------------------
; DATOS espada_der_en_guardia_1: Dos sprites: linea, columna, dibujo y color
;   0x6840..0x6849  (9 bytes)
DATA_espada_der_en_guardia_1:
	defb 001h	; 6840
	defb 048h,0ech,088h,00bh	; 6841
	defb 050h,0fch,08ch,00bh	; 6845

; ----------------------------------------------------------------------
; DATOS espada_der_men_0: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6849..0x6856  (13 bytes)
DATA_espada_der_men_0:
	defb 000h	; 6849
	defb 001h	; 684a
	defw 0bb75h	; 684b  -> DATA_sprites_espada_por_pasos
	defb 000h	; 684d
	defb 038h,016h,098h,00bh	; 684e
	defb 040h,006h,09ch,00bh	; 6852

; ----------------------------------------------------------------------
; DATOS espada_der_men_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6856..0x6863  (13 bytes)
DATA_espada_der_men_1:
	defb 000h	; 6856
	defb 000h	; 6857
	defw 0bb75h	; 6858  -> DATA_sprites_espada_por_pasos
	defb 000h	; 685a
	defb 048h,0eah,098h,00bh	; 685b
	defb 050h,0fah,09ch,00bh	; 685f

; ----------------------------------------------------------------------
; DATOS espada_der_do_0: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6863..0x6870  (13 bytes)
DATA_espada_der_do_0:
	defb 000h	; 6863
	defb 000h	; 6864
	defw 0bba5h	; 6865
	defb 000h	; 6867
	defb 039h,000h,098h,00bh	; 6868
	defb 049h,000h,09ch,00bh	; 686c

; ----------------------------------------------------------------------
; DATOS espada_der_do_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6870..0x687d  (13 bytes)
DATA_espada_der_do_1:
	defb 000h	; 6870
	defb 000h	; 6871
	defw 0bbe5h	; 6872
	defb 000h	; 6874
	defb 058h,0e8h,098h,00bh	; 6875
	defb 058h,0f8h,09ch,00bh	; 6879

; ----------------------------------------------------------------------
; DATOS espada_der_kote_0: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x687d..0x688a  (13 bytes)
DATA_espada_der_kote_0:
	defb 000h	; 687d
	defb 000h	; 687e
	defw 0bc20h	; 687f
	defb 000h	; 6881
	defb 038h,0f8h,098h,00bh	; 6882
	defb 048h,0f8h,09ch,00bh	; 6886

; ----------------------------------------------------------------------
; DATOS espada_der_kote_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x688a..0x6897  (13 bytes)
DATA_espada_der_kote_1:
	defb 000h	; 688a
	defb 000h	; 688b
	defw 0bc60h	; 688c
	defb 000h	; 688e
	defb 052h,0e8h,098h,00bh	; 688f
	defb 052h,0f0h,09ch,00bh	; 6893

; ----------------------------------------------------------------------
; DATOS espada_der_tsuki_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6897..0x68a4  (13 bytes)
DATA_espada_der_tsuki_1:
	defb 000h	; 6897
	defb 000h	; 6898
	defw 0bc9ch	; 6899
	defb 000h	; 689b
	defb 052h,0e0h,098h,00bh	; 689c
	defb 052h,0f0h,09ch,00bh	; 68a0

; ----------------------------------------------------------------------
; DATOS espada_der_se_va_0: Dos sprites: linea, columna, dibujo y color
;   0x68a4..0x68ad  (9 bytes)
DATA_espada_der_se_va_0:
	defb 001h	; 68a4
	defb 060h,0e8h,068h,00bh	; 68a5
	defb 060h,0f0h,06ch,00bh	; 68a9

; ----------------------------------------------------------------------
; DATOS espada_der_se_va_1: Dos sprites: linea, columna, dibujo y color
;   0x68ad..0x68b6  (9 bytes)
DATA_espada_der_se_va_1:
	defb 001h	; 68ad
	defb 060h,0f0h,070h,00bh	; 68ae
	defb 060h,0f8h,074h,00bh	; 68b2

; ----------------------------------------------------------------------
; DATOS espada_der_se_va_ganando_0: Dos sprites: linea, columna, dibujo y
;   color
;   0x68b6..0x68bf  (9 bytes)
DATA_espada_der_se_va_ganando_0:
	defb 001h	; 68b6
	defb 058h,010h,060h,00bh	; 68b7
	defb 058h,010h,060h,00bh	; 68bb

; ----------------------------------------------------------------------
; DATOS espada_der_se_va_ganando_1: Dos sprites: linea, columna, dibujo y
;   color
;   0x68bf..0x68c8  (9 bytes)
DATA_espada_der_se_va_ganando_1:
	defb 001h	; 68bf
	defb 060h,0f8h,064h,00bh	; 68c0
	defb 060h,0f8h,064h,00bh	; 68c4

; ----------------------------------------------------------------------
; DATOS espada_izq_saluda_0: Dos sprites: linea, columna, dibujo y color
;   0x68c8..0x68d1  (9 bytes)
DATA_espada_izq_saluda_0:
	defb 001h	; 68c8
	defb 060h,0f4h,040h,00bh	; 68c9
	defb 060h,004h,044h,00bh	; 68cd

; ----------------------------------------------------------------------
; DATOS espada_izq_saluda_1: Dos sprites: linea, columna, dibujo y color
;   0x68d1..0x68da  (9 bytes)
DATA_espada_izq_saluda_1:
	defb 001h	; 68d1
	defb 060h,0e8h,048h,00bh	; 68d2
	defb 060h,0f0h,04ch,00bh	; 68d6

; ----------------------------------------------------------------------
; DATOS espada_izq_en_guardia_0: Dos sprites: linea, columna, dibujo y color
;   0x68da..0x68e3  (9 bytes)
DATA_espada_izq_en_guardia_0:
	defb 001h	; 68da
	defb 04ch,01fh,090h,00bh	; 68db
	defb 054h,00fh,094h,00bh	; 68df

; ----------------------------------------------------------------------
; DATOS espada_izq_en_guardia_1: Dos sprites: linea, columna, dibujo y color
;   0x68e3..0x68ec  (9 bytes)
DATA_espada_izq_en_guardia_1:
	defb 001h	; 68e3
	defb 048h,022h,090h,00bh	; 68e4
	defb 050h,012h,094h,00bh	; 68e8

; ----------------------------------------------------------------------
; DATOS espada_izq_men_0: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x68ec..0x68f9  (13 bytes)
DATA_espada_izq_men_0:
	defb 000h	; 68ec
	defb 000h	; 68ed
	defw 0bb75h	; 68ee  -> DATA_sprites_espada_por_pasos
	defb 001h	; 68f0
	defb 038h,0f4h,0a0h,00bh	; 68f1
	defb 040h,004h,0a4h,00bh	; 68f5

; ----------------------------------------------------------------------
; DATOS espada_izq_men_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x68f9..0x6906  (13 bytes)
DATA_espada_izq_men_1:
	defb 000h	; 68f9
	defb 001h	; 68fa
	defw 0bb75h	; 68fb  -> DATA_sprites_espada_por_pasos
	defb 001h	; 68fd
	defb 048h,026h,0a0h,00bh	; 68fe
	defb 050h,016h,0a4h,00bh	; 6902

; ----------------------------------------------------------------------
; DATOS espada_izq_do_0: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6906..0x6913  (13 bytes)
DATA_espada_izq_do_0:
	defb 000h	; 6906
	defb 000h	; 6907
	defw 0bcd5h	; 6908
	defb 001h	; 690a
	defb 038h,000h,0a0h,00bh	; 690b
	defb 040h,000h,0a4h,00bh	; 690f

; ----------------------------------------------------------------------
; DATOS espada_izq_do_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6913..0x6920  (13 bytes)
DATA_espada_izq_do_1:
	defb 000h	; 6913
	defb 000h	; 6914
	defw 0bd10h	; 6915
	defb 001h	; 6917
	defb 058h,018h,0a0h,00bh	; 6918
	defb 058h,020h,0a4h,00bh	; 691c

; ----------------------------------------------------------------------
; DATOS espada_izq_kote_0: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x6920..0x692d  (13 bytes)
DATA_espada_izq_kote_0:
	defb 000h	; 6920
	defb 001h	; 6921
	defw 0bc20h	; 6922
	defb 001h	; 6924
	defb 038h,010h,0a0h,00bh	; 6925
	defb 048h,010h,0a4h,00bh	; 6929

; ----------------------------------------------------------------------
; DATOS espada_izq_kote_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x692d..0x693a  (13 bytes)
DATA_espada_izq_kote_1:
	defb 000h	; 692d
	defb 001h	; 692e
	defw 0bc60h	; 692f
	defb 001h	; 6931
	defb 050h,028h,0a0h,00bh	; 6932
	defb 050h,020h,0a4h,00bh	; 6936

; ----------------------------------------------------------------------
; DATOS espada_izq_tsuki_1: Hay que subir el dibujo: vuelto o no, direccion y
;   pareja; y dos sprites
;   0x693a..0x6947  (13 bytes)
DATA_espada_izq_tsuki_1:
	defb 000h	; 693a
	defb 001h	; 693b
	defw 0bc9ch	; 693c
	defb 001h	; 693e
	defb 050h,030h,0a0h,00bh	; 693f
	defb 050h,020h,0a4h,00bh	; 6943

; ----------------------------------------------------------------------
; DATOS espada_izq_se_va_0: Dos sprites: linea, columna, dibujo y color
;   0x6947..0x6950  (9 bytes)
DATA_espada_izq_se_va_0:
	defb 001h	; 6947
	defb 060h,00ah,078h,00bh	; 6948
	defb 060h,01ah,07ch,00bh	; 694c

; ----------------------------------------------------------------------
; DATOS espada_izq_se_va_1: Dos sprites: linea, columna, dibujo y color
;   0x6950..0x6959  (9 bytes)
DATA_espada_izq_se_va_1:
	defb 001h	; 6950
	defb 060h,00eh,080h,00bh	; 6951
	defb 060h,01eh,084h,00bh	; 6955

; ----------------------------------------------------------------------
; DATOS grito_men: Bocadillo de tres filas de siete: メーン!
;   0x6959..0x696e  (21 bytes)
DATA_grito_men:
	defb 030h,031h,032h,033h,034h,035h,036h	; 6959
	defb 037h,038h,039h,03ah,03bh,03ch,03dh	; 6960
	defb 03eh,03fh,040h,041h,042h,043h,044h	; 6967

; ----------------------------------------------------------------------
; DATOS grito_do: Bocadillo de tres filas de siete: ドーウ!
;   0x696e..0x6983  (21 bytes)
DATA_grito_do:
	defb 030h,031h,032h,033h,034h,035h,036h	; 696e
	defb 037h,045h,046h,047h,048h,03ch,03dh	; 6975
	defb 03eh,03fh,040h,041h,042h,043h,044h	; 697c

; ----------------------------------------------------------------------
; DATOS grito_kote: Bocadillo de tres filas de siete: コテ!
;   0x6983..0x6998  (21 bytes)
DATA_grito_kote:
	defb 030h,031h,032h,033h,034h,035h,036h	; 6983
	defb 037h,049h,04ah,04bh,04ch,049h,03dh	; 698a
	defb 03eh,03fh,040h,041h,042h,043h,044h	; 6991

; ----------------------------------------------------------------------
; DATOS grito_tsuki: Bocadillo de tres filas de siete: ツキ!
;   0x6998..0x69ad  (21 bytes)
DATA_grito_tsuki:
	defb 030h,031h,032h,033h,034h,035h,036h	; 6998
	defb 037h,049h,04dh,04eh,04ch,049h,03dh	; 699f
	defb 03eh,03fh,040h,041h,042h,043h,044h	; 69a6

; ----------------------------------------------------------------------
; DATOS grito_sore_made: Bocadillo de tres filas de siete: それまでっ
;   0x69ad..0x69c2  (21 bytes)
DATA_grito_sore_made:
	defb 030h,031h,032h,033h,034h,035h,036h	; 69ad
	defb 037h,04fh,050h,051h,052h,053h,03dh	; 69b4
	defb 03eh,03fh,040h,041h,042h,043h,044h	; 69bb

; ----------------------------------------------------------------------
; DATOS grito_hajime: Bocadillo de tres filas de siete: はじめっ
;   0x69c2..0x69d7  (21 bytes)
DATA_grito_hajime:
	defb 030h,031h,032h,033h,034h,035h,036h	; 69c2
	defb 037h,054h,055h,056h,057h,058h,03dh	; 69c9
	defb 03eh,03fh,040h,041h,042h,043h,044h	; 69d0

; ----------------------------------------------------------------------
; DATOS colores_final_a_oscuras: Por los que pasa el rotulo del ganador, sobre
;   negro
;   0x69d7..0x69db  (4 bytes)
DATA_colores_final_a_oscuras:
	defb 071h,0d1h,0b1h,091h	; 69d7

; ----------------------------------------------------------------------
; DATOS colores_final: Lo mismo, sobre gris
;   0x69db..0x69df  (4 bytes)
DATA_colores_final:
	defb 07eh,0deh,0beh,09eh	; 69db

; ======================================================================
; CODIGO 0x69df..0x6c38  (601 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Como piensa el ordenador  =====
; ----------------------------------------------------------------------
piensa_por_el_otro:		; En las muestras: la misma cabeza lleva al de la derecha, con las fichas y las teclas cambiadas de sitio
	ld a,(0e045h)		;69df   ; la dureza de la izquierda en la muestra
	ld (0e04eh),a		;69e2   ; la dureza del ordenador
	ld ix,0e140h		;69e5   ; la ficha de la izquierda hace de propia
	ld hl,0e100h		;69e9   ; la ficha del de la derecha
	ld de,0e180h		;69ec   ; y detras, una copia de la otra
	ld bc,00040h		;69ef   ; 64 bytes
	ldir		;69f2   ; y se copia
	ld hl,(0e020h)		;69f4   ; las teclas del jugador 1
	ld a,l			;69f7   ; cambia de sitio las teclas de uno y otro
	ld l,h			;69f8   ; las de uno a las del otro
	ld h,a			;69f9
	ld (0e020h),hl		;69fa   ; las teclas del jugador 1
	call piensa		;69fd
	ld hl,(0e020h)		;6a00   ; las teclas del jugador 1
	ld a,l			;6a03
	ld l,h			;6a04
	ld h,a			;6a05
	ld (0e020h),hl		;6a06   ; las teclas del jugador 1
	ld ix,0e100h		;6a09   ; y deshace el cambio
	ld a,(0e046h)		;6a0d   ; la dureza del segundo
	ld (0e04eh),a		;6a10   ; la dureza del ordenador
	ret			;6a13
piensa:		; Que hace el ordenador en este cuadro
	ld a,(ix+045h)		;6a14   ; el golpe: por que cuadro va, a la izquierda
	or a			;6a17   ; ya da
	ret nz			;6a18   ; ya esta dando
	ld a,(ix+005h)		;6a19   ; el golpe: por que cuadro va, a la derecha
	cp 00fh		;6a1c   ; el otro va por la mitad del golpe: momento de cubrirse
	jp nc,le_atacan		;6a1e
mira_distancia:		; Columnas entre los dos
	ld b,(ix+040h)		;6a21   ; la columna, a la izquierda
	ld a,(ix+000h)		;6a24   ; la columna, a la derecha
	sub b			;6a27   ; columnas entre los dos
	jr nc,cambia_distancia		;6a28
	neg		;6a2a   ; siempre positiva
cambia_distancia:		; Lleva la cuenta de cuadros a la misma distancia
	ld hl,0e025h		;6a2c   ; la distancia entre los dos
	cp (hl)			;6a2f   ; la misma?
	jr z,misma_distancia		;6a30
	ld (hl),a			;6a32
	xor a			;6a33   ; distancia nueva: desde cero
	inc hl			;6a34
	ld (hl),a			;6a35
	ret			;6a36
misma_distancia:		; Un cuadro mas
	inc hl			;6a37
	inc (hl)			;6a38   ; un cuadro mas
	ld a,(0e000h)		;6a39   ; el modo
	bit 2,a		;6a3c   ; un jugador?
	ret z			;6a3e   ; dos jugadores: no hay nada que pensar
	ld a,00ah		;6a3f   ; a los diez cuadros sin cambiar
	cp (hl)			;6a41   ; diez?
	jr z,toca_atacar		;6a42
	ret nc			;6a44   ; aun no
toca_atacar:		; Segun la dureza
	ld hl,06c40h		;6a45   ; datos: tabla ataque
	ld a,(0e04eh)		;6a48   ; la dureza del ordenador
	cp 00bh		;6a4b   ; de 11 en adelante, todas igual
	jr c,L_6A51		;6a4d
	ld a,00ah		;6a4f   ; la ultima vale para todo lo que venga
L_6A51:
	call palabra_de_tabla		;6a51   ; rutina que decide
	jp (hl)			;6a54
sortea_ataque:		; Dureza de 0 a 9
	call azar		;6a55
	and 01fh		;6a58   ; 0 a 31
	push af			;6a5a
	ld a,(0e04eh)		;6a5b   ; la dureza del ordenador
	ld c,a			;6a5e
	ld b,000h		;6a5f
	ld hl,06c61h		;6a61   ; cuantos de esos 32 son atacar
	add hl,bc			;6a64
	ld c,(hl)			;6a65   ; cuantas de 32
	pop af			;6a66
	cp c			;6a67   ; le toca?
	jr c,que_golpe		;6a68
	jr se_lo_piensa		;6a6a
sortea_ataque_max:		; Dureza 10: 31 de 32
	call azar		;6a6c
	and 01fh		;6a6f   ; de 0 a 31
	jr z,se_lo_piensa		;6a71   ; una de cada 32
que_golpe:		; El golpe sale de la distancia
	ld a,(0e025h)		;6a73   ; la distancia entre los dos
	sub 003h		;6a76   ; tres o menos: no
	jr c,se_lo_piensa		;6a78
	cp 007h		;6a7a   ; diez o mas: no
	jp nc,se_lo_piensa		;6a7c
	cp 006h		;6a7f
	jr z,cualquiera		;6a81   ; nueve columnas: cualquiera de los cuatro
	cp 005h		;6a83
	jp z,hace_tsuki		;6a85   ; ocho: tsuki
	cp 003h		;6a88
	jp z,hace_kote		;6a8a   ; seis: kote
	cp 003h		;6a8d
	jp c,se_lo_piensa		;6a8f   ; menos: no
	call azar		;6a92   ; siete: men o do
	bit 0,a		;6a95   ; a cara o cruz
	jp z,hace_do		;6a97
	jp hace_men		;6a9a
cualquiera:		; Uno de cuatro
	call azar		;6a9d
	and 003h		;6aa0   ; uno de cuatro
	ld hl,06c38h		;6aa2   ; datos: tabla cualquier golpe
	call palabra_de_tabla		;6aa5
	jp (hl)			;6aa8
se_lo_piensa:		; No ataca, y vuelve a contar diez cuadros
	xor a			;6aa9
	ld (0e025h),a		;6aaa   ; la distancia entre los dos
	ld (0e026h),a		;6aad   ; los cuadros que lleva igual
	ld (0e021h),a		;6ab0   ; las del jugador 2, o lo que decide el ordenador
	ret			;6ab3
no_se_cubre:		; Se queda como esta
	xor a			;6ab4
	ld (0e021h),a		;6ab5   ; las del jugador 2, o lo que decide el ordenador
	ld a,(0e000h)		;6ab8   ; el modo
ya_ha_decidido:		; En partida, una decision por golpe (bit 7)
	bit 0,a		;6abb   ; en las muestras lo piensa en cada cuadro
	ret z			;6abd   ; en la muestra
	ld (ix+052h),0ffh		;6abe   ; bit 7: ya ha pensado que hacer con este golpe, a la izquierda
	ret			;6ac2
le_atacan:		; El otro va por la mitad del golpe
	ld a,(0e000h)		;6ac3   ; el modo
	bit 2,a		;6ac6   ; un jugador?
	jp z,mira_distancia		;6ac8   ; a dos jugadores no
	ld b,(ix+008h)		;6acb   ; que golpe es
	xor a			;6ace
	bit 7,b		;6acf   ; es un golpe?
	jr z,ya_ha_decidido		;6ad1
	bit 6,(ix+048h)		;6ad3   ; ya se cubre
	ret nz			;6ad7
	bit 7,(ix+052h)		;6ad8   ; ya lo ha pensado para este golpe
	jp nz,misma_distancia		;6adc
	ld hl,06c6ch		;6adf   ; datos: tabla parada
	ld a,(0e04eh)		;6ae2   ; la dureza del ordenador
	cp 00bh		;6ae5   ; de 11 en adelante, todas igual
	jr c,decide_cubrirse		;6ae7
	ld a,00ah		;6ae9
decide_cubrirse:		; Todas las durezas van al mismo sitio
	call palabra_de_tabla		;6aeb
	jp (hl)			;6aee
sortea_parada:		; Se da cuenta?
	call azar		;6aef
	and 01fh		;6af2   ; de 0 a 31
	push af			;6af4
	ld a,(0e04eh)		;6af5   ; la dureza del ordenador
	cp 00bh		;6af8
	jr c,con_la_dureza		;6afa
	ld a,00ah		;6afc
con_la_dureza:		; De 0 a 10
	ld c,a			;6afe
	ld b,000h		;6aff
	ld hl,06c56h		;6b01   ; datos: se da cuenta
	add hl,bc			;6b04
	ld c,(hl)			;6b05   ; cuantas de 32
	pop af			;6b06
	cp c			;6b07   ; le toca?
	jr c,acierta_parada		;6b08   ; si: a cubrirse; los siete bytes de detras no se ejecutan
	jp no_se_cubre		;6b0a
resto_de_parada:		; Restos: nadie llega
	call azar		;6b0d
	and 01fh		;6b10
	jr z,no_se_cubre		;6b12
acierta_parada:		; Acierta el golpe?
	call azar		;6b14
	and 01fh		;6b17   ; de 0 a 31
	push af			;6b19
	ld a,(0e04eh)		;6b1a   ; la dureza del ordenador
	ld c,a			;6b1d
	ld b,000h		;6b1e
	ld hl,06c82h		;6b20   ; cuantas de 32
	add hl,bc			;6b23
	ld c,(hl)			;6b24   ; cuantas de 32
	pop af			;6b25
	cp c			;6b26
	jr c,se_cubre_bien		;6b27
	jr se_cubre_mal		;6b29
se_cubre_bien:		; La misma direccion que el golpe
	ld a,(ix+008h)		;6b2b   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	bit 7,a		;6b2e   ; sigue el golpe?
	jp z,no_se_cubre		;6b30
	and 003h		;6b33   ; cual
	ld b,a			;6b35
	inc b			;6b36
	xor a			;6b37
	scf			;6b38
pon_bit:		; La direccion, como tecla
	rla			;6b39
	djnz pon_bit		;6b3a
	set 4,a		;6b3c   ; bit 4: cubrirse
	ld (0e021h),a		;6b3e   ; las del jugador 2, o lo que decide el ordenador
	ret			;6b41
se_cubre_mal:		; La de al lado: no para nada
	ld a,(ix+008h)		;6b42   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	bit 7,a		;6b45   ; sigue el golpe?
	jp z,no_se_cubre		;6b47
	dec a			;6b4a   ; la direccion anterior
	and 003h		;6b4b   ; cual
	ld b,a			;6b4d
	inc b			;6b4e
	xor a			;6b4f
	scf			;6b50
pon_bit_malo:		; La direccion, como tecla
	rla			;6b51
	djnz pon_bit_malo		;6b52
	set 4,a		;6b54
teclas_del_ordenador:		; Escribe las teclas del 2
	ld (0e021h),a		;6b56   ; las del jugador 2, o lo que decide el ordenador
	ret			;6b59
hace_men:		; Atacar y arriba
	ld a,021h		;6b5a   ; 0x20, atacar; 0x01, arriba
	jr teclas_del_ordenador		;6b5c
hace_do:		; Atacar y abajo
	ld a,022h		;6b5e   ; 0x20, atacar; 0x02, abajo
	jr teclas_del_ordenador		;6b60
hace_kote:		; Atacar e izquierda
	ld a,024h		;6b62   ; 0x20, atacar; 0x04, izquierda
	jr teclas_del_ordenador		;6b64
hace_tsuki:		; Atacar y derecha
	cp 006h		;6b66   ; desde la tabla de nueve columnas llega con A de 0 a 3
	ret nc			;6b68
	ld a,028h		;6b69   ; 0x20, atacar; 0x08, derecha
	jr teclas_del_ordenador		;6b6b

; ----------------------------------------------------------------------
; =====  El combate a oscuras  =====
; ----------------------------------------------------------------------
luz:		; Al entrar: apaga la luz si toca, o la enciende
	ld a,(0e000h)		;6b6d   ; el modo
	bit 2,a		;6b70   ; un jugador?
	ret z			;6b72   ; solo un jugador
	bit 3,a		;6b73   ; individual?
	ret z			;6b75   ; e individual
	ld a,(0e058h)		;6b76   ; el combate siguiente, a oscuras
	or a			;6b79   ; toca a oscuras?
	jr z,luz_otra_vez		;6b7a   ; el anterior no se gano en los ultimos nueve segundos
	ld a,004h		;6b7c   ; 4: a oscuras, puntos por diez
	ld (0e052h),a		;6b7e   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	xor a			;6b81
	ld (0e058h),a		;6b82   ; el combate siguiente, a oscuras
	di			;6b85
	call pared_negra		;6b86
	call juez_quieto		;6b89
	call silueta		;6b8c
	ld hl,02800h		;6b8f   ; colores, tercio 2, caracter 00
	ld de,0a386h		;6b92   ; datos: colores luchador der
	call copia_rep_a_oscuras		;6b95
	ld hl,02180h		;6b98   ; colores, tercio 1, caracter 30
	ld de,08e7eh		;6b9b   ; datos: colores bocadillo
	call copia_rep_blanco		;6b9e   ; los bocadillos, negros con letra blanca
	ld hl,03500h		;6ba1   ; el publico, negro
	ld a,011h		;6ba4   ; negro sobre negro
	ld bc,00188h		;6ba6   ; 392 bytes
	call llena		;6ba9
	ei			;6bac
	ret			;6bad
luz_otra_vez:		; Si venia de uno a oscuras
	ld a,(0e052h)		;6bae   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;6bb1   ; venia de uno a oscuras?
	ret nz			;6bb3
	xor a			;6bb4
	ld (0e052h),a		;6bb5   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	di			;6bb8
	call pared_de_colores		;6bb9
	call juez_quieto		;6bbc
	call dibujos_izq		;6bbf
	ld hl,02800h		;6bc2   ; colores, tercio 2, caracter 00
	ld de,0a386h		;6bc5   ; datos: colores luchador der
	call copia_rep		;6bc8
	call colores_gritos		;6bcb
	ld hl,03500h		;6bce   ; colores, tercio 3, caracter A0
	ld de,090ech		;6bd1   ; datos: colores publico
	call copia_rep		;6bd4
	ei			;6bd7
	ret			;6bd8
pared_negra:		; Los caracteres de la pared y del suelo, negros sobre negro
	ld hl,02740h		;6bd9   ; colores, tercio 1, caracter E8
	ld bc,000c0h		;6bdc   ; 192 bytes
	ld a,011h		;6bdf   ; negro sobre negro
	call llena		;6be1
	ld hl,02f40h		;6be4   ; colores, tercio 2, caracter E8
	ld bc,000c0h		;6be7   ; 192 bytes
	ld a,011h		;6bea   ; negro sobre negro
	call llena		;6bec
	ld hl,03740h		;6bef   ; colores, tercio 3, caracter E8
	ld bc,00060h		;6bf2   ; 96 bytes
	ld a,011h		;6bf5   ; negro sobre negro
	jp llena		;6bf7
pared_de_colores:		; Como estaban
	ld hl,00e00h		;6bfa   ; dibujos, tercio 2, caracter C0
	ld de,09210h		;6bfd   ; datos: dibujos juez cabeza
	ld bc,00090h		;6c00   ; 144 bytes
	call copia		;6c03
	ld hl,02740h		;6c06   ; colores, tercio 1, caracter E8
	ld de,08d03h		;6c09   ; datos: colores pared
	ld bc,00077h		;6c0c
	call copia_rep		;6c0f
	ld hl,02f40h		;6c12   ; colores, tercio 2, caracter E8
	ld de,08d03h		;6c15   ; datos: colores pared
	call copia_rep		;6c18
	ld hl,03740h		;6c1b   ; colores, tercio 3, caracter E8
	ld de,08d03h		;6c1e   ; datos: colores pared
	jp copia_rep		;6c21
silueta:		; 105 caracteres: el rival, solo la linea blanca
	ld hl,00b08h		;6c24   ; dibujos, tercio 2, caracter 61
	ld de,0ae06h		;6c27   ; datos: dibujos silueta
	ld bc,00348h		;6c2a   ; 840 bytes
	call copia		;6c2d
	ld hl,02b08h		;6c30   ; colores, tercio 2, caracter 61
	ld a,0f1h		;6c33   ; blanco sobre negro
	jp llena		;6c35

; ----------------------------------------------------------------------
; DATOS tabla_cualquier_golpe: A nueve columnas: do, tsuki, kote o men
;   0x6c38..0x6c40  (8 bytes)
DATA_tabla_cualquier_golpe:
	defw 06b5eh,06b66h,06b62h,06b5ah	; 6c38  -> hace_do hace_tsuki hace_kote hace_men

; ----------------------------------------------------------------------
; DATOS tabla_ataque: Que rutina decide el ataque, segun la dureza: de 0 a 9
;   la misma y la 10 aparte
;   0x6c40..0x6c56  (22 bytes)
DATA_tabla_ataque:
	defw 06a55h,06a55h,06a55h,06a55h,06a55h,06a55h,06a55h,06a55h,06a55h,06a55h,06a6ch	; 6c40

; ----------------------------------------------------------------------
; DATOS se_da_cuenta: De cada 32 golpes, en cuantos intenta cubrirse, por
;   dureza: 20, 20, 20, 25, 25, 25, 25, 25, 30, 30 y 30
;   0x6c56..0x6c61  (11 bytes)
DATA_se_da_cuenta:
	defb 014h,014h,014h,019h,019h,019h,019h,019h,01eh,01eh,01eh	; 6c56  ...........

; ----------------------------------------------------------------------
; DATOS se_anima: De cada 32 veces que puede atacar, en cuantas ataca: 16, 19,
;   19, 21, 23, 24, 26, 26, 29, 31 y 31
;   0x6c61..0x6c6c  (11 bytes)
DATA_se_anima:
	defb 010h,013h,013h,015h,017h,018h,01ah,01ah,01dh,01fh,01fh	; 6c61  ...........

; ----------------------------------------------------------------------
; DATOS tabla_parada: Que rutina decide la parada: la misma para las once
;   durezas
;   0x6c6c..0x6c82  (22 bytes)
DATA_tabla_parada:
	defw 06aefh,06aefh,06aefh,06aefh,06aefh,06aefh,06aefh,06aefh,06aefh,06aefh,06aefh	; 6c6c

; ----------------------------------------------------------------------
; DATOS acierta: De cada 32 veces que se cubre, en cuantas acierta el golpe:
;   19, 19, 19, 23, 23, 23, 26, 26, 26, 29 y 31
;   0x6c82..0x6c8d  (11 bytes)
DATA_acierta:
	defb 013h,013h,013h,017h,017h,017h,01ah,01ah,01ah,01dh,01fh	; 6c82  ...........

; ======================================================================
; CODIGO 0x6c8d..0x6e4d  (448 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  La energia  =====
; ----------------------------------------------------------------------
da_energia:		; A puntos: al de la derecha, o al de la izquierda si lleva el bit 7; 80 de tope
	push hl			;6c8d
	call que_energia		;6c8e
	add a,(hl)			;6c91   ; la que tenia mas esto
	cp 051h		;6c92   ; el tope
	jr c,pon_energia		;6c94
	ld a,050h		;6c96   ; 80
	jr pon_energia		;6c98
quita_energia:		; A puntos, igual; no baja de cero
	push hl			;6c9a
	call que_energia		;6c9b
	neg		;6c9e   ; se resta
	add a,(hl)			;6ca0   ; la que tenia menos esto
	jr c,pon_energia		;6ca1   ; por debajo
	xor a			;6ca3
pon_energia:		; La guarda
	push af			;6ca4
	ld a,(0e000h)		;6ca5   ; el modo
	bit 3,a		;6ca8   ; por equipos no hay energia
	jr z,energia_igual		;6caa
	bit 0,a		;6cac   ; hay partida
	jr nz,energia_cambia		;6cae
	bit 4,a		;6cb0   ; en el titulo tampoco
	jr nz,energia_igual		;6cb2
energia_cambia:		; Bit 6 de 0xE01A: hay que pintar las barras
	pop af			;6cb4
	ld (hl),a			;6cb5   ; guardada
	ld hl,0e01ah		;6cb6   ; bit 6, pintar las barras; bit 7, ya llenas
	set 6,(hl)		;6cb9
	jr L_6CBE		;6cbb
energia_igual:		; No la toca
	pop af			;6cbd
L_6CBE:
	pop hl			;6cbe
	ret			;6cbf
que_energia:		; Donde esta la del que dice el bit 7
	ld hl,0e103h		;6cc0   ; su energia
	bit 7,a		;6cc3   ; el de la izquierda?
	ret z			;6cc5
	ld hl,0e143h		;6cc6   ; su energia
	and 07fh		;6cc9
	ret			;6ccb
barras_de_energia:		; En cada cuadro
	ld hl,poca_energia		;6ccc   ; al acabar, el aviso de poca energia
	push hl			;6ccf
	ld hl,0e000h		;6cd0   ; el modo
	bit 0,(hl)		;6cd3   ; hay partida?
	jr nz,L_6CDA		;6cd5
	bit 4,(hl)		;6cd7   ; en el titulo?
	ret nz			;6cd9
L_6CDA:
	bit 3,(hl)		;6cda
	ret z			;6cdc   ; por equipos no hay
	bit 5,(hl)		;6cdd
	ret z			;6cdf   ; el combate no esta en marcha
	ld hl,0e01ah		;6ce0   ; bit 6, pintar las barras; bit 7, ya llenas
	bit 7,(hl)		;6ce3
	jr nz,pinta_energia		;6ce5   ; el bit 7: ya se ha llenado
	set 7,(hl)		;6ce7
	ld a,050h		;6ce9   ; 80
	ld (0e103h),a		;6ceb   ; su energia
	ld (0e143h),a		;6cee   ; su energia
	ret			;6cf1
pinta_energia:		; Solo si ha cambiado
	bit 6,(hl)		;6cf2   ; ha cambiado?
	ret z			;6cf4
	res 6,(hl)		;6cf5   ; ya se pinta
	ld a,(0e143h)		;6cf7   ; su energia
	ld hl,03ac4h		;6cfa   ; fila 22, columna 4
	call barra_izq		;6cfd
	ld a,(0e103h)		;6d00   ; su energia
	ld hl,03ad2h		;6d03   ; fila 22, columna 18
	push af			;6d06
	call direccion_vram		;6d07
	pop af			;6d0a
	ld bc,00a49h		;6d0b   ; diez caracteres; el primero cuenta de 73 en adelante
barra_der:		; Diez caracteres de ocho puntos
	push af			;6d0e
	cp c			;6d0f   ; llega hasta aqui?
	jr nc,trozo_der		;6d10
	ld a,030h		;6d12   ; vacio
	jr pon_trozo_der		;6d14
trozo_der:		; Lo que toca a este
	sub c			;6d16
	cp 008h		;6d17   ; lleno?
	jr c,medio_der		;6d19
	ld a,038h		;6d1b   ; lleno
	jr pon_trozo_der		;6d1d
medio_der:		; Del 31 al 38
	add a,031h		;6d1f   ; el 31 es un punto
pon_trozo_der:		; El siguiente vale ocho menos
	push bc			;6d21
	push af			;6d22
	call puerto_en_c		;6d23
	pop af			;6d26
	out (c),a		;6d27   ; a la VRAM
	pop bc			;6d29
	ld a,0f8h		;6d2a
	add a,c			;6d2c   ; ocho menos
	ld c,a			;6d2d
	pop af			;6d2e
	djnz barra_der		;6d2f
	jp color_energia_der		;6d31
barra_izq:		; Lo mismo con los caracteres 40 a 48
	push af			;6d34
	call direccion_vram		;6d35
	pop af			;6d38
	ld bc,00a49h		;6d39   ; diez caracteres
barra_izq_trozo:		; Uno
	push af			;6d3c
	cp c			;6d3d   ; llega hasta aqui?
	jr nc,trozo_izq		;6d3e
	ld a,040h		;6d40
	jr pon_trozo_izq		;6d42
trozo_izq:		; Lo que toca
	sub c			;6d44
	cp 008h		;6d45   ; lleno?
	jr c,medio_izq		;6d47
	ld a,048h		;6d49
	jr pon_trozo_izq		;6d4b
medio_izq:		; Del 41 al 48
	add a,041h		;6d4d   ; el 41 es un punto
pon_trozo_izq:		; El siguiente
	push bc			;6d4f
	push af			;6d50
	call puerto_en_c		;6d51
	pop af			;6d54
	out (c),a		;6d55   ; a la VRAM
	pop bc			;6d57
	ld a,0f8h		;6d58
	add a,c			;6d5a
	ld c,a			;6d5b
	pop af			;6d5c
	djnz barra_izq_trozo		;6d5d
	jp color_energia_izq		;6d5f
color_energia_der:		; Azul de 40 para arriba, amarilla de 15 a 39 y roja por debajo
	ld a,(ix+003h)		;6d62   ; la energia, a la derecha
	ld b,051h		;6d65   ; azul claro
	cp 028h		;6d67   ; cuarenta
	jr nc,pon_color_der		;6d69
	ld b,0b1h		;6d6b   ; amarillo
	cp 00fh		;6d6d   ; quince
	jr nc,pon_color_der		;6d6f
	ld b,081h		;6d71   ; rojo
pon_color_der:		; Solo si cambia
	ld a,(ix+004h)		;6d73   ; el color de su barra, a la derecha
	cp b			;6d76
	ret z			;6d77   ; ya es de ese color
	ld (ix+004h),b		;6d78   ; el color de su barra, a la derecha
	ld a,(0e04ch)		;6d7b   ; se estan contando puntos: el reloj no corre ni suena el aviso
	or a			;6d7e
	ret nz			;6d7f
	ld a,b			;6d80
	ld hl,03180h		;6d81   ; colores, tercio 3, caracter 30
	ld bc,00048h		;6d84   ; 72 bytes
	jp llena		;6d87
color_energia_izq:		; Los mismos cortes
	ld a,(ix+043h)		;6d8a   ; la energia, a la izquierda
	ld b,051h		;6d8d   ; azul claro
	cp 028h		;6d8f   ; cuarenta
	jr nc,pon_color_izq		;6d91
	ld b,0b1h		;6d93   ; amarillo
	cp 00fh		;6d95   ; quince
	jr nc,pon_color_izq		;6d97
	ld b,081h		;6d99   ; rojo
pon_color_izq:		; Solo si cambia
	ld a,(ix+044h)		;6d9b   ; el color de su barra, a la izquierda
	cp b			;6d9e
	ret z			;6d9f
	ld (ix+044h),b		;6da0   ; el color de su barra, a la izquierda
	ld a,(0e04ch)		;6da3   ; se estan contando puntos: el reloj no corre ni suena el aviso
	or a			;6da6
	ret nz			;6da7
	ld a,b			;6da8
	ld hl,03200h		;6da9   ; colores, tercio 3, caracter 40
	ld bc,00048h		;6dac   ; 72 bytes
	jp llena		;6daf
poca_energia:		; Sonido 88, cada vez que cambia por debajo de 15
	ld a,(0e04ch)		;6db2   ; se estan contando puntos: el reloj no corre ni suena el aviso
	or a			;6db5   ; se estan contando?
	ret nz			;6db6   ; se estan contando puntos
	ld a,(0e000h)		;6db7   ; el modo
	bit 3,a		;6dba   ; individual?
	ret z			;6dbc   ; por equipos no
	ld a,(ix+003h)		;6dbd   ; la energia, a la derecha
	or a			;6dc0   ; ya no le queda
	ret z			;6dc1
	cp 00fh		;6dc2   ; quince
	jr nc,poca_energia_izq		;6dc4
	ld c,(ix+00bh)		;6dc6   ; la energia del ultimo aviso, a la derecha
	cp c			;6dc9   ; la misma que en el ultimo aviso?
	ret z			;6dca
	ld (ix+00bh),a		;6dcb   ; la energia del ultimo aviso, a la derecha
	ld a,088h		;6dce   ; sonido 88: poca energia
	ld (0e300h),a		;6dd0
	ret			;6dd3
poca_energia_izq:		; La del 2, si juegan dos
	ld a,(0e000h)		;6dd4   ; el modo
	bit 2,a		;6dd7   ; un jugador?
	ret nz			;6dd9
	ld a,(ix+043h)		;6dda   ; la energia, a la izquierda
	or a			;6ddd   ; ya no le queda
	ret z			;6dde
	cp 00fh		;6ddf   ; quince
	ret nc			;6de1
	ld c,(ix+04bh)		;6de2   ; la energia del ultimo aviso, a la izquierda
	cp c			;6de5   ; la misma que en el ultimo aviso?
	ret z			;6de6
	ld (ix+04bh),a		;6de7   ; la energia del ultimo aviso, a la izquierda
	ld a,088h		;6dea   ; sonido 88: poca energia
	ld (0e300h),a		;6dec
	ret			;6def

; ----------------------------------------------------------------------
; =====  El rotulo de Sega  =====
; ----------------------------------------------------------------------
rotulo_sega:		; 24 caracteres, en tres filas de ocho
	ld de,06ec5h		;6df0   ; datos: dibujos sega
	ld hl,00e40h		;6df3   ; dibujos, tercio 2, caracter C8
	ld bc,000c0h		;6df6   ; 192 bytes
	call copia		;6df9
	ld de,06e4dh		;6dfc   ; datos: nombres sega
	ld hl,0392bh		;6dff   ; fila 9, columna 11
	ld bc,00308h		;6e02   ; 3 filas de 8
	jp bloque		;6e05
anima_rotulo:		; Mueve los colores; a los 128 cuadros pone 0xE040 a 1
	ld hl,0e040h		;6e08   ; la animacion del rotulo: 0, empezar; 1, terminada
	ld a,(hl)			;6e0b
	dec a			;6e0c   ; vale 1?
	ret z			;6e0d   ; ya ha terminado
	dec (hl)			;6e0e
	jp m,colores_rotulo		;6e0f   ; sigue
	ld (hl),001h		;6e12   ; se acabo
	ret			;6e14
colores_rotulo:		; 72 vueltas distintas
	ld hl,0e041h		;6e15   ; por que color va
	ld a,(hl)			;6e18
	inc (hl)			;6e19
	cp 048h		;6e1a   ; 72
	jr c,pon_colores_rotulo		;6e1c
	ld (hl),000h		;6e1e
pon_colores_rotulo:		; A la VRAM
	ld h,000h		;6e20
	ld l,a			;6e22
	ld de,06e65h		;6e23   ; datos: colores sega
	add hl,de			;6e26
	ld de,02e40h		;6e27   ; colores, tercio 2, caracter C8
	ex de,hl			;6e2a
	call direccion_vram		;6e2b
	call puerto_en_c		;6e2e
	ld b,003h		;6e31   ; tres filas
fila_de_rotulo:		; Tres filas
	push bc			;6e33
	ld b,008h		;6e34   ; ocho caracteres
letra_de_rotulo:		; Ocho caracteres iguales
	push bc			;6e36
	push de			;6e37
	ld b,008h		;6e38
color_de_rotulo:		; Ocho lineas
	ld a,(de)			;6e3a
	inc de			;6e3b
	out (c),a		;6e3c   ; a la VRAM
	djnz color_de_rotulo		;6e3e
	pop de			;6e40
	pop bc			;6e41
	djnz letra_de_rotulo		;6e42
	ld hl,00008h		;6e44   ; la fila siguiente empieza ocho colores mas alla
	add hl,de			;6e47
	ex de,hl			;6e48
	pop bc			;6e49
	djnz fila_de_rotulo		;6e4a
	ret			;6e4c

; ----------------------------------------------------------------------
; DATOS nombres_sega: Tres filas de ocho caracteres
;   0x6e4d..0x6e65  (24 bytes)
DATA_nombres_sega:
	defb 0c8h,0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh	; 6e4d  ........
	defb 0d0h,0d1h,0d2h,0d3h,0d4h,0d5h,0d6h,0d7h	; 6e55  ........
	defb 0d8h,0d9h,0dah,0dbh,0dch,0ddh,0deh,0dfh	; 6e5d  ........

; ----------------------------------------------------------------------
; DATOS colores_sega: La tira de colores que corre por las letras
;   0x6e65..0x6ec5  (96 bytes)
DATA_colores_sega:
	defb 040h,040h,040h,050h,050h,050h,070h,070h	; 6e65  @@@PPPpp
	defb 070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,030h	; 6e6d  p......0
	defb 030h,030h,020h,020h,020h,0c0h,0c0h,0c0h	; 6e75  00   ...
	defb 0c0h,0c0h,0c0h,020h,020h,020h,030h,030h	; 6e7d  ...   00
	defb 030h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,090h	; 6e85  0.......
	defb 090h,090h,080h,080h,080h,060h,060h,060h	; 6e8d  .....```
	defb 060h,060h,060h,080h,080h,080h,090h,090h	; 6e95  ```.....
	defb 090h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,070h	; 6e9d  .......p
	defb 070h,070h,050h,050h,050h,040h,040h,040h	; 6ea5  ppPPP@@@
	defb 040h,040h,040h,050h,050h,050h,070h,070h	; 6ead  @@@PPPpp
	defb 070h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,030h	; 6eb5  p......0
	defb 030h,030h,020h,020h,020h,0c0h,0c0h,0c0h	; 6ebd  00   ...

; ----------------------------------------------------------------------
; DATOS dibujos_sega: SEGA y la marca registrada
;   0x6ec5..0x6f85  (192 bytes)
DATA_dibujos_sega:
	defb 000h,00fh,03fh,07fh,078h,0f7h,0efh,0efh	; 6ec5  ..?.x...
	defb 000h,0feh,0feh,0feh,000h,0feh,0feh,0feh	; 6ecd  ........
	defb 000h,00fh,03fh,07fh,078h,0f7h,0efh,0efh	; 6ed5  ..?.x...
	defb 000h,0f8h,0f8h,0f9h,001h,0fbh,0fbh,0fbh	; 6edd  ........
	defb 000h,03fh,0ffh,0ffh,0e0h,0dfh,0bfh,0bfh	; 6ee5  .?......
	defb 000h,0f8h,0f8h,0f8h,000h,0f8h,0f8h,0f8h	; 6eed  ........
	defb 000h,006h,00fh,01fh,01fh,039h,036h,036h	; 6ef5  .....966
	defb 01ch,022h,05dh,0d5h,0d9h,0d5h,0e2h,0fch	; 6efd  ."].....
	defb 0eeh,0efh,0efh,0f7h,078h,07fh,03fh,00fh	; 6f05  ....x.?.
	defb 000h,0e0h,0f8h,0fch,03ch,0deh,0eeh,0eeh	; 6f0d  ....<...
	defb 0eeh,0efh,0efh,0efh,0e0h,0efh,0efh,0efh	; 6f15  ........
	defb 003h,0f3h,0f3h,0f3h,003h,0f3h,0f3h,0f3h	; 6f1d  ........
	defb 0b8h,0b7h,0b7h,0b7h,0b0h,0b7h,0b7h,0b7h	; 6f25  ........
	defb 000h,0f8h,0f8h,0f8h,018h,0d8h,0d9h,0d9h	; 6f2d  ........
	defb 076h,06fh,06fh,0efh,0d9h,0d9h,0d9h,0b0h	; 6f35  voo.....
	defb 0e0h,060h,060h,070h,0b0h,0b0h,0b8h,0d8h	; 6f3d  .``p....
	defb 000h,0ffh,0ffh,0ffh,000h,0ffh,0ffh,0ffh	; 6f45  ........
	defb 0eeh,0eeh,0eeh,0deh,03ch,0fch,0f8h,0e0h	; 6f4d  ....<...
	defb 0eeh,0efh,0efh,0f7h,078h,07fh,03fh,00fh	; 6f55  ....x.?.
	defb 003h,0fbh,0fbh,0fbh,001h,0f9h,0f8h,0f8h	; 6f5d  ........
	defb 0b8h,0bfh,0bfh,0dfh,0e0h,0ffh,0ffh,03fh	; 6f65  .......?
	defb 0d9h,0dbh,0dbh,0dbh,01fh,0feh,0feh,0feh	; 6f6d  ........
	defb 0b0h,0bfh,06fh,06fh,060h,0cfh,0cfh,0cfh	; 6f75  ..oo`...
	defb 0d8h,0dch,0ech,0ech,00eh,0feh,0feh,0feh	; 6f7d  ........

; ======================================================================
; CODIGO 0x6f85..0x701d  (152 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El motor de sonido  =====
; ----------------------------------------------------------------------
suena:		; Una vez por cuadro: hasta cinco voces sobre los tres canales
	call mira_peticion		;6f85
	call quien_calla		;6f88   ; los efectos callan a la musica de su canal
	ld ix,0e304h		;6f8b   ; la primera ficha de voz
	ld b,005h		;6f8f   ; cinco fichas de 28 bytes
una_voz:		; Bit 7: esta sonando
	push bc			;6f91
	bit 7,(ix+000h)		;6f92   ; las marcas de la voz
	call nz,toca_voz		;6f96
	ld de,0001ch		;6f99   ; 28 bytes
	add ix,de		;6f9c
	pop bc			;6f9e
	djnz una_voz		;6f9f
	ret			;6fa1
quien_calla:		; Dos efectos, sobre las dos voces de dos fichas antes
	ld c,000h		;6fa2
	ld b,002h		;6fa4
	ld hl,0e33ch		;6fa6   ; dos fichas de 28 bytes antes de la cuarta voz
	ld de,0001ch		;6fa9
mira_efecto:		; Suena?
	add hl,de			;6fac
	bit 7,(hl)		;6fad   ; suena el efecto?
	jp nz,calla_musica		;6faf
	push hl			;6fb2
	push de			;6fb3
	or a			;6fb4
	ld de,00038h		;6fb5
	sbc hl,de		;6fb8   ; dos fichas antes
	res 2,(hl)		;6fba   ; la voz de musica vuelve a oirse
	jp otro_efecto		;6fbc
calla_musica:		; Bit 2: la voz sigue, pero no se escribe
	push hl			;6fbf
	push de			;6fc0
	or a			;6fc1
	ld de,00038h		;6fc2
	sbc hl,de		;6fc5   ; dos fichas antes
	set 2,(hl)		;6fc7   ; la musica se calla
otro_efecto:		; El siguiente
	pop de			;6fc9
	pop hl			;6fca
	djnz mira_efecto		;6fcb
	ret			;6fcd
mira_peticion:		; 0xE300: 80, nada; 81 a 8C, un sonido; cualquier otra cosa, silencio
	ld a,(0e300h)		;6fce   ; la peticion de sonido
	bit 7,a		;6fd1   ; sin el bit 7: silencio
	jp z,silencio		;6fd3
	cp 08dh		;6fd6   ; no hay mas de doce
	jp nc,silencio		;6fd8
	and 07fh		;6fdb   ; cual
	ret z			;6fdd
	push af			;6fde
	call prioridad		;6fdf   ; la prioridad
	pop af			;6fe2
	ld c,a			;6fe3
	ld b,000h		;6fe4
	ld hl,07025h		;6fe6   ; la rutina de cada uno
	add hl,bc			;6fe9   ; dos bytes por entrada
	add hl,bc			;6fea
	ld a,(hl)			;6feb   ; la palabra de la tabla, a HL
	inc hl			;6fec
	ld h,(hl)			;6fed
	ld l,a			;6fee
	jp (hl)			;6fef   ; a su rutina
prioridad:		; Las musicas cortan todo; un efecto, solo si vale tanto como el que suena
	cp 005h		;6ff0   ; hasta el 4 son musicas
	jp nc,prioridad_efecto		;6ff2
	ld c,0b8h		;6ff5   ; tono en los tres canales, sin ruido
	call mezclador		;6ff7
	call silencio		;6ffa
	ret			;6ffd
prioridad_efecto:		; La tabla
	sub 005h		;6ffe
	ld c,a			;7000
	ld b,000h		;7001
	ld hl,0701dh		;7003   ; datos: prioridades
	add hl,bc			;7006
	ld a,(hl)			;7007   ; la suya
	ld hl,0e301h		;7008   ; la prioridad del efecto que suena
	or a			;700b
	jp z,entra_efecto		;700c   ; cero: siempre
	cp (hl)			;700f   ; el que suena vale mas?
	jp c,no_entra		;7010
entra_efecto:		; Y se apunta
	ld (hl),a			;7013
	call calla_psg		;7014
	ret			;7017
no_entra:		; Se ignora
	pop af			;7018
	pop hl			;7019
	jp peticion_atendida		;701a

; ----------------------------------------------------------------------
; DATOS prioridades: De los sonidos 85 a 8C
;   0x701d..0x7025  (8 bytes)
DATA_prioridades:
	defb 000h,003h,001h,002h,004h,000h,000h,001h	; 701d  ........

; ----------------------------------------------------------------------
; DATOS tabla_sonidos: La rutina de cada peticion, de la 80 a la 8C
;   0x7025..0x703f  (26 bytes)
DATA_tabla_sonidos:
	defw 070c8h,0703fh,07045h,0704bh,07051h	; 7025
	defw 07057h,07060h,07066h,0706ch,07077h	; 702f
	defw 07082h,07090h,0709bh	; 7039  -> pide_8A pide_8B pide_8C

; ======================================================================
; CODIGO 0x703f..0x71b3  (372 bytes)
; ======================================================================


pide_81:		; La musica del combate
	ld hl,0748eh		;703f   ; datos: ficha 81 combate
	jp a_las_musicas		;7042
pide_82:		; El final
	ld hl,075fch		;7045   ; datos: ficha 82 final
	jp a_las_musicas		;7048
pide_83:		; El titulo
	ld hl,07683h		;704b   ; datos: ficha 83 titulo
	jp a_las_musicas		;704e
pide_84:		; La de 85 sin callar antes lo demas; no la pide nadie
	ld hl,07701h		;7051   ; datos: ficha 84 se van
	jp a_las_musicas		;7054
pide_85:		; Se va el perdedor
	call silencio		;7057
	ld hl,07701h		;705a   ; datos: ficha 84 se van
	jp a_las_musicas		;705d
pide_86:		; Un punto
	ld hl,07900h		;7060   ; datos: ficha 86 punto
	jp a_los_efectos		;7063
pide_87:		; Falla
	ld hl,07929h		;7066   ; datos: ficha 87 falla
	jp al_ultimo_efecto		;7069
pide_88:		; Poca energia
	ld c,0b8h		;706c   ; sin ruido
	call mezclador		;706e
	ld hl,07940h		;7071   ; datos: ficha 88 poca energia
	jp a_los_efectos		;7074
pide_89:		; Quedan segundos
	ld c,0b8h		;7077
	call mezclador		;7079
	ld hl,07958h		;707c   ; datos: ficha 89 quedan segundos
	jp a_los_efectos		;707f
pide_8A:		; Fin del combate
	ld c,0b8h		;7082
	call mezclador		;7084
	call silencio		;7087
	ld hl,07982h		;708a   ; datos: ficha 8A fin del combate
	jp a_las_musicas		;708d
pide_8B:		; Se cuentan puntos
	ld c,0b8h		;7090
	call mezclador		;7092
	ld hl,079cbh		;7095   ; datos: ficha 8B cuenta puntos
	jp al_ultimo_efecto		;7098
pide_8C:		; Chocan las espadas
	ld hl,079d8h		;709b   ; datos: ficha 8C espadas
	jp a_los_efectos		;709e
a_las_musicas:		; Desde la primera ficha
	ld de,0e304h		;70a1   ; la primera ficha de voz
	jr carga_sonido		;70a4
a_los_efectos:		; Desde la cuarta
	ld de,0e358h		;70a6   ; la cuarta ficha: los efectos
	jr carga_sonido		;70a9
al_ultimo_efecto:		; La quinta
	ld de,0e374h		;70ab   ; la quinta
carga_sonido:		; Cuantas voces, y nueve bytes de cada una
	ld b,(hl)			;70ae   ; cuantas voces
	inc hl			;70af
carga_voz:		; Una
	push bc			;70b0
	ld bc,00009h		;70b1
	ldir		;70b4   ; los nueve bytes
	ld a,01ch		;70b6   ; la pila de la voz empieza en 28
	ld (de),a			;70b8
	inc de			;70b9
	ld a,001h		;70ba   ; dura un cuadro: en el siguiente se lee
	ld (de),a			;70bc
	inc de			;70bd
	xor a			;70be
	ld b,011h		;70bf
limpia_voz:		; El resto a cero
	ld (de),a			;70c1
	inc de			;70c2
	djnz limpia_voz		;70c3
	pop bc			;70c5
	djnz carga_voz		;70c6
peticion_atendida:		; 80: nada
	ld a,080h		;70c8   ; sonido 80: nada
	ld (0e300h),a		;70ca   ; pedido atendido
	ret			;70cd
toca_voz:		; Un cuadro de una voz
	ld e,(ix+00ch)		;70ce   ; los cuadros que lleva
	ld d,(ix+00dh)		;70d1   ; su byte alto
	inc de			;70d4   ; los cuadros que lleva la nota
	ld (ix+00ch),e		;70d5   ; los cuadros que lleva
	ld (ix+00dh),d		;70d8   ; su byte alto
	ld l,(ix+00ah)		;70db   ; lo que dura la nota
	ld h,(ix+00bh)		;70de   ; su byte alto
	or a			;70e1
	sbc hl,de		;70e2   ; ha llegado al final?
	call z,lee_partitura		;70e4   ; se acaba: otra
	ld e,(ix+010h)		;70e7   ; el periodo de la nota
	ld d,(ix+011h)		;70ea   ; su byte alto
	ld a,e			;70ed   ; periodo cero: silencio
	or d			;70ee
	jr nz,con_nota		;70ef   ; silencio
	ld (ix+016h),000h		;70f1   ; el volumen de este cuadro
	jp pon_volumen		;70f5
con_nota:		; El tono de este cuadro
	bit 5,(ix+000h)		;70f8   ; las marcas de la voz
	jr nz,desliza		;70fc   ; bit 5: se desliza de una nota a otra
	ld a,(ix+006h)		;70fe   ; la lista de vibrato
	or a			;7101   ; lleva vibrato?
	jr nz,con_vibrato		;7102
	ld (ix+012h),e		;7104   ; el periodo de este cuadro
	ld (ix+013h),d		;7107   ; su byte alto
	jp volumen		;710a
palabra_menos_uno:		; HL = la entrada A de una tabla que empieza en 1
	dec a			;710d
	ld c,a			;710e
	ld b,000h		;710f
	add hl,bc			;7111   ; dos bytes por entrada
	add hl,bc			;7112
	ld a,(hl)			;7113   ; la palabra de la tabla, a HL
	inc hl			;7114
	ld h,(hl)			;7115
	ld l,a			;7116
	ret			;7117
con_vibrato:		; Suma lo que diga la lista de vibrato
	ld hl,07ac6h		;7118   ; datos: tabla vibratos
	call palabra_menos_uno		;711b
	call lee_vibrato		;711e
	jr volumen		;7121
desliza:		; La parte que toca de la diferencia entre las dos notas
	push de			;7123
	ld l,(ix+014h)		;7124   ; el periodo al que va
	ld h,(ix+015h)		;7127   ; su byte alto
	or a			;712a
	sbc hl,de		;712b   ; la diferencia
	push af			;712d
	ld a,l			;712e
	jp p,desliza_cuanto		;712f
	neg		;7132   ; sin signo
desliza_cuanto:		; Diferencia por cuadros, entre lo que dura
	ld h,a			;7134
	ld e,(ix+00ch)		;7135   ; los cuadros que lleva
	call multiplica		;7138
	ld e,(ix+00ah)		;713b   ; lo que dura la nota
	call divide		;713e
	ld e,a			;7141
	ld d,000h		;7142   ; y otra vez con signo
	pop af			;7144
	ld a,e			;7145
	jp p,desliza_pon		;7146
	neg		;7149
	jr z,desliza_pon		;714b
	dec d			;714d
	ld e,a			;714e
desliza_pon:		; El periodo de ahora
	pop hl			;714f
	add hl,de			;7150   ; sumada a la nota
	ex de,hl			;7151
	ld (ix+012h),e		;7152   ; el periodo de este cuadro
	ld (ix+013h),d		;7155   ; su byte alto
	ld a,(ix+006h)		;7158   ; la lista de vibrato
	or a			;715b
	jp nz,con_vibrato		;715c
volumen:		; Fijo, o el de una lista
	ld a,(ix+007h)		;715f   ; la lista de volumen
	or a			;7162   ; lista o fijo?
	jr nz,volumen_de_lista		;7163
	ld a,(ix+008h)		;7165   ; el volumen
	and 00fh		;7168
	ld (ix+016h),a		;716a   ; el volumen de este cuadro
	jr al_psg		;716d
volumen_de_lista:		; La lista
	res 7,a		;716f
	ld hl,07a02h		;7171   ; datos: tabla volumenes
	call palabra_menos_uno		;7174
	call lee_lista_volumen		;7177
al_psg:		; El periodo
	bit 6,(ix+000h)		;717a   ; las marcas de la voz
	jr nz,pon_volumen		;717e   ; la voz de ruido no lo escribe
	ld hl,071b3h		;7180   ; datos: reg periodo bajo
	call registro_de_voz		;7183
	ld a,(ix+012h)		;7186   ; el periodo de este cuadro
	ld e,a			;7189
	ld a,c			;718a
	call escribe_psg		;718b
	ld hl,071b7h		;718e   ; datos: reg periodo alto
	call registro_de_voz		;7191
	ld a,c			;7194
	cp 006h		;7195   ; el canal de ruido solo tiene un byte
	jr z,pon_volumen		;7197
	ld a,(ix+013h)		;7199   ; su byte alto
	and 00fh		;719c   ; cuatro bits
	ld e,a			;719e
	ld a,c			;719f
	call escribe_psg		;71a0
pon_volumen:		; Y el volumen
	ld hl,071bbh		;71a3   ; datos: reg volumen
	call registro_de_voz		;71a6
	ld a,(ix+016h)		;71a9   ; el volumen de este cuadro
	and 01fh		;71ac
	ld e,a			;71ae
	ld a,c			;71af
	jp escribe_psg		;71b0

; ----------------------------------------------------------------------
; DATOS reg_periodo_bajo: Registro del PSG de cada voz: 0, 2, 4 y el 6 del
;   ruido
;   0x71b3..0x71b7  (4 bytes)
DATA_reg_periodo_bajo:
	defb 000h,002h,004h,006h	; 71b3

; ----------------------------------------------------------------------
; DATOS reg_periodo_alto: 1, 3, 5 y 6
;   0x71b7..0x71bb  (4 bytes)
DATA_reg_periodo_alto:
	defb 001h,003h,005h,006h	; 71b7

; ----------------------------------------------------------------------
; DATOS reg_volumen: 8, 9 y 10; el ruido suena por el canal C
;   0x71bb..0x71bf  (4 bytes)
DATA_reg_volumen:
	defb 008h,009h,00ah,00ah	; 71bb

; ======================================================================
; CODIGO 0x71bf..0x72da  (283 bytes)
; ======================================================================


lista_vuelve:		; Desde el principio de la lista
	ld (ix+00eh),a		;71bf   ; por donde va la lista de volumen
lee_lista_volumen:		; Dos valores por byte
	push hl			;71c2
	ld a,(ix+00eh)		;71c3   ; por donde va la lista de volumen
	srl a		;71c6   ; dos valores por byte
	push af			;71c8
	ld c,a			;71c9
	ld b,000h		;71ca
	add hl,bc			;71cc
	pop af			;71cd
	ld a,(hl)			;71ce   ; la pareja
	pop hl			;71cf
	jr c,suma_volumen		;71d0   ; el segundo
	rrca			;71d2   ; la cifra alta, abajo
	rrca			;71d3
	rrca			;71d4
	rrca			;71d5
	or a			;71d6
	jr z,lista_vuelve		;71d7   ; 0: vuelve a empezar
	cp 010h		;71d9   ; 1: quieta
	jr nz,lista_se_calla		;71db   ; 1: se queda en el anterior
	dec (ix+00eh)		;71dd   ; por donde va la lista de volumen
	jr lee_lista_volumen		;71e0
lista_se_calla:		; 2: en silencio
	cp 020h		;71e2   ; 2: muda
	jr z,volumen_cero		;71e4
suma_volumen:		; El de la voz menos quince mas este
	inc (ix+00eh)		;71e6   ; por donde va la lista de volumen
	or 0f0h		;71e9   ; el valor, en negativo
	add a,(ix+008h)		;71eb   ; el volumen
	inc a			;71ee
	jr c,volumen_listo		;71ef
volumen_cero:		; Mudo
	xor a			;71f1
volumen_listo:		; Lo guarda
	ld (ix+016h),a		;71f2   ; el volumen de este cuadro
	ret			;71f5
vibrato_vuelve:		; Desde el principio
	ld (ix+00fh),a		;71f6   ; por donde va la de vibrato
lee_vibrato:		; Dos valores por byte
	push hl			;71f9
	ld a,(ix+00fh)		;71fa   ; por donde va la de vibrato
	srl a		;71fd   ; dos valores por byte
	push af			;71ff
	ld c,a			;7200
	ld b,000h		;7201
	add hl,bc			;7203
	pop af			;7204
	ld a,(hl)			;7205   ; la pareja
	pop hl			;7206
	jr c,suma_vibrato		;7207   ; el segundo
	rrca			;7209   ; la cifra alta, abajo
	rrca			;720a
	rrca			;720b
	rrca			;720c
	or a			;720d
	jp z,vibrato_vuelve		;720e
	cp 010h		;7211   ; 1: quieto
	jr nz,suma_vibrato		;7213   ; FALLO: por aqui se salta la comprobacion del 2, que en la lista de volumen si se hace
	dec (ix+00fh)		;7215   ; por donde va la de vibrato
	jr lee_vibrato		;7218
resto_vibrato:		; Restos: nadie llega
	cp 020h		;721a
	ret z			;721c
suma_vibrato:		; Lo que se resta al periodo
	inc (ix+00fh)		;721d   ; por donde va la de vibrato
	cpl			;7220   ; el valor, en negativo
	and 00fh		;7221
	ld l,a			;7223
	ld h,000h		;7224
	ex de,hl			;7226
	add hl,de			;7227   ; el periodo, menos eso
	ld (ix+012h),l		;7228   ; el periodo de este cuadro
	ld (ix+013h),h		;722b   ; su byte alto
	ret			;722e
lee_partitura:		; La nota o la orden que viene
	ld e,(ix+003h)		;722f   ; por donde lee
	ld d,(ix+004h)		;7232   ; su byte alto
L_7235:
	ld a,(de)			;7235   ; el byte
	inc de			;7236
	cp 0e0h		;7237   ; de E0 en adelante, una orden
	jp nc,orden		;7239   ; E0 o mas: una orden
	bit 3,(ix+000h)		;723c   ; las marcas de la voz
	jr nz,periodo_crudo		;7240   ; bit 3: periodos en crudo
	or a			;7242
	jp p,pon_duracion		;7243   ; menos de 80: solo una duracion nueva
	sub 080h		;7246   ; 80: silencio; de 81 en adelante, una nota
	jr z,saca_periodo		;7248
	add a,(ix+005h)		;724a   ; el transporte
saca_periodo:		; De la tabla de notas
	ld hl,073ddh		;724d   ; datos: notas
	ld c,a			;7250
	ld b,000h		;7251
	add hl,bc			;7253   ; dos bytes por nota
	add hl,bc			;7254
	ld a,(hl)			;7255
	ld (ix+010h),a		;7256   ; el periodo de la nota
	inc hl			;7259
	ld a,(hl)			;725a
	ld (ix+011h),a		;725b   ; su byte alto
	bit 5,(ix+000h)		;725e   ; las marcas de la voz
	jr z,misma_duracion		;7262   ; sin deslizar
	ld a,(de)			;7264   ; la nota a la que va
	inc de			;7265
	sub 080h		;7266
	add a,(ix+005h)		;7268   ; el transporte
	ld hl,073ddh		;726b   ; datos: notas
	ld c,a			;726e
	ld b,000h		;726f
	add hl,bc			;7271   ; dos bytes por nota
	add hl,bc			;7272
	ld a,(hl)			;7273
	ld (ix+014h),a		;7274   ; el periodo al que va
	inc hl			;7277
	ld a,(hl)			;7278
	ld (ix+015h),a		;7279   ; su byte alto
sigue_duracion:		; La duracion
	ld a,(de)			;727c
L_727D:
	inc de			;727d
pon_duracion:		; Por el compas
	push de			;727e
	ld h,a			;727f
	ld e,(ix+002h)		;7280   ; el compas
	call multiplica		;7283
	pop de			;7286
	ld (ix+00ah),l		;7287   ; lo que dura la nota
	ld (ix+00bh),h		;728a   ; su byte alto
empieza_nota:		; Las listas, desde el principio
	xor a			;728d
	ld (ix+00eh),a		;728e   ; por donde va la lista de volumen
	ld (ix+00fh),a		;7291   ; por donde va la de vibrato
	ld (ix+003h),e		;7294   ; por donde lee
	ld (ix+004h),d		;7297   ; su byte alto
	xor a			;729a
	ld (ix+00ch),a		;729b   ; los cuadros que lleva
	ld (ix+00dh),a		;729e   ; su byte alto
	ret			;72a1
periodo_crudo:		; Dos bytes
	ld (ix+011h),a		;72a2   ; su byte alto
	ld a,(de)			;72a5
	inc de			;72a6
	ld (ix+010h),a		;72a7   ; el periodo de la nota
	bit 5,(ix+000h)		;72aa   ; las marcas de la voz
	jr z,sigue_duracion		;72ae   ; sin deslizar
	ld a,(de)			;72b0
	inc de			;72b1
	ld (ix+015h),a		;72b2   ; su byte alto
	ld a,(de)			;72b5
	inc de			;72b6
	ld (ix+014h),a		;72b7   ; el periodo al que va
	jr sigue_duracion		;72ba
misma_duracion:		; Si lo que viene es otra nota, dura como la anterior
	ld a,(de)			;72bc   ; lo que viene
	or a			;72bd
	jp p,L_727D		;72be
	jr empieza_nota		;72c1
orden:		; De E0 a ED
	ld hl,orden_hecha		;72c3
	push hl			;72c6   ; al acabar
	and 01fh		;72c7   ; cual
	ld hl,072dah		;72c9   ; datos: tabla ordenes
	ld c,a			;72cc
	ld b,000h		;72cd
	add hl,bc			;72cf
	add hl,bc			;72d0
	ld a,(hl)			;72d1   ; la palabra de la tabla, a HL
	inc hl			;72d2
	ld h,(hl)			;72d3
	ld l,a			;72d4
	jp (hl)			;72d5   ; a su rutina
orden_hecha:		; El byte siguiente
	inc de			;72d6
	jp L_7235		;72d7

; ----------------------------------------------------------------------
; DATOS tabla_ordenes: Las catorce ordenes
;   0x72da..0x72f6  (28 bytes)
DATA_tabla_ordenes:
	defw 072f6h,072fbh,0732fh,07300h,07307h,07311h,07317h	; 72da
	defw 0731dh,07323h,07329h,07341h,0735ch,0736fh,0730ch	; 72e8

; ======================================================================
; CODIGO 0x72f6..0x73d9  (227 bytes)
; ======================================================================


orden_E0:		; El compas
	ld a,(de)			;72f6
	ld (ix+002h),a		;72f7   ; el compas
	ret			;72fa
orden_E1:		; El volumen
	ld a,(de)			;72fb
	ld (ix+008h),a		;72fc   ; el volumen
	ret			;72ff
orden_E3:		; Pone el ruido en el canal C
	ld c,09ch		;7300   ; ruido en el canal C, tono en A y B
	call mezclador		;7302
	dec de			;7305
	ret			;7306
orden_E4:		; La lista de volumen
	ld a,(de)			;7307
	ld (ix+007h),a		;7308   ; la lista de volumen
	ret			;730b
orden_ED:		; La lista de vibrato
	ld a,(de)			;730c
	ld (ix+006h),a		;730d   ; la lista de vibrato
	ret			;7310
orden_E5:		; Salta
	ex de,hl			;7311
	ld e,(hl)			;7312   ; la direccion
	inc hl			;7313
	ld d,(hl)			;7314
	dec de			;7315
	ret			;7316
orden_E6:		; A deslizar
	set 5,(ix+000h)		;7317   ; las marcas de la voz
	dec de			;731b
	ret			;731c
orden_E7:		; Sin deslizar
	res 5,(ix+000h)		;731d   ; las marcas de la voz
	dec de			;7321
	ret			;7322
orden_E8:		; Periodos en crudo
	set 3,(ix+000h)		;7323   ; las marcas de la voz
	dec de			;7327
	ret			;7328
orden_E9:		; Notas
	res 3,(ix+000h)		;7329   ; las marcas de la voz
	dec de			;732d
	ret			;732e
orden_E2:		; Fin de la voz
	call calla_canal		;732f
	xor a			;7332
	ld (0e301h),a		;7333   ; la prioridad del efecto que suena
	ld (ix+000h),a		;7336   ; las marcas de la voz
	ld c,0b8h		;7339   ; sin ruido
	call mezclador		;733b
	pop hl			;733e
	pop hl			;733f   ; no vuelve a la voz
	ret			;7340
orden_EA:		; Llama a otro trozo
	ld a,(de)			;7341
	ld c,a			;7342
	inc de			;7343
	ld a,(de)			;7344
	ld b,a			;7345
	push bc			;7346
	push ix		;7347
	pop hl			;7349   ; la pila de la voz baja dos
	dec (ix+009h)		;734a   ; la pila de la voz
	ld c,(ix+009h)		;734d   ; la pila de la voz
	dec (ix+009h)		;7350   ; la pila de la voz
	ld b,000h		;7353
	add hl,bc			;7355
	ld (hl),d			;7356   ; donde seguir a la vuelta
	dec hl			;7357
	ld (hl),e			;7358
	pop de			;7359
	dec de			;735a
	ret			;735b
orden_EB:		; Vuelve
	push ix		;735c
	pop hl			;735e
	ld c,(ix+009h)		;735f   ; la pila de la voz
	ld b,000h		;7362
	add hl,bc			;7364
	ld e,(hl)			;7365   ; donde seguir
	inc hl			;7366
	ld d,(hl)			;7367
	inc (ix+009h)		;7368   ; la pila de la voz
	inc (ix+009h)		;736b   ; la pila de la voz
	ret			;736e
orden_EC:		; Repite: que cuenta, cuantas veces y donde
	ld a,(de)			;736f
	inc de			;7370
	add a,017h		;7371   ; cada repeticion tiene su cuenta
	ld c,a			;7373
	ld b,000h		;7374
	push ix		;7376
	pop hl			;7378
	add hl,bc			;7379
	ld a,(hl)			;737a   ; la primera vez
	or a			;737b   ; empezada?
	jr nz,L_7380		;737c
	ld a,(de)			;737e
repite_cuenta:		; Una menos
	ld (hl),a			;737f
L_7380:
	inc de			;7380
	dec (hl)			;7381   ; una menos
	jp nz,orden_E5		;7382   ; aun quedan: salta
	inc de			;7385
	ret			;7386
mezclador:		; El registro 7 con C
	push de			;7387
	ld a,007h		;7388
	ld e,c			;738a
	call escribe_psg		;738b
	pop de			;738e
	ret			;738f
registro_de_voz:		; C, el registro que toca al canal
	ld a,(ix+001h)		;7390   ; el canal
	and 00fh		;7393   ; cuatro bits
	ld c,a			;7395
	ld b,000h		;7396
	add hl,bc			;7398
	ld c,(hl)			;7399   ; el que toca
	ret			;739a
calla_canal:		; Volumen cero. No la llama nadie
	ld hl,071bbh		;739b   ; datos: reg volumen
	call registro_de_voz		;739e
	ld a,c			;73a1
	ld e,000h		;73a2
escribe_psg:		; E al registro A, si la voz no esta callada
	bit 2,(ix+000h)		;73a4   ; las marcas de la voz
	ret nz			;73a8
	call 00093h		;73a9   ; BIOS WRTPSG - Writes data to PSG-register
	di			;73ac
	ret			;73ad
silencio:		; Las cinco fichas a cero
	ld hl,0e304h		;73ae   ; la primera ficha de voz
	ld de,0e305h		;73b1   ; el byte siguiente
	ld bc,0008bh		;73b4
	ld (hl),000h		;73b7
	ldir		;73b9   ; y se copia
calla_psg:		; Tres volumenes a cero
	ld b,003h		;73bb
	ld a,008h		;73bd   ; del 8 al 10
calla_uno:		; Uno
	ld e,000h		;73bf
	push af			;73c1
	call escribe_psg		;73c2
	pop af			;73c5
	inc a			;73c6
	djnz calla_uno		;73c7
	ret			;73c9
calla_psg_vieja:		; Lo mismo que 0x73BB. No la llama nadie
	ld b,003h		;73ca
	ld a,008h		;73cc
calla_uno_vieja:		; Uno
	ld e,000h		;73ce
	push af			;73d0
	call 00093h		;73d1   ; BIOS WRTPSG - Writes data to PSG-register
	pop af			;73d4
	inc a			;73d5
	djnz calla_uno_vieja		;73d6
	ret			;73d8

; ----------------------------------------------------------------------
; DATOS bytes_sn76489: 9F BF DF FF, que es como se calla el chip de sonido
;   SN76489 de los ordenadores y maquinas de Sega; un MSX no lo tiene. No los
;   lee nadie
;   0x73d9..0x73dd  (4 bytes)
DATA_bytes_sn76489:
	defb 09fh,0bfh,0dfh,0ffh	; 73d9

; ----------------------------------------------------------------------
; DATOS notas: Los periodos: la 0 es silencio y luego 72 notas, seis octavas
;   desde el do mas grave
;   0x73dd..0x746f  (146 bytes)
DATA_notas:
	defw 00000h	; 73dd
	defw 003ffh,003c7h,00390h,0035dh,0032dh,002ffh,002d4h,002abh,00285h,00261h,0023fh,0021eh	; 73df
	defw 00200h,001e3h,001c8h,001afh,00196h,00180h,0016ah,00156h,00143h,00130h,0011fh,0010fh	; 73f7
	defw 00100h,000f2h,000e4h,000d7h,000cbh,000c0h,000b5h,000abh,000a1h,00098h,00090h,00088h	; 740f
	defw 00080h,00079h,00072h,0006ch,00066h,00060h,0005bh,00055h,00051h,0004ch,00048h,00044h	; 7427
	defw 00040h,0003ch,00039h,00036h,00033h,00030h,0002dh,0002bh,00028h,00026h,00024h,00022h	; 743f
	defw 00020h,0001eh,0001ch,0001bh,00019h,00018h,00017h,00015h,00014h,00013h,00012h,00011h	; 7457

; ======================================================================
; CODIGO 0x746f..0x748e  (31 bytes)
; ======================================================================


multiplica:		; HL = H x E
	ld d,000h		;746f
	ld l,d			;7471
	ld b,008h		;7472
multiplica_bit:		; Ocho bits
	add hl,hl			;7474   ; por ocho
	jr nc,multiplica_sigue		;7475
	add hl,de			;7477
multiplica_sigue:		; El siguiente
	djnz multiplica_bit		;7478
	ret			;747a
divide:		; HL / E, a A
	ld b,008h		;747b
divide_bit:		; Ocho bits
	adc hl,hl		;747d   ; un bit mas
	ld a,h			;747f
	jr c,L_7485		;7480
	cp e			;7482   ; cabe?
	jr c,L_7488		;7483
L_7485:
	sub e			;7485   ; se resta
	ld h,a			;7486
	or a			;7487
L_7488:
	djnz divide_bit		;7488
	ld a,l			;748a
	rla			;748b
	cpl			;748c   ; el cociente, del reves
	ret			;748d

; ----------------------------------------------------------------------
; DATOS ficha_81_combate: Sonido 81, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0x748e..0x74aa  (28 bytes)
DATA_ficha_81_combate:
	defb 003h	; 748e
	defb 080h,020h	; 748f
	defb 006h	; 7491
	defw 074aah	; 7492  -> DATA_partitura_81
	defb 000h,000h,00ch,00ch	; 7494
	defb 080h,021h,006h,05fh	; 7498
	defb 075h,000h,000h,00dh	; 749c
	defb 00dh,080h,022h,006h	; 74a0
	defb 038h,075h,000h,000h	; 74a4
	defb 00ch,00dh	; 74a8

; ----------------------------------------------------------------------
; DATOS partitura_81: La partitura del sonido 81
;   0x74aa..0x75fc  (338 bytes)
DATA_partitura_81:
	defb 080h,002h	; 74aa
	defb 0a5h	; 74ac
	defb 0a2h	; 74ad
	defb 0a0h,004h	; 74ae
	defb 080h,002h	; 74b0
	defb 09bh	; 74b2
	defb 09dh	; 74b3
	defb 080h	; 74b4
	defb 0a5h	; 74b5
	defb 0a2h	; 74b6
	defb 0a0h,004h	; 74b7
	defb 080h,002h	; 74b9
	defb 09bh	; 74bb
	defb 09dh	; 74bc
	defb 080h	; 74bd
	defb 0a0h	; 74be
	defb 0a0h	; 74bf
	defb 0a0h	; 74c0
	defb 080h	; 74c1
	defb 0a4h	; 74c2
	defb 0a4h	; 74c3
	defb 0a4h	; 74c4
	defb 080h	; 74c5
	defb 0a5h	; 74c6
	defb 0a2h	; 74c7
	defb 0a0h	; 74c8
	defb 0a5h,008h	; 74c9
	defb 099h,004h	; 74cb
	defb 09bh,002h	; 74cd
	defb 09dh	; 74cf
	defb 080h	; 74d0
	defb 0a5h,004h	; 74d1
	defb 0a2h,002h	; 74d3
	defb 0a0h	; 74d5
	defb 09dh	; 74d6
	defb 09dh	; 74d7
	defb 080h,004h	; 74d8
	defb 099h,002h	; 74da
	defb 09bh	; 74dc
	defb 09dh	; 74dd
	defb 09bh,008h	; 74de
	defb 09dh,004h	; 74e0
	defb 09eh	; 74e2
	defb 0a0h,00ch	; 74e3
	defb 09eh,002h	; 74e5
	defb 09dh	; 74e7
	defb 09eh,006h	; 74e8
	defb 0a2h	; 74ea
	defb 0a5h,004h	; 74eb
	defb 0a4h	; 74ed
	defb 0a2h	; 74ee
	defb 080h,002h	; 74ef
	defb 09eh	; 74f1
	defb 0a2h	; 74f2
	defb 09eh	; 74f3
	defb 0a0h,004h	; 74f4
	defb 09eh	; 74f6
	defb 09dh	; 74f7
	defb 09bh,002h	; 74f8
	defb 0a0h,004h	; 74fa
	defb 0a0h,002h	; 74fc
	defb 09eh,004h	; 74fe
	defb 09dh	; 7500
	defb 09bh	; 7501
	defb 09dh,010h	; 7502
	defb 0ech,000h,002h,0cbh,074h	; 7504
	defb 09dh,002h	; 7509
	defb 099h	; 750b
	defb 080h	; 750c
	defb 099h	; 750d
	defb 080h	; 750e
	defb 099h	; 750f
	defb 09bh	; 7510
	defb 09dh	; 7511
	defb 09eh,00ch	; 7512
	defb 09eh,002h	; 7514
	defb 09dh	; 7516
	defb 09bh,00eh	; 7517
	defb 099h,002h	; 7519
	defb 09dh,010h	; 751b
	defb 09dh,002h	; 751d
	defb 099h	; 751f
	defb 080h	; 7520
	defb 099h	; 7521
	defb 080h	; 7522
	defb 099h	; 7523
	defb 09bh	; 7524
	defb 09dh	; 7525
	defb 09eh,00ch	; 7526
	defb 09eh,002h	; 7528
	defb 09dh	; 752a
	defb 09bh,010h	; 752b
	defb 0a0h,004h	; 752d
	defb 09eh,001h	; 752f
	defb 09dh	; 7531
	defb 09bh	; 7532
	defb 099h,009h	; 7533
	defb 0e5h,0cbh,074h	; 7535
	defb 080h,002h	; 7538
	defb 09dh,006h	; 753a
	defb 080h,002h	; 753c
	defb 099h,006h	; 753e
	defb 080h,002h	; 7540
	defb 09dh,006h	; 7542
	defb 080h,002h	; 7544
	defb 099h,006h	; 7546
	defb 080h,002h	; 7548
	defb 09bh	; 754a
	defb 09bh	; 754b
	defb 09bh	; 754c
	defb 080h	; 754d
	defb 0a0h	; 754e
	defb 0a0h	; 754f
	defb 0a0h	; 7550
	defb 080h	; 7551
	defb 09dh,006h	; 7552
	defb 09dh,008h	; 7554
	defb 080h,002h	; 7556
	defb 0e1h,008h	; 7558
	defb 0edh,003h	; 755a
	defb 0e5h,0cbh,074h	; 755c
	defb 0eah,0a8h,075h	; 755f
	defb 0eah,0a8h,075h	; 7562
	defb 0eah,0e0h,075h	; 7565
	defb 081h,001h	; 7568
	defb 081h,002h	; 756a
	defb 081h,001h	; 756c
	defb 088h,002h	; 756e
	defb 085h	; 7570
	defb 081h,004h	; 7571
	defb 081h	; 7573
	defb 0eah,0a8h,075h	; 7574
	defb 0eah,0a8h,075h	; 7577
	defb 0eah,0b6h,075h	; 757a
	defb 0eah,0c4h,075h	; 757d
	defb 0eah,0d2h,075h	; 7580
	defb 0eah,0d2h,075h	; 7583
	defb 0eah,0e0h,075h	; 7586
	defb 0eah,0e0h,075h	; 7589
	defb 0eah,0a8h,075h	; 758c
	defb 0ech,001h,002h,074h,075h	; 758f
	defb 0eah,0eeh,075h	; 7594
	defb 0eah,0d2h,075h	; 7597
	defb 0eah,0e0h,075h	; 759a
	defb 0eah,0a8h,075h	; 759d
	defb 0ech,001h,002h,094h,075h	; 75a0
	defb 0e5h,074h,075h	; 75a5
	defb 081h,001h	; 75a8
	defb 081h,002h	; 75aa
	defb 081h,001h	; 75ac
	defb 085h,002h	; 75ae
	defb 088h	; 75b0
	defb 08ah	; 75b1
	defb 088h	; 75b2
	defb 085h	; 75b3
	defb 088h	; 75b4
	defb 0ebh	; 75b5
	defb 083h,001h	; 75b6
	defb 083h,002h	; 75b8
	defb 083h,001h	; 75ba
	defb 086h,002h	; 75bc
	defb 08ah	; 75be
	defb 08ch	; 75bf
	defb 08ah	; 75c0
	defb 086h	; 75c1
	defb 08ah	; 75c2
	defb 0ebh	; 75c3
	defb 085h,001h	; 75c4
	defb 085h,002h	; 75c6
	defb 085h,001h	; 75c8
	defb 088h,002h	; 75ca
	defb 08ch	; 75cc
	defb 08dh	; 75cd
	defb 08ch	; 75ce
	defb 088h	; 75cf
	defb 08ch	; 75d0
	defb 0ebh	; 75d1
	defb 086h,001h	; 75d2
	defb 086h,002h	; 75d4
	defb 086h,001h	; 75d6
	defb 08ah,002h	; 75d8
	defb 08dh	; 75da
	defb 08fh	; 75db
	defb 08dh	; 75dc
	defb 08ah	; 75dd
	defb 08dh	; 75de
	defb 0ebh	; 75df
	defb 088h,001h	; 75e0
	defb 088h,002h	; 75e2
	defb 088h,001h	; 75e4
	defb 08ch,002h	; 75e6
	defb 08fh	; 75e8
	defb 091h	; 75e9
	defb 08fh	; 75ea
	defb 08ch	; 75eb
	defb 08fh	; 75ec
	defb 0ebh	; 75ed
	defb 08ah,001h	; 75ee
	defb 08ah,002h	; 75f0
	defb 08ah,001h	; 75f2
	defb 08dh,002h	; 75f4
	defb 091h	; 75f6
	defb 092h	; 75f7
	defb 091h	; 75f8
	defb 08dh	; 75f9
	defb 091h	; 75fa
	defb 0ebh	; 75fb

; ----------------------------------------------------------------------
; DATOS ficha_82_final: Sonido 82, 3 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0x75fc..0x7618  (28 bytes)
DATA_ficha_82_final:
	defb 003h	; 75fc
	defb 080h,020h	; 75fd
	defb 002h	; 75ff
	defw 07618h	; 7600  -> DATA_partitura_82
	defb 000h,001h,005h,00eh	; 7602
	defb 080h,021h,002h,03eh	; 7606
	defb 076h,000h,001h,005h	; 760a
	defb 00ah,080h,022h,002h	; 760e
	defb 065h,076h,000h,000h	; 7612
	defb 00ah,00dh	; 7616

; ----------------------------------------------------------------------
; DATOS partitura_82: La partitura del sonido 82
;   0x7618..0x7683  (107 bytes)
DATA_partitura_82:
	defb 080h,003h	; 7618
	defb 09ch	; 761a
	defb 09bh	; 761b
	defb 099h	; 761c
	defb 080h	; 761d
	defb 099h	; 761e
	defb 09bh	; 761f
	defb 09ch	; 7620
	defb 080h	; 7621
	defb 09eh	; 7622
	defb 09ch	; 7623
	defb 09bh	; 7624
	defb 080h	; 7625
	defb 09bh	; 7626
	defb 09ch	; 7627
	defb 09eh	; 7628
	defb 0edh,004h	; 7629
	defb 0e4h,00bh	; 762b
	defb 099h,00ch	; 762d
	defb 0a0h	; 762f
	defb 09eh	; 7630
	defb 09bh	; 7631
	defb 099h,007h	; 7632
	defb 099h	; 7634
	defb 097h,008h	; 7635
	defb 0e4h,00ah	; 7637
	defb 0e1h,00bh	; 7639
	defb 099h,01eh	; 763b
	defb 0e2h	; 763d
	defb 080h,004h	; 763e
	defb 080h,003h	; 7640
	defb 09ch	; 7642
	defb 09bh	; 7643
	defb 099h	; 7644
	defb 080h	; 7645
	defb 099h	; 7646
	defb 09bh	; 7647
	defb 09ch	; 7648
	defb 080h	; 7649
	defb 09eh	; 764a
	defb 09ch	; 764b
	defb 09bh	; 764c
	defb 080h	; 764d
	defb 09bh	; 764e
	defb 09ch,002h	; 764f
	defb 0edh,004h	; 7651
	defb 0e1h,00ch	; 7653
	defb 0e4h,00bh	; 7655
	defb 094h,00ch	; 7657
	defb 099h	; 7659
	defb 097h	; 765a
	defb 097h	; 765b
	defb 094h,016h	; 765c
	defb 0e1h,008h	; 765e
	defb 0e4h,00ah	; 7660
	defb 094h,01eh	; 7662
	defb 0e2h	; 7664
	defb 089h,006h	; 7665
	defb 08dh	; 7667
	defb 090h	; 7668
	defb 095h	; 7669
	defb 08bh	; 766a
	defb 08fh	; 766b
	defb 092h	; 766c
	defb 097h	; 766d
	defb 0e4h,00bh	; 766e
	defb 080h	; 7670
	defb 094h	; 7671
	defb 092h	; 7672
	defb 090h	; 7673
	defb 092h	; 7674
	defb 08fh	; 7675
	defb 08bh	; 7676
	defb 08fh	; 7677
	defb 0e4h,00ah	; 7678
	defb 0edh,004h	; 767a
	defb 08dh,016h	; 767c
	defb 0e1h,00bh	; 767e
	defb 08dh,01eh	; 7680
	defb 0e2h	; 7682

; ----------------------------------------------------------------------
; DATOS ficha_83_titulo: Sonido 83, 3 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0x7683..0x769f  (28 bytes)
DATA_ficha_83_titulo:
	defb 003h	; 7683
	defb 080h,020h	; 7684
	defb 005h	; 7686
	defw 0769fh	; 7687  -> DATA_partitura_83
	defb 000h,000h,00bh,00eh	; 7689
	defb 080h,021h,005h,0b5h	; 768d
	defb 076h,000h,000h,00bh	; 7691
	defb 00ah,080h,022h,005h	; 7695
	defb 0dfh,076h,000h,000h	; 7699
	defb 00ah,00dh	; 769d

; ----------------------------------------------------------------------
; DATOS partitura_83: La partitura del sonido 83
;   0x769f..0x7701  (98 bytes)
DATA_partitura_83:
	defb 0a0h,002h	; 769f
	defb 09eh	; 76a1
	defb 0a0h	; 76a2
	defb 0a3h,004h	; 76a3
	defb 0a0h,002h	; 76a5
	defb 09eh	; 76a7
	defb 09ch	; 76a8
	defb 09ch	; 76a9
	defb 09bh	; 76aa
	defb 0e4h,00ah	; 76ab
	defb 099h,00ch	; 76ad
	defb 09bh,008h	; 76af
	defb 09eh	; 76b1
	defb 09ch,010h	; 76b2
	defb 0e2h	; 76b4
	defb 080h,002h	; 76b5
	defb 0a0h,002h	; 76b7
	defb 09eh	; 76b9
	defb 0a0h	; 76ba
	defb 0a3h,004h	; 76bb
	defb 0a0h,002h	; 76bd
	defb 09eh	; 76bf
	defb 09ch	; 76c0
	defb 09ch	; 76c1
	defb 09bh	; 76c2
	defb 0e4h,00ah	; 76c3
	defb 099h,00ch	; 76c5
	defb 09bh,008h	; 76c7
	defb 09eh,006h	; 76c9
	defb 0e1h,00dh	; 76cb
	defb 0e4h,005h	; 76cd
	defb 080h,001h	; 76cf
	defb 0a8h	; 76d1
	defb 0aah	; 76d2
	defb 0ach	; 76d3
	defb 0a3h,002h	; 76d4
	defb 0a0h,001h	; 76d6
	defb 09eh	; 76d8
	defb 0a0h,002h	; 76d9
	defb 0a3h	; 76db
	defb 0a8h,004h	; 76dc
	defb 0e2h	; 76de
	defb 084h,002h	; 76df
	defb 088h	; 76e1
	defb 08bh	; 76e2
	defb 090h	; 76e3
	defb 08bh	; 76e4
	defb 088h	; 76e5
	defb 08bh	; 76e6
	defb 090h	; 76e7
	defb 089h	; 76e8
	defb 08dh	; 76e9
	defb 090h	; 76ea
	defb 095h	; 76eb
	defb 090h	; 76ec
	defb 08dh	; 76ed
	defb 090h	; 76ee
	defb 095h	; 76ef
	defb 08bh	; 76f0
	defb 08fh	; 76f1
	defb 092h	; 76f2
	defb 097h	; 76f3
	defb 092h	; 76f4
	defb 08fh	; 76f5
	defb 092h	; 76f6
	defb 097h	; 76f7
	defb 084h	; 76f8
	defb 088h	; 76f9
	defb 08bh	; 76fa
	defb 090h	; 76fb
	defb 08bh	; 76fc
	defb 088h	; 76fd
	defb 084h,008h	; 76fe
	defb 0e2h	; 7700

; ----------------------------------------------------------------------
; DATOS ficha_84_se_van: Sonido 84, 3 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0x7701..0x771d  (28 bytes)
DATA_ficha_84_se_van:
	defb 003h	; 7701
	defb 088h,020h	; 7702
	defb 001h	; 7704
	defw 0771dh	; 7705  -> DATA_partitura_84
	defb 000h,000h,00fh,00eh	; 7707
	defb 080h,021h,001h,052h	; 770b
	defb 077h,000h,000h,000h	; 770f
	defb 00fh,0a8h,023h,002h	; 7713
	defb 078h,077h,000h,000h	; 7717
	defb 00eh,008h	; 771b

; ----------------------------------------------------------------------
; DATOS partitura_84: La partitura del sonido 84
;   0x771d..0x7900  (483 bytes)
DATA_partitura_84:
	defb 0e4h,00fh	; 771d
	defb 0e6h	; 771f
	defb 000h,038h,000h,030h,004h	; 7720
	defb 0e7h	; 7725
	defb 0edh,002h	; 7726
	defb 0e4h,000h	; 7728
	defb 000h,030h,002h	; 772a
	defb 0e4h,010h	; 772d
	defb 000h,030h,00ch	; 772f
	defb 0edh,000h	; 7732
	defb 0ech,000h,008h,01dh,077h	; 7734
	defb 0e4h,00fh	; 7739
	defb 0e6h	; 773b
	defb 000h,040h,000h,030h,006h	; 773c
	defb 0e7h	; 7741
	defb 0edh,002h	; 7742
	defb 0e4h,000h	; 7744
	defb 000h,030h,030h	; 7746
	defb 0e4h,010h	; 7749
	defb 000h,030h,010h	; 774b
	defb 000h,000h,056h	; 774e
	defb 0e2h	; 7751
	defb 0e6h	; 7752
	defb 086h,083h,003h	; 7753
	defb 0e7h	; 7756
	defb 0e4h,006h	; 7757
	defb 083h,00fh	; 7759
	defb 0ech,000h,003h,052h,077h	; 775b
	defb 080h,012h	; 7760
	defb 0ech,001h,002h,052h,077h	; 7762
	defb 0e6h	; 7767
	defb 086h,083h,003h	; 7768
	defb 0e7h	; 776b
	defb 0e4h,006h	; 776c
	defb 083h,00fh	; 776e
	defb 0ech,000h,003h,067h,077h	; 7770
	defb 080h,066h	; 7775
	defb 0e2h	; 7777
	defb 0e3h	; 7778
	defb 000h,004h,000h,006h,001h	; 7779
	defb 0e1h,009h	; 777e
	defb 000h,005h,000h,009h,001h	; 7780
	defb 0e1h,00ah	; 7785
	defb 000h,007h,000h,00dh,001h	; 7787
	defb 0e1h,00ch	; 778c
	defb 000h,00ah,000h,010h,001h	; 778e
	defb 0e1h,00dh	; 7793
	defb 0eah,085h,078h	; 7795
	defb 0ech,000h,002h,095h,077h	; 7798
	defb 0eah,0aeh,078h	; 779d
	defb 0ech,000h,002h,09dh,077h	; 77a0
	defb 0eah,0d7h,078h	; 77a5
	defb 0eah,0aeh,078h	; 77a8
	defb 0ech,001h,002h,095h,077h	; 77ab
	defb 0e1h,00ch	; 77b0
	defb 000h,008h,000h,012h,001h	; 77b2
	defb 000h,00ch,000h,00fh,001h	; 77b7
	defb 000h,006h,000h,012h,001h	; 77bc
	defb 000h,00ah,000h,00eh,001h	; 77c1
	defb 0e1h,00bh	; 77c6
	defb 000h,008h,000h,010h,001h	; 77c8
	defb 000h,00ch,000h,00eh,001h	; 77cd
	defb 000h,00ah,000h,012h,001h	; 77d2
	defb 000h,00eh,000h,010h,001h	; 77d7
	defb 0e1h,00ah	; 77dc
	defb 000h,008h,000h,012h,001h	; 77de
	defb 000h,00ch,000h,00fh,001h	; 77e3
	defb 000h,006h,000h,012h,001h	; 77e8
	defb 000h,00ah,000h,00eh,001h	; 77ed
	defb 0ech,000h,002h,0deh,077h	; 77f2
	defb 0e1h,009h	; 77f7
	defb 000h,008h,000h,010h,001h	; 77f9
	defb 000h,00ch,000h,00eh,001h	; 77fe
	defb 000h,00ah,000h,012h,001h	; 7803
	defb 000h,00eh,000h,010h,001h	; 7808
	defb 0ech,000h,002h,0f9h,077h	; 780d
	defb 0e1h,008h	; 7812
	defb 000h,008h,000h,012h,001h	; 7814
	defb 000h,00ch,000h,00fh,001h	; 7819
	defb 000h,008h,000h,012h,001h	; 781e
	defb 000h,00ch,000h,00fh,001h	; 7823
	defb 0ech,000h,002h,014h,078h	; 7828
	defb 0e1h,007h	; 782d
	defb 000h,006h,000h,012h,001h	; 782f
	defb 000h,00ah,000h,00eh,001h	; 7834
	defb 000h,006h,000h,012h,001h	; 7839
	defb 000h,00ah,000h,00eh,001h	; 783e
	defb 0ech,000h,002h,02fh,078h	; 7843
	defb 0e1h,006h	; 7848
	defb 000h,008h,000h,010h,001h	; 784a
	defb 000h,00ch,000h,00eh,001h	; 784f
	defb 000h,008h,000h,010h,001h	; 7854
	defb 000h,00ch,000h,014h,001h	; 7859
	defb 0e1h,005h	; 785e
	defb 000h,008h,000h,010h,001h	; 7860
	defb 000h,00ch,000h,00eh,001h	; 7865
	defb 0e1h,003h	; 786a
	defb 000h,008h,000h,010h,001h	; 786c
	defb 000h,00ch,000h,014h,001h	; 7871
	defb 0e1h,002h	; 7876
	defb 000h,008h,000h,010h,001h	; 7878
	defb 0e1h,001h	; 787d
	defb 000h,00ch,000h,00eh,001h	; 787f
	defb 0e2h	; 7884
	defb 000h,008h,000h,00ch,001h	; 7885
	defb 000h,00ch,000h,00eh,001h	; 788a
	defb 000h,006h,000h,00ah,001h	; 788f
	defb 000h,008h,000h,00eh,001h	; 7894
	defb 000h,008h,000h,00dh,001h	; 7899
	defb 000h,00ch,000h,00fh,001h	; 789e
	defb 000h,006h,000h,00ah,001h	; 78a3
	defb 000h,008h,000h,00fh,001h	; 78a8
	defb 0ebh	; 78ad
	defb 000h,00ch,000h,010h,001h	; 78ae
	defb 000h,00eh,000h,00eh,001h	; 78b3
	defb 000h,00ah,000h,010h,001h	; 78b8
	defb 000h,00dh,000h,010h,001h	; 78bd
	defb 000h,00ch,000h,010h,001h	; 78c2
	defb 000h,00eh,000h,010h,001h	; 78c7
	defb 000h,00ah,000h,010h,001h	; 78cc
	defb 000h,00ch,000h,010h,001h	; 78d1
	defb 0ebh	; 78d6
	defb 000h,010h,000h,012h,001h	; 78d7
	defb 000h,00fh,000h,010h,001h	; 78dc
	defb 000h,00fh,000h,012h,001h	; 78e1
	defb 000h,00eh,000h,012h,001h	; 78e6
	defb 000h,00eh,000h,012h,001h	; 78eb
	defb 000h,00dh,000h,010h,001h	; 78f0
	defb 000h,00fh,000h,012h,001h	; 78f5
	defb 000h,00dh,000h,012h,001h	; 78fa
	defb 0ebh	; 78ff

; ----------------------------------------------------------------------
; DATOS ficha_86_punto: Sonido 86, 2 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0x7900..0x7913  (19 bytes)
DATA_ficha_86_punto:
	defb 002h	; 7900
	defb 088h,021h	; 7901
	defb 001h	; 7903
	defw 07913h	; 7904  -> DATA_partitura_86
	defb 000h,000h,004h,00dh	; 7906
	defb 088h,023h,001h,01ah	; 790a
	defb 079h,000h,000h,004h	; 790e
	defb 00fh	; 7912

; ----------------------------------------------------------------------
; DATOS partitura_86: La partitura del sonido 86
;   0x7913..0x7929  (22 bytes)
DATA_partitura_86:
	defb 001h,080h,006h	; 7913
	defb 000h,000h,00eh	; 7916
	defb 0e2h	; 7919
	defb 0e3h	; 791a
	defb 000h,01fh,004h	; 791b
	defb 0e4h,003h	; 791e
	defb 0e1h,00eh	; 7920
	defb 0e6h	; 7922
	defb 000h,006h,000h,002h,010h	; 7923
	defb 0e2h	; 7928

; ----------------------------------------------------------------------
; DATOS ficha_87_falla: Sonido 87, 1 voces: marcas, canal, compas, partitura,
;   transporte, vibrato, lista de volumen y volumen
;   0x7929..0x7933  (10 bytes)
DATA_ficha_87_falla:
	defb 001h	; 7929
	defb 0a8h,023h	; 792a
	defb 001h	; 792c
	defw 07933h	; 792d  -> DATA_partitura_87
	defb 000h,000h,001h,00eh	; 792f

; ----------------------------------------------------------------------
; DATOS partitura_87: La partitura del sonido 87
;   0x7933..0x7940  (13 bytes)
DATA_partitura_87:
	defb 0e3h	; 7933
	defb 000h,002h,000h,01fh,006h	; 7934
	defb 0e7h	; 7939
	defb 0e4h,002h	; 793a
	defb 000h,01fh,008h	; 793c
	defb 0e2h	; 793f

; ----------------------------------------------------------------------
; DATOS ficha_88_poca_energia: Sonido 88, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0x7940..0x7953  (19 bytes)
DATA_ficha_88_poca_energia:
	defb 002h	; 7940
	defb 080h,021h	; 7941
	defb 001h	; 7943
	defw 07953h	; 7944  -> DATA_partitura_88
	defb 000h,000h,005h,00fh	; 7946
	defb 080h,022h,001h,053h	; 794a
	defb 079h,0f8h,000h,005h	; 794e
	defb 00fh	; 7952

; ----------------------------------------------------------------------
; DATOS partitura_88: La partitura del sonido 88
;   0x7953..0x7958  (5 bytes)
DATA_partitura_88:
	defb 0a5h,004h	; 7953
	defb 0a5h,020h	; 7955
	defb 0e2h	; 7957

; ----------------------------------------------------------------------
; DATOS ficha_89_quedan_segundos: Sonido 89, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0x7958..0x796b  (19 bytes)
DATA_ficha_89_quedan_segundos:
	defb 002h	; 7958
	defb 080h,021h	; 7959
	defb 002h	; 795b
	defw 0796bh	; 795c  -> DATA_partitura_89
	defb 000h,001h,006h,00fh	; 795e
	defb 080h,022h,002h,071h	; 7962
	defb 079h,000h,002h,006h	; 7966
	defb 00ah	; 796a

; ----------------------------------------------------------------------
; DATOS partitura_89: La partitura del sonido 89
;   0x796b..0x7982  (23 bytes)
DATA_partitura_89:
	defb 0eah,079h,079h	; 796b
	defb 0a0h,010h	; 796e
	defb 0e2h	; 7970
	defb 080h,004h	; 7971
	defb 0eah,079h,079h	; 7973
	defb 0a0h,00ch	; 7976
	defb 0e2h	; 7978
	defb 099h,002h	; 7979
	defb 09ah	; 797b
	defb 09eh	; 797c
	defb 0a0h	; 797d
	defb 099h	; 797e
	defb 09ah	; 797f
	defb 09eh	; 7980
	defb 0ebh	; 7981

; ----------------------------------------------------------------------
; DATOS ficha_8A_fin_del_combate: Sonido 8A, 3 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0x7982..0x799e  (28 bytes)
DATA_ficha_8A_fin_del_combate:
	defb 003h	; 7982
	defb 080h,020h	; 7983
	defb 006h	; 7985
	defw 0799eh	; 7986  -> DATA_partitura_8A
	defb 000h,001h,006h,00eh	; 7988
	defb 080h,021h,006h,0adh	; 798c
	defb 079h,000h,001h,006h	; 7990
	defb 00ch,080h,022h,006h	; 7994
	defb 0bch,079h,0f4h,001h	; 7998
	defb 006h,00eh	; 799c

; ----------------------------------------------------------------------
; DATOS partitura_8A: La partitura del sonido 8A
;   0x799e..0x79cb  (45 bytes)
DATA_partitura_8A:
	defb 0a0h,001h	; 799e
	defb 0a0h	; 79a0
	defb 0a0h	; 79a1
	defb 0a2h	; 79a2
	defb 0a2h	; 79a3
	defb 0a2h	; 79a4
	defb 0a4h	; 79a5
	defb 0a4h	; 79a6
	defb 0a4h	; 79a7
	defb 0edh,000h	; 79a8
	defb 0a6h,004h	; 79aa
	defb 0e2h	; 79ac
	defb 09dh,001h	; 79ad
	defb 09dh	; 79af
	defb 09dh	; 79b0
	defb 09fh	; 79b1
	defb 09fh	; 79b2
	defb 09fh	; 79b3
	defb 0a1h	; 79b4
	defb 0a1h	; 79b5
	defb 0a1h	; 79b6
	defb 0edh,000h	; 79b7
	defb 0afh,004h	; 79b9
	defb 0e2h	; 79bb
	defb 099h,001h	; 79bc
	defb 099h	; 79be
	defb 099h	; 79bf
	defb 09bh	; 79c0
	defb 09bh	; 79c1
	defb 09bh	; 79c2
	defb 09dh	; 79c3
	defb 09dh	; 79c4
	defb 09dh	; 79c5
	defb 0edh,000h	; 79c6
	defb 0abh,004h	; 79c8
	defb 0e2h	; 79ca

; ----------------------------------------------------------------------
; DATOS ficha_8B_cuenta_puntos: Sonido 8B, 1 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0x79cb..0x79d5  (10 bytes)
DATA_ficha_8B_cuenta_puntos:
	defb 001h	; 79cb
	defb 080h,022h	; 79cc
	defb 001h	; 79ce
	defw 079d5h	; 79cf  -> DATA_partitura_8B
	defb 003h,000h,000h,00eh	; 79d1

; ----------------------------------------------------------------------
; DATOS partitura_8B: La partitura del sonido 8B
;   0x79d5..0x79d8  (3 bytes)
DATA_partitura_8B:
	defb 0a2h,002h	; 79d5
	defb 0e2h	; 79d7

; ----------------------------------------------------------------------
; DATOS ficha_8C_espadas: Sonido 8C, 2 voces: marcas, canal, compas,
;   partitura, transporte, vibrato, lista de volumen y volumen
;   0x79d8..0x79eb  (19 bytes)
DATA_ficha_8C_espadas:
	defb 002h	; 79d8
	defb 088h,021h	; 79d9
	defb 001h	; 79db
	defw 079ebh	; 79dc  -> DATA_partitura_8C
	defb 000h,000h,004h,00bh	; 79de
	defb 088h,023h,001h,0f6h	; 79e2
	defb 079h,000h,000h,004h	; 79e6
	defb 00eh	; 79ea

; ----------------------------------------------------------------------
; DATOS partitura_8C: La partitura del sonido 8C
;   0x79eb..0x7a02  (23 bytes)
DATA_partitura_8C:
	defb 000h,058h,004h	; 79eb
	defb 0e4h,003h	; 79ee
	defb 0e1h,008h	; 79f0
	defb 001h,020h,008h	; 79f2
	defb 0e2h	; 79f5
	defb 0e3h	; 79f6
	defb 000h,010h,004h	; 79f7
	defb 0e4h,003h	; 79fa
	defb 0e1h,00ch	; 79fc
	defb 000h,001h,008h	; 79fe
	defb 0e2h	; 7a01

; ----------------------------------------------------------------------
; DATOS tabla_volumenes: Dieciseis listas de volumen
;   0x7a02..0x7a22  (32 bytes)
DATA_tabla_volumenes:
	defw 07a22h,07a2bh,07a30h,07a39h,07a3fh,07a50h,07a59h,07a61h	; 7a02
	defw 07a6eh,07a71h,07a85h,07a96h,07aafh,07ab9h,07abeh,07ac1h	; 7a12

; ----------------------------------------------------------------------
; DATOS volumen_1: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a22..0x7a2b  (9 bytes)
DATA_volumen_1:
	defb 09ch,0dfh,0fdh,0cah,097h,065h,043h,021h,002h	; 7a22  .....eC!.

; ----------------------------------------------------------------------
; DATOS volumen_2: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a2b..0x7a30  (5 bytes)
DATA_volumen_2:
	defb 097h,065h,043h,021h,002h	; 7a2b

; ----------------------------------------------------------------------
; DATOS volumen_3: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a30..0x7a39  (9 bytes)
DATA_volumen_3:
	defb 0feh,0dch,0bah,098h,076h,054h,032h,021h,001h	; 7a30  ....vT2!.

; ----------------------------------------------------------------------
; DATOS volumen_4: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a39..0x7a3f  (6 bytes)
DATA_volumen_4:
	defb 0feh,0dbh,097h,054h,032h,002h	; 7a39

; ----------------------------------------------------------------------
; DATOS volumen_5: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a3f..0x7a50  (17 bytes)
DATA_volumen_5:
	defb 0feh,0dch,0bah,098h,076h,054h,037h,065h,043h,021h,011h,043h,022h,011h,011h,011h	; 7a3f  ....vT7eC!.C"...
	defb 002h	; 7a4f

; ----------------------------------------------------------------------
; DATOS volumen_6: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a50..0x7a59  (9 bytes)
DATA_volumen_6:
	defb 0feh,0ddh,0cbh,0a9h,087h,065h,043h,021h,001h	; 7a50  .....eC!.

; ----------------------------------------------------------------------
; DATOS volumen_7: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a59..0x7a61  (8 bytes)
DATA_volumen_7:
	defb 089h,09ah,0abh,0bch,0cdh,0deh,0efh,001h	; 7a59  ........

; ----------------------------------------------------------------------
; DATOS volumen_8: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a61..0x7a6e  (13 bytes)
DATA_volumen_8:
	defb 0ffh,0edh,0cbh,0a9h,087h,066h,055h,044h,033h,022h,022h,011h,002h	; 7a61  .....fUD3""..

; ----------------------------------------------------------------------
; DATOS volumen_9: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a6e..0x7a71  (3 bytes)
DATA_volumen_9:
	defb 0f3h,0c1h,000h	; 7a6e

; ----------------------------------------------------------------------
; DATOS volumen_10: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a71..0x7a85  (20 bytes)
DATA_volumen_10:
	defb 0ffh,0ffh,0eeh,0ddh,0dch,0cch,0bbh,0bah,0aah,099h,088h,077h,077h,066h,066h,055h	; 7a71  ...........wwffU
	defb 044h,033h,021h,002h	; 7a81

; ----------------------------------------------------------------------
; DATOS volumen_11: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a85..0x7a96  (17 bytes)
DATA_volumen_11:
	defb 0ffh,0ffh,0eeh,0ddh,0cch,0bbh,0aah,099h,088h,077h,066h,066h,055h,044h,033h,021h	; 7a85  .........wffUD3!
	defb 002h	; 7a95

; ----------------------------------------------------------------------
; DATOS volumen_12: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7a96..0x7aaf  (25 bytes)
DATA_volumen_12:
	defb 0cfh,0feh,0eeh,0ddh,0cch,0cch,0cch,0bbh,0bah,0aah,099h,088h,088h,088h,088h,088h	; 7a96  ................
	defb 088h,077h,077h,077h,078h,088h,088h,099h,001h	; 7aa6  .wwwx....

; ----------------------------------------------------------------------
; DATOS volumen_13: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7aaf..0x7ab9  (10 bytes)
DATA_volumen_13:
	defb 0feh,0ddh,0cbh,0a9h,08bh,098h,076h,055h,043h,001h	; 7aaf  ......vUC.

; ----------------------------------------------------------------------
; DATOS volumen_14: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7ab9..0x7abe  (5 bytes)
DATA_volumen_14:
	defb 0feh,0fdh,0b7h,042h,001h	; 7ab9

; ----------------------------------------------------------------------
; DATOS volumen_15: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7abe..0x7ac1  (3 bytes)
DATA_volumen_15:
	defb 0ceh,0ffh,001h	; 7abe

; ----------------------------------------------------------------------
; DATOS volumen_16: Dos valores por byte; acaba en 0, vuelve a empezar; en 1,
;   se queda; en 2, se calla
;   0x7ac1..0x7ac6  (5 bytes)
DATA_volumen_16:
	defb 0ffh,0c8h,064h,021h,002h	; 7ac1

; ----------------------------------------------------------------------
; DATOS tabla_vibratos: Cuatro
;   0x7ac6..0x7ace  (8 bytes)
DATA_tabla_vibratos:
	defw 07aceh,07ad1h,07ad3h,07ad8h	; 7ac6  -> DATA_vibrato_1 DATA_vibrato_2 DATA_vibrato_3 DATA_vibrato_4

; ----------------------------------------------------------------------
; DATOS vibrato_1: Lo que se resta al periodo en cada cuadro
;   0x7ace..0x7ad1  (3 bytes)
DATA_vibrato_1:
	defb 0cdh,0efh,001h	; 7ace

; ----------------------------------------------------------------------
; DATOS vibrato_2: Lo que se resta al periodo en cada cuadro
;   0x7ad1..0x7ad3  (2 bytes)
DATA_vibrato_2:
	defb 0fdh,000h	; 7ad1

; ----------------------------------------------------------------------
; DATOS vibrato_3: Lo que se resta al periodo en cada cuadro
;   0x7ad3..0x7ad8  (5 bytes)
DATA_vibrato_3:
	defb 0feh,0ddh,0ddh,0efh,000h	; 7ad3

; ----------------------------------------------------------------------
; DATOS vibrato_4: Lo que se resta al periodo en cada cuadro
;   0x7ad8..0x7add  (5 bytes)
DATA_vibrato_4:
	defb 0abh,0cdh,0efh,001h,0ffh	; 7ad8

; ======================================================================
; CODIGO 0x7add..0x82bc  (2015 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  Como se resuelve cada golpe  =====
; ----------------------------------------------------------------------
quien_gana:		; A 0xE00D: 1, el de la derecha; 2, el de la izquierda; 0, empate, y queda puesta la prorroga
	ld de,0e00dh		;7add   ; quien ha ganado: 1, derecha; 2, izquierda
	ld hl,0e000h		;7ae0   ; el modo
	bit 3,(hl)		;7ae3   ; individual?
	jp z,gana_por_puntos		;7ae5
	xor a			;7ae8
	ld (0e24dh),a		;7ae9   ; sin premio de momento
	ld a,(ix+003h)		;7aec   ; la energia, a la derecha
	ld c,a			;7aef
	ld b,(ix+043h)		;7af0   ; la energia, a la izquierda
	cp b			;7af3   ; quien tiene mas
	jr c,L_7AFA		;7af4
	ld a,001h		;7af6   ; el de la derecha
	jr gana_por_energia		;7af8
L_7AFA:
	ld a,002h		;7afa   ; mas energia
gana_por_energia:		; Lo guarda
	ld (de),a			;7afc
	cp 002h		;7afd   ; ha perdido el jugador: nada que premiar
	ret z			;7aff
	bit 2,(hl)		;7b00   ; a dos jugadores
	jr z,empate_de_dos		;7b02
	ld a,c			;7b04
	cp 050h		;7b05   ; con toda la energia
	jr nz,gano_pronto		;7b07   ; no
	ld a,001h		;7b09
	ld (0e24dh),a		;7b0b   ; 1: en el combate siguiente cruzara el gato
gano_pronto:		; Con 1:30 o mas en el reloj
	ld a,(0e010h)		;7b0e   ; los minutos del reloj
	or a			;7b11   ; un minuto y pico?
	ret z			;7b12
	ld a,(0e011h)		;7b13   ; los segundos, en BCD
	cp 030h		;7b16   ; treinta segundos
	ret c			;7b18   ; menos de treinta segundos
	ld a,002h		;7b19
	ld (0e24dh),a		;7b1b   ; 2: cruzara el perro
	ret			;7b1e
empate_de_dos:		; Con la misma energia, prorroga; contra el ordenador gana el jugador
	ld a,b			;7b1f
	cp c			;7b20   ; iguales?
	ret nz			;7b21
	jr empate		;7b22
gana_por_puntos:		; Por equipos
	ld a,(ix+010h)		;7b24   ; los puntos del combate, a la derecha
	ld b,(ix+050h)		;7b27   ; los puntos del combate, a la izquierda
	cp b			;7b2a
	jr z,empate		;7b2b   ; iguales
	jr c,L_7B33		;7b2d
	ld a,001h		;7b2f   ; el de la derecha
	jr L_7B35		;7b31
L_7B33:
	ld a,002h		;7b33   ; el de la izquierda
L_7B35:
	ld (de),a			;7b35
	ret			;7b36
empate:		; Bit 7: prorroga
	set 7,(hl)		;7b37
	xor a			;7b39
	ld (de),a			;7b3a
	ret			;7b3b

; ----------------------------------------------------------------------
; =====  Golpes y paradas  =====
; ----------------------------------------------------------------------
resuelve:		; En cada cuadro; a los treinta del golpe se decide
	call nada_que_hacer		;7b3c
	ld a,(ix+006h)		;7b3f   ; bit 7: no puede empezar un golpe, a la derecha
	or a			;7b42
	jr z,cuenta_izq		;7b43
	bit 7,a		;7b45
	jr nz,no_puede_atacar_der		;7b47
	inc a			;7b49   ; no llega a pasar: 0x7BB6 solo pone el bit 7
	cp 078h		;7b4a
	jr c,L_7B4F		;7b4c
	xor a			;7b4e
L_7B4F:
	ld (ix+006h),a		;7b4f   ; bit 7: no puede empezar un golpe, a la derecha
	jr cuenta_izq		;7b52
no_puede_atacar_der:		; Mientras el otro da, desde el cuadro 10
	ld a,(ix+046h)		;7b54   ; bit 7: no puede empezar un golpe, a la izquierda
	or a			;7b57   ; da el otro tambien?
	jr z,cuenta_izq		;7b58
	res 7,(ix+006h)		;7b5a   ; bit 7: no puede empezar un golpe, a la derecha
cuenta_izq:		; Lo mismo a la izquierda
	ld a,(ix+046h)		;7b5e   ; bit 7: no puede empezar un golpe, a la izquierda
	or a			;7b61
	jr z,quien_ataca		;7b62
	bit 7,a		;7b64
	jr nz,L_7B73		;7b66
	inc a			;7b68
	cp 078h		;7b69
	jr c,L_7B6E		;7b6b
	xor a			;7b6d
L_7B6E:
	ld (ix+046h),a		;7b6e   ; bit 7: no puede empezar un golpe, a la izquierda
	jr quien_ataca		;7b71
L_7B73:
	ld a,(ix+006h)		;7b73   ; bit 7: no puede empezar un golpe, a la derecha
	or a			;7b76   ; da el otro tambien?
	jr z,quien_ataca		;7b77
	res 7,(ix+046h)		;7b79   ; bit 7: no puede empezar un golpe, a la izquierda
quien_ataca:		; Nadie, uno o los dos
	ld a,(ix+005h)		;7b7d   ; el golpe: por que cuadro va, a la derecha
	or a			;7b80
	jp z,solo_izq		;7b81   ; el de la derecha no
	ld b,a			;7b84
	ld a,(ix+045h)		;7b85   ; el golpe: por que cuadro va, a la izquierda
	or a			;7b88   ; y el de la izquierda?
	jr z,solo_der		;7b89   ; solo el
	cp b			;7b8b   ; los dos a la vez: el mas adelantado espera al otro
	jr z,chocan		;7b8c
	jr c,espera_der		;7b8e
	ld (ix+045h),b		;7b90   ; el golpe: por que cuadro va, a la izquierda
	ret			;7b93
espera_der:		; Vuelve al cuadro del otro
	ld (ix+005h),a		;7b94   ; el golpe: por que cuadro va, a la derecha
	ret			;7b97
chocan:		; Los dos en el cuadro 30
	cp 01eh		;7b98   ; treinta?
	ret nz			;7b9a
	ld a,(ix+000h)		;7b9b   ; la columna, a la derecha
	sub (ix+040h)		;7b9e   ; la columna, a la izquierda
	cp 005h		;7ba1   ; a menos de cinco columnas no pasa nada
	jp c,nada		;7ba3   ; demasiado cerca
	cp 007h		;7ba6   ; a siete o mas fallan los dos
	jp nc,fallan_los_dos		;7ba8   ; demasiado lejos
	exx			;7bab   ; el otro juego de registros
	ld b,a			;7bac   ; la distancia, a B del otro juego
	exx			;7bad   ; el otro juego de registros
	jp comparan		;7bae
solo_der:		; Ataca el de la derecha
	ld a,b			;7bb1
	cp 00ah		;7bb2   ; cuadro 10: el otro ya no puede empezar un golpe
	jr nz,llega_der_golpe		;7bb4
	set 7,(ix+046h)		;7bb6   ; bit 7: no puede empezar un golpe, a la izquierda
	ret			;7bba
llega_der_golpe:		; Cuadro 30
	cp 01eh		;7bbb   ; treinta?
	ret nz			;7bbd
	res 7,(ix+046h)		;7bbe   ; bit 7: no puede empezar un golpe, a la izquierda
	ld a,(ix+000h)		;7bc2   ; la columna, a la derecha
	sub (ix+040h)		;7bc5   ; la distancia, ya con el paso dado
	cp 004h		;7bc8   ; a menos de cuatro no vale
	jp c,no_vale_der		;7bca   ; demasiado cerca
	cp 006h		;7bcd   ; a seis o mas no llega
	jp nc,falla_der		;7bcf   ; demasiado lejos
	exx			;7bd2   ; el otro juego de registros
	ld b,a			;7bd3
	exx			;7bd4   ; el otro juego de registros
	ld a,(ix+008h)		;7bd5   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	call bit_del_golpe		;7bd8
	cp 004h		;7bdb   ; kote o tsuki
	jr nc,punta_der		;7bdd
	exx			;7bdf   ; el otro juego de registros
	ld a,b			;7be0
	exx			;7be1   ; el otro juego de registros
	cp 005h		;7be2   ; men y do, a cuatro columnas
	jp z,falla_der		;7be4   ; a cinco no llega
	bit 0,(ix+041h)		;7be7   ; el otro en medio paso
	jp nz,no_vale_der		;7beb
	jp da_der		;7bee
punta_der:		; Kote y tsuki, a cinco
	exx			;7bf1   ; el otro juego de registros
	ld a,b			;7bf2
	exx			;7bf3   ; el otro juego de registros
	cp 004h		;7bf4   ; cuatro
	jp z,no_vale_der		;7bf6   ; demasiado cerca
	bit 0,(ix+041h)		;7bf9   ; el paso: el bit 0 es medio paso, a la izquierda
	jp nz,no_vale_der		;7bfd
	jp da_der		;7c00
solo_izq:		; Ataca el de la izquierda
	ld a,(ix+045h)		;7c03   ; el golpe: por que cuadro va, a la izquierda
	or a			;7c06   ; el de la izquierda?
	ret z			;7c07
	cp 00ah		;7c08   ; cuadro 10
	jr nz,llega_izq_golpe		;7c0a
	set 7,(ix+006h)		;7c0c   ; bit 7: no puede empezar un golpe, a la derecha
	ret			;7c10
llega_izq_golpe:		; Cuadro 30
	cp 01eh		;7c11   ; treinta?
	ret nz			;7c13
	res 7,(ix+006h)		;7c14   ; bit 7: no puede empezar un golpe, a la derecha
	ld a,(ix+000h)		;7c18   ; la columna, a la derecha
	sub (ix+040h)		;7c1b   ; la columna, a la izquierda
	cp 005h		;7c1e   ; a menos de cinco no vale
	jp c,no_vale_izq		;7c20   ; demasiado cerca
	cp 007h		;7c23   ; a siete o mas no llega
	jp nc,falla_izq		;7c25   ; demasiado lejos
	exx			;7c28   ; el otro juego de registros
	ld b,a			;7c29
	exx			;7c2a   ; el otro juego de registros
	ld a,(ix+048h)		;7c2b   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	call bit_del_golpe		;7c2e
	cp 004h		;7c31   ; kote o tsuki
	jr nc,punta_izq		;7c33
	exx			;7c35   ; el otro juego de registros
	ld a,b			;7c36
	exx			;7c37   ; el otro juego de registros
	cp 006h		;7c38   ; men y do, a cinco columnas
	jp z,falla_izq		;7c3a   ; a seis no llega
	bit 0,(ix+001h)		;7c3d   ; el paso: el bit 0 es medio paso, a la derecha
	jp nz,no_vale_izq		;7c41
	jp da_izq		;7c44
punta_izq:		; Kote y tsuki, a seis
	exx			;7c47   ; el otro juego de registros
	ld a,b			;7c48
	exx			;7c49   ; el otro juego de registros
	cp 005h		;7c4a   ; cinco
	jp z,no_vale_izq		;7c4c   ; demasiado cerca
	bit 0,(ix+001h)		;7c4f   ; el paso: el bit 0 es medio paso, a la derecha
	jp nz,no_vale_izq		;7c53
	jp da_izq		;7c56
da_der:		; El golpe llega: se ha cubierto?
	ld a,(ix+047h)		;7c59   ; la parada: por que cuadro va, a la izquierda
	or a			;7c5c   ; se esta cubriendo?
	jr z,punto_der		;7c5d   ; no
	ld a,(ix+048h)		;7c5f   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	xor (ix+008h)		;7c62   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	cp 0c0h		;7c65   ; la misma direccion, uno con el bit 7 y otro con el 6
	jr nz,punto_der		;7c67   ; se cubre de otro golpe
	ld a,(ix+048h)		;7c69   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	and 003h		;7c6c   ; que golpe
	ld hl,083c6h		;7c6e   ; parada: puntos para quien para
	call palabra_de_tabla		;7c71
	ld a,(hl)			;7c74   ; el cartel
	inc hl			;7c75
	ld (0e053h),a		;7c76   ; que cartel de puntos
	ld a,(hl)			;7c79   ; la palabra de la tabla, a HL
	inc hl			;7c7a
	ld h,(hl)			;7c7b   ; los puntos, en BCD
	ld l,a			;7c7c
	push hl			;7c7d
	call cartel_izq		;7c7e   ; el cartel con los puntos
	ld (ix+047h),000h		;7c81   ; ya no se cubre
	ld a,08ch		;7c85   ; sonido 8C: chocan las espadas
	ld (0e300h),a		;7c87
	call un_respiro		;7c8a
	call guardia_nueva		;7c8d
	call un_respiro		;7c90
	pop bc			;7c93
	call por_el_multiplicador		;7c94
	ld a,001h		;7c97
	call suma_puntos		;7c99
	call quita_cartel		;7c9c   ; y cartel fuera
	call se_separan		;7c9f
	call borra_gritos		;7ca2
	ld a,(0e000h)		;7ca5   ; el modo
	bit 0,a		;7ca8   ; en partida
	ret nz			;7caa   ; en partida, no
	ld a,001h		;7cab   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7cad   ; en la muestra se cambian los papeles
	ret			;7cb0
punto_der:		; PUNTO del de la derecha
	ld a,086h		;7cb1   ; sonido 86: un punto
	ld (0e300h),a		;7cb3
	call un_respiro		;7cb6
	call bandera_der		;7cb9   ; la bandera roja
	call duele_izq		;7cbc   ; la energia que quita
	ld a,(ix+008h)		;7cbf   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	and 003h		;7cc2   ; que golpe
	push af			;7cc4
	call kote_do_kote		;7cc5   ; kote, do, kote
	pop af			;7cc8
	ld hl,083b2h		;7cc9   ; los puntos que da
	call palabra_de_tabla		;7ccc
	ld a,(hl)			;7ccf   ; el cartel
	inc hl			;7cd0
	ld (0e053h),a		;7cd1   ; que cartel de puntos
	ld a,(hl)			;7cd4   ; la palabra de la tabla, a HL
	inc hl			;7cd5
	ld h,(hl)			;7cd6   ; los puntos, en BCD
	ld l,a			;7cd7
	push hl			;7cd8
	call cartel_der		;7cd9   ; el cartel
	inc (ix+010h)		;7cdc   ; un punto mas en el combate
	inc (ix+011h)		;7cdf   ; y en todo el encuentro
	ld b,(ix+040h)		;7ce2   ; la columna, a la izquierda
	call estrella		;7ce5   ; la estrella
	call circulo_der		;7ce8   ; circulo y cruz
	call encoge_izq		;7ceb   ; el otro se encoge
	call juez_quieto		;7cee   ; la bandera, abajo
	ld (ix+047h),000h		;7cf1   ; la parada: por que cuadro va, a la izquierda
	call guardia_nueva		;7cf5
	pop bc			;7cf8
	call por_el_multiplicador		;7cf9
	xor a			;7cfc
	call suma_puntos		;7cfd
	call quita_cartel		;7d00
	call tras_un_punto		;7d03
	call borra_gritos		;7d06
	ld hl,0e04eh		;7d09   ; la dureza sube con cada golpe que entra
	ld a,(0e000h)		;7d0c   ; el modo
	bit 3,a		;7d0f   ; individual?
	push af			;7d11
	call sube_hasta_10		;7d12
	pop af			;7d15
	call z,sube_hasta_10		;7d16   ; y dos por equipos
	ld a,(0e000h)		;7d19   ; el modo
	bit 0,a		;7d1c   ; hay partida?
	ret nz			;7d1e   ; en partida, no
	ld a,001h		;7d1f   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7d21   ; cambiar los papeles de la muestra
	ret			;7d24
resto_der:		; Restos: nadie llega
	ld a,(ix+000h)		;7d25   ; la columna, a la derecha
	sub (ix+040h)		;7d28   ; la columna, a la izquierda
	cp 006h		;7d2b
	jr nc,falla_der		;7d2d
no_vale_der:		; Suenan las espadas y se separan
	ld (ix+047h),000h		;7d2f   ; la parada: por que cuadro va, a la izquierda
no_vale:		; Sin puntos ni cansancio
	ld a,08ch		;7d33   ; sonido 8C: chocan las espadas
	ld (0e300h),a		;7d35
	call un_respiro		;7d38
	call guardia_nueva		;7d3b
	call un_respiro		;7d3e
	call se_separan		;7d41
	call borra_gritos		;7d44
	ld a,(0e000h)		;7d47   ; el modo
	bit 0,a		;7d4a   ; hay partida?
	ret nz			;7d4c   ; en partida, no
	ld a,001h		;7d4d   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7d4f   ; cambiar los papeles de la muestra
	ret			;7d52
falla_der:		; No llega: se cansa
	ld a,087h		;7d53   ; sonido 87: no llega
	ld (0e300h),a		;7d55
	call un_respiro		;7d58
	ld a,(ix+008h)		;7d5b   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	call cansancio		;7d5e
	res 7,a		;7d61   ; la suya
	call quita_energia		;7d63
	call guardia_nueva		;7d66
	call un_respiro		;7d69
	jp borra_gritos		;7d6c
da_izq:		; El de la izquierda llega: se ha cubierto el otro?
	ld a,(ix+007h)		;7d6f   ; la parada: por que cuadro va, a la derecha
	or a			;7d72   ; se esta cubriendo?
	jr z,punto_izq		;7d73
	ld a,(ix+048h)		;7d75   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	xor (ix+008h)		;7d78   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	cp 0c0h		;7d7b   ; la misma direccion
	jr nz,punto_izq		;7d7d
	ld a,(ix+008h)		;7d7f   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	and 003h		;7d82   ; que golpe
	ld hl,083c6h		;7d84   ; parada: puntos para el de la derecha
	call palabra_de_tabla		;7d87
	ld a,(hl)			;7d8a   ; el cartel
	inc hl			;7d8b
	ld (0e053h),a		;7d8c   ; que cartel de puntos
	ld a,(hl)			;7d8f   ; la palabra de la tabla, a HL
	inc hl			;7d90
	ld h,(hl)			;7d91   ; los puntos, en BCD
	ld l,a			;7d92
	push hl			;7d93
	call cartel_der		;7d94
	ld (ix+007h),000h		;7d97   ; la parada: por que cuadro va, a la derecha
	ld a,08ch		;7d9b   ; sonido 8C: chocan las espadas
	ld (0e300h),a		;7d9d
	call un_respiro		;7da0
	call guardia_nueva		;7da3
	call un_respiro		;7da6
	pop bc			;7da9
	call por_el_multiplicador		;7daa
	xor a			;7dad
	call suma_puntos		;7dae
	call cuenta_paradas		;7db1   ; por equipos, dos, tres y cinco paradas hacen cruzar al raton, al gato y al perro
	call quita_cartel		;7db4
	call se_separan		;7db7
	call borra_gritos		;7dba
	ld a,(0e000h)		;7dbd   ; el modo
	bit 0,a		;7dc0   ; hay partida?
	ret nz			;7dc2   ; en partida, no
	ld a,001h		;7dc3   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7dc5   ; cambiar los papeles de la muestra
	ret			;7dc8
punto_izq:		; PUNTO del de la izquierda
	ld a,086h		;7dc9   ; sonido 86: un punto
	ld (0e300h),a		;7dcb
	call un_respiro		;7dce
	call bandera_izq		;7dd1   ; la bandera blanca
	call duele_der		;7dd4
	ld a,(ix+048h)		;7dd7   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	and 003h		;7dda   ; que golpe
	ld hl,083b2h		;7ddc   ; datos: tabla puntos
	call palabra_de_tabla		;7ddf
	ld a,(hl)			;7de2   ; el cartel
	inc hl			;7de3
	ld (0e053h),a		;7de4   ; que cartel de puntos
	ld a,(hl)			;7de7   ; la palabra de la tabla, a HL
	inc hl			;7de8
	ld h,(hl)			;7de9   ; los puntos, en BCD
	ld l,a			;7dea
	push hl			;7deb
	call cartel_izq		;7dec
	inc (ix+050h)		;7def   ; los puntos del combate, a la izquierda
	inc (ix+051h)		;7df2   ; los puntos del encuentro, a la izquierda
	ld b,(ix+000h)		;7df5   ; la columna, a la derecha
	call estrella		;7df8
	call circulo_izq		;7dfb
	call encoge_der		;7dfe
	call juez_quieto		;7e01
	ld (ix+007h),000h		;7e04   ; la parada: por que cuadro va, a la derecha
	call guardia_nueva		;7e08
	pop bc			;7e0b
	call por_el_multiplicador		;7e0c
	ld a,001h		;7e0f
	call suma_puntos		;7e11
	call cuenta_a_cero		;7e14   ; el jugador pierde la cuenta de kote, do, kote
	call se_acaba_la_racha		;7e17   ; y la de paradas
	call quita_cartel		;7e1a
	call tras_un_punto		;7e1d
	call borra_gritos		;7e20
	ld a,(0e000h)		;7e23   ; el modo
	bit 0,a		;7e26   ; hay partida?
	ret nz			;7e28   ; en partida, no
	ld a,001h		;7e29   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7e2b   ; cambiar los papeles de la muestra
	ret			;7e2e
resto_izq:		; Restos: nadie llega
	ld a,(ix+000h)		;7e2f   ; la columna, a la derecha
	sub (ix+040h)		;7e32   ; la columna, a la izquierda
	cp 006h		;7e35
	jr nc,falla_izq		;7e37
no_vale_izq:		; Suenan las espadas
	ld (ix+007h),000h		;7e39   ; la parada: por que cuadro va, a la derecha
	jp no_vale		;7e3d
falla_izq:		; No llega: se cansa
	ld a,087h		;7e40   ; sonido 87: no llega
	ld (0e300h),a		;7e42
	call un_respiro		;7e45
	ld a,(ix+048h)		;7e48   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	call cansancio		;7e4b
	set 7,a		;7e4e   ; bit 7: la de la izquierda
	call quita_energia		;7e50
	call guardia_nueva		;7e53
	call un_respiro		;7e56
	jp borra_gritos		;7e59
fallan_los_dos:		; Se cansan los dos
	ld a,087h		;7e5c   ; sonido 87: no llega
	ld (0e300h),a		;7e5e
	call un_respiro		;7e61
	ld a,(ix+008h)		;7e64   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	call cansancio		;7e67
	res 7,a		;7e6a   ; la del de la derecha
	call quita_energia		;7e6c
	call guardia_nueva_der		;7e6f
	ld a,(ix+048h)		;7e72   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	call cansancio		;7e75
	set 7,a		;7e78   ; la del de la izquierda
	call quita_energia		;7e7a
	call guardia_nueva_izq		;7e7d
	call un_respiro		;7e80
	jp borra_gritos		;7e83
comparan:		; A cinco o seis columnas gana un golpe a otro
	ld a,(ix+008h)		;7e86   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	call bit_del_golpe		;7e89
	ld d,a			;7e8c   ; 1, men; 2, do; 4, kote; 8, tsuki
	ld a,(ix+048h)		;7e8d   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	call bit_del_golpe		;7e90
	ld e,a			;7e93
	xor d			;7e94   ; dos iguales
	jr z,iguales		;7e95
	cp 003h		;7e97   ; men y do
	jr z,golpes_cortos		;7e99
	cp 005h		;7e9b   ; men y kote
	jr z,men_o_kote		;7e9d
	cp 006h		;7e9f   ; do y kote
	jr z,do_o_kote		;7ea1
	cp 009h		;7ea3   ; men y tsuki
	jr z,men_o_tsuki		;7ea5
	cp 00ah		;7ea7   ; do y tsuki
	jr z,do_o_tsuki		;7ea9
	jr golpes_largos		;7eab   ; kote y tsuki
iguales:		; Los dos el mismo
	ld a,d			;7ead
	cp 004h		;7eae   ; dos kote o dos tsuki
	jr nc,golpes_largos		;7eb0
golpes_cortos:		; Men y do: a cinco se tocan, a seis fallan
	exx			;7eb2   ; el otro juego de registros
	ld a,b			;7eb3
	exx			;7eb4   ; el otro juego de registros
	cp 005h		;7eb5   ; cinco columnas
	jp nz,fallan_los_dos		;7eb7
	jr se_tocan		;7eba
men_o_kote:		; A cinco gana el men; a seis, el kote
	exx			;7ebc   ; el otro juego de registros
	ld a,b			;7ebd
	exx			;7ebe   ; el otro juego de registros
	cp 005h		;7ebf   ; cinco columnas
	jr nz,gana_el_kote		;7ec1
	ld a,d			;7ec3
	cp 001h		;7ec4   ; el men es del de la derecha?
decide:		; Z, el de la derecha
	jp z,punto_der		;7ec6
	jp punto_izq		;7ec9
gana_el_kote:		; El que lo haya dado
	ld a,d			;7ecc
	cp 004h		;7ecd   ; el kote es del de la derecha?
	jr decide		;7ecf
do_o_kote:		; A cinco gana el do; a seis, el kote
	exx			;7ed1   ; el otro juego de registros
	ld a,b			;7ed2
	exx			;7ed3   ; el otro juego de registros
	cp 005h		;7ed4   ; cinco columnas
	jr nz,gana_el_kote		;7ed6
	ld a,d			;7ed8
	cp 002h		;7ed9   ; el do es del de la derecha?
	jr decide		;7edb
men_o_tsuki:		; A cinco gana el men; a seis, el tsuki
	exx			;7edd   ; el otro juego de registros
	ld a,b			;7ede
	exx			;7edf   ; el otro juego de registros
	cp 005h		;7ee0   ; cinco columnas
	jr nz,gana_el_tsuki		;7ee2
	ld a,d			;7ee4
	cp 001h		;7ee5   ; el men es del de la derecha?
	jr decide		;7ee7
gana_el_tsuki:		; El que lo haya dado
	ld a,d			;7ee9
	cp 008h		;7eea   ; el tsuki es del de la derecha?
	jr decide		;7eec
do_o_tsuki:		; A cinco gana el do; a seis, el tsuki
	exx			;7eee   ; el otro juego de registros
	ld a,b			;7eef
	exx			;7ef0   ; el otro juego de registros
	cp 005h		;7ef1   ; cinco columnas
	jr nz,gana_el_tsuki		;7ef3
	ld a,d			;7ef5
	cp 002h		;7ef6   ; el do es del de la derecha?
	jr decide		;7ef8
golpes_largos:		; Kote y tsuki: a seis se tocan
	exx			;7efa   ; el otro juego de registros
	ld a,b			;7efb
	exx			;7efc   ; el otro juego de registros
	cp 006h		;7efd   ; seis columnas
	jp nz,nada		;7eff
se_tocan:		; Suenan las espadas
	ld a,08ch		;7f02   ; sonido 8C: chocan las espadas
	ld (0e300h),a		;7f04
	call un_respiro		;7f07
	call guardia_nueva		;7f0a
	call se_separan		;7f0d
	call borra_gritos		;7f10
	ld a,(0e000h)		;7f13   ; el modo
	bit 0,a		;7f16   ; hay partida?
	ret nz			;7f18   ; en partida, no
	ld a,001h		;7f19   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7f1b   ; cambiar los papeles de la muestra
	ret			;7f1e
nada:		; Lo mismo, con otro respiro
	ld a,08ch		;7f1f   ; sonido 8C: chocan las espadas
	ld (0e300h),a		;7f21
	call un_respiro		;7f24
	call guardia_nueva		;7f27
	call un_respiro		;7f2a
	call se_separan		;7f2d
	call borra_gritos		;7f30
	ld a,(0e000h)		;7f33   ; el modo
	bit 0,a		;7f36   ; hay partida?
	ret nz			;7f38   ; en partida, no
	ld a,001h		;7f39   ; en la muestra, cambio de papeles
	ld (0e047h),a		;7f3b   ; cambiar los papeles de la muestra
	ret			;7f3e
guardia_nueva_izq:		; En guardia, sin golpe ni parada
	xor a			;7f3f
	ld (ix+007h),a		;7f40   ; la parada: por que cuadro va, a la derecha
	ld (ix+045h),a		;7f43   ; el golpe: por que cuadro va, a la izquierda
	ld (ix+048h),a		;7f46   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	ld (ix+04ah),003h		;7f49   ; la postura, a la izquierda
	ld (ix+052h),a		;7f4d   ; bit 7: ya ha pensado que hacer con este golpe, a la izquierda
	ret			;7f50
guardia_nueva:		; Los dos
	call guardia_nueva_izq		;7f51
guardia_nueva_der:		; En guardia, sin golpe ni parada
	xor a			;7f54
	ld (ix+047h),a		;7f55   ; la parada: por que cuadro va, a la izquierda
	ld (ix+005h),a		;7f58   ; el golpe: por que cuadro va, a la derecha
	ld (ix+008h),a		;7f5b   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	ld (ix+00ah),003h		;7f5e   ; la postura, a la derecha
	ret			;7f62
borra_gritos:		; Los dos bocadillos
	ld hl,038a6h		;7f63   ; fila 5, columna 6
	call borra_grito		;7f66
	ld hl,038b3h		;7f69   ; fila 5, columna 19
borra_grito:		; Pared y suelo
	ld de,083e2h		;7f6c   ; datos: sin bocadillo
	ld bc,00307h		;7f6f   ; 3 filas de 7
	jp bloque		;7f72
cansancio:		; Lo que cuesta fallar
	and 003h		;7f75   ; que golpe
	ld hl,0839eh		;7f77   ; datos: cansa
	ld c,a			;7f7a
	ld b,000h		;7f7b
	add hl,bc			;7f7d
	ld a,(hl)			;7f7e   ; cuanto
	ret			;7f7f
duele_der:		; Lo que quita el golpe del de la izquierda
	ld a,(ix+048h)		;7f80   ; que golpe (bit 7) o que parada (bit 6), a la izquierda
	call fuerza		;7f83
	res 7,a		;7f86   ; la del de la derecha
	call quita_energia		;7f88
	ld a,(ix+003h)		;7f8b   ; la energia, a la derecha
	cp 00fh		;7f8e
	ret nz			;7f90   ; justo 15: el aviso
	ld a,088h		;7f91   ; sonido 88: poca energia
	ld (0e300h),a		;7f93
	call un_respiro		;7f96
	ret			;7f99
duele_izq:		; Y el del de la derecha
	ld a,(ix+008h)		;7f9a   ; que golpe (bit 7) o que parada (bit 6), a la derecha
	call fuerza		;7f9d
	set 7,a		;7fa0   ; la del de la izquierda
	call quita_energia		;7fa2
	ld a,(0e000h)		;7fa5   ; el modo
	bit 2,a		;7fa8   ; un jugador?
	ret nz			;7faa   ; el ordenador no avisa
	ld a,(ix+043h)		;7fab   ; la energia, a la izquierda
	cp 00fh		;7fae   ; justo quince
	ret nz			;7fb0
	ld a,088h		;7fb1   ; sonido 88: poca energia
	ld (0e300h),a		;7fb3
	call un_respiro		;7fb6
	ret			;7fb9
fuerza:		; 25, 20, 15 o 30
	and 003h		;7fba   ; que golpe
	ld hl,083a2h		;7fbc   ; datos: duele
	ld c,a			;7fbf
	ld b,000h		;7fc0
	add hl,bc			;7fc2
	ld a,(hl)			;7fc3   ; cuanto
	ret			;7fc4
circulo_der:		; Circulo al de la derecha y cruz al otro
	ei			;7fc5
	halt			;7fc6   ; hasta el cuadro siguiente
	di			;7fc7
	di			;7fc8
	ld a,(0e000h)		;7fc9   ; el modo
	bit 3,a		;7fcc   ; individual?
	ret nz			;7fce   ; individual: no hay
	ld hl,(0e007h)		;7fcf   ; donde va el circulo siguiente
	ld bc,00001h		;7fd2   ; 1 byte
	ld a,00ah		;7fd5   ; una cruz
	call llena		;7fd7
	inc hl			;7fda
	ld (0e007h),hl		;7fdb   ; donde va el circulo siguiente
	ld a,005h		;7fde   ; seis casillas mas alla
	add a,l			;7fe0
	ld l,a			;7fe1
	ld bc,00001h		;7fe2   ; 1 byte
	ld a,00bh		;7fe5   ; un circulo
	jp llena		;7fe7
circulo_izq:		; Al reves
	ei			;7fea
	halt			;7feb   ; hasta el cuadro siguiente
	di			;7fec
	di			;7fed
	ld a,(0e000h)		;7fee   ; el modo
	bit 3,a		;7ff1   ; individual?
	ret nz			;7ff3
	ld hl,(0e007h)		;7ff4   ; donde va el circulo siguiente
	ld bc,00001h		;7ff7   ; 1 byte
	ld a,00bh		;7ffa   ; un circulo
	call llena		;7ffc
	inc hl			;7fff
	ld (0e007h),hl		;8000   ; donde va el circulo siguiente
	ld a,005h		;8003   ; seis casillas mas alla
	add a,l			;8005
	ld l,a			;8006
	ld bc,00001h		;8007   ; 1 byte
	ld a,00ah		;800a   ; una cruz
	jp llena		;800c
bit_del_golpe:		; 1, 2, 4 u 8
	and 003h		;800f   ; que golpe
	inc a			;8011
	ld b,a			;8012
	xor a			;8013
	scf			;8014   ; el bit que va a subir
sube_bit:		; Tantas veces
	rla			;8015
	djnz sube_bit		;8016
	ret			;8018
nada_que_hacer:		; Un ret: 0x7B3C la llama igual
	ret			;8019
bandera_del_ganador:		; El juez, al acabar
	ld a,(0e00dh)		;801a   ; quien ha ganado: 1, derecha; 2, izquierda
	or a			;801d   ; empate
	ret z			;801e
	dec a			;801f   ; 1, el de la derecha
	jr z,bandera_der		;8020
	dec a			;8022   ; 2, el de la izquierda
	ret nz			;8023
bandera_izq:		; Levanta la blanca
	ld hl,03b40h		;8024   ; sprite 16
	ld bc,00004h		;8027   ; 4 bytes
	ld de,0838eh		;802a   ; datos: bandera izq arriba
	call copia		;802d
	ld hl,03b48h		;8030   ; sprite 18
	ld de,08392h		;8033   ; datos: palo izq arriba
	call copia		;8036
	ld a,(0e052h)		;8039   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;803c   ; a oscuras?
	jp z,juez_a_oscuras		;803e
	ld hl,0388eh		;8041   ; fila 4, columna 14
	ld bc,00503h		;8044   ; 5 filas de 3
	ld de,091f2h		;8047   ; datos: nombres juez izquierda
	jp bloque		;804a
bandera_der:		; Levanta la roja
	ld hl,03b44h		;804d   ; sprite 17
	ld bc,00004h		;8050   ; 4 bytes
	ld de,08396h		;8053   ; datos: bandera der arriba
	call copia		;8056
	ld hl,03b4ch		;8059   ; sprite 19
	ld de,0839ah		;805c   ; datos: palo der arriba
	call copia		;805f
	ld a,(0e052h)		;8062   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;8065   ; a oscuras?
	jp z,juez_a_oscuras		;8067
	ld hl,0388eh		;806a   ; fila 4, columna 14
	ld bc,00503h		;806d   ; 5 filas de 3
	ld de,091e3h		;8070   ; datos: nombres juez derecha
	jp bloque		;8073
estrella:		; Encima de quien recibe
	ld de,083dah		;8076   ; datos: sprites estrella
	ld hl,03b20h		;8079   ; sprite 8
	call dos_sprites		;807c
	jp un_respiro		;807f
quita_estrella:		; Dos sprites fuera
	ld hl,03b20h		;8082   ; sprite 8
	ld bc,00008h		;8085   ; 8 bytes
	ld a,0f0h		;8088   ; fuera de la pantalla
	jp llena		;808a
dibujos_cartel:		; Los puntos y, si algo cruza, por cuanto se multiplican
	ld a,(0e052h)		;808d   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	or a			;8090   ; cruza alguien?
	jr z,cartel_de_puntos		;8091   ; nada
	dec a			;8093
	and 003h		;8094
	ld hl,0837ch		;8096   ; datos: tabla por
	call palabra_de_tabla		;8099
	ex de,hl			;809c
	ld hl,018a0h		;809d   ; dibujo de sprite 14
	ld bc,00020h		;80a0   ; 32 bytes
	call copia		;80a3
cartel_de_puntos:		; 100, 200, 300, 500 o 1000
	ld a,(0e053h)		;80a6   ; que cartel de puntos
	ld hl,08384h		;80a9   ; datos: tabla carteles
	call palabra_de_tabla		;80ac
	ex de,hl			;80af
	ld hl,01880h		;80b0   ; dibujo de sprite 10
	ld bc,00020h		;80b3   ; 32 bytes
	jp copia		;80b6
quita_cartel:		; Dos sprites fuera
	ld a,0f0h		;80b9   ; fuera de la pantalla
	ld bc,00008h		;80bb   ; 8 bytes
	ld hl,03b60h		;80be   ; sprite 24
	jp llena		;80c1
cartel_der:		; A los pies del de la derecha
	call dibujos_cartel		;80c4
	ld a,(0e000h)		;80c7   ; el modo
	bit 0,a		;80ca   ; hay partida?
	ret z			;80cc   ; en las muestras no
	ld b,(ix+000h)		;80cd   ; la columna, a la derecha
	ld hl,03b60h		;80d0   ; sprite 24
	ld a,(0e052h)		;80d3   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	or a			;80d6   ; cruza alguien?
	jr z,cartel_solo_der		;80d7
	ld de,083aah		;80d9   ; datos: sprites cartel por
	jp dos_sprites		;80dc
cartel_solo_der:		; Sin multiplicador
	ld de,083a6h		;80df   ; datos: sprite cartel
	jp un_sprite		;80e2
cartel_izq:		; A los pies del de la izquierda
	call dibujos_cartel		;80e5
	ld a,(0e000h)		;80e8   ; el modo
	bit 0,a		;80eb   ; hay partida?
	ret z			;80ed
	bit 2,a		;80ee   ; un jugador?
	ret nz			;80f0   ; el ordenador no puntua
	ld b,(ix+040h)		;80f1   ; la columna, a la izquierda
	ld hl,03b60h		;80f4   ; sprite 24
	ld a,(0e052h)		;80f7   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	or a			;80fa   ; cruza alguien?
	jr z,cartel_solo_izq		;80fb
	ld de,083aah		;80fd   ; datos: sprites cartel por
	jp dos_sprites		;8100
cartel_solo_izq:		; Sin multiplicador
	ld de,083a6h		;8103   ; datos: sprite cartel
un_sprite:		; Como 0x6488, uno solo
	call direccion_vram		;8106
	ex de,hl			;8109
	call puerto_en_c		;810a
	ld a,b			;810d
	ex (sp),hl			;810e
	ex (sp),hl			;810f
	outi		;8110   ; la linea
	ex de,hl			;8112
	ld l,a			;8113
	ld h,000h		;8114
	bit 7,a		;8116   ; a la izquierda del cero?
	jr z,un_sprite_columna		;8118
	dec h			;811a
un_sprite_columna:		; Por ocho
	add hl,hl			;811b   ; por ocho
	add hl,hl			;811c
	add hl,hl			;811d
	push bc			;811e
	ld a,(de)			;811f
	ld c,a			;8120
	ld b,000h		;8121
	bit 7,a		;8123   ; negativa?
	jr z,un_sprite_pon		;8125
	dec b			;8127
un_sprite_pon:		; La columna, el dibujo y el color
	add hl,bc			;8128
	pop bc			;8129
	ex de,hl			;812a
	ld a,d			;812b
	or a			;812c   ; se sale?
	jp nz,quita_cartel		;812d
	out (c),e		;8130   ; la columna
	inc hl			;8132
	ex (sp),hl			;8133
	ex (sp),hl			;8134
	outi		;8135   ; el dibujo
	ex (sp),hl			;8137
	ex (sp),hl			;8138
	outi		;8139   ; el color
	ret			;813b
por_el_multiplicador:		; BC (BCD) por 1, 2, 3, 5 o 10
	ld a,(0e052h)		;813c   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	or a			;813f   ; nada: por uno
	ret z			;8140
	cp 001h		;8141   ; el raton
	jr z,por_dos		;8143
	cp 002h		;8145   ; el gato
	jr z,por_tres		;8147
	cp 003h		;8149   ; el perro
	jr z,por_cinco		;814b
	jr por_diez		;814d   ; 4: a oscuras
por_dos:		; BC x 2
	ld h,b			;814f
	ld l,c			;8150
mas_bc:		; HL + BC, en BCD
	ld a,l			;8151
	add a,c			;8152   ; la parte baja
	daa			;8153   ; en BCD
	ld l,a			;8154
	ld a,h			;8155
	adc a,b			;8156   ; la alta
	daa			;8157   ; en BCD
	ld h,a			;8158
	ld b,h			;8159
	ld c,l			;815a
	ret			;815b
por_tres:		; Dos veces mas una
	push bc			;815c
doble_mas_uno:		; x 2 + 1
	call por_dos		;815d
	pop hl			;8160
	jr mas_bc		;8161
por_cinco:		; Dos veces dos, mas una
	push bc			;8163
	call por_dos		;8164
	jr doble_mas_uno		;8167
por_diez:		; Cinco por dos
	call por_cinco		;8169
	jp por_dos		;816c
kote_do_kote:		; SECRETO: tres puntos seguidos, kote, do y kote, y cruza el raton
	ld hl,0e000h		;816f   ; el modo
	bit 2,(hl)		;8172   ; un jugador?
	ret z			;8174   ; solo un jugador
	bit 3,(hl)		;8175   ; individual?
	ret z			;8177   ; e individual
	or a			;8178   ; men
	jr z,cuenta_a_cero		;8179
	cp 003h		;817b   ; men y tsuki rompen la cuenta
	jr z,cuenta_a_cero		;817d   ; tsuki
	cp 001h		;817f   ; do
	jr z,toca_do		;8181
	ld a,(0e24eh)		;8183   ; segundo kote?
	cp 002h		;8186   ; kote y do antes?
	jp z,sale_el_raton		;8188
	ld a,001h		;818b   ; el primero
	ld (0e24eh),a		;818d   ; por donde va kote, do, kote
	ret			;8190
toca_do:		; Do despues de un kote
	ld a,(0e24eh)		;8191   ; por donde va kote, do, kote
	cp 001h		;8194   ; venia de un kote?
	jr z,van_dos		;8196
	xor a			;8198
	jr pon_cuenta		;8199
van_dos:		; Ya solo falta el ultimo kote
	inc a			;819b   ; van dos
pon_cuenta:		; Lo que lleva
	ld (0e24eh),a		;819c   ; por donde va kote, do, kote
	ret			;819f
cuenta_a_cero:		; Vuelta a empezar
	xor a			;81a0
	ld (0e24eh),a		;81a1   ; por donde va kote, do, kote
	ret			;81a4
se_acaba_la_racha:		; Por equipos: un punto en contra echa al que cruce
	ld a,(0e000h)		;81a5   ; el modo
	bit 2,a		;81a8   ; un jugador?
	ret z			;81aa
	bit 3,a		;81ab   ; individual?
	ret nz			;81ad
	ld hl,0e248h		;81ae   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	bit 7,(hl)		;81b1   ; cruza el perro?
	jr z,echa_al_gato		;81b3
	set 5,(hl)		;81b5   ; que se vaya
echa_al_gato:		; Bit 5: que se vaya
	inc hl			;81b7
	bit 7,(hl)		;81b8   ; cruza el gato?
	jr z,echa_al_raton		;81ba
	set 5,(hl)		;81bc   ; que se vaya
echa_al_raton:		; Bit 5
	inc hl			;81be
	bit 7,(hl)		;81bf   ; cruza el raton?
	jr z,paradas_a_cero		;81c1
	set 5,(hl)		;81c3   ; que se vaya
paradas_a_cero:		; Desde el principio
	inc hl			;81c5
	inc hl			;81c6
	ld (hl),000h		;81c7
	ret			;81c9
cuenta_paradas:		; SECRETO: por equipos, dos paradas, el raton; tres, el gato; cinco, el perro
	ld a,(0e000h)		;81ca   ; el modo
	bit 2,a		;81cd   ; un jugador?
	ret z			;81cf
	bit 3,a		;81d0   ; individual?
	ret nz			;81d2   ; individual: no
	ld hl,0e24ch		;81d3   ; las paradas seguidas, por equipos
	inc (hl)			;81d6   ; una mas
	ld a,(hl)			;81d7
	cp 002h		;81d8   ; dos
	jp z,sale_el_raton		;81da
	cp 003h		;81dd   ; tres
	jp z,sale_el_gato		;81df
	cp 005h		;81e2   ; cinco
	jp z,sale_el_perro		;81e4
	ret			;81e7
encoge_der:		; El de la derecha recibe: otra figura y la espada bailando
	set 0,(ix+001h)		;81e8   ; el paso: el bit 0 es medio paso, a la derecha
	call borra_der		;81ec
	ld hl,00800h		;81ef   ; dibujos, tercio 2, caracter 00
	ld de,0b480h		;81f2   ; datos: dibujos recibe
	ld b,03bh		;81f5   ; 59 caracteres
	call copia_vuelto		;81f7
	ld hl,02800h		;81fa   ; colores, tercio 2, caracter 00
	ld de,0b658h		;81fd   ; datos: colores recibe
	call colores_der		;8200
	ld hl,028c0h		;8203   ; el resto de los colores, en otra tabla
	ld de,0b772h		;8206   ; datos: colores recibe der
	call colores_der		;8209
	ld a,(ix+04ah)		;820c   ; la postura, a la izquierda
	sub 004h		;820f   ; segun el golpe
	and 003h		;8211   ; que golpe
	push af			;8213
	ld hl,082bch		;8214   ; datos: tabla recibe der
	call palabra_de_tabla		;8217
	call figura_der		;821a
	pop af			;821d
	ld b,00ah		;821e   ; diez pasos
encoge_der_paso:		; Diez pasos
	push bc			;8220
	inc (ix+001h)		;8221   ; el paso: el bit 0 es medio paso, a la derecha
	push af			;8224
	ld de,03b00h		;8225   ; sprite 0
	ld hl,082e4h		;8228   ; datos: tabla espada recibe der
	ld bc,(0e100h)		;822b   ; la ficha del de la derecha
	call espada_de_tabla		;822f
	call un_respiro		;8232
	pop af			;8235
	pop bc			;8236
	push bc			;8237
	push af			;8238
	ld a,b			;8239
	cp 008h		;823a   ; al tercero, fuera la estrella
	call z,quita_estrella		;823c
	pop af			;823f
	pop bc			;8240
	djnz encoge_der_paso		;8241
	set 0,(ix+001h)		;8243   ; el paso: el bit 0 es medio paso, a la derecha
	call borra_der		;8247
	call dibujos_der		;824a
	call pinta_figura_der		;824d
	jp un_respiro		;8250
encoge_izq:		; El de la izquierda
	ld a,(0e052h)		;8253   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;8256   ; a oscuras?
	ret z			;8258   ; a oscuras no
	set 0,(ix+041h)		;8259   ; el paso: el bit 0 es medio paso, a la izquierda
	call borra_izq		;825d
	ld hl,00b08h		;8260   ; dibujos, tercio 2, caracter 61
	ld de,0b480h		;8263   ; datos: dibujos recibe
	ld bc,001d8h		;8266   ; 472 bytes
	call copia		;8269
	ld hl,02b08h		;826c   ; colores, tercio 2, caracter 61
	ld de,0b658h		;826f   ; datos: colores recibe
	call copia_rep_rival		;8272
	ld a,(ix+00ah)		;8275   ; la postura, a la derecha
	sub 004h		;8278
	and 003h		;827a   ; que golpe
	push af			;827c
	ld hl,082d0h		;827d   ; datos: tabla recibe izq
	call palabra_de_tabla		;8280
	call figura_izq		;8283
	pop af			;8286
	ld b,00ah		;8287   ; diez pasos
encoge_izq_paso:		; Diez pasos
	push bc			;8289
	inc (ix+041h)		;828a   ; el paso: el bit 0 es medio paso, a la izquierda
	push af			;828d
	ld de,03b08h		;828e   ; sprite 2
	ld hl,08330h		;8291   ; datos: tabla espada recibe izq
	ld bc,(0e140h)		;8294   ; la ficha del de la izquierda
	call espada_de_tabla		;8298
	call un_respiro		;829b
	pop af			;829e
	pop bc			;829f
	push bc			;82a0
	push af			;82a1
	ld a,b			;82a2
	cp 008h		;82a3   ; el tercero
	call z,quita_estrella		;82a5
	pop af			;82a8
	pop bc			;82a9
	djnz encoge_izq_paso		;82aa
	set 0,(ix+041h)		;82ac   ; el paso: el bit 0 es medio paso, a la izquierda
	call borra_izq		;82b0
	call dibujos_izq		;82b3
	call pinta_izq		;82b6
	jp un_respiro		;82b9

; ----------------------------------------------------------------------
; DATOS tabla_recibe_der: La figura del de la derecha al recibir cada golpe
;   0x82bc..0x82c4  (8 bytes)
DATA_tabla_recibe_der:
	defw 082c4h,082c7h,082cah,082cdh	; 82bc  -> DATA_fichas_recibe_der 0x82c7 0x82ca 0x82cd

; ----------------------------------------------------------------------
; DATOS fichas_recibe_der: Ancho y nombres
;   0x82c4..0x82d0  (12 bytes)
DATA_fichas_recibe_der:
	defb 004h	; 82c4
	defw 0b408h	; 82c5  -> DATA_figura_der_recibe_men
	defw 0d804h	; 82c7
	defw 004b3h	; 82c9
	defw 0b3c0h	; 82cb  -> DATA_figura_der_recibe_kote
	defw 0f004h	; 82cd
	defb 0b3h	; 82cf

; ----------------------------------------------------------------------
; DATOS tabla_recibe_izq: La del de la izquierda
;   0x82d0..0x82d8  (8 bytes)
DATA_tabla_recibe_izq:
	defw 082d8h,082dbh,082deh,082e1h	; 82d0  -> DATA_fichas_recibe_izq 0x82db 0x82de 0x82e1

; ----------------------------------------------------------------------
; DATOS fichas_recibe_izq: Ancho y nombres
;   0x82d8..0x82e4  (12 bytes)
DATA_fichas_recibe_izq:
	defb 004h	; 82d8
	defw 0b468h	; 82d9  -> DATA_figura_izq_recibe_men
	defw 03804h	; 82db
	defw 004b4h	; 82dd
	defw 0b420h	; 82df  -> DATA_figura_izq_recibe_kote
	defw 05004h	; 82e1
	defb 0b4h	; 82e3

; ----------------------------------------------------------------------
; DATOS tabla_espada_recibe_der: La espada mientras recibe, por golpe y paso
;   0x82e4..0x82f4  (16 bytes)
DATA_tabla_espada_recibe_der:
	defw 082f4h,082f4h	; 82e4  -> DATA_espada_recibe_der_men_0 DATA_espada_recibe_der_men_0
	defw 08300h,08300h	; 82e8  -> DATA_espada_recibe_der_do_0 DATA_espada_recibe_der_do_0
	defw 08318h,08324h	; 82ec  -> DATA_espada_recibe_der_kote_0 DATA_espada_recibe_der_kote_1
	defw 0830ch,0830ch	; 82f0  -> DATA_espada_recibe_der_tsuki_0 DATA_espada_recibe_der_tsuki_0

; ----------------------------------------------------------------------
; DATOS espada_recibe_der_men_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x82f4..0x8300  (12 bytes)
DATA_espada_recibe_der_men_0:
	defb 000h	; 82f4
	defw 0bc20h	; 82f5
	defb 000h	; 82f7
	defb 044h,0f8h,098h,00bh	; 82f8
	defb 054h,0f8h,09ch,00bh	; 82fc

; ----------------------------------------------------------------------
; DATOS espada_recibe_der_do_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8300..0x830c  (12 bytes)
DATA_espada_recibe_der_do_0:
	defb 000h	; 8300
	defw 0bc20h	; 8301
	defb 000h	; 8303
	defb 038h,0f8h,098h,00bh	; 8304
	defb 048h,0f8h,09ch,00bh	; 8308

; ----------------------------------------------------------------------
; DATOS espada_recibe_der_tsuki_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x830c..0x8318  (12 bytes)
DATA_espada_recibe_der_tsuki_0:
	defb 000h	; 830c
	defw 0bc20h	; 830d
	defb 000h	; 830f
	defb 044h,000h,098h,00bh	; 8310
	defb 054h,000h,09ch,00bh	; 8314

; ----------------------------------------------------------------------
; DATOS espada_recibe_der_kote_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8318..0x8324  (12 bytes)
DATA_espada_recibe_der_kote_0:
	defb 001h	; 8318
	defw 0bc9ch	; 8319
	defb 000h	; 831b
	defb 078h,0f8h,098h,00bh	; 831c
	defb 078h,0e8h,09ch,00bh	; 8320

; ----------------------------------------------------------------------
; DATOS espada_recibe_der_kote_1: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8324..0x8330  (12 bytes)
DATA_espada_recibe_der_kote_1:
	defb 000h	; 8324
	defw 0bc9ch	; 8325
	defb 000h	; 8327
	defb 078h,0e8h,098h,00bh	; 8328
	defb 078h,0f8h,09ch,00bh	; 832c

; ----------------------------------------------------------------------
; DATOS tabla_espada_recibe_izq: La espada mientras recibe, por golpe y paso
;   0x8330..0x8340  (16 bytes)
DATA_tabla_espada_recibe_izq:
	defw 08340h,08340h	; 8330  -> DATA_espada_recibe_izq_men_0 DATA_espada_recibe_izq_men_0
	defw 0834ch,0834ch	; 8334  -> DATA_espada_recibe_izq_do_0 DATA_espada_recibe_izq_do_0
	defw 08370h,08364h	; 8338  -> DATA_espada_recibe_izq_kote_0 DATA_espada_recibe_izq_kote_1
	defw 08358h,08358h	; 833c  -> DATA_espada_recibe_izq_tsuki_0 DATA_espada_recibe_izq_tsuki_0

; ----------------------------------------------------------------------
; DATOS espada_recibe_izq_men_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8340..0x834c  (12 bytes)
DATA_espada_recibe_izq_men_0:
	defb 001h	; 8340
	defw 0bc20h	; 8341
	defb 001h	; 8343
	defb 044h,018h,0a0h,00bh	; 8344
	defb 054h,018h,0a4h,00bh	; 8348

; ----------------------------------------------------------------------
; DATOS espada_recibe_izq_do_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x834c..0x8358  (12 bytes)
DATA_espada_recibe_izq_do_0:
	defb 001h	; 834c
	defw 0bc20h	; 834d
	defb 001h	; 834f
	defb 038h,018h,0a0h,00bh	; 8350
	defb 048h,018h,0a4h,00bh	; 8354

; ----------------------------------------------------------------------
; DATOS espada_recibe_izq_tsuki_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8358..0x8364  (12 bytes)
DATA_espada_recibe_izq_tsuki_0:
	defb 001h	; 8358
	defw 0bc20h	; 8359
	defb 001h	; 835b
	defb 044h,010h,0a0h,00bh	; 835c
	defb 054h,010h,0a4h,00bh	; 8360

; ----------------------------------------------------------------------
; DATOS espada_recibe_izq_kote_1: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8364..0x8370  (12 bytes)
DATA_espada_recibe_izq_kote_1:
	defb 001h	; 8364
	defw 0bc9ch	; 8365
	defb 001h	; 8367
	defb 078h,020h,0a0h,00bh	; 8368
	defb 078h,010h,0a4h,00bh	; 836c

; ----------------------------------------------------------------------
; DATOS espada_recibe_izq_kote_0: Vuelta o no, dibujo, pareja; y dos sprites
;   0x8370..0x837c  (12 bytes)
DATA_espada_recibe_izq_kote_0:
	defb 000h	; 8370
	defw 0bc9ch	; 8371
	defb 001h	; 8373
	defb 078h,010h,0a0h,00bh	; 8374
	defb 078h,020h,0a4h,00bh	; 8378

; ----------------------------------------------------------------------
; DATOS tabla_por: Los dibujos de x2, x3, x5 y x10
;   0x837c..0x8384  (8 bytes)
DATA_tabla_por:
	defw 0bd4bh,0bd66h,0bd81h,0bd9ch	; 837c  -> DATA_cartel_x2 DATA_cartel_x3 DATA_cartel_x5 DATA_cartel_x10

; ----------------------------------------------------------------------
; DATOS tabla_carteles: Y los de 100, 200, 300, 500 y 1000
;   0x8384..0x838e  (10 bytes)
DATA_tabla_carteles:
	defw 0bdb7h,0bdd2h,0bdedh,0be08h,0be23h	; 8384

; ----------------------------------------------------------------------
; DATOS bandera_izq_arriba: Un sprite: linea, columna, dibujo y color
;   0x838e..0x8392  (4 bytes)
DATA_bandera_izq_arriba:
	defb 01eh,066h,008h,00ah	; 838e

; ----------------------------------------------------------------------
; DATOS palo_izq_arriba: Un sprite: linea, columna, dibujo y color
;   0x8392..0x8396  (4 bytes)
DATA_palo_izq_arriba:
	defb 01dh,063h,00ch,00fh	; 8392

; ----------------------------------------------------------------------
; DATOS bandera_der_arriba: Un sprite: linea, columna, dibujo y color
;   0x8396..0x839a  (4 bytes)
DATA_bandera_der_arriba:
	defb 01eh,080h,000h,00ah	; 8396

; ----------------------------------------------------------------------
; DATOS palo_der_arriba: Un sprite: linea, columna, dibujo y color
;   0x839a..0x839e  (4 bytes)
DATA_palo_der_arriba:
	defb 01dh,083h,004h,008h	; 839a

; ----------------------------------------------------------------------
; DATOS cansa: Lo que cuesta fallar: men 3, do 2, kote 1 y tsuki 4
;   0x839e..0x83a2  (4 bytes)
DATA_cansa:
	defb 003h,002h,001h,004h	; 839e

; ----------------------------------------------------------------------
; DATOS duele: Lo que quita acertar: men 25, do 20, kote 15 y tsuki 30
;   0x83a2..0x83a6  (4 bytes)
DATA_duele:
	defb 019h,014h,00fh,01eh	; 83a2

; ----------------------------------------------------------------------
; DATOS sprite_cartel: Los puntos, debajo de los pies
;   0x83a6..0x83aa  (4 bytes)
DATA_sprite_cartel:
	defb 074h,008h,010h,00fh	; 83a6

; ----------------------------------------------------------------------
; DATOS sprites_cartel_por: Los puntos y el multiplicador
;   0x83aa..0x83b2  (8 bytes)
DATA_sprites_cartel_por:
	defb 074h,000h,010h,00fh	; 83aa
	defb 074h,010h,014h,00fh	; 83ae

; ----------------------------------------------------------------------
; DATOS tabla_puntos: Los puntos de cada golpe
;   0x83b2..0x83ba  (8 bytes)
DATA_tabla_puntos:
	defw 083bah,083bdh,083c0h,083c3h	; 83b2  -> DATA_puntos_men DATA_puntos_do DATA_puntos_kote DATA_puntos_tsuki

; ----------------------------------------------------------------------
; DATOS puntos_men: Que cartel y cuanto suma, en BCD y decenas: 500
;   0x83ba..0x83bd  (3 bytes)
DATA_puntos_men:
	defb 003h	; 83ba
	defw 00050h	; 83bb

; ----------------------------------------------------------------------
; DATOS puntos_do: Que cartel y cuanto suma, en BCD y decenas: 500
;   0x83bd..0x83c0  (3 bytes)
DATA_puntos_do:
	defb 003h	; 83bd
	defw 00050h	; 83be

; ----------------------------------------------------------------------
; DATOS puntos_kote: Que cartel y cuanto suma, en BCD y decenas: 300
;   0x83c0..0x83c3  (3 bytes)
DATA_puntos_kote:
	defb 002h	; 83c0
	defw 00030h	; 83c1

; ----------------------------------------------------------------------
; DATOS puntos_tsuki: Que cartel y cuanto suma, en BCD y decenas: 1000
;   0x83c3..0x83c6  (3 bytes)
DATA_puntos_tsuki:
	defb 004h	; 83c3
	defw 00100h	; 83c4

; ----------------------------------------------------------------------
; DATOS tabla_puntos_parada: Los puntos de parar cada golpe
;   0x83c6..0x83ce  (8 bytes)
DATA_tabla_puntos_parada:
	defw 083ceh,083d1h,083d4h,083d7h	; 83c6  -> DATA_puntos_parar_men DATA_puntos_parar_do DATA_puntos_parar_kote DATA_puntos_parar_tsuki

; ----------------------------------------------------------------------
; DATOS puntos_parar_men: Cartel y suma: 200
;   0x83ce..0x83d1  (3 bytes)
DATA_puntos_parar_men:
	defb 001h	; 83ce
	defw 00020h	; 83cf

; ----------------------------------------------------------------------
; DATOS puntos_parar_do: Cartel y suma: 200
;   0x83d1..0x83d4  (3 bytes)
DATA_puntos_parar_do:
	defb 001h	; 83d1
	defw 00020h	; 83d2

; ----------------------------------------------------------------------
; DATOS puntos_parar_kote: Cartel y suma: 300
;   0x83d4..0x83d7  (3 bytes)
DATA_puntos_parar_kote:
	defb 002h	; 83d4
	defw 00030h	; 83d5

; ----------------------------------------------------------------------
; DATOS puntos_parar_tsuki: Cartel y suma: 100
;   0x83d7..0x83da  (3 bytes)
DATA_puntos_parar_tsuki:
	defb 000h	; 83d7
	defw 00010h	; 83d8

; ----------------------------------------------------------------------
; DATOS sprites_estrella: Dos sprites sobre la cabeza
;   0x83da..0x83e2  (8 bytes)
DATA_sprites_estrella:
	defb 038h,000h,020h,00fh	; 83da
	defb 038h,008h,024h,00fh	; 83de

; ----------------------------------------------------------------------
; DATOS sin_bocadillo: Lo que hay detras: dos filas de pared y una de suelo
;   0x83e2..0x83f7  (21 bytes)
DATA_sin_bocadillo:
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 83e2
	defb 0ech,0ech,0ech,0ech,0ech,0ech,0ech	; 83e9
	defb 0eah,0eah,0eah,0eah,0eah,0eah,0eah	; 83f0

; ======================================================================
; CODIGO 0x83f7..0x876a  (883 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El raton, el gato y el perro cruzan la sala  =====
; ----------------------------------------------------------------------
mueve_animales:		; En cada cuadro: el perro manda sobre el gato y el gato sobre el raton
	ld a,(0e000h)		;83f7   ; el modo
	bit 0,a		;83fa   ; hay partida?
	ret z			;83fc   ; en las muestras no
	ld hl,0e24bh		;83fd   ; los cuadros del que cruza
	inc (hl)			;8400   ; un cuadro mas
	ld a,(0e052h)		;8401   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	cp 004h		;8404
	ret z			;8406   ; a oscuras tampoco
	ld a,(0e248h)		;8407   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	or a			;840a   ; cruza?
	jr nz,hay_perro		;840b   ; el perro
	ld a,(0e249h)		;840d   ; el gato, con los mismos bits
	or a			;8410   ; cruza?
	jp nz,hay_gato		;8411   ; el gato
	ld a,(0e24ah)		;8414   ; el raton, con los mismos bits
	or a			;8417   ; cruza?
	jp nz,hay_raton		;8418   ; el raton
	ret			;841b
hay_perro:		; Con otro ya en la sala, el perro se va
	ld a,(0e249h)		;841c   ; el gato, con los mismos bits
	or a			;841f
	jr z,perro_o_raton		;8420
	set 5,a		;8422   ; que se vaya
	ld (0e249h),a		;8424   ; el gato, con los mismos bits
	jp hay_gato		;8427
perro_o_raton:		; Lo mismo con el raton
	ld a,(0e24ah)		;842a   ; el raton, con los mismos bits
	or a			;842d
	jr z,anda_perro		;842e
	set 5,a		;8430   ; que se vaya
	ld (0e24ah),a		;8432   ; el raton, con los mismos bits
	jp hay_raton		;8435
anda_perro:		; Cuatro puntos cada ocho cuadros
	ld a,(0e248h)		;8438   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	bit 4,a		;843b   ; bit 4: ha salido
	jp nz,fuera_perro		;843d
	ld b,a			;8440   ; los de ahora
	ld c,a			;8441
	ld a,(hl)			;8442   ; los cuadros que lleva
	and 007h		;8443   ; uno de cada ocho
	cp 005h		;8445
	ret nz			;8447   ; este no
	bit 6,b		;8448   ; hacia la izquierda
	jp nz,perro_izq		;844a
	bit 0,b		;844d   ; el otro dibujo
	jr nz,perro_paso_2		;844f
	set 0,b		;8451   ; el otro
	jr pinta_perro		;8453
perro_paso_2:		; Alterna dos dibujos
	res 0,b		;8455
pinta_perro:		; A los sprites F8 y FC
	ld a,b			;8457   ; el dibujo que viene
	ld (0e248h),a		;8458   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	ld a,c			;845b   ; el que toca ahora
	and 001h		;845c
	push af			;845e
	ld hl,0876ah		;845f   ; datos: tabla perro
	call palabra_de_tabla		;8462
	ex de,hl			;8465
	ld hl,01fc0h		;8466   ; dibujo de sprite F8
	ld c,002h		;8469   ; dos sprites
	call sprite_segun		;846b
	ld a,(0e240h)		;846e   ; los dos sprites del que cruza: su linea
	or a			;8471   ; esta ya en la sala?
	jp z,entra_perro		;8472   ; aun no ha entrado
	pop af			;8475
	jr z,perro_salta		;8476   ; uno de los dibujos va mas arriba
	ld a,074h		;8478   ; un salto
	jr perro_linea		;847a
perro_salta:		; Una linea o la otra
	ld a,078h		;847c   ; en el suelo
perro_linea:		; Dos sprites, dos colores
	ld (0e240h),a		;847e   ; los dos sprites del que cruza: su linea
	ld (0e244h),a		;8481   ; la linea del segundo
	ld a,(0e241h)		;8484   ; su columna
	add a,004h		;8487   ; cuatro puntos a la derecha
	ld (0e241h),a		;8489   ; su columna
	ld (0e245h),a		;848c   ; la columna del segundo
	cp 0f0h		;848f   ; el borde
	jp c,pon_animal		;8491   ; aun no ha llegado al borde
	ld hl,0e248h		;8494   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	bit 5,(hl)		;8497   ; le han echado?
	jr nz,perro_en_el_borde		;8499   ; si no le han echado, da la vuelta
	set 6,(hl)		;849b   ; no: de vuelta hacia la izquierda
perro_en_el_borde:		; Si le han echado, sigue hasta salir
	call pon_animal		;849d
	ld hl,0e248h		;84a0   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	bit 5,(hl)		;84a3
	ret z			;84a5
	ld a,(0e241h)		;84a6   ; su columna
	cp 0f8h		;84a9   ; fuera del todo
	ret nz			;84ab
	set 4,(hl)		;84ac   ; ya esta fuera
	ret			;84ae
perro_izq:		; Lo mismo hacia la izquierda
	bit 0,b		;84af   ; que dibujo llevaba
	jr nz,perro_izq_paso_2		;84b1
	set 0,b		;84b3   ; el otro
	jr pinta_perro_izq		;84b5
perro_izq_paso_2:		; El otro dibujo
	res 0,b		;84b7
pinta_perro_izq:		; Vuelto
	ld a,b			;84b9   ; el dibujo que viene
	ld (0e248h),a		;84ba   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	ld a,c			;84bd   ; el que toca ahora
	and 001h		;84be
	push af			;84c0
	ld hl,08774h		;84c1   ; datos: tabla perro vuelto
	call palabra_de_tabla		;84c4
	ex de,hl			;84c7
	ld hl,01fc0h		;84c8   ; dibujo de sprite F8
	ld c,002h		;84cb   ; dos sprites
	call sprite_segun		;84cd
	ld a,(0e240h)		;84d0   ; los dos sprites del que cruza: su linea
	or a			;84d3   ; esta ya en la sala?
	jp z,entra_perro_der		;84d4   ; no: entra por la derecha
	pop af			;84d7
	jr z,perro_izq_salta		;84d8   ; uno de los dibujos va mas arriba
	ld a,074h		;84da   ; un salto
	jr perro_izq_linea		;84dc
perro_izq_salta:		; Una linea o la otra
	ld a,078h		;84de   ; en el suelo
perro_izq_linea:		; Dos sprites
	ld (0e240h),a		;84e0   ; los dos sprites del que cruza: su linea
	ld (0e244h),a		;84e3   ; la linea del segundo
	ld a,(0e241h)		;84e6   ; su columna
	sub 004h		;84e9   ; cuatro puntos a la izquierda
	ld (0e241h),a		;84eb   ; su columna
	ld (0e245h),a		;84ee   ; la columna del segundo
	cp 010h		;84f1   ; el borde
	jp nc,pon_animal		;84f3   ; aun no ha llegado al borde
	ld hl,0e248h		;84f6   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	bit 5,(hl)		;84f9   ; le han echado?
	jr nz,perro_borde_izq		;84fb
	res 6,(hl)		;84fd   ; no: de vuelta hacia la derecha
perro_borde_izq:		; Si le han echado, sigue
	call pon_animal		;84ff
	ld hl,0e248h		;8502   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	bit 5,(hl)		;8505
	ret z			;8507
	ld a,(0e241h)		;8508   ; su columna
	or a			;850b   ; fuera del todo
	ret nz			;850c
	set 4,(hl)		;850d
	ret			;850f
hay_gato:		; Si tambien esta el raton, el gato se va
	ld a,(0e24ah)		;8510   ; el raton, con los mismos bits
	or a			;8513
	jr z,anda_gato		;8514
	set 5,a		;8516   ; que se vaya
	ld (0e24ah),a		;8518   ; el raton, con los mismos bits
	jp hay_raton		;851b
anda_gato:		; Igual que el perro
	ld a,(0e249h)		;851e   ; el gato, con los mismos bits
	bit 4,a		;8521
	jp nz,fuera_gato		;8523
	ld b,a			;8526   ; los de ahora
	ld c,a			;8527
	ld a,(hl)			;8528   ; los cuadros que lleva
	and 007h		;8529   ; uno de cada ocho
	cp 005h		;852b
	ret nz			;852d   ; este no
	bit 6,b		;852e   ; hacia la izquierda
	jp nz,gato_izq		;8530
	bit 0,b		;8533   ; que dibujo llevaba
	jr nz,gato_paso_2		;8535
	set 0,b		;8537   ; el otro
	jr pinta_gato		;8539
gato_paso_2:		; El otro dibujo
	res 0,b		;853b
pinta_gato:		; A los sprites F8 y FC
	ld a,b			;853d   ; el dibujo que viene
	ld (0e249h),a		;853e   ; el gato, con los mismos bits
	ld a,c			;8541   ; el que toca ahora
	and 001h		;8542
	push af			;8544
	ld hl,0877eh		;8545   ; datos: tabla gato
	call palabra_de_tabla		;8548
	ex de,hl			;854b
	ld hl,01fc0h		;854c   ; dibujo de sprite F8
	ld c,002h		;854f   ; dos sprites
	call sprite_segun		;8551
	ld a,(0e240h)		;8554   ; los dos sprites del que cruza: su linea
	or a			;8557   ; esta ya en la sala?
	jp z,entra_gato		;8558   ; no: entra por la izquierda
	pop af			;855b
	jr z,gato_salta		;855c   ; uno de los dibujos va mas arriba
	ld a,072h		;855e   ; un salto
	jr gato_linea		;8560
gato_salta:		; Una linea o la otra
	ld a,078h		;8562   ; en el suelo
gato_linea:		; Dos sprites
	ld (0e240h),a		;8564   ; los dos sprites del que cruza: su linea
	ld (0e244h),a		;8567   ; la linea del segundo
	ld a,(0e241h)		;856a   ; su columna
	add a,004h		;856d
	ld (0e241h),a		;856f   ; su columna
	ld (0e245h),a		;8572   ; la columna del segundo
	cp 0f0h		;8575
	jp c,pon_animal		;8577   ; aun no ha llegado al borde
	ld hl,0e249h		;857a   ; el gato, con los mismos bits
	bit 5,(hl)		;857d   ; le han echado?
	jr nz,gato_en_el_borde		;857f
	set 6,(hl)		;8581   ; no: de vuelta hacia la izquierda
gato_en_el_borde:		; Si le han echado, sigue hasta salir
	call pon_animal		;8583
	ld hl,0e249h		;8586   ; el gato, con los mismos bits
	bit 5,(hl)		;8589
	ret z			;858b
	ld a,(0e241h)		;858c   ; su columna
	cp 0f8h		;858f   ; fuera del todo
	ret nz			;8591
	set 4,(hl)		;8592
	ret			;8594
gato_izq:		; Hacia la izquierda
	bit 0,b		;8595   ; que dibujo llevaba
	jr nz,gato_izq_paso_2		;8597
	set 0,b		;8599   ; el otro
	jr pinta_gato_izq		;859b
gato_izq_paso_2:		; El otro dibujo
	res 0,b		;859d
pinta_gato_izq:		; Vuelto
	ld a,b			;859f   ; el dibujo que viene
	ld (0e249h),a		;85a0   ; el gato, con los mismos bits
	ld a,c			;85a3   ; el que toca ahora
	and 001h		;85a4
	push af			;85a6
	ld hl,08788h		;85a7   ; datos: tabla gato vuelto
	call palabra_de_tabla		;85aa
	ex de,hl			;85ad
	ld hl,01fc0h		;85ae   ; dibujo de sprite F8
	ld c,002h		;85b1   ; dos sprites
	call sprite_segun		;85b3
	ld a,(0e240h)		;85b6   ; los dos sprites del que cruza: su linea
	or a			;85b9   ; esta ya en la sala?
	jp z,entra_gato_der		;85ba   ; no: entra por la derecha
	pop af			;85bd
	jr z,gato_izq_salta		;85be   ; uno de los dibujos va mas arriba
	ld a,074h		;85c0   ; un salto
	jr gato_izq_linea		;85c2
gato_izq_salta:		; Una linea o la otra
	ld a,078h		;85c4   ; en el suelo
gato_izq_linea:		; Dos sprites
	ld (0e240h),a		;85c6   ; los dos sprites del que cruza: su linea
	ld (0e244h),a		;85c9   ; la linea del segundo
	ld a,(0e241h)		;85cc   ; su columna
	sub 004h		;85cf   ; cuatro puntos a la izquierda
	ld (0e241h),a		;85d1   ; su columna
	ld (0e245h),a		;85d4   ; la columna del segundo
	cp 010h		;85d7
	jp nc,pon_animal		;85d9   ; aun no ha llegado al borde
	ld hl,0e249h		;85dc   ; el gato, con los mismos bits
	bit 5,(hl)		;85df   ; le han echado?
	jr nz,gato_borde_izq		;85e1
	res 6,(hl)		;85e3   ; no: de vuelta hacia la derecha
gato_borde_izq:		; Si le han echado, sigue
	call pon_animal		;85e5
	ld hl,0e249h		;85e8   ; el gato, con los mismos bits
	bit 5,(hl)		;85eb
	ret z			;85ed
	ld a,(0e241h)		;85ee   ; su columna
	or a			;85f1   ; fuera del todo
	ret nz			;85f2
	set 4,(hl)		;85f3
	ret			;85f5
hay_raton:		; Solo si no hay otro
	ld a,(0e24ah)		;85f6   ; el raton, con los mismos bits
	bit 4,a		;85f9
	jp nz,fuera_raton		;85fb
	ld b,a			;85fe   ; los de ahora
	ld c,a			;85ff
	ld a,(hl)			;8600   ; los cuadros que lleva
	and 007h		;8601   ; uno de cada ocho
	cp 005h		;8603
	ret nz			;8605   ; este no
	bit 6,b		;8606
	jp nz,raton_izq		;8608
	bit 0,b		;860b   ; que dibujo llevaba
	jr nz,raton_paso_2		;860d
	set 0,b		;860f   ; el otro
	jr pinta_raton		;8611
raton_paso_2:		; El otro dibujo
	res 0,b		;8613
pinta_raton:		; A los sprites F8 y FC
	ld a,b			;8615   ; el dibujo que viene
	ld (0e24ah),a		;8616   ; el raton, con los mismos bits
	ld a,c			;8619   ; el que toca ahora
	and 001h		;861a
	push af			;861c
	ld hl,08792h		;861d   ; datos: tabla raton
	call palabra_de_tabla		;8620
	ex de,hl			;8623
	ld hl,01fc0h		;8624   ; dibujo de sprite F8
	ld c,002h		;8627   ; dos sprites
	call sprite_segun		;8629
	ld a,(0e240h)		;862c   ; los dos sprites del que cruza: su linea
	or a			;862f   ; esta ya en la sala?
	jp z,entra_raton		;8630   ; no: entra por la izquierda
	pop af			;8633
	jr z,raton_salta		;8634   ; uno de los dibujos va mas arriba
	ld a,074h		;8636   ; un salto
	jr raton_linea		;8638
raton_salta:		; Una linea o la otra
	ld a,078h		;863a   ; en el suelo
raton_linea:		; Dos sprites
	ld (0e240h),a		;863c   ; los dos sprites del que cruza: su linea
	ld (0e244h),a		;863f   ; la linea del segundo
	ld a,(0e241h)		;8642   ; su columna
	add a,004h		;8645
	ld (0e241h),a		;8647   ; su columna
	ld (0e245h),a		;864a   ; la columna del segundo
	cp 0f0h		;864d
	jp c,pon_animal		;864f   ; aun no ha llegado al borde
	ld hl,0e24ah		;8652   ; el raton, con los mismos bits
	bit 5,(hl)		;8655   ; le han echado?
	jr nz,raton_en_el_borde		;8657
	set 6,(hl)		;8659   ; no: de vuelta hacia la izquierda
raton_en_el_borde:		; Si le han echado, sigue hasta salir
	call pon_animal		;865b
	ld hl,0e24ah		;865e   ; el raton, con los mismos bits
	bit 5,(hl)		;8661
	ret z			;8663
	ld a,(0e241h)		;8664   ; su columna
	cp 0f8h		;8667   ; fuera del todo
	ret nz			;8669
	set 4,(hl)		;866a
	ret			;866c
raton_izq:		; Hacia la izquierda
	bit 0,b		;866d   ; que dibujo llevaba
	jr nz,raton_izq_paso_2		;866f
	set 0,b		;8671   ; el otro
	jr pinta_raton_izq		;8673
raton_izq_paso_2:		; El otro dibujo
	res 0,b		;8675
pinta_raton_izq:		; Vuelto
	ld a,b			;8677   ; el dibujo que viene
	ld (0e24ah),a		;8678   ; el raton, con los mismos bits
	ld a,c			;867b   ; el que toca ahora
	and 001h		;867c
	push af			;867e
	ld hl,0879ch		;867f   ; datos: tabla raton vuelto
	call palabra_de_tabla		;8682
	ex de,hl			;8685
	ld hl,01fc0h		;8686   ; dibujo de sprite F8
	ld c,002h		;8689   ; dos sprites
	call sprite_segun		;868b
	ld a,(0e240h)		;868e   ; los dos sprites del que cruza: su linea
	or a			;8691   ; esta ya en la sala?
	jp z,entra_raton_der		;8692   ; no: entra por la derecha
	pop af			;8695
	jr z,raton_izq_salta		;8696   ; uno de los dibujos va mas arriba
	ld a,074h		;8698   ; un salto
	jr raton_izq_linea		;869a
raton_izq_salta:		; Una linea o la otra
	ld a,078h		;869c   ; en el suelo
raton_izq_linea:		; Dos sprites
	ld (0e240h),a		;869e   ; los dos sprites del que cruza: su linea
	ld (0e244h),a		;86a1   ; la linea del segundo
	ld a,(0e241h)		;86a4   ; su columna
	sub 004h		;86a7   ; cuatro puntos a la izquierda
	ld (0e241h),a		;86a9   ; su columna
	ld (0e245h),a		;86ac   ; la columna del segundo
	cp 010h		;86af
	jp nc,pon_animal		;86b1   ; aun no ha llegado al borde
	ld hl,0e24ah		;86b4   ; el raton, con los mismos bits
	bit 5,(hl)		;86b7   ; le han echado?
	jr nz,raton_borde_izq		;86b9
	res 6,(hl)		;86bb   ; no: de vuelta hacia la derecha
raton_borde_izq:		; Si le han echado, sigue
	call pon_animal		;86bd
	ld hl,0e24ah		;86c0   ; el raton, con los mismos bits
	bit 5,(hl)		;86c3
	ret z			;86c5
	ld a,(0e241h)		;86c6   ; su columna
	or a			;86c9   ; fuera del todo
	ret nz			;86ca
	set 4,(hl)		;86cb
	ret			;86cd
entra_raton:		; 1: puntos por dos
	ld a,001h		;86ce
	ld (0e052h),a		;86d0   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld hl,087c6h		;86d3   ; datos: sprites raton
	jr entra_por_la_izq		;86d6
entra_gato:		; 2: por tres
	ld a,002h		;86d8
	ld (0e052h),a		;86da   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld hl,087b6h		;86dd   ; datos: sprites gato
	jr entra_por_la_izq		;86e0
entra_perro:		; 3: por cinco
	ld a,003h		;86e2
	ld (0e052h),a		;86e4   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld hl,087a6h		;86e7   ; datos: sprites perro
entra_por_la_izq:		; Sus dos sprites
	ld de,0e240h		;86ea   ; los dos sprites del que cruza: su linea
	ld bc,00008h		;86ed   ; ocho bytes
	ldir		;86f0   ; y se copia
	pop af			;86f2
	jp pon_animal		;86f3
entra_raton_der:		; Por la derecha
	ld a,001h		;86f6
	ld (0e052h),a		;86f8   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld hl,087ceh		;86fb   ; datos: sprites raton por la derecha
	jr entra_por_la_der		;86fe
entra_gato_der:		; Por la derecha
	ld a,002h		;8700
	ld (0e052h),a		;8702   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld hl,087beh		;8705   ; datos: sprites gato por la derecha
	jr entra_por_la_der		;8708
entra_perro_der:		; Por la derecha
	ld a,003h		;870a
	ld (0e052h),a		;870c   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	ld hl,087aeh		;870f   ; datos: sprites perro por la derecha
entra_por_la_der:		; Sus dos sprites
	ld de,0e240h		;8712   ; los dos sprites del que cruza: su linea
	ld bc,00008h		;8715   ; ocho bytes
	ldir		;8718   ; y se copia
	pop af			;871a
	jp pon_animal		;871b
fuera_perro:		; Se acaba el premio
	xor a			;871e
	ld (0e248h),a		;871f   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	ld (0e052h),a		;8722   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	jr quita_animal		;8725
fuera_gato:		; Se acaba el premio
	xor a			;8727
	ld (0e249h),a		;8728   ; el gato, con los mismos bits
	ld (0e052h),a		;872b   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	jr quita_animal		;872e
fuera_raton:		; Se acaba el premio
	xor a			;8730
	ld (0e24ah),a		;8731   ; el raton, con los mismos bits
	ld (0e052h),a		;8734   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
	jr quita_animal		;8737
fuera_todos:		; Al acabar la partida
	xor a			;8739
	ld (0e248h),a		;873a   ; el perro: bit 7, cruza; 6, hacia la izquierda; 5, que se vaya; 4, ya ha salido; 0, el dibujo
	ld (0e249h),a		;873d   ; el gato, con los mismos bits
	ld (0e24ah),a		;8740   ; el raton, con los mismos bits
	ld (0e052h),a		;8743   ; por cuanto se multiplican los puntos: 1, raton; 2, gato; 3, perro; 4, a oscuras
quita_animal:		; Sus sprites, a cero
	ld hl,0e240h		;8746   ; los dos sprites del que cruza: su linea
	ld de,0e241h		;8749   ; su columna
	ld (hl),000h		;874c
	ld bc,00007h		;874e   ; los ocho
	ldir		;8751   ; y se copia
	ld hl,03b70h		;8753   ; sprite 28
	ld bc,00008h		;8756   ; 8 bytes
	ld a,0f0h		;8759   ; fuera de la pantalla
	jp llena		;875b
pon_animal:		; Dos sprites a la VRAM
	ld hl,03b70h		;875e   ; sprite 28
	ld de,0e240h		;8761   ; los dos sprites del que cruza: su linea
	ld bc,00008h		;8764   ; 8 bytes
	jp copia		;8767

; ----------------------------------------------------------------------
; DATOS tabla_perro: Sus dos dibujos
;   0x876a..0x876e  (4 bytes)
DATA_tabla_perro:
	defw 0876eh,08771h	; 876a  -> DATA_ficha_perro_0 DATA_ficha_perro_1

; ----------------------------------------------------------------------
; DATOS ficha_perro_0: Vuelto o no, y donde esta
;   0x876e..0x8771  (3 bytes)
DATA_ficha_perro_0:
	defb 000h	; 876e
	defw 0be63h	; 876f  -> DATA_sprites_perro_1

; ----------------------------------------------------------------------
; DATOS ficha_perro_1: Vuelto o no, y donde esta
;   0x8771..0x8774  (3 bytes)
DATA_ficha_perro_1:
	defb 000h	; 8771
	defw 0bea3h	; 8772  -> DATA_sprites_perro_2

; ----------------------------------------------------------------------
; DATOS tabla_perro_vuelto: Sus dos dibujos
;   0x8774..0x8778  (4 bytes)
DATA_tabla_perro_vuelto:
	defw 08778h,0877bh	; 8774  -> DATA_ficha_perro_vuelto_0 DATA_ficha_perro_vuelto_1

; ----------------------------------------------------------------------
; DATOS ficha_perro_vuelto_0: Vuelto o no, y donde esta
;   0x8778..0x877b  (3 bytes)
DATA_ficha_perro_vuelto_0:
	defb 001h	; 8778
	defw 0be63h	; 8779  -> DATA_sprites_perro_1

; ----------------------------------------------------------------------
; DATOS ficha_perro_vuelto_1: Vuelto o no, y donde esta
;   0x877b..0x877e  (3 bytes)
DATA_ficha_perro_vuelto_1:
	defb 001h	; 877b
	defw 0bea3h	; 877c  -> DATA_sprites_perro_2

; ----------------------------------------------------------------------
; DATOS tabla_gato: Sus dos dibujos
;   0x877e..0x8782  (4 bytes)
DATA_tabla_gato:
	defw 08782h,08785h	; 877e  -> DATA_ficha_gato_0 DATA_ficha_gato_1

; ----------------------------------------------------------------------
; DATOS ficha_gato_0: Vuelto o no, y donde esta
;   0x8782..0x8785  (3 bytes)
DATA_ficha_gato_0:
	defb 000h	; 8782
	defw 0bee3h	; 8783  -> DATA_sprites_gato_1

; ----------------------------------------------------------------------
; DATOS ficha_gato_1: Vuelto o no, y donde esta
;   0x8785..0x8788  (3 bytes)
DATA_ficha_gato_1:
	defb 000h	; 8785
	defw 0bf23h	; 8786  -> DATA_sprites_gato_2

; ----------------------------------------------------------------------
; DATOS tabla_gato_vuelto: Sus dos dibujos
;   0x8788..0x878c  (4 bytes)
DATA_tabla_gato_vuelto:
	defw 0878ch,0878fh	; 8788  -> DATA_ficha_gato_vuelto_0 DATA_ficha_gato_vuelto_1

; ----------------------------------------------------------------------
; DATOS ficha_gato_vuelto_0: Vuelto o no, y donde esta
;   0x878c..0x878f  (3 bytes)
DATA_ficha_gato_vuelto_0:
	defb 001h	; 878c
	defw 0bee3h	; 878d  -> DATA_sprites_gato_1

; ----------------------------------------------------------------------
; DATOS ficha_gato_vuelto_1: Vuelto o no, y donde esta
;   0x878f..0x8792  (3 bytes)
DATA_ficha_gato_vuelto_1:
	defb 001h	; 878f
	defw 0bf23h	; 8790  -> DATA_sprites_gato_2

; ----------------------------------------------------------------------
; DATOS tabla_raton: Sus dos dibujos
;   0x8792..0x8796  (4 bytes)
DATA_tabla_raton:
	defw 08796h,08799h	; 8792  -> DATA_ficha_raton_0 DATA_ficha_raton_1

; ----------------------------------------------------------------------
; DATOS ficha_raton_0: Vuelto o no, y donde esta
;   0x8796..0x8799  (3 bytes)
DATA_ficha_raton_0:
	defb 000h	; 8796
	defw 0bf63h	; 8797  -> DATA_sprites_raton_1

; ----------------------------------------------------------------------
; DATOS ficha_raton_1: Vuelto o no, y donde esta
;   0x8799..0x879c  (3 bytes)
DATA_ficha_raton_1:
	defb 000h	; 8799
	defw 0bfa3h	; 879a  -> DATA_sprites_raton_2

; ----------------------------------------------------------------------
; DATOS tabla_raton_vuelto: Sus dos dibujos
;   0x879c..0x87a0  (4 bytes)
DATA_tabla_raton_vuelto:
	defw 087a0h,087a3h	; 879c  -> DATA_ficha_raton_vuelto_0 DATA_ficha_raton_vuelto_1

; ----------------------------------------------------------------------
; DATOS ficha_raton_vuelto_0: Vuelto o no, y donde esta
;   0x87a0..0x87a3  (3 bytes)
DATA_ficha_raton_vuelto_0:
	defb 001h	; 87a0
	defw 0bf63h	; 87a1  -> DATA_sprites_raton_1

; ----------------------------------------------------------------------
; DATOS ficha_raton_vuelto_1: Vuelto o no, y donde esta
;   0x87a3..0x87a6  (3 bytes)
DATA_ficha_raton_vuelto_1:
	defb 001h	; 87a3
	defw 0bfa3h	; 87a4  -> DATA_sprites_raton_2

; ----------------------------------------------------------------------
; DATOS sprites_perro: Dos sprites: linea, columna, dibujo y color
;   0x87a6..0x87ae  (8 bytes)
DATA_sprites_perro:
	defb 078h,004h,0fch,001h	; 87a6
	defb 078h,004h,0f8h,008h	; 87aa

; ----------------------------------------------------------------------
; DATOS sprites_perro_por_la_derecha: Dos sprites: linea, columna, dibujo y
;   color
;   0x87ae..0x87b6  (8 bytes)
DATA_sprites_perro_por_la_derecha:
	defb 078h,0fch,0fch,001h	; 87ae
	defb 078h,0fch,0f8h,008h	; 87b2

; ----------------------------------------------------------------------
; DATOS sprites_gato: Dos sprites: linea, columna, dibujo y color
;   0x87b6..0x87be  (8 bytes)
DATA_sprites_gato:
	defb 078h,004h,0fch,001h	; 87b6
	defb 078h,004h,0f8h,00fh	; 87ba

; ----------------------------------------------------------------------
; DATOS sprites_gato_por_la_derecha: Dos sprites: linea, columna, dibujo y
;   color
;   0x87be..0x87c6  (8 bytes)
DATA_sprites_gato_por_la_derecha:
	defb 078h,0fch,0fch,001h	; 87be
	defb 078h,0fch,0f8h,00fh	; 87c2

; ----------------------------------------------------------------------
; DATOS sprites_raton: Dos sprites: linea, columna, dibujo y color
;   0x87c6..0x87ce  (8 bytes)
DATA_sprites_raton:
	defb 078h,004h,0fch,00dh	; 87c6
	defb 078h,004h,0f8h,00fh	; 87ca

; ----------------------------------------------------------------------
; DATOS sprites_raton_por_la_derecha: Dos sprites: linea, columna, dibujo y
;   color
;   0x87ce..0x87d6  (8 bytes)
DATA_sprites_raton_por_la_derecha:
	defb 078h,0fch,0fch,00dh	; 87ce
	defb 078h,0fch,0f8h,00fh	; 87d2

; ----------------------------------------------------------------------
; DATOS letras: 48 caracteres: cifras, signos y letras. 0x45D2 copia tambien
;   los de las clases de combate, corridos un byte
;   0x87d6..0x8955  (383 bytes)
DATA_letras:
	defb 000h,07ch,0c6h,0e6h,0d6h,0ceh,0c6h,07ch	; 87d6  .|.....|
	defb 000h,018h,038h,018h,018h,018h,018h,03ch	; 87de  ..8....<
	defb 000h,07ch,0c6h,0c6h,01ch,070h,0c0h,0feh	; 87e6  .|...p..
	defb 000h,07ch,0c6h,0c6h,01ch,0c6h,0c6h,07ch	; 87ee  .|.....|
	defb 000h,01ch,03ch,06ch,0cch,0cch,0feh,00ch	; 87f6  ..<l....
	defb 000h,0feh,0c0h,0fch,006h,0c6h,0c6h,07ch	; 87fe  .......|
	defb 000h,07ch,0c6h,0c0h,0fch,0c6h,0c6h,07ch	; 8806  .|.....|
	defb 000h,0feh,0c6h,0cch,018h,018h,018h,018h	; 880e  ........
	defb 000h,07ch,0c6h,0c6h,07ch,0c6h,0c6h,07ch	; 8816  .|..|..|
	defb 000h,07ch,0c6h,0c6h,07eh,006h,0c6h,07ch	; 881e  .|..~..|
	defb 000h,082h,044h,028h,010h,028h,044h,082h	; 8826  ..D(.(D.
	defb 000h,038h,044h,082h,082h,082h,044h,038h	; 882e  .8D...D8
	defb 000h,000h,000h,000h,020h,030h,038h,0fch	; 8836  .... 08.
	defb 0feh,0fch,038h,030h,020h,000h,000h,000h	; 883e  ..80 ...
	defb 000h,020h,030h,0f8h,0fch,0f8h,030h,020h	; 8846  . 0...0 
	defb 000h,000h,000h,000h,000h,000h,060h,060h	; 884e  ......``
	defb 000h,000h,000h,07ch,07ch,07ch,000h,000h	; 8856  ...|||..
	defb 000h,07ch,0c6h,0c6h,0feh,0c6h,0c6h,0c6h	; 885e  .|......
	defb 000h,0fch,0c6h,0c6h,0fch,0c6h,0c6h,0fch	; 8866  ........
	defb 000h,07ch,0c6h,0c0h,0c0h,0c6h,0c6h,07ch	; 886e  .|.....|
	defb 000h,0fch,0c6h,0c6h,0c6h,0c6h,0c6h,0fch	; 8876  ........
	defb 000h,0feh,0c0h,0c0h,0fch,0c0h,0c0h,0feh	; 887e  ........
	defb 000h,0feh,0c0h,0c0h,0fch,0c0h,0c0h,0c0h	; 8886  ........
	defb 000h,07ch,0c6h,0c0h,0ceh,0c6h,0c6h,07eh	; 888e  .|.....~
	defb 000h,0c6h,0c6h,0c6h,0feh,0c6h,0c6h,0c6h	; 8896  ........
	defb 000h,078h,030h,030h,030h,030h,030h,078h	; 889e  .x00000x
	defb 000h,07eh,00ch,00ch,00ch,06ch,06ch,038h	; 88a6  .~...ll8
	defb 000h,066h,06ch,078h,078h,06ch,066h,062h	; 88ae  .flxxlfb
	defb 000h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0feh	; 88b6  ........
	defb 000h,0c6h,0eeh,0feh,0d6h,0c6h,0c6h,0c6h	; 88be  ........
	defb 000h,0c6h,0e6h,0e6h,0d6h,0ceh,0ceh,0c6h	; 88c6  ........
	defb 000h,07ch,0c6h,0c6h,0c6h,0c6h,0c6h,07ch	; 88ce  .|.....|
	defb 000h,0fch,0c6h,0c6h,0fch,0c0h,0c0h,0c0h	; 88d6  ........
	defb 000h,07ch,0c6h,0c6h,0d6h,0deh,0cch,07eh	; 88de  .|.....~
	defb 000h,0fch,0c6h,0c6h,0fch,0c6h,0c6h,0c6h	; 88e6  ........
	defb 000h,07ch,0c6h,0c0h,07ch,006h,0c6h,07ch	; 88ee  .|..|..|
	defb 000h,0fch,030h,030h,030h,030h,030h,030h	; 88f6  ..000000
	defb 000h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,07ch	; 88fe  .......|
	defb 000h,0c6h,0c6h,0c6h,06ch,06ch,06ch,038h	; 8906  ....lll8
	defb 000h,0c6h,0c6h,0c6h,0d6h,0feh,0eeh,0c6h	; 890e  ........
	defb 000h,0c2h,0e6h,07ch,038h,07ch,0ceh,086h	; 8916  ...|8|..
	defb 000h,0cch,0cch,0cch,078h,030h,030h,030h	; 891e  ....x000
	defb 000h,0fch,00ch,0d8h,070h,078h,0c0h,0fch	; 8926  ....px..
	defb 07eh,081h,09dh,0a1h,0a1h,09dh,081h,07eh	; 892e  ~......~
	defb 000h,030h,030h,000h,000h,030h,030h,000h	; 8936  .00..00.
	defb 000h,008h,010h,020h,040h,080h,000h,000h	; 893e  ... @...
	defb 000h,020h,030h,0f8h,0fch,0f8h,030h,020h	; 8946  . 0...0 
	defb 000h,000h,000h,000h,000h,000h,000h	; 894e

; ----------------------------------------------------------------------
; DATOS dibujos_clases: 団体戦 (por equipos) y 個人戦 (individual)
;   0x8955..0x89f4  (159 bytes)
DATA_dibujos_clases:
	defb 000h,00dh,00dh,01dh,019h,039h,079h,019h	; 8955  .....9y.
	defb 000h,006h,0feh,006h,026h,076h,026h,026h	; 895d  ....&v&&
	defb 019h,019h,019h,019h,019h,019h,019h,000h	; 8965  ........
	defb 076h,056h,056h,076h,006h,0feh,006h,000h	; 896d  vVVv....
	defb 000h,001h,001h,001h,001h,001h,001h,003h	; 8975  ........
	defb 000h,080h,080h,080h,080h,080h,080h,080h	; 897d  ........
	defb 003h,003h,007h,006h,00ch,018h,070h,000h	; 8985  ......p.
	defb 080h,0c0h,0e0h,060h,030h,018h,00eh,000h	; 898d  ...`0...
	defb 000h,060h,07fh,060h,060h,060h,06fh,060h	; 8995  .`.```o`
	defb 000h,006h,0feh,006h,066h,066h,0f6h,066h	; 899d  ....ff.f
	defb 066h,066h,066h,060h,060h,07fh,060h,000h	; 89a5  fff``.`.
	defb 066h,066h,0e6h,066h,006h,0feh,006h,000h	; 89ad  ff.f....
	defb 000h,00ch,00ch,01dh,018h,038h,078h,018h	; 89b5  .....8x.
	defb 000h,030h,030h,0feh,078h,078h,07ch,0fch	; 89bd  .00.xx|.
	defb 018h,018h,019h,019h,019h,01ah,018h,000h	; 89c5  ........
	defb 0b4h,0b4h,0b6h,07ah,032h,031h,030h,000h	; 89cd  ...z210.
	defb 000h,053h,056h,000h,07fh,05bh,07fh,05bh	; 89d5  .SV..[.[
	defb 000h,036h,036h,030h,07eh,030h,036h,03ch	; 89dd  .660~06<
	defb 07fh,018h,07fh,018h,018h,019h,018h,000h	; 89e5  ........
	defb 03ch,01ah,03ah,07ah,0ceh,08eh,006h	; 89ed

; ----------------------------------------------------------------------
; DATOS dibujos_barra: La barra de energia, de vacia a llena
;   0x89f4..0x8a3c  (72 bytes)
DATA_dibujos_barra:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 89f4  ........
	defb 001h,001h,001h,001h,001h,001h,001h,001h	; 89fc  ........
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 8a04  ........
	defb 007h,007h,007h,007h,007h,007h,007h,007h	; 8a0c  ........
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 8a14  ........
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 8a1c  ........
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 8a24  ????????
	defb 07fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh	; 8a2c  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8a34  ........

; ----------------------------------------------------------------------
; DATOS kanji_tai: 大, cuatro caracteres; el ultimo byte es el primero del
;   siguiente
;   0x8a3c..0x8a5b  (31 bytes)
DATA_kanji_tai:
	defb 000h,00eh,007h,003h,003h,00fh,07fh,07fh	; 8a3c  ........
	defb 000h,000h,000h,00ch,03eh,0feh,0f0h,080h	; 8a44  ....>...
	defb 073h,006h,006h,00ch,00ch,018h,060h,000h	; 8a4c  s.....`.
	defb 0c0h,0c0h,060h,070h,038h,01ch,006h	; 8a54

; ----------------------------------------------------------------------
; DATOS kanji_shou: 将, cuatro caracteres; el ultimo byte es el primero del
;   siguiente
;   0x8a5b..0x8a7a  (31 bytes)
DATA_kanji_shou:
	defb 000h,010h,019h,01ah,059h,079h,038h,01bh	; 8a5b  ....Yy8.
	defb 0e0h,0c4h,086h,04ch,068h,098h,018h,0feh	; 8a63  ...Lh...
	defb 018h,039h,078h,058h,018h,018h,018h,000h	; 8a6b  .9xX....
	defb 018h,098h,0d8h,0d8h,018h,078h,038h	; 8a73

; ----------------------------------------------------------------------
; DATOS kanji_fuku: 副, cuatro caracteres
;   0x8a7a..0x8a9a  (32 bytes)
DATA_kanji_fuku:
	defb 000h,03fh,000h,07fh,063h,023h,03eh,000h	; 8a7a  .?..c#>.
	defb 000h,004h,026h,036h,0b6h,036h,036h,036h	; 8a82  ..&6.666
	defb 0ffh,069h,069h,07fh,06bh,02bh,03fh,000h	; 8a8a  .ii.k+?.
	defb 0b6h,0c6h,086h,086h,09eh,00eh,006h,000h	; 8a92  ........

; ----------------------------------------------------------------------
; DATOS kanji_chuu: 中, cuatro caracteres; el ultimo byte es el primero del
;   siguiente
;   0x8a9a..0x8ab9  (31 bytes)
DATA_kanji_chuu:
	defb 003h,001h,001h,0e3h,07fh,031h,039h,01bh	; 8a9a  .....19.
	defb 000h,080h,080h,0fch,08eh,08eh,08eh,0fch	; 8aa2  ........
	defb 01fh,009h,001h,001h,000h,000h,000h,000h	; 8aaa  ........
	defb 098h,080h,080h,080h,080h,080h,080h	; 8ab2

; ----------------------------------------------------------------------
; DATOS kanji_ken: 堅, cuatro caracteres; el ultimo byte es el primero del
;   siguiente
;   0x8ab9..0x8ad8  (31 bytes)
DATA_kanji_ken:
	defb 000h,0feh,068h,07eh,062h,03eh,034h,03eh	; 8ab9  ..h~b>4>
	defb 004h,07eh,006h,0cch,038h,030h,0dch,00eh	; 8ac1  .~..80..
	defb 001h,001h,00fh,007h,001h,07fh,03fh,000h	; 8ac9  ......?.
	defb 000h,0b0h,0f0h,0e0h,080h,0fch,0feh	; 8ad1

; ----------------------------------------------------------------------
; DATOS kanji_ji: 次, cuatro caracteres; el ultimo byte es el primero del
;   siguiente
;   0x8ad8..0x8af7  (31 bytes)
DATA_kanji_ji:
	defb 000h,006h,003h,003h,0e3h,076h,015h,000h	; 8ad8  .....v..
	defb 000h,000h,00ch,0feh,00eh,00ch,0d8h,0d0h	; 8ae0  ........
	defb 004h,009h,019h,073h,0f3h,066h,008h,000h	; 8ae8  ...s.f..
	defb 0c0h,0e0h,0a0h,030h,018h,01ch,00fh	; 8af0

; ----------------------------------------------------------------------
; DATOS kanji_hou: 鋒, cuatro caracteres
;   0x8af7..0x8b17  (32 bytes)
DATA_kanji_hou:
	defb 000h,001h,031h,033h,04ch,080h,077h,020h	; 8af7  ..13L.w 
	defb 000h,0f8h,098h,070h,070h,0dch,067h,0f8h	; 8aff  ...pp.g.
	defb 078h,025h,0a8h,03bh,0e0h,000h,000h,000h	; 8b07  x%.;....
	defb 060h,0f8h,060h,0feh,060h,020h,020h,020h	; 8b0f  `.`.`   

; ----------------------------------------------------------------------
; DATOS kanji_sen: 先, cuatro caracteres; el ultimo byte es el primero del
;   siguiente
;   0x8b17..0x8b36  (31 bytes)
DATA_kanji_sen:
	defb 000h,001h,039h,01fh,019h,031h,061h,01fh	; 8b17  ..9..1a.
	defb 000h,000h,080h,0f0h,080h,080h,080h,0fch	; 8b1f  ........
	defb 004h,006h,006h,00ch,00ch,018h,020h,000h	; 8b27  ...... .
	defb 080h,0c0h,0c0h,0c0h,0c4h,0feh,07eh	; 8b2f

; ----------------------------------------------------------------------
; DATOS nombres_vencedor_der: 勝負あり!!, tres filas de trece, cuando el que gana
;   esta a la izquierda
;   0x8b36..0x8b5d  (39 bytes)
DATA_nombres_vencedor_der:
	defb 000h,001h,002h,003h,004h,005h,006h,007h,008h,009h,0eah,00ah,00ah	; 8b36  .............
	defb 00bh,00ch,00dh,00eh,00fh,010h,011h,012h,013h,014h,0eah,015h,015h	; 8b43  .............
	defb 016h,017h,018h,019h,01ah,01bh,01ch,01dh,01eh,01fh,0eah,020h,020h	; 8b50  ...........  

; ----------------------------------------------------------------------
; DATOS nombres_vencedor_izq: Lo mismo con los caracteres del otro lado
;   0x8b5d..0x8b84  (39 bytes)
DATA_nombres_vencedor_izq:
	defb 061h,062h,063h,064h,065h,066h,067h,068h,069h,06ah,0eah,06bh,06bh	; 8b5d  abcdefghij.kk
	defb 06ch,06dh,06eh,06fh,070h,071h,072h,073h,074h,075h,0eah,076h,076h	; 8b6a  lmnopqrstu.vv
	defb 077h,078h,079h,07ah,07bh,07ch,07dh,07eh,07fh,080h,0eah,081h,081h	; 8b77  wxyz{|}~.....

; ----------------------------------------------------------------------
; DATOS dibujos_vencedor: 33 caracteres
;   0x8b84..0x8c8c  (264 bytes)
DATA_dibujos_vencedor:
	defb 000h,031h,03fh,03fh,031h,031h,031h,03fh	; 8b84  .1??111?
	defb 018h,09dh,08dh,081h,09fh,09fh,081h,0bfh	; 8b8c  ........
	defb 00ch,0dch,0d8h,0c0h,0fch,0fch,0c0h,0feh	; 8b94  ........
	defb 001h,001h,001h,003h,003h,000h,018h,01fh	; 8b9c  ........
	defb 086h,0feh,0feh,086h,006h,01eh,01ch,0ffh	; 8ba4  ........
	defb 000h,000h,000h,000h,000h,000h,030h,0f0h	; 8bac  ......0.
	defb 000h,006h,006h,0ffh,0ffh,006h,006h,006h	; 8bb4  ........
	defb 000h,000h,000h,0fch,0fch,000h,000h,000h	; 8bbc  ........
	defb 000h,000h,006h,006h,00eh,00ch,00ch,00ch	; 8bc4  ........
	defb 000h,003h,003h,003h,003h,003h,003h,003h	; 8bcc  ........
	defb 000h,00ch,01eh,01eh,01eh,01ch,03ch,03ch	; 8bd4  ......<<
	defb 03fh,031h,031h,031h,03fh,03fh,031h,031h	; 8bdc  ?111??11
	defb 0bfh,083h,087h,08eh,0bch,0b1h,081h,08fh	; 8be4  ........
	defb 0feh,0e0h,070h,038h,01eh,086h,080h,0fch	; 8bec  ..p8....
	defb 01fh,018h,01fh,01fh,018h,01fh,01fh,018h	; 8bf4  ........
	defb 0ffh,000h,0ffh,0ffh,000h,0ffh,0ffh,000h	; 8bfc  ........
	defb 0f0h,030h,0f0h,0f0h,030h,0f0h,0f0h,030h	; 8c04  .0..0..0
	defb 006h,006h,006h,007h,01fh,03eh,076h,0e7h	; 8c0c  .....>v.
	defb 018h,018h,018h,0fch,0ffh,01fh,03bh,031h	; 8c14  ......;1
	defb 00ch,00ch,00ch,00ch,00dh,00fh,08fh,086h	; 8c1c  ........
	defb 003h,003h,003h,003h,003h,003h,003h,003h	; 8c24  ........
	defb 03ch,038h,038h,038h,078h,070h,070h,070h	; 8c2c  <888xppp
	defb 031h,031h,031h,031h,033h,033h,031h,000h	; 8c34  1111331.
	defb 08fh,081h,081h,081h,083h,08fh,08eh,000h	; 8c3c  ........
	defb 0fch,08ch,08ch,08ch,09ch,078h,070h,000h	; 8c44  .....xp.
	defb 01fh,01fh,019h,003h,007h,00fh,006h,000h	; 8c4c  ........
	defb 0ffh,0ffh,083h,0c7h,083h,001h,000h,000h	; 8c54  ........
	defb 0f0h,0f0h,030h,080h,0c0h,0e0h,0c0h,000h	; 8c5c  ..0.....
	defb 0c3h,0c3h,0c1h,0e3h,07fh,07eh,01ch,000h	; 8c64  .....~..
	defb 071h,0e1h,0c3h,083h,007h,01eh,01ch,000h	; 8c6c  q.......
	defb 080h,080h,080h,000h,000h,000h,000h,000h	; 8c74  ........
	defb 003h,007h,007h,00eh,01eh,0fch,0f0h,000h	; 8c7c  ........
	defb 060h,060h,000h,060h,0f0h,0f0h,060h,000h	; 8c84  ``.`..`.

; ----------------------------------------------------------------------
; DATOS dibujos_pared: Con repeticiones: 24 caracteres
;   0x8c8c..0x8d03  (119 bytes)
DATA_dibujos_pared:
	defb 084h,0feh,001h,001h,003h,001h,007h,00fh,001h,01fh,03fh,001h,07fh,0ffh,084h,0ffh	; 8c8c  ..........?.....
	defb 001h,080h,0c0h,001h,0e0h,0f0h,001h,0f8h,0fch,001h,0feh,0ffh,084h,07fh,083h,0ffh	; 8c9c  ................
	defb 001h,001h,003h,081h,0ffh,001h,0ffh,03fh,001h,07fh,0e0h,001h,0c0h,080h,085h,0ffh	; 8cac  .......?........
	defb 001h,0ffh,0fch,001h,0feh,007h,001h,003h,001h,083h,0ffh,001h,080h,0c0h,001h,007h	; 8cbc  ................
	defb 00eh,001h,01ch,038h,001h,070h,0e0h,001h,0c0h,080h,001h,0e0h,070h,001h,038h,01ch	; 8ccc  ...8.p......p.8.
	defb 001h,00eh,007h,001h,003h,001h,085h,0ffh,083h,0feh,085h,0ffh,083h,07fh,082h,0ffh	; 8cdc  ................
	defb 082h,0c6h,082h,0ffh,082h,066h,082h,0ffh,082h,063h,083h,0c6h,081h,0ffh,083h,066h	; 8cec  .....f...c.....f
	defb 081h,0ffh,083h,063h,081h,0ffh,000h	; 8cfc

; ----------------------------------------------------------------------
; DATOS colores_pared: Con repeticiones
;   0x8d03..0x8d36  (51 bytes)
DATA_colores_pared:
	defb 084h,061h,08ch,0e6h,084h,061h,083h,0e0h,081h,0feh,081h,0e0h,001h,0e0h,0feh,082h	; 8d03  .a...a..........
	defb 0feh,081h,0e0h,001h,0e0h,0f0h,001h,0f0h,0e0h,082h,0e0h,001h,0e0h,0feh,082h,0feh	; 8d13  ................
	defb 083h,0e0h,089h,0feh,084h,020h,08dh,061h,083h,087h,081h,060h,083h,087h,081h,060h	; 8d23  ..... .a...`...`
	defb 08fh,087h,000h	; 8d33

; ----------------------------------------------------------------------
; DATOS dibujos_bocadillo: 41 caracteres: el borde y las palabras
;   0x8d36..0x8e7e  (328 bytes)
DATA_dibujos_bocadillo:
	defb 0ffh,006h,007h,003h,003h,003h,001h,003h	; 8d36  ........
	defb 0ffh,001h,001h,0c3h,0f3h,0ffh,0ffh,0ffh	; 8d3e  ........
	defb 080h,081h,0c1h,0e7h,0ffh,0ffh,0ffh,0ffh	; 8d46  ........
	defb 080h,081h,0c1h,0f3h,0ffh,0ffh,0ffh,0ffh	; 8d4e  ........
	defb 080h,0c1h,0c3h,0f3h,0ffh,0ffh,0ffh,0ffh	; 8d56  ........
	defb 080h,081h,0c3h,0c3h,0efh,0ffh,0ffh,0ffh	; 8d5e  ........
	defb 080h,080h,080h,0c0h,0c6h,0feh,0fch,0f0h	; 8d66  ........
	defb 003h,007h,01fh,07fh,01fh,00fh,003h,003h	; 8d6e  ........
	defb 0ffh,0ffh,0fdh,0feh,0ffh,0feh,0f9h,0ffh	; 8d76  ........
	defb 0ffh,0dfh,09fh,0b8h,03fh,01fh,0dfh,0ffh	; 8d7e  ....?...
	defb 0ffh,0ffh,0f9h,01ch,0ffh,0ffh,0f8h,0ffh	; 8d86  ........
	defb 0ffh,0dfh,0dfh,0deh,09eh,03fh,07ch,0ffh	; 8d8e  .....?|.
	defb 0ffh,03fh,03fh,07fh,07fh,0ffh,0ffh,0ffh	; 8d96  .??.....
	defb 0e0h,0e0h,0f8h,0ffh,0feh,0f8h,0f0h,0f0h	; 8d9e  ........
	defb 003h,007h,007h,007h,00fh,00ch,0ffh,0ffh	; 8da6  ........
	defb 0ffh,0ffh,0ffh,0e3h,001h,001h,0ffh,0ffh	; 8dae  ........
	defb 0ffh,0ffh,0ffh,0ffh,0e3h,0c1h,081h,080h	; 8db6  ........
	defb 0ffh,0ffh,0ffh,0ffh,0e7h,0c1h,081h,080h	; 8dbe  ........
	defb 0ffh,0ffh,0ffh,0ffh,0e7h,0c1h,080h,080h	; 8dc6  ........
	defb 0ffh,0ffh,0ffh,0e3h,0c0h,0c0h,080h,0ffh	; 8dce  ........
	defb 0e0h,0e0h,0e0h,0f0h,078h,018h,0ffh,0ffh	; 8dd6  ....x...
	defb 0ffh,0fbh,0fbh,0f8h,0fbh,0fbh,0fbh,0ffh	; 8dde  ........
	defb 0ffh,05fh,05fh,0f8h,03fh,0ffh,0ffh,0ffh	; 8de6  .__.?...
	defb 0ffh,0feh,0f8h,01bh,0ffh,0ffh,0feh,0ffh	; 8dee  ........
	defb 0ffh,0ffh,01fh,0deh,0deh,09fh,03ch,0ffh	; 8df6  ......<.
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 8dfe  ........
	defb 0ffh,081h,0fdh,0fdh,0fdh,0fdh,081h,0ffh	; 8e06  ........
	defb 0ffh,0c3h,0ffh,081h,0f7h,0e7h,0cfh,0ffh	; 8e0e  ........
	defb 0ffh,0f3h,0f3h,0e7h,0e7h,0ffh,0cfh,0ffh	; 8e16  ........
	defb 0ffh,0adh,0adh,0fdh,0f9h,0f3h,0c7h,0ffh	; 8e1e  ........
	defb 0ffh,0efh,081h,0efh,081h,0f7h,0f7h,0ffh	; 8e26  ........
	defb 0ffh,0c3h,0f7h,081h,0f3h,0efh,0e3h,0ffh	; 8e2e  ........
	defb 0ffh,0dbh,093h,0cbh,0dbh,09bh,0ddh,0ffh	; 8e36  ........
	defb 0f7h,081h,0f7h,081h,0c7h,0b3h,0cdh,0ffh	; 8e3e  ........
	defb 0fah,0fah,081h,0f3h,0efh,0efh,0f1h,0ffh	; 8e46  ........
	defb 0ffh,0ffh,0ffh,087h,0fbh,0fbh,0e7h,0ffh	; 8e4e  ........
	defb 0ffh,0fbh,0fah,0fbh,0fbh,0fah,0f9h,0ffh	; 8e56  ........
	defb 0ffh,0bah,01ah,0bbh,03bh,099h,05ch,0ffh	; 8e5e  ....;.\.
	defb 0ffh,0bdh,0bch,0f9h,0dah,09ah,03dh,0ffh	; 8e66  ......=.
	defb 0ffh,0bfh,03fh,098h,05fh,0dfh,0beh,0ffh	; 8e6e  ..?._...
	defb 0ffh,0ffh,0ffh,07fh,0bfh,0bfh,07fh,0ffh	; 8e76  ........

; ----------------------------------------------------------------------
; DATOS colores_bocadillo: Con repeticiones
;   0x8e7e..0x8ea4  (38 bytes)
DATA_colores_bocadillo:
	defb 001h,060h,0f6h,083h,0f6h,001h,060h,0f6h,083h,0f6h,098h,0f6h,094h,0f1h,084h,0f6h	; 8e7e  .`....`.........
	defb 083h,0feh,081h,0e0h,083h,0feh,081h,0e0h,08ch,0feh,083h,0feh,001h,0feh,0e0h,083h	; 8e8e  ................
	defb 0feh,081h,0e0h,0d0h,0f1h,000h	; 8e9e

; ----------------------------------------------------------------------
; DATOS publico_quieto: Dos filas de 32
;   0x8ea4..0x8ee4  (64 bytes)
DATA_publico_quieto:
	defb 0a0h,0a1h,0a2h,0a3h,0a4h,0a5h,0a6h,0a7h,0a8h,0a0h,0a1h,0a2h,0a3h,0a4h,0a5h,0a6h,0a7h,0a8h,0a0h,0a1h,0a2h,0a3h,0a4h,0a5h,0a6h,0a7h,0a8h,0a0h,0a1h,0a2h,0a3h,0a4h	; 8ea4  ................................
	defb 0a9h,0aah,0abh,0ach,0adh,0aeh,0afh,0b0h,0b1h,0a9h,0aah,0abh,0ach,0adh,0aeh,0afh,0b0h,0b1h,0a9h,0aah,0abh,0ach,0adh,0aeh,0afh,0b0h,0b1h,0a9h,0aah,0abh,0ach,0adh	; 8ec4  ................................

; ----------------------------------------------------------------------
; DATOS publico_salta_1: Cuando se va el perdedor
;   0x8ee4..0x8f24  (64 bytes)
DATA_publico_salta_1:
	defb 0b2h,0b3h,0a2h,0b4h,0b5h,0b6h,0b7h,0b8h,0b9h,0b2h,0b3h,0a2h,0b4h,0b5h,0b6h,0b7h,0b8h,0b9h,0b2h,0b3h,0a2h,0b4h,0b5h,0b6h,0b7h,0b8h,0b9h,0b2h,0b3h,0a2h,0b4h,0b5h	; 8ee4  ................................
	defb 0bah,0bbh,0bch,0bdh,0beh,0bfh,0c0h,0c1h,0c2h,0bah,0bbh,0bch,0bdh,0beh,0bfh,0c0h,0c1h,0c2h,0bah,0bbh,0bch,0bdh,0beh,0bfh,0c0h,0c1h,0c2h,0bah,0bbh,0bch,0bdh,0beh	; 8f04  ................................

; ----------------------------------------------------------------------
; DATOS publico_salta_2: El otro dibujo
;   0x8f24..0x8f64  (64 bytes)
DATA_publico_salta_2:
	defb 0a0h,0a1h,0c3h,0c4h,0c5h,0c6h,0a6h,0c7h,0c8h,0a0h,0a1h,0c3h,0c4h,0c5h,0c6h,0a6h,0c7h,0c8h,0a0h,0a1h,0c3h,0c4h,0c5h,0c6h,0a6h,0c7h,0c8h,0a0h,0a1h,0c3h,0c4h,0c5h	; 8f24  ................................
	defb 0a9h,0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh,0d0h,0a9h,0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh,0d0h,0a9h,0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh,0d0h,0a9h,0c9h,0cah,0cbh,0cch	; 8f44  ................................

; ----------------------------------------------------------------------
; DATOS dibujos_publico: 49 caracteres
;   0x8f64..0x90ec  (392 bytes)
DATA_dibujos_publico:
	defb 0ffh,0ffh,0feh,0fch,0fch,0f8h,0f8h,0f8h	; 8f64  ........
	defb 0ffh,0ffh,01fh,00fh,00fh,007h,007h,007h	; 8f6c  ........
	defb 0ffh,0ffh,0ffh,0c3h,081h,001h,0ffh,0ffh	; 8f74  ........
	defb 0ffh,0ffh,0ffh,0f1h,0e0h,0c0h,0c0h,0c0h	; 8f7c  ........
	defb 0ffh,0ffh,0ffh,0e0h,0e0h,040h,040h,040h	; 8f84  .....@@@
	defb 0ffh,0ffh,0e0h,040h,0ffh,030h,030h,014h	; 8f8c  ...@.00.
	defb 0ffh,0ffh,07ch,038h,038h,030h,030h,030h	; 8f94  ..|88000
	defb 0ffh,0ffh,03fh,01fh,01fh,00fh,00eh,00eh	; 8f9c  ..?.....
	defb 0ffh,0ffh,0ffh,083h,001h,0ffh,0ffh,003h	; 8fa4  ........
	defb 0f8h,0f8h,0fch,001h,00fh,01fh,01fh,01fh	; 8fac  ........
	defb 007h,007h,00fh,0e0h,0fch,0feh,0feh,0feh	; 8fb4  ........
	defb 0ffh,0ffh,001h,081h,081h,081h,081h,0ffh	; 8fbc  ........
	defb 0c0h,0c0h,0e0h,0e0h,01fh,080h,080h,080h	; 8fc4  ........
	defb 040h,040h,0e0h,0e0h,01fh,03fh,03fh,03fh	; 8fcc  @@...???
	defb 034h,038h,03fh,07fh,0e0h,0f0h,0f0h,0f0h	; 8fd4  48?.....
	defb 030h,078h,0f8h,0fch,01fh,00fh,00fh,00fh	; 8fdc  0x......
	defb 00eh,01eh,01fh,03fh,0e0h,0f8h,0fch,0fch	; 8fe4  ...?....
	defb 003h,003h,003h,003h,078h,001h,0ffh,0ffh	; 8fec  ....x...
	defb 0ffh,0feh,0fch,0fch,0f8h,0f8h,0f8h,0f8h	; 8ff4  ........
	defb 0ffh,01fh,00fh,00fh,007h,007h,007h,007h	; 8ffc  ........
	defb 0ffh,0ffh,0f1h,0e0h,0c0h,0c0h,0c0h,0c0h	; 9004  ........
	defb 0ffh,0ffh,0ffh,0e0h,0e0h,040h,060h,060h	; 900c  .....@``
	defb 0ffh,0f0h,0e0h,0e0h,020h,020h,020h,020h	; 9014  ....    
	defb 0ffh,07ch,038h,038h,030h,030h,030h,030h	; 901c  .|880000
	defb 0ffh,03fh,01fh,01fh,00fh,00fh,00eh,00eh	; 9024  .?......
	defb 0ffh,0ffh,0ffh,087h,003h,001h,001h,001h	; 902c  ........
	defb 0f8h,0fch,019h,01fh,03fh,07fh,07fh,03fh	; 9034  ....?..?
	defb 007h,00fh,0ech,003h,0fch,0f8h,0f8h,0fch	; 903c  ........
	defb 0ffh,0ffh,001h,081h,081h,081h,081h,0ffh	; 9044  ........
	defb 0c0h,0e0h,0e0h,0deh,0c0h,0e0h,0e0h,0c0h	; 904c  ........
	defb 070h,0f0h,0e0h,0e0h,01fh,03fh,03fh,03fh	; 9054  p....???
	defb 030h,03fh,03fh,0f8h,0fch,0fch,0f8h,0f0h	; 905c  0??.....
	defb 070h,0f8h,0f8h,01fh,07fh,07fh,07fh,03fh	; 9064  p......?
	defb 01eh,01eh,03fh,0f0h,0feh,0feh,0feh,0fch	; 906c  ..?.....
	defb 001h,001h,001h,003h,07ch,0ffh,0ffh,0ffh	; 9074  ....|...
	defb 0ffh,0ffh,0c3h,081h,001h,0ffh,0ffh,0ffh	; 907c  ........
	defb 0ffh,0ffh,0ffh,0e0h,0e0h,0c0h,0c0h,0c0h	; 9084  ........
	defb 0ffh,0ffh,0e0h,0e0h,0c0h,040h,040h,040h	; 908c  .....@@@
	defb 0ffh,0ffh,0f0h,020h,020h,020h,020h,020h	; 9094  ...     
	defb 0ffh,0ffh,03fh,01fh,01fh,00eh,00eh,00eh	; 909c  ..?.....
	defb 0ffh,0ffh,087h,003h,001h,001h,001h,001h	; 90a4  ........
	defb 007h,007h,00fh,0e0h,0feh,0feh,0fch,0fch	; 90ac  ........
	defb 0ffh,001h,081h,081h,081h,081h,0ffh,0ffh	; 90b4  ........
	defb 0c0h,0c0h,0e0h,0e0h,0ffh,080h,080h,080h	; 90bc  ........
	defb 040h,040h,060h,01fh,00fh,00fh,00fh,01fh	; 90c4  @@`.....
	defb 020h,070h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 90cc   p......
	defb 030h,070h,0f8h,0f8h,01fh,03fh,03fh,03fh	; 90d4  0p...???
	defb 00eh,01fh,01fh,03fh,0f8h,0fch,0feh,0feh	; 90dc  ...?....
	defb 001h,001h,003h,07ch,001h,0ffh,0ffh,0ffh	; 90e4  ...|....

; ----------------------------------------------------------------------
; DATOS colores_publico: Con repeticiones
;   0x90ec..0x91d4  (232 bytes)
DATA_colores_publico:
	defb 08bh,0e1h,081h,010h,08ah,0e1h,001h,010h,0b1h,081h,0b1h,08ah,0e1h,001h,0e1h,010h	; 90ec  ................
	defb 001h,010h,0b1h,081h,0e1h,001h,0e1h,0beh,082h,09eh,081h,0e1h,001h,0e1h,0beh,001h	; 90fc  ................
	defb 09eh,094h,081h,094h,081h,010h,081h,0e1h,082h,040h,082h,0e1h,001h,0b3h,043h,081h	; 910c  .........@....C.
	defb 043h,082h,0e1h,082h,093h,081h,0b1h,001h,0b1h,041h,082h,094h,082h,0e1h,082h,0d4h	; 911c  C........A......
	defb 082h,0e1h,081h,0deh,081h,0d2h,082h,0b1h,001h,0beh,0e2h,081h,020h,08dh,0e1h,001h	; 912c  ............ ...
	defb 0e0h,0b1h,001h,0b1h,031h,081h,031h,081h,0e1h,001h,0e1h,0b1h,082h,041h,082h,0e1h	; 913c  ....1.1......A..
	defb 081h,0b1h,081h,041h,089h,0e1h,001h,0beh,09eh,082h,09eh,081h,0e1h,001h,0beh,0b9h	; 914c  ...A............
	defb 082h,094h,081h,010h,001h,0e1h,041h,082h,041h,081h,0e1h,001h,0e1h,0b3h,082h,043h	; 915c  ......A.A......C
	defb 082h,031h,082h,093h,081h,041h,001h,041h,094h,082h,094h,081h,041h,001h,041h,0dbh	; 916c  .1...A.A....A.A.
	defb 082h,0d4h,081h,0e1h,001h,0e1h,0dbh,082h,0d2h,081h,0e1h,001h,0e1h,0b1h,001h,0b2h	; 917c  ................
	defb 020h,081h,020h,082h,0e1h,001h,0e1h,010h,081h,010h,083h,0e1h,001h,0e1h,0b1h,091h	; 918c   . .............
	defb 0e1h,001h,0e1h,0beh,082h,094h,001h,010h,0e1h,081h,0e1h,082h,041h,001h,0b1h,031h	; 919c  ............A..1
	defb 081h,031h,001h,030h,043h,081h,043h,081h,0e1h,001h,031h,093h,082h,093h,081h,041h	; 91ac  .1.0C.C...1....A
	defb 083h,094h,082h,041h,082h,0d4h,082h,0e1h,001h,0deh,0d2h,081h,0d2h,081h,0e1h,001h	; 91bc  ...A............
	defb 0e1h,0beh,001h,0e2h,020h,081h,020h,000h	; 91cc  .... . .

; ----------------------------------------------------------------------
; DATOS nombres_juez_quieto: Cinco filas de tres
;   0x91d4..0x91e3  (15 bytes)
DATA_nombres_juez_quieto:
	defb 0c4h,0c0h,0cfh	; 91d4
	defb 0c5h,0c1h,0d0h	; 91d7
	defb 0c6h,0c2h,0d1h	; 91da
	defb 0c7h,0c3h,0d2h	; 91dd
	defb 0dah,0dbh,0dch	; 91e0

; ----------------------------------------------------------------------
; DATOS nombres_juez_derecha: Cinco filas de tres
;   0x91e3..0x91f2  (15 bytes)
DATA_nombres_juez_derecha:
	defb 0c8h,0c9h,0cah	; 91e3
	defb 0cbh,0cch,0cdh	; 91e6
	defb 0c6h,0c2h,0ceh	; 91e9
	defb 0c7h,0c3h,0d2h	; 91ec
	defb 0dah,0dbh,0dch	; 91ef

; ----------------------------------------------------------------------
; DATOS nombres_juez_izquierda: Cinco filas de tres
;   0x91f2..0x9201  (15 bytes)
DATA_nombres_juez_izquierda:
	defb 0d5h,0d4h,0d3h	; 91f2
	defb 0d8h,0d7h,0d6h	; 91f5
	defb 0d9h,0c2h,0d1h	; 91f8
	defb 0c7h,0c3h,0d2h	; 91fb
	defb 0dah,0dbh,0dch	; 91fe

; ----------------------------------------------------------------------
; DATOS nombres_juez_a_oscuras: Cinco filas de tres
;   0x9201..0x9210  (15 bytes)
DATA_nombres_juez_a_oscuras:
	defb 0e8h,0e8h,0e8h	; 9201
	defb 0e8h,0e8h,0e8h	; 9204
	defb 0e8h,0e8h,0e8h	; 9207
	defb 0e8h,0e8h,0e8h	; 920a
	defb 0e8h,0e8h,0e8h	; 920d

; ----------------------------------------------------------------------
; DATOS dibujos_juez_cabeza: Cuatro caracteres
;   0x9210..0x9230  (32 bytes)
DATA_dibujos_juez_cabeza:
	defb 081h,0ffh,0ffh,0ffh,0c7h,0ffh,099h,0dbh	; 9210  ........
	defb 0dbh,0e7h,0e7h,07eh,0c3h,0ffh,0e7h,0e7h	; 9218  ...~....
	defb 0e7h,0c3h,0c3h,0c3h,0c3h,0c3h,0e7h,0ffh	; 9220  ........
	defb 03ch,0ffh,0ffh,0ffh,0ffh,018h,018h,018h	; 9228  <.......

; ----------------------------------------------------------------------
; DATOS dibujos_juez: Once caracteres, que se copian tambien vueltos
;   0x9230..0x9288  (88 bytes)
DATA_dibujos_juez:
	defb 0ffh,0fch,0fch,0fch,0feh,0feh,001h,001h	; 9230  ........
	defb 001h,0ffh,0ffh,0ffh,003h,00fh,00fh,01fh	; 9238  ........
	defb 01fh,01fh,01dh,03dh,03dh,01fh,01fh,00fh	; 9240  ...==...
	defb 0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 9248  ........
	defb 0feh,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 9250  ........
	defb 001h,0ffh,0ffh,0ffh,01ch,01fh,0b9h,0fdh	; 9258  ........
	defb 0ffh,07fh,07fh,07fh,0ffh,0ffh,0ffh,00eh	; 9260  ........
	defb 0feh,0feh,0ffh,0ffh,003h,00fh,00fh,01fh	; 9268  ........
	defb 0fdh,07fh,079h,03eh,0c3h,0ffh,0e7h,0e7h	; 9270  ..y>....
	defb 08fh,08fh,00fh,00fh,08fh,0f7h,0fbh,0ffh	; 9278  ........
	defb 0ffh,0ffh,0feh,080h,080h,080h,080h,07fh	; 9280  ........

; ----------------------------------------------------------------------
; DATOS dibujos_juez_piernas: Tres caracteres
;   0x9288..0x92a0  (24 bytes)
DATA_dibujos_juez_piernas:
	defb 0feh,0feh,0feh,0feh,0feh,0fch,0f0h,0f0h	; 9288  ........
	defb 018h,018h,018h,018h,018h,018h,018h,099h	; 9290  ........
	defb 07fh,07fh,07fh,07fh,07fh,03fh,00fh,00fh	; 9298  .....?..

; ----------------------------------------------------------------------
; DATOS colores_juez: Con repeticiones
;   0x92a0..0x934e  (174 bytes)
DATA_colores_juez:
	defb 001h,061h,010h,081h,010h,082h,0b1h,001h,0b1h,0bah,001h,0b1h,0b6h,081h,0fah,001h	; 92a0  .a..............
	defb 0f8h,0f1h,083h,0f8h,001h,0f8h,010h,001h,061h,010h,081h,010h,001h,010h,0e1h,081h	; 92b0  ........a.......
	defb 0e1h,083h,061h,081h,0b6h,001h,0b6h,060h,081h,060h,084h,0f6h,001h,0f6h,0b6h,081h	; 92c0  ..a....`.`......
	defb 0b6h,084h,0e1h,084h,061h,001h,061h,010h,081h,010h,082h,0b1h,083h,061h,001h,060h	; 92d0  ....a.a......a.`
	defb 0b6h,082h,061h,082h,0f6h,081h,0b1h,001h,0b1h,0b6h,081h,0fah,001h,0f8h,0f1h,081h	; 92e0  ..a.............
	defb 0b6h,083h,0f6h,083h,0f6h,001h,0f6h,061h,083h,061h,081h,0b6h,001h,0b6h,060h,081h	; 92f0  .......a.a....`.
	defb 060h,084h,0f6h,001h,0f6h,0b6h,081h,0b6h,084h,0e1h,084h,061h,001h,061h,010h,081h	; 9300  `..........a.a..
	defb 010h,082h,0b1h,083h,061h,001h,060h,0b6h,082h,061h,082h,0f6h,081h,0b1h,001h,0b1h	; 9310  ....a.`..a......
	defb 0b6h,081h,0fah,001h,0f8h,0f1h,081h,0b6h,083h,0f6h,083h,0f6h,001h,0f6h,061h,081h	; 9320  ..............a.
	defb 0e1h,001h,0e1h,0f1h,001h,0f1h,0e1h,081h,0e1h,081h,0e1h,001h,0e1h,0f1h,001h,0f1h	; 9330  ................
	defb 0e1h,081h,0e1h,081h,0e1h,001h,0e1h,0f1h,001h,0f1h,0e1h,081h,0e1h,000h	; 9340  ..............

; ----------------------------------------------------------------------
; DATOS nombres_titulo_1: チャンピオン, cinco filas de trece
;   0x934e..0x938f  (65 bytes)
DATA_nombres_titulo_1:
	defb 030h,031h,032h,030h,030h,030h,030h,033h,034h,035h,030h,030h,036h	; 934e  0120000345006
	defb 037h,038h,039h,03ah,03bh,03ch,03dh,03eh,03fh,040h,041h,042h,043h	; 935b  789:;<=>?@ABC
	defb 044h,045h,046h,047h,048h,049h,04ah,04bh,04ch,04dh,04eh,04fh,050h	; 9368  DEFGHIJKLMNOP
	defb 030h,051h,052h,053h,054h,055h,056h,057h,058h,059h,05ah,05bh,030h	; 9375  0QRSTUVWXYZ[0
	defb 030h,05ch,030h,05dh,05eh,030h,030h,030h,030h,030h,030h,030h,030h	; 9382  0\0]^00000000

; ----------------------------------------------------------------------
; DATOS nombres_titulo_2: 剣道, nueve filas de quince
;   0x938f..0x9416  (135 bytes)
DATA_nombres_titulo_2:
	defb 060h,061h,062h,063h,064h,065h,066h,067h,068h,069h,06ah,06bh,06ch,06dh,06eh	; 938f  `abcdefghijklmn
	defb 06fh,070h,071h,072h,073h,074h,075h,076h,077h,078h,079h,07ah,07bh,07ch,07dh	; 939e  opqrstuvwxyz{|}
	defb 07eh,07fh,080h,081h,082h,083h,084h,085h,086h,087h,088h,089h,08ah,08bh,08ch	; 93ad  ~..............
	defb 08dh,08eh,08fh,090h,091h,092h,093h,094h,095h,096h,097h,098h,099h,09ah,09bh	; 93bc  ...............
	defb 09ch,09dh,09eh,09fh,0a0h,0a1h,0a2h,0a3h,0a4h,0a5h,0a6h,0a7h,0a8h,0a9h,0aah	; 93cb  ...............
	defb 0abh,0ach,0adh,0aeh,0afh,0b0h,0b1h,0b2h,0b3h,0b4h,0b5h,0b6h,0b7h,0b8h,0b9h	; 93da  ...............
	defb 0bah,0bbh,0bch,0bdh,0beh,0bfh,0c0h,0c1h,0c2h,0c3h,0c4h,0c5h,0c6h,0c7h,0c8h	; 93e9  ...............
	defb 0c9h,0cah,0cbh,0cch,0cdh,0ceh,0cfh,0d0h,0d1h,0d2h,0d3h,0d4h,0d5h,0d6h,0d7h	; 93f8  ...............
	defb 0d8h,0d9h,0dah,0dbh,0dch,0ddh,0deh,0dfh,0e0h,0e1h,0e2h,0e3h,0e4h,0e5h,0e6h	; 9407  ...............

; ----------------------------------------------------------------------
; DATOS dibujos_titulo_letras: Con repeticiones: 183 caracteres
;   0x9416..0x9882  (1132 bytes)
DATA_dibujos_titulo_letras:
	defb 086h,000h,001h,00ch,01fh,001h,03fh,07fh,083h,000h,001h,0c0h,0e0h,083h,000h,001h	; 9416  ......?.........
	defb 01ch,02eh,083h,000h,001h,000h,001h,083h,000h,001h,000h,0c0h,082h,000h,001h,000h	; 9426  ................
	defb 008h,001h,008h,018h,081h,000h,001h,001h,003h,001h,003h,007h,001h,006h,004h,001h	; 9436  ................
	defb 07fh,0ffh,001h,0f8h,0ech,001h,0deh,01eh,001h,01fh,03fh,001h,0e0h,000h,081h,000h	; 9446  ..........?.....
	defb 001h,000h,0e0h,001h,0fch,0feh,081h,000h,001h,000h,001h,082h,000h,081h,000h,001h	; 9456  ................
	defb 0c0h,0f8h,001h,0feh,0ffh,001h,07fh,05eh,081h,000h,001h,000h,001h,001h,001h,003h	; 9466  .......^........
	defb 001h,006h,00eh,001h,000h,080h,081h,080h,001h,020h,070h,001h,073h,0ffh,081h,066h	; 9476  ......... p.s..f
	defb 081h,06eh,001h,07ch,078h,001h,0f8h,0f0h,082h,001h,001h,03fh,07fh,001h,07fh,039h	; 9486  .n.|x......?...9
	defb 001h,0e0h,0f0h,001h,0f0h,0fch,081h,0feh,001h,0fch,0f0h,001h,03ch,03fh,001h,01fh	; 9496  ............<?..
	defb 00fh,001h,00fh,007h,001h,00fh,01bh,081h,000h,001h,0c0h,0e0h,001h,0e0h,0e1h,001h	; 94a6  ................
	defb 0e3h,0c7h,001h,018h,030h,001h,070h,060h,001h,0e0h,0c0h,001h,0c0h,080h,001h,000h	; 94b6  ....0.p`........
	defb 003h,081h,01fh,081h,00fh,001h,006h,000h,082h,0ffh,001h,0ffh,09fh,001h,01fh,01eh	; 94c6  ................
	defb 001h,0feh,0fch,001h,080h,000h,001h,00ch,00fh,001h,007h,006h,081h,000h,001h,038h	; 94d6  ...............8
	defb 07eh,001h,0ffh,0feh,001h,07ch,078h,001h,040h,000h,082h,000h,081h,001h,001h,00ch	; 94e6  ~....|x.@.......
	defb 01dh,001h,03dh,079h,001h,0f9h,0f3h,081h,0f3h,001h,0ffh,0feh,081h,0e0h,001h,0e0h	; 94f6  ..=y............
	defb 0c0h,081h,0c0h,001h,0c0h,000h,083h,000h,081h,001h,001h,003h,007h,001h,00fh,01fh	; 9506  ................
	defb 001h,03fh,07dh,084h,0f0h,001h,010h,000h,082h,000h,001h,001h,003h,001h,00fh,01fh	; 9516  .?}.............
	defb 001h,01eh,03eh,001h,07ch,0fch,081h,0f8h,001h,080h,000h,083h,000h,001h,01eh,03eh	; 9526  ..>.|..........>
	defb 081h,03ch,001h,038h,078h,081h,070h,001h,00fh,01bh,001h,003h,001h,001h,001h,000h	; 9536  .<.8x.p.........
	defb 081h,000h,001h,070h,060h,001h,0c0h,080h,081h,0c0h,001h,0c0h,060h,001h,003h,007h	; 9546  ...p`.......`...
	defb 001h,00fh,01fh,001h,07fh,0ffh,001h,0ffh,07fh,081h,0e3h,001h,0e3h,0c3h,001h,0c1h	; 9556  ................
	defb 080h,001h,080h,000h,001h,0c0h,0e7h,081h,0ffh,001h,0ffh,0fch,081h,000h,001h,078h	; 9566  ...............x
	defb 0fch,001h,0fdh,0f1h,001h,083h,002h,081h,000h,001h,0f9h,0e1h,001h,0c1h,080h,082h	; 9576  ................
	defb 000h,082h,0f0h,001h,0e0h,000h,081h,000h,001h,00fh,03fh,001h,03fh,01fh,001h,00fh	; 9586  ..........?.?...
	defb 007h,081h,000h,081h,0f0h,081h,0e0h,001h,0c0h,080h,081h,000h,001h,060h,040h,083h	; 9596  .............`@.
	defb 000h,001h,060h,020h,083h,000h,001h,01eh,000h,098h,000h,001h,001h,003h,081h,001h	; 95a6  ..` ............
	defb 081h,000h,001h,000h,0c0h,001h,0f0h,0f8h,082h,0f8h,092h,000h,001h,000h,006h,001h	; 95b6  ................
	defb 00fh,007h,081h,000h,001h,000h,001h,081h,003h,001h,003h,0c1h,081h,000h,001h,080h	; 95c6  ................
	defb 0e0h,001h,0f8h,0fch,001h,0fch,0f8h,08bh,000h,001h,000h,001h,081h,000h,001h,0e0h	; 95d6  ................
	defb 0f8h,001h,0feh,0ffh,001h,0ffh,0fch,083h,000h,001h,01ch,07fh,088h,000h,001h,0f8h	; 95e6  ................
	defb 0f0h,083h,0f0h,088h,000h,001h,00ch,00fh,081h,007h,081h,003h,001h,001h,000h,001h	; 95f6  ................
	defb 000h,080h,001h,0e0h,0f0h,081h,0f8h,001h,0f8h,0f0h,001h,007h,003h,001h,003h,001h	; 9606  ................
	defb 001h,001h,000h,081h,000h,001h,0e7h,0fdh,001h,0f9h,0fbh,081h,0ffh,001h,03fh,0ffh	; 9616  ..............?.
	defb 001h,0f0h,081h,001h,01fh,0ffh,082h,0ffh,001h,000h,080h,001h,0c0h,0e0h,001h,0f0h	; 9626  ................
	defb 0f8h,081h,0f8h,084h,000h,001h,001h,003h,001h,007h,00fh,001h,00fh,01ch,001h,030h	; 9636  ...............0
	defb 001h,001h,0f0h,0e0h,001h,0c0h,080h,001h,003h,00fh,001h,03fh,0ffh,001h,03fh,01fh	; 9646  ...........?..?.
	defb 001h,00fh,0c7h,081h,0e0h,001h,0c0h,080h,001h,080h,0c0h,001h,0c0h,080h,001h,000h	; 9656  ................
	defb 00ch,001h,01eh,03fh,084h,000h,084h,0e0h,08ch,000h,001h,0c0h,080h,082h,000h,001h	; 9666  ...?............
	defb 000h,078h,001h,007h,07fh,081h,07fh,001h,03fh,03ch,001h,030h,000h,081h,0ffh,001h	; 9676  .x......?<.0....
	defb 0ffh,0fch,001h,07ch,078h,001h,0e0h,0c1h,001h,0feh,0e0h,081h,000h,001h,000h,0fch	; 9686  ...|x...........
	defb 001h,07eh,0ffh,001h,030h,000h,087h,000h,001h,001h,000h,082h,000h,001h,007h,003h	; 9696  .~..0...........
	defb 001h,0ffh,0fch,001h,07fh,03fh,001h,00fh,007h,001h,00fh,0bfh,081h,000h,001h,03ch	; 96a6  .....?.........<
	defb 0feh,001h,0ffh,08fh,081h,00fh,001h,01fh,00fh,081h,00fh,001h,00fh,08fh,081h,00fh	; 96b6  ................
	defb 081h,010h,081h,020h,001h,020h,040h,081h,0c0h,084h,0e0h,088h,000h,001h,000h,001h	; 96c6  ... . @.........
	defb 001h,003h,007h,001h,00fh,03fh,001h,0ffh,07fh,081h,0fch,001h,0f8h,0f0h,001h,0f0h	; 96d6  .....?..........
	defb 0e0h,081h,0e0h,081h,001h,001h,002h,000h,082h,000h,001h,083h,0cfh,001h,0d8h,0e0h	; 96e6  ................
	defb 001h,0e3h,0efh,081h,0ffh,001h,0ffh,03fh,001h,01fh,09fh,001h,0dfh,0ffh,001h,0ffh	; 96f6  .......?........
	defb 0dfh,082h,080h,086h,000h,001h,003h,001h,083h,000h,001h,0e7h,0c7h,001h,0c7h,0e7h	; 9706  ................
	defb 001h,0e7h,0efh,001h,07fh,03fh,001h,00eh,01eh,001h,07ch,0fch,001h,0fch,0f8h,001h	; 9716  .....?....|.....
	defb 080h,000h,083h,00fh,001h,007h,000h,001h,0c0h,080h,082h,080h,081h,000h,084h,0e0h	; 9726  ................
	defb 088h,000h,001h,03fh,01fh,001h,00dh,001h,001h,001h,000h,081h,000h,082h,0c0h,081h	; 9736  ...?............
	defb 0e0h,001h,0f0h,070h,082h,000h,082h,001h,001h,0ffh,0ech,001h,0e0h,0e1h,001h,0e7h	; 9746  ...p............
	defb 0efh,081h,0ffh,081h,01fh,001h,01fh,09eh,081h,0deh,001h,0deh,09eh,08ch,000h,001h	; 9756  ................
	defb 017h,007h,001h,007h,00eh,001h,00eh,01eh,001h,01ch,03ch,082h,000h,001h,070h,03eh	; 9766  ..........<...p>
	defb 001h,01fh,00fh,083h,000h,001h,080h,0c0h,084h,000h,082h,0e0h,001h,0e0h,0f0h,081h	; 9776  ................
	defb 0f0h,086h,000h,001h,00fh,003h,083h,000h,001h,000h,0f9h,001h,0ffh,01fh,081h,078h	; 9786  ...............x
	defb 001h,07ch,0fch,001h,0f8h,0f0h,001h,0e0h,0f0h,083h,001h,081h,000h,001h,0ffh,0e6h	; 9796  .|..............
	defb 001h,0e4h,0e8h,001h,0f8h,0ffh,081h,0ffh,082h,01eh,082h,0feh,089h,000h,001h,001h	; 97a6  ................
	defb 003h,001h,007h,00fh,001h,00fh,01eh,001h,078h,0f8h,081h,0f0h,001h,0e0h,0c0h,001h	; 97b6  ........x.......
	defb 080h,000h,081h,007h,001h,00fh,01fh,001h,01ch,030h,081h,000h,001h,0e0h,0f0h,001h	; 97c6  .........0......
	defb 0f0h,0f8h,001h,0f8h,070h,081h,000h,001h,000h,0a0h,001h,050h,078h,001h,0bch,07eh	; 97d6  ....p......Px..~
	defb 081h,03fh,082h,0f0h,082h,0f8h,088h,000h,001h,007h,00fh,001h,0ffh,03eh,001h,00ch	; 97e6  .?...........>..
	defb 000h,081h,000h,001h,0fch,0ffh,001h,0ffh,03fh,001h,01fh,007h,001h,003h,001h,001h	; 97f6  ........?.......
	defb 000h,080h,001h,0e0h,0f8h,001h,0fch,0ffh,081h,0ffh,001h,07fh,038h,082h,000h,001h	; 9806  ............8...
	defb 0c0h,0f8h,001h,00eh,004h,086h,000h,001h,000h,0ffh,083h,000h,001h,000h,0e0h,001h	; 9816  ................
	defb 030h,000h,08fh,000h,081h,01fh,081h,00fh,081h,007h,081h,003h,081h,0f8h,001h,0f8h	; 9826  0...............
	defb 0fch,081h,0fch,081h,0feh,090h,000h,001h,0ffh,03fh,001h,01fh,007h,001h,001h,000h	; 9836  .........?......
	defb 081h,000h,082h,0ffh,001h,0ffh,07fh,001h,01fh,007h,086h,0ffh,001h,0ffh,0feh,001h	; 9846  ................
	defb 0f8h,0f0h,001h,0f0h,0e0h,001h,0c0h,080h,092h,000h,001h,001h,000h,083h,000h,081h	; 9856  ................
	defb 0feh,001h,07ch,03ch,001h,018h,000h,095h,000h,001h,001h,000h,083h,000h,001h,0ffh	; 9866  ..|<............
	defb 07fh,001h,01ch,000h,082h,000h,001h,0c0h,000h,087h,000h,000h	; 9876  ............

; ----------------------------------------------------------------------
; DATOS fichas_de_figura: Ancho en caracteres y donde estan los nombres:
;   primero las de la derecha, luego las de la izquierda y las de la silueta
;   0x9882..0x9942  (192 bytes)
DATA_fichas_de_figura:
	defb 003h	; 9882
	defw 09942h	; 9883  -> DATA_figura_der_entra_0
	defb 004h	; 9885
	defw 09954h	; 9886  -> DATA_figura_der_entra_1
	defw 0c003h	; 9888
	defw 00399h	; 988a
	defw 099d2h	; 988c  -> DATA_figura_der_saluda_1
	defw 0e403h	; 988e
	defw 00499h	; 9890
	defw 099f6h	; 9892  -> DATA_figura_der_en_guardia_1
	defw 03803h	; 9894
	defw 0049ah	; 9896
	defw 09a4ah	; 9898  -> DATA_figura_der_men_1
	defw 06203h	; 989a
	defw 0049ah	; 989c
	defw 09a74h	; 989e  -> DATA_figura_der_do_1
	defw 00e03h	; 98a0
	defw 0049ah	; 98a2
	defw 09a8ch	; 98a4  -> DATA_figura_der_kote_1
	defw 00e03h	; 98a6
	defw 0049ah	; 98a8
	defw 09a20h	; 98aa  -> DATA_figura_der_tsuki_1
	defw 04203h	; 98ac
	defw 00499h	; 98ae
	defw 09954h	; 98b0  -> DATA_figura_der_entra_1
	defw 06c03h	; 98b2
	defw 00499h	; 98b4
	defw 0997eh	; 98b6  -> DATA_figura_der_se_va_1
	defw 09603h	; 98b8
	defw 00499h	; 98ba
	defw 099a8h	; 98bc  -> DATA_figura_der_se_va_ganando_1
	defw 0a403h	; 98be
	defw 0039ah	; 98c0
	defw 09ab6h	; 98c2  -> DATA_figura_der_sin_casco_0
	defw 0c803h	; 98c4
	defw 0039ah	; 98c6
	defw 09adah	; 98c8  -> DATA_figura_der_chica_0
	defw 0ec03h	; 98ca
	defw 0039ah	; 98cc
	defw 09afeh	; 98ce  -> DATA_figura_izq_entra_0
	defw 01004h	; 98d0
	defw 0039bh	; 98d2
	defw 09b52h	; 98d4  -> DATA_figura_izq_saluda_0
	defw 06403h	; 98d6
	defw 0039bh	; 98d8
	defw 09b76h	; 98da  -> DATA_figura_izq_en_guardia_0
	defw 08804h	; 98dc
	defw 0039bh	; 98de
	defw 09bcah	; 98e0  -> DATA_figura_izq_men_0
	defw 0dc04h	; 98e2
	defw 0039bh	; 98e4
	defw 09bf4h	; 98e6  -> DATA_figura_izq_do_0
	defw 00604h	; 98e8
	defw 0039ch	; 98ea
	defw 09ba0h	; 98ec  -> DATA_figura_izq_kote_0
	defw 01e04h	; 98ee
	defw 0039ch	; 98f0
	defw 09ba0h	; 98f2  -> DATA_figura_izq_kote_0
	defw 0b204h	; 98f4
	defw 0039bh	; 98f6
	defw 09afeh	; 98f8  -> DATA_figura_izq_entra_0
	defw 01004h	; 98fa
	defw 0039bh	; 98fc
	defw 09b28h	; 98fe  -> DATA_figura_izq_se_va_0
	defw 03a04h	; 9900
	defw 0039bh	; 9902
	defw 09c36h	; 9904  -> DATA_figura_izq_de_frente_0
	defw 04803h	; 9906
	defw 0039ch	; 9908
	defw 09c5ah	; 990a  -> DATA_figura_izq_sin_casco_1
	defw 06c03h	; 990c
	defw 0039ch	; 990e
	defw 09c7eh	; 9910  -> DATA_figura_izq_chica_1
	defw 09003h	; 9912
	defw 0049ch	; 9914
	defw 09ca2h	; 9916  -> DATA_figura_oscuras_entra_1
	defw 00e03h	; 9918
	defw 0039dh	; 991a
	defw 09d20h	; 991c  -> DATA_figura_oscuras_saluda_1
	defw 0ba03h	; 991e
	defw 0049ch	; 9920
	defw 09ccch	; 9922  -> DATA_figura_oscuras_en_guardia_1
	defw 0e403h	; 9924
	defw 0049ch	; 9926
	defw 09cf6h	; 9928  -> DATA_figura_oscuras_men_1
	defw 03203h	; 992a
	defw 0049dh	; 992c
	defw 09d44h	; 992e  -> DATA_figura_oscuras_do_1
	defw 05c03h	; 9930
	defw 0049dh	; 9932
	defw 09d6eh	; 9934  -> DATA_figura_oscuras_kote_1
	defw 05c03h	; 9936
	defw 0049dh	; 9938
	defw 09d86h	; 993a  -> DATA_figura_oscuras_tsuki_1
	defw 09003h	; 993c
	defw 0049ch	; 993e
	defw 09ca2h	; 9940  -> DATA_figura_oscuras_entra_1

; ----------------------------------------------------------------------
; DATOS figura_der_entra_0: Seis filas de 3
;   0x9942..0x9954  (18 bytes)
DATA_figura_der_entra_0:
	defb 004h,005h,006h	; 9942
	defb 00eh,00fh,010h	; 9945
	defb 01dh,01eh,01fh	; 9948
	defb 02ah,02bh,029h	; 994b
	defb 031h,02dh,030h	; 994e
	defb 039h,03ah,03bh	; 9951

; ----------------------------------------------------------------------
; DATOS figura_der_entra_1: Seis filas de 4
;   0x9954..0x996c  (24 bytes)
DATA_figura_der_entra_1:
	defb 0eah,000h,001h,0eah	; 9954
	defb 0eah,007h,008h,0eah	; 9958
	defb 04bh,04ch,04dh,0eah	; 995c
	defb 020h,053h,054h,0eah	; 9960
	defb 02fh,02dh,02dh,056h	; 9964
	defb 0eah,05fh,060h,0eah	; 9968

; ----------------------------------------------------------------------
; DATOS figura_der_se_va_0: Seis filas de 3
;   0x996c..0x997e  (18 bytes)
DATA_figura_der_se_va_0:
	defb 0eah,001h,000h	; 996c
	defb 004h,003h,002h	; 996f
	defb 007h,006h,005h	; 9972
	defb 00ah,009h,008h	; 9975
	defb 00ch,00ch,00bh	; 9978
	defb 00eh,00dh,03eh	; 997b

; ----------------------------------------------------------------------
; DATOS figura_der_se_va_1: Seis filas de 4
;   0x997e..0x9996  (24 bytes)
DATA_figura_der_se_va_1:
	defb 0eah,011h,010h,00fh	; 997e
	defb 015h,014h,013h,012h	; 9982
	defb 019h,018h,017h,016h	; 9986
	defb 01ch,01bh,01ah,0eah	; 998a
	defb 01eh,00ch,01dh,0eah	; 998e
	defb 021h,020h,01fh,0eah	; 9992

; ----------------------------------------------------------------------
; DATOS figura_der_se_va_ganando_0: Seis filas de 3
;   0x9996..0x99a8  (18 bytes)
DATA_figura_der_se_va_ganando_0:
	defb 022h,023h,024h	; 9996
	defb 027h,028h,029h	; 9999
	defb 02ch,02dh,02eh	; 999c
	defb 032h,033h,034h	; 999f
	defb 038h,039h,03ah	; 99a2
	defb 03fh,040h,041h	; 99a5

; ----------------------------------------------------------------------
; DATOS figura_der_se_va_ganando_1: Seis filas de 4
;   0x99a8..0x99c0  (24 bytes)
DATA_figura_der_se_va_ganando_1:
	defb 0eah,025h,026h,0eah	; 99a8
	defb 0eah,02ah,02bh,0eah	; 99ac
	defb 0eah,02fh,030h,031h	; 99b0
	defb 0eah,035h,036h,037h	; 99b4
	defb 03bh,03ch,03dh,03eh	; 99b8
	defb 042h,043h,044h,0eah	; 99bc

; ----------------------------------------------------------------------
; DATOS figura_der_saluda_0: Seis filas de 3
;   0x99c0..0x99d2  (18 bytes)
DATA_figura_der_saluda_0:
	defb 0eah,000h,001h	; 99c0
	defb 0eah,007h,008h	; 99c3
	defb 018h,019h,012h	; 99c6
	defb 020h,025h,026h	; 99c9
	defb 0eah,02dh,02dh	; 99cc
	defb 0eah,035h,036h	; 99cf

; ----------------------------------------------------------------------
; DATOS figura_der_saluda_1: Seis filas de 3
;   0x99d2..0x99e4  (18 bytes)
DATA_figura_der_saluda_1:
	defb 002h,003h,0eah	; 99d2
	defb 009h,00ah,00bh	; 99d5
	defb 015h,016h,017h	; 99d8
	defb 020h,023h,024h	; 99db
	defb 0eah,02dh,02dh	; 99de
	defb 0eah,035h,036h	; 99e1

; ----------------------------------------------------------------------
; DATOS figura_der_en_guardia_0: Seis filas de 3
;   0x99e4..0x99f6  (18 bytes)
DATA_figura_der_en_guardia_0:
	defb 0eah,000h,001h	; 99e4
	defb 0eah,007h,008h	; 99e7
	defb 01ch,011h,012h	; 99ea
	defb 027h,028h,029h	; 99ed
	defb 02fh,02dh,030h	; 99f0
	defb 0eah,037h,038h	; 99f3

; ----------------------------------------------------------------------
; DATOS figura_der_en_guardia_1: Seis filas de 4
;   0x99f6..0x9a0e  (24 bytes)
DATA_figura_der_en_guardia_1:
	defb 0eah,03ch,03dh,03eh	; 99f6
	defb 042h,043h,044h,041h	; 99fa
	defb 047h,048h,049h,04ah	; 99fe
	defb 0eah,050h,051h,052h	; 9a02
	defb 02fh,02dh,02dh,056h	; 9a06
	defb 0eah,05ch,05dh,05eh	; 9a0a

; ----------------------------------------------------------------------
; DATOS figura_der_kote_0: Seis filas de 3
;   0x9a0e..0x9a20  (18 bytes)
DATA_figura_der_kote_0:
	defb 0eah,000h,001h	; 9a0e
	defb 0eah,007h,008h	; 9a11
	defb 00ch,011h,012h	; 9a14
	defb 020h,021h,022h	; 9a17
	defb 02ch,02dh,02eh	; 9a1a
	defb 032h,033h,034h	; 9a1d

; ----------------------------------------------------------------------
; DATOS figura_der_tsuki_1: Seis filas de 4
;   0x9a20..0x9a38  (24 bytes)
DATA_figura_der_tsuki_1:
	defb 03ch,03dh,03eh,0eah	; 9a20
	defb 03fh,040h,041h,0eah	; 9a24
	defb 00ch,045h,046h,0eah	; 9a28
	defb 0eah,04eh,04fh,0eah	; 9a2c
	defb 0eah,02dh,02dh,055h	; 9a30
	defb 0eah,057h,058h,059h	; 9a34

; ----------------------------------------------------------------------
; DATOS figura_der_men_0: Seis filas de 3
;   0x9a38..0x9a4a  (18 bytes)
DATA_figura_der_men_0:
	defb 002h,001h,000h	; 9a38
	defb 005h,004h,003h	; 9a3b
	defb 008h,007h,006h	; 9a3e
	defb 00bh,00ah,009h	; 9a41
	defb 00eh,00dh,00ch	; 9a44
	defb 011h,010h,00fh	; 9a47

; ----------------------------------------------------------------------
; DATOS figura_der_men_1: Seis filas de 4
;   0x9a4a..0x9a62  (24 bytes)
DATA_figura_der_men_1:
	defb 0eah,000h,001h,0eah	; 9a4a
	defb 0eah,007h,008h,0eah	; 9a4e
	defb 00ch,045h,017h,0eah	; 9a52
	defb 0eah,04eh,04fh,0eah	; 9a56
	defb 02fh,02dh,02dh,055h	; 9a5a
	defb 0eah,05ah,05bh,059h	; 9a5e

; ----------------------------------------------------------------------
; DATOS figura_der_do_0: Seis filas de 3
;   0x9a62..0x9a74  (18 bytes)
DATA_figura_der_do_0:
	defb 0eah,000h,001h	; 9a62
	defb 0eah,007h,008h	; 9a65
	defb 013h,014h,012h	; 9a68
	defb 020h,021h,022h	; 9a6b
	defb 02ch,02dh,02eh	; 9a6e
	defb 032h,033h,034h	; 9a71

; ----------------------------------------------------------------------
; DATOS figura_der_do_1: Seis filas de 4
;   0x9a74..0x9a8c  (24 bytes)
DATA_figura_der_do_1:
	defb 0eah,000h,001h,0eah	; 9a74
	defb 0eah,007h,008h,0eah	; 9a78
	defb 01ch,011h,017h,0eah	; 9a7c
	defb 027h,04eh,04fh,0eah	; 9a80
	defb 02fh,02dh,02dh,055h	; 9a84
	defb 0eah,05ah,05bh,059h	; 9a88

; ----------------------------------------------------------------------
; DATOS figura_der_kote_1: Seis filas de 4
;   0x9a8c..0x9aa4  (24 bytes)
DATA_figura_der_kote_1:
	defb 0eah,000h,001h,0eah	; 9a8c
	defb 0eah,007h,008h,0eah	; 9a90
	defb 00ch,011h,017h,0eah	; 9a94
	defb 0eah,04eh,04fh,0eah	; 9a98
	defb 02fh,02dh,02dh,055h	; 9a9c
	defb 0eah,05ah,05bh,059h	; 9aa0

; ----------------------------------------------------------------------
; DATOS figura_der_de_frente_0: Seis filas de 3
;   0x9aa4..0x9ab6  (18 bytes)
DATA_figura_der_de_frente_0:
	defb 000h,001h,002h	; 9aa4
	defb 00ch,00dh,00eh	; 9aa7
	defb 01bh,01ch,01dh	; 9aaa
	defb 022h,023h,024h	; 9aad
	defb 026h,027h,028h	; 9ab0
	defb 02bh,02ch,02dh	; 9ab3

; ----------------------------------------------------------------------
; DATOS figura_der_sin_casco_0: Seis filas de 3
;   0x9ab6..0x9ac8  (18 bytes)
DATA_figura_der_sin_casco_0:
	defb 0eah,003h,004h	; 9ab6
	defb 00fh,010h,011h	; 9ab9
	defb 01eh,01fh,020h	; 9abc
	defb 025h,023h,024h	; 9abf
	defb 029h,027h,02ah	; 9ac2
	defb 02bh,02ch,02dh	; 9ac5

; ----------------------------------------------------------------------
; DATOS figura_der_sin_casco_1: Seis filas de 3
;   0x9ac8..0x9ada  (18 bytes)
DATA_figura_der_sin_casco_1:
	defb 005h,006h,007h	; 9ac8
	defb 012h,013h,014h	; 9acb
	defb 01eh,021h,020h	; 9ace
	defb 025h,023h,024h	; 9ad1
	defb 029h,027h,02ah	; 9ad4
	defb 02bh,02ch,02dh	; 9ad7

; ----------------------------------------------------------------------
; DATOS figura_der_chica_0: Seis filas de 3
;   0x9ada..0x9aec  (18 bytes)
DATA_figura_der_chica_0:
	defb 008h,009h,004h	; 9ada
	defb 015h,016h,017h	; 9add
	defb 01eh,01fh,020h	; 9ae0
	defb 025h,023h,024h	; 9ae3
	defb 029h,027h,02ah	; 9ae6
	defb 02bh,02ch,02dh	; 9ae9

; ----------------------------------------------------------------------
; DATOS figura_der_chica_1: Seis filas de 3
;   0x9aec..0x9afe  (18 bytes)
DATA_figura_der_chica_1:
	defb 00ah,00bh,007h	; 9aec
	defb 018h,019h,01ah	; 9aef
	defb 01eh,021h,020h	; 9af2
	defb 025h,023h,024h	; 9af5
	defb 029h,027h,02ah	; 9af8
	defb 02bh,02ch,02dh	; 9afb

; ----------------------------------------------------------------------
; DATOS figura_izq_entra_0: Seis filas de 3
;   0x9afe..0x9b10  (18 bytes)
DATA_figura_izq_entra_0:
	defb 061h,062h,063h	; 9afe
	defb 068h,069h,06ah	; 9b01
	defb 072h,073h,074h	; 9b04
	defb 080h,081h,082h	; 9b07
	defb 08dh,08eh,08fh	; 9b0a
	defb 092h,093h,094h	; 9b0d

; ----------------------------------------------------------------------
; DATOS figura_izq_entra_1: Seis filas de 4
;   0x9b10..0x9b28  (24 bytes)
DATA_figura_izq_entra_1:
	defb 0eah,064h,065h,0eah	; 9b10
	defb 0eah,06bh,06ch,0eah	; 9b14
	defb 0eah,07ch,076h,06eh	; 9b18
	defb 0eah,0abh,0ach,088h	; 9b1c
	defb 0b1h,08eh,08eh,090h	; 9b20
	defb 0eah,0b3h,0b4h,0eah	; 9b24

; ----------------------------------------------------------------------
; DATOS figura_izq_se_va_0: Seis filas de 3
;   0x9b28..0x9b3a  (18 bytes)
DATA_figura_izq_se_va_0:
	defb 061h,062h,0eah	; 9b28
	defb 063h,064h,065h	; 9b2b
	defb 066h,067h,068h	; 9b2e
	defb 069h,06ah,06bh	; 9b31
	defb 06ch,06dh,06dh	; 9b34
	defb 0eah,06eh,06fh	; 9b37

; ----------------------------------------------------------------------
; DATOS figura_izq_se_va_1: Seis filas de 4
;   0x9b3a..0x9b52  (24 bytes)
DATA_figura_izq_se_va_1:
	defb 070h,071h,072h,0eah	; 9b3a
	defb 073h,074h,075h,076h	; 9b3e
	defb 077h,078h,079h,07ah	; 9b42
	defb 0eah,07bh,07ch,07dh	; 9b46
	defb 0eah,07eh,06dh,07fh	; 9b4a
	defb 0eah,080h,081h,082h	; 9b4e

; ----------------------------------------------------------------------
; DATOS figura_izq_saluda_0: Seis filas de 3
;   0x9b52..0x9b64  (18 bytes)
DATA_figura_izq_saluda_0:
	defb 064h,065h,0eah	; 9b52
	defb 06bh,06ch,0eah	; 9b55
	defb 075h,07ah,07bh	; 9b58
	defb 089h,08ah,088h	; 9b5b
	defb 08eh,08eh,0eah	; 9b5e
	defb 09ah,09bh,0eah	; 9b61

; ----------------------------------------------------------------------
; DATOS figura_izq_saluda_1: Seis filas de 3
;   0x9b64..0x9b76  (18 bytes)
DATA_figura_izq_saluda_1:
	defb 0eah,066h,067h	; 9b64
	defb 06fh,070h,071h	; 9b67
	defb 07ch,07dh,07eh	; 9b6a
	defb 08bh,08ch,088h	; 9b6d
	defb 08eh,08eh,0eah	; 9b70
	defb 09ah,09bh,0eah	; 9b73

; ----------------------------------------------------------------------
; DATOS figura_izq_en_guardia_0: Seis filas de 3
;   0x9b76..0x9b88  (18 bytes)
DATA_figura_izq_en_guardia_0:
	defb 064h,065h,0eah	; 9b76
	defb 06bh,06ch,0eah	; 9b79
	defb 075h,076h,077h	; 9b7c
	defb 083h,084h,085h	; 9b7f
	defb 08dh,08eh,090h	; 9b82
	defb 095h,096h,0eah	; 9b85

; ----------------------------------------------------------------------
; DATOS figura_izq_en_guardia_1: Seis filas de 4
;   0x9b88..0x9ba0  (24 bytes)
DATA_figura_izq_en_guardia_1:
	defb 09ch,09dh,09eh,0eah	; 9b88
	defb 09fh,0a0h,0a1h,0a2h	; 9b8c
	defb 0a5h,0a6h,0a7h,0a8h	; 9b90
	defb 0adh,0aeh,0afh,0eah	; 9b94
	defb 0b1h,08eh,08eh,090h	; 9b98
	defb 0b5h,0b6h,0b7h,0eah	; 9b9c

; ----------------------------------------------------------------------
; DATOS figura_izq_kote_0: Seis filas de 3
;   0x9ba0..0x9bb2  (18 bytes)
DATA_figura_izq_kote_0:
	defb 064h,065h,0eah	; 9ba0
	defb 06bh,06ch,0eah	; 9ba3
	defb 075h,076h,06eh	; 9ba6
	defb 086h,087h,088h	; 9ba9
	defb 08dh,08eh,091h	; 9bac
	defb 097h,098h,099h	; 9baf

; ----------------------------------------------------------------------
; DATOS figura_izq_tsuki_1: Seis filas de 4
;   0x9bb2..0x9bca  (24 bytes)
DATA_figura_izq_tsuki_1:
	defb 0eah,09ch,09dh,09eh	; 9bb2
	defb 0eah,09fh,0a3h,0a4h	; 9bb6
	defb 0eah,0aah,0a9h,06eh	; 9bba
	defb 0eah,0abh,0b0h,0eah	; 9bbe
	defb 0b2h,08eh,08eh,090h	; 9bc2
	defb 0b8h,0bbh,0bch,0eah	; 9bc6

; ----------------------------------------------------------------------
; DATOS figura_izq_men_0: Seis filas de 3
;   0x9bca..0x9bdc  (18 bytes)
DATA_figura_izq_men_0:
	defb 061h,062h,063h	; 9bca
	defb 064h,065h,066h	; 9bcd
	defb 067h,068h,069h	; 9bd0
	defb 06ah,06bh,06ch	; 9bd3
	defb 06dh,06eh,06fh	; 9bd6
	defb 070h,071h,072h	; 9bd9

; ----------------------------------------------------------------------
; DATOS figura_izq_men_1: Seis filas de 4
;   0x9bdc..0x9bf4  (24 bytes)
DATA_figura_izq_men_1:
	defb 0eah,064h,065h,0eah	; 9bdc
	defb 0eah,06bh,06ch,0eah	; 9be0
	defb 0eah,07ch,0a9h,06eh	; 9be4
	defb 0eah,0abh,0b0h,0eah	; 9be8
	defb 0b2h,08eh,08eh,090h	; 9bec
	defb 0b8h,0b9h,0bah,0eah	; 9bf0

; ----------------------------------------------------------------------
; DATOS figura_izq_do_0: Seis filas de 3
;   0x9bf4..0x9c06  (18 bytes)
DATA_figura_izq_do_0:
	defb 064h,065h,0eah	; 9bf4
	defb 06bh,06ch,0eah	; 9bf7
	defb 075h,076h,07fh	; 9bfa
	defb 086h,087h,088h	; 9bfd
	defb 08dh,08eh,091h	; 9c00
	defb 097h,098h,099h	; 9c03

; ----------------------------------------------------------------------
; DATOS figura_izq_do_1: Seis filas de 4
;   0x9c06..0x9c1e  (24 bytes)
DATA_figura_izq_do_1:
	defb 0eah,064h,065h,0eah	; 9c06
	defb 0eah,06bh,06ch,0eah	; 9c0a
	defb 0eah,07ch,076h,077h	; 9c0e
	defb 0eah,0abh,0b0h,085h	; 9c12
	defb 0b2h,08eh,08eh,090h	; 9c16
	defb 0b8h,0b9h,0bah,0eah	; 9c1a

; ----------------------------------------------------------------------
; DATOS figura_izq_kote_1: Seis filas de 4
;   0x9c1e..0x9c36  (24 bytes)
DATA_figura_izq_kote_1:
	defb 0eah,064h,065h,0eah	; 9c1e
	defb 0eah,06bh,06ch,0eah	; 9c22
	defb 0eah,07ch,076h,06eh	; 9c26
	defb 0eah,0abh,0b0h,0eah	; 9c2a
	defb 0b2h,08eh,08eh,090h	; 9c2e
	defb 0b8h,0b9h,0bah,0eah	; 9c32

; ----------------------------------------------------------------------
; DATOS figura_izq_de_frente_0: Seis filas de 3
;   0x9c36..0x9c48  (18 bytes)
DATA_figura_izq_de_frente_0:
	defb 061h,062h,063h	; 9c36
	defb 06dh,06eh,06fh	; 9c39
	defb 07ch,07dh,07eh	; 9c3c
	defb 083h,084h,085h	; 9c3f
	defb 087h,088h,089h	; 9c42
	defb 08ch,08dh,08eh	; 9c45

; ----------------------------------------------------------------------
; DATOS figura_izq_sin_casco_0: Seis filas de 3
;   0x9c48..0x9c5a  (18 bytes)
DATA_figura_izq_sin_casco_0:
	defb 0eah,064h,065h	; 9c48
	defb 070h,071h,072h	; 9c4b
	defb 07fh,080h,081h	; 9c4e
	defb 086h,084h,085h	; 9c51
	defb 08ah,088h,08bh	; 9c54
	defb 08ch,08dh,08eh	; 9c57

; ----------------------------------------------------------------------
; DATOS figura_izq_sin_casco_1: Seis filas de 3
;   0x9c5a..0x9c6c  (18 bytes)
DATA_figura_izq_sin_casco_1:
	defb 066h,067h,068h	; 9c5a
	defb 073h,074h,075h	; 9c5d
	defb 07fh,082h,081h	; 9c60
	defb 086h,084h,085h	; 9c63
	defb 08ah,088h,08bh	; 9c66
	defb 08ch,08dh,08eh	; 9c69

; ----------------------------------------------------------------------
; DATOS figura_izq_chica_0: Seis filas de 3
;   0x9c6c..0x9c7e  (18 bytes)
DATA_figura_izq_chica_0:
	defb 069h,06ah,065h	; 9c6c
	defb 076h,077h,078h	; 9c6f
	defb 07fh,080h,081h	; 9c72
	defb 086h,084h,085h	; 9c75
	defb 08ah,088h,08bh	; 9c78
	defb 08ch,08dh,08eh	; 9c7b

; ----------------------------------------------------------------------
; DATOS figura_izq_chica_1: Seis filas de 3
;   0x9c7e..0x9c90  (18 bytes)
DATA_figura_izq_chica_1:
	defb 06bh,06ch,068h	; 9c7e
	defb 079h,07ah,07bh	; 9c81
	defb 07fh,082h,081h	; 9c84
	defb 086h,084h,085h	; 9c87
	defb 08ah,088h,08bh	; 9c8a
	defb 08ch,08dh,08eh	; 9c8d

; ----------------------------------------------------------------------
; DATOS figura_oscuras_entra_0: Seis filas de 3
;   0x9c90..0x9ca2  (18 bytes)
DATA_figura_oscuras_entra_0:
	defb 061h,062h,063h	; 9c90
	defb 068h,069h,06ah	; 9c93
	defb 073h,074h,075h	; 9c96
	defb 083h,084h,085h	; 9c99
	defb 08fh,0e8h,090h	; 9c9c
	defb 096h,097h,098h	; 9c9f

; ----------------------------------------------------------------------
; DATOS figura_oscuras_entra_1: Seis filas de 4
;   0x9ca2..0x9cba  (24 bytes)
DATA_figura_oscuras_entra_1:
	defb 0e8h,064h,065h,0e8h	; 9ca2
	defb 0e8h,06bh,06ch,0e8h	; 9ca6
	defb 0e8h,0abh,077h,06eh	; 9caa
	defb 0e8h,0b3h,0b4h,08ah	; 9cae
	defb 0bah,0e8h,0e8h,0bbh	; 9cb2
	defb 0e8h,0bfh,0c0h,0e8h	; 9cb6

; ----------------------------------------------------------------------
; DATOS figura_oscuras_en_guardia_0: Seis filas de 3
;   0x9cba..0x9ccc  (18 bytes)
DATA_figura_oscuras_en_guardia_0:
	defb 064h,065h,0e8h	; 9cba
	defb 06bh,06ch,0e8h	; 9cbd
	defb 076h,077h,078h	; 9cc0
	defb 086h,087h,088h	; 9cc3
	defb 08fh,0e8h,091h	; 9cc6
	defb 099h,09ah,0e8h	; 9cc9

; ----------------------------------------------------------------------
; DATOS figura_oscuras_en_guardia_1: Seis filas de 4
;   0x9ccc..0x9ce4  (24 bytes)
DATA_figura_oscuras_en_guardia_1:
	defb 0a0h,0a1h,0a2h,0e8h	; 9ccc
	defb 0a4h,0a5h,0a6h,0a7h	; 9cd0
	defb 0ach,0adh,0aeh,0afh	; 9cd4
	defb 0b5h,0b6h,0b7h,0e8h	; 9cd8
	defb 0bah,0e8h,0e8h,0bbh	; 9cdc
	defb 0c1h,0c2h,0c3h,0e8h	; 9ce0

; ----------------------------------------------------------------------
; DATOS figura_oscuras_men_0: Seis filas de 3
;   0x9ce4..0x9cf6  (18 bytes)
DATA_figura_oscuras_men_0:
	defb 061h,062h,063h	; 9ce4
	defb 064h,065h,066h	; 9ce7
	defb 067h,068h,069h	; 9cea
	defb 06ah,06bh,06ch	; 9ced
	defb 06dh,0e8h,06eh	; 9cf0
	defb 06fh,070h,071h	; 9cf3

; ----------------------------------------------------------------------
; DATOS figura_oscuras_men_1: Seis filas de 4
;   0x9cf6..0x9d0e  (24 bytes)
DATA_figura_oscuras_men_1:
	defb 0e8h,064h,065h,0e8h	; 9cf6
	defb 0e8h,06bh,06ch,0e8h	; 9cfa
	defb 0e8h,0abh,0b0h,06eh	; 9cfe
	defb 0e8h,0b3h,0b8h,0e8h	; 9d02
	defb 0bch,0e8h,0e8h,0bbh	; 9d06
	defb 0c4h,0c5h,0c6h,0e8h	; 9d0a

; ----------------------------------------------------------------------
; DATOS figura_oscuras_saluda_0: Seis filas de 3
;   0x9d0e..0x9d20  (18 bytes)
DATA_figura_oscuras_saluda_0:
	defb 064h,065h,0e8h	; 9d0e
	defb 06bh,06fh,0e8h	; 9d11
	defb 07ch,07dh,07eh	; 9d14
	defb 086h,08bh,08ah	; 9d17
	defb 092h,094h,0e8h	; 9d1a
	defb 09eh,09fh,0e8h	; 9d1d

; ----------------------------------------------------------------------
; DATOS figura_oscuras_saluda_1: Seis filas de 3
;   0x9d20..0x9d32  (18 bytes)
DATA_figura_oscuras_saluda_1:
	defb 0e8h,066h,067h	; 9d20
	defb 070h,071h,072h	; 9d23
	defb 07fh,080h,081h	; 9d26
	defb 08ch,08dh,08ah	; 9d29
	defb 095h,094h,0e8h	; 9d2c
	defb 09eh,09fh,0e8h	; 9d2f

; ----------------------------------------------------------------------
; DATOS figura_oscuras_do_0: Seis filas de 3
;   0x9d32..0x9d44  (18 bytes)
DATA_figura_oscuras_do_0:
	defb 064h,065h,0e8h	; 9d32
	defb 06bh,06ch,0e8h	; 9d35
	defb 076h,077h,082h	; 9d38
	defb 086h,08eh,08ah	; 9d3b
	defb 092h,0e8h,093h	; 9d3e
	defb 09bh,09ch,09dh	; 9d41

; ----------------------------------------------------------------------
; DATOS figura_oscuras_do_1: Seis filas de 4
;   0x9d44..0x9d5c  (24 bytes)
DATA_figura_oscuras_do_1:
	defb 0e8h,064h,065h,0e8h	; 9d44
	defb 0e8h,06bh,06ch,0e8h	; 9d48
	defb 0e8h,0abh,077h,078h	; 9d4c
	defb 0e8h,0b3h,0b8h,088h	; 9d50
	defb 0bch,0e8h,0e8h,0bbh	; 9d54
	defb 0c4h,0c7h,0c6h,0e8h	; 9d58

; ----------------------------------------------------------------------
; DATOS figura_oscuras_kote_0: Seis filas de 3
;   0x9d5c..0x9d6e  (18 bytes)
DATA_figura_oscuras_kote_0:
	defb 064h,065h,0e8h	; 9d5c
	defb 06bh,06ch,0e8h	; 9d5f
	defb 076h,077h,06eh	; 9d62
	defb 086h,08eh,08ah	; 9d65
	defb 092h,0e8h,093h	; 9d68
	defb 09bh,09ch,09dh	; 9d6b

; ----------------------------------------------------------------------
; DATOS figura_oscuras_kote_1: Seis filas de 4
;   0x9d6e..0x9d86  (24 bytes)
DATA_figura_oscuras_kote_1:
	defb 0e8h,064h,0a3h,0e8h	; 9d6e
	defb 0e8h,06bh,06ch,0e8h	; 9d72
	defb 0e8h,0abh,077h,06eh	; 9d76
	defb 0e8h,0b3h,0b8h,0e8h	; 9d7a
	defb 0bch,0e8h,0e8h,0bdh	; 9d7e
	defb 0c4h,0c5h,0c6h,0e8h	; 9d82

; ----------------------------------------------------------------------
; DATOS figura_oscuras_tsuki_1: Seis filas de 4
;   0x9d86..0x9d9e  (24 bytes)
DATA_figura_oscuras_tsuki_1:
	defb 0e8h,0a0h,0a1h,0a2h	; 9d86
	defb 0e8h,0a8h,0a9h,0aah	; 9d8a
	defb 0e8h,0b1h,0b2h,06eh	; 9d8e
	defb 0e8h,0b3h,0b9h,0e8h	; 9d92
	defb 0bch,0e8h,0beh,0e8h	; 9d96
	defb 0c4h,0c8h,0c9h,0e8h	; 9d9a

; ----------------------------------------------------------------------
; DATOS dibujos_luchador_der: 97 caracteres
;   0x9d9e..0xa0a6  (776 bytes)
DATA_dibujos_luchador_der:
	defb 000h,000h,00fh,01fh,03fh,03fh,03fh,03fh	; 9d9e  ....????
	defb 000h,000h,0e0h,0f8h,0fch,0fch,0fch,0fch	; 9da6  ........
	defb 000h,000h,000h,000h,001h,003h,007h,00fh	; 9dae  ........
	defb 000h,000h,000h,000h,0f8h,0fch,07ch,031h	; 9db6  ......|1
	defb 000h,000h,003h,002h,007h,002h,007h,002h	; 9dbe  ........
	defb 000h,0ffh,01fh,00fh,007h,007h,007h,007h	; 9dc6  ........
	defb 000h,0c0h,0e0h,0e0h,0f0h,0f0h,0f0h,0f0h	; 9dce  ........
	defb 03fh,03fh,03fh,03fh,03fh,01fh,07fh,007h	; 9dd6  ?????...
	defb 0fch,0fch,0fch,0fch,0f8h,087h,0feh,0f8h	; 9dde  ........
	defb 00fh,01fh,03fh,03fh,01fh,037h,027h,00dh	; 9de6  ..??.7'.
	defb 006h,018h,0fch,0f0h,0fdh,0ffh,003h,007h	; 9dee  ........
	defb 080h,080h,080h,080h,0c0h,0f0h,0fch,0fch	; 9df6  ........
	defb 07eh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07eh	; 9dfe  ~......~
	defb 03fh,03fh,03fh,03fh,0c0h,0f0h,0fch,0ffh	; 9e06  ????....
	defb 007h,002h,007h,001h,003h,007h,003h,003h	; 9e0e  ........
	defb 007h,007h,007h,00fh,01fh,0c0h,0c0h,01ch	; 9e16  ........
	defb 0f0h,0f0h,0f0h,0f8h,0fch,0ffh,0f8h,0fch	; 9e1e  ........
	defb 00fh,03fh,0ffh,0ffh,0ffh,0ffh,0feh,0f1h	; 9e26  .?......
	defb 0f8h,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 9e2e  ........
	defb 003h,007h,007h,007h,007h,007h,003h,003h	; 9e36  ........
	defb 01fh,081h,0ffh,0ffh,0ffh,0ffh,0ffh,081h	; 9e3e  ........
	defb 009h,002h,000h,001h,001h,001h,001h,001h	; 9e46  ........
	defb 007h,00fh,00fh,03fh,01fh,00fh,007h,003h	; 9e4e  ...?....
	defb 0feh,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9e56  ........
	defb 000h,001h,001h,001h,001h,001h,001h,001h	; 9e5e  ........
	defb 00fh,03fh,07fh,07fh,07fh,07fh,07fh,07fh	; 9e66  .?......
	defb 001h,003h,003h,001h,001h,001h,001h,001h	; 9e6e  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,03fh,00fh,003h	; 9e76  .....?..
	defb 000h,000h,07eh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9e7e  ..~.....
	defb 007h,007h,00fh,00fh,00fh,00fh,00fh,00fh	; 9e86  ........
	defb 03eh,001h,003h,007h,003h,001h,0ffh,0ffh	; 9e8e  >.......
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0f8h,0f8h	; 9e96  ........
	defb 001h,001h,000h,001h,001h,001h,001h,003h	; 9e9e  ........
	defb 0ffh,001h,00fh,0ffh,001h,041h,041h,063h	; 9ea6  .....AAc
	defb 0f8h,0f8h,0f8h,0f8h,0fch,0fch,0fch,0fch	; 9eae  ........
	defb 0feh,0feh,0feh,0f8h,0ffh,010h,010h,010h	; 9eb6  ........
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0ffh,080h,0feh	; 9ebe  ........
	defb 0c0h,080h,080h,07fh,07fh,07eh,03ch,041h	; 9ec6  .....~<A
	defb 0f8h,0f8h,0f8h,0fch,0feh,0feh,0feh,0feh	; 9ece  ........
	defb 0ffh,07eh,000h,000h,000h,000h,000h,000h	; 9ed6  .~......
	defb 0e7h,01fh,001h,00fh,0ffh,041h,041h,063h	; 9ede  .....AAc
	defb 0f8h,0f8h,0f8h,0f8h,0f8h,0fch,0fch,0fch	; 9ee6  ........
	defb 007h,007h,003h,007h,007h,00fh,00fh,01fh	; 9eee  ........
	defb 0ffh,0ffh,081h,001h,081h,081h,081h,0c3h	; 9ef6  ........
	defb 003h,003h,003h,003h,007h,007h,007h,007h	; 9efe  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 9f06  ........
	defb 0fch,0fch,0feh,0feh,0ffh,0ffh,0ffh,0ffh	; 9f0e  ........
	defb 001h,001h,003h,003h,003h,003h,001h,001h	; 9f16  ........
	defb 0fch,0fch,0fch,0feh,0feh,0ffh,0ffh,0ffh	; 9f1e  ........
	defb 01fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 9f26  .???????
	defb 007h,003h,003h,000h,000h,000h,003h,003h	; 9f2e  ........
	defb 0ffh,0ffh,0ffh,07ch,07ch,0feh,0feh,0f8h	; 9f36  ...||...
	defb 0ffh,0feh,078h,078h,07ch,0fch,0f8h,0c0h	; 9f3e  ..xx|...
	defb 0ffh,00fh,007h,007h,007h,01fh,07fh,07fh	; 9f46  ........
	defb 0ffh,0f0h,080h,080h,080h,0c0h,0c0h,0c0h	; 9f4e  ........
	defb 0ffh,0ffh,01eh,01eh,01eh,03fh,001h,007h	; 9f56  .....?..
	defb 0ffh,0ffh,0feh,078h,078h,07ch,0fch,0f8h	; 9f5e  ...xx|..
	defb 03fh,01fh,01fh,0ffh,0ffh,00fh,000h,000h	; 9f66  ?.......
	defb 0ffh,0ffh,080h,0c0h,0c0h,080h,000h,000h	; 9f6e  ........
	defb 0feh,03eh,03eh,01fh,01fh,03fh,0feh,0f0h	; 9f76  .>>..?..
	defb 000h,003h,000h,003h,000h,003h,000h,003h	; 9f7e  ........
	defb 03fh,003h,003h,003h,003h,0ffh,003h,0ffh	; 9f86  ?.......
	defb 080h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 9f8e  ........
	defb 000h,003h,000h,003h,000h,003h,000h,000h	; 9f96  ........
	defb 0fch,0fch,0fch,0fch,0fch,07eh,07fh,00fh	; 9f9e  .....~..
	defb 0f0h,0f0h,0e0h,01fh,0f8h,0e0h,0c0h,0c0h	; 9fa6  ........
	defb 000h,000h,000h,000h,000h,000h,003h,007h	; 9fae  ........
	defb 000h,003h,000h,003h,000h,000h,007h,007h	; 9fb6  ........
	defb 0fch,0fch,0fch,07eh,0ffh,0ffh,0ffh,0ffh	; 9fbe  ...~....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0c3h,0fch	; 9fc6  ........
	defb 0e0h,0f0h,0f0h,0f8h,0f8h,0fch,0fch,0feh	; 9fce  ........
	defb 007h,007h,007h,007h,003h,000h,000h,000h	; 9fd6  ........
	defb 007h,007h,007h,007h,00fh,03fh,03fh,03fh	; 9fde  .....???
	defb 0ffh,0ffh,0f9h,0c7h,03fh,03fh,00fh,01fh	; 9fe6  ....??..
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,080h,080h,080h	; 9fee  ........
	defb 000h,000h,001h,001h,001h,001h,001h,001h	; 9ff6  ........
	defb 00fh,00fh,00fh,00fh,007h,007h,003h,001h	; 9ffe  ........
	defb 0feh,0feh,0feh,0ffh,0ffh,0ffh,081h,0ffh	; a006  ........
	defb 0ffh,0ffh,0ffh,07fh,03fh,003h,00fh,07fh	; a00e  ....?...
	defb 00fh,01fh,0ffh,00fh,0ffh,0ffh,0ffh,0ffh	; a016  ........
	defb 03fh,01fh,03fh,07fh,008h,008h,01ch,0ffh	; a01e  ?.?.....
	defb 0ffh,0e0h,03fh,03fh,03fh,03fh,07fh,0ffh	; a026  ..????..
	defb 080h,080h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; a02e  ........
	defb 0ffh,0ffh,0ffh,0ffh,030h,021h,063h,043h	; a036  ....0!cC
	defb 0ffh,0ffh,0ffh,0ffh,081h,0ffh,0ffh,0ffh	; a03e  ........
	defb 080h,080h,080h,080h,0c0h,0f0h,0fch,0fch	; a046  ........
	defb 080h,080h,0c0h,0c0h,0c0h,0e0h,0e0h,0e0h	; a04e  ........
	defb 07fh,07fh,00fh,000h,000h,000h,003h,003h	; a056  ........
	defb 0ffh,0ffh,0f0h,0fch,07eh,0feh,0f0h,080h	; a05e  ....~...
	defb 0f8h,0f8h,0fch,07fh,03fh,01eh,07ch,0f0h	; a066  ....?.|.
	defb 0ffh,0ffh,07fh,00fh,007h,007h,03fh,03ch	; a06e  ......?<
	defb 0ffh,0feh,0f0h,080h,0e0h,0e0h,0e0h,000h	; a076  ........
	defb 03fh,01eh,01eh,01fh,03fh,03ch,078h,070h	; a07e  ?...?<xp
	defb 0ffh,003h,003h,003h,003h,007h,00fh,01eh	; a086  ........
	defb 0c0h,0c0h,0e0h,0e0h,0f0h,0f0h,080h,000h	; a08e  ........
	defb 0feh,03eh,03eh,01fh,01fh,03fh,0feh,0f8h	; a096  .>>..?..
	defb 0ffh,07ch,07ch,07ch,03fh,07fh,0ffh,0f8h	; a09e  .|||?...

; ----------------------------------------------------------------------
; DATOS dibujos_luchador_izq: 92 caracteres
;   0xa0a6..0xa386  (736 bytes)
DATA_dibujos_luchador_izq:
	defb 000h,003h,007h,007h,00fh,00fh,00fh,00fh	; a0a6  ........
	defb 000h,0ffh,0f8h,0f0h,0e0h,0e0h,0e0h,0e0h	; a0ae  ........
	defb 000h,000h,0c0h,040h,0e0h,040h,0e0h,040h	; a0b6  ...@.@.@
	defb 000h,000h,007h,01fh,03fh,03fh,03fh,03fh	; a0be  ....????
	defb 000h,000h,0f0h,0f8h,0fch,0fch,0fch,0fch	; a0c6  ........
	defb 000h,000h,000h,000h,01fh,03fh,03eh,08ch	; a0ce  .....?>.
	defb 000h,000h,000h,000h,080h,0c0h,0e0h,0f0h	; a0d6  ........
	defb 00fh,00fh,00fh,01fh,03fh,0ffh,01eh,07fh	; a0de  ....?...
	defb 0e0h,0e0h,0e0h,0f0h,0f8h,003h,003h,038h	; a0e6  .......8
	defb 0e0h,040h,0e0h,080h,0c0h,0e0h,0c0h,0c0h	; a0ee  .@......
	defb 03fh,03fh,03fh,03fh,01fh,0e1h,07fh,01fh	; a0f6  ????....
	defb 0fch,0fch,0fch,0fch,0fch,0f8h,0feh,0e0h	; a0fe  ........
	defb 0fch,0fch,0fch,0fch,003h,00fh,03fh,0ffh	; a106  ......?.
	defb 07eh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07eh	; a10e  ~......~
	defb 001h,001h,001h,001h,003h,00fh,03fh,03fh	; a116  ......??
	defb 060h,018h,03fh,00fh,0bfh,0ffh,0c0h,0e0h	; a11e  `.?.....
	defb 0f0h,0f8h,0fch,0fch,0f8h,0ech,0e4h,0b0h	; a126  ........
	defb 07fh,0ffh,0ffh,0ffh,0ffh,083h,001h,001h	; a12e  ........
	defb 07ch,07fh,07fh,07fh,07fh,03fh,03fh,01fh	; a136  |....??.
	defb 0e0h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; a13e  ........
	defb 01fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; a146  .???????
	defb 0f0h,0fch,0ffh,0ffh,0ffh,0ffh,07fh,08fh	; a14e  ........
	defb 000h,000h,07eh,0ffh,0ffh,0ffh,0ffh,0ffh	; a156  ..~.....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0fch,0f0h,0c0h	; a15e  ........
	defb 080h,0c0h,0c0h,080h,080h,080h,080h,080h	; a166  ........
	defb 0f0h,0fch,0feh,0feh,0feh,0feh,0feh,0feh	; a16e  ........
	defb 000h,080h,080h,080h,080h,080h,080h,080h	; a176  ........
	defb 07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh	; a17e  ........
	defb 0e0h,0f0h,0f0h,0fch,0f8h,0f0h,0e0h,0c0h	; a186  ........
	defb 090h,040h,000h,080h,080h,080h,080h,080h	; a18e  .@......
	defb 0c0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; a196  ........
	defb 001h,001h,0feh,0feh,0fch,03fh,03fh,03fh	; a19e  .....???
	defb 01fh,00fh,007h,07fh,07eh,07eh,07eh,03ch	; a1a6  ....~~~<
	defb 0e0h,0e0h,0c0h,0e0h,0e0h,0f0h,0f0h,0f8h	; a1ae  ........
	defb 01fh,01fh,01fh,01fh,01fh,03fh,03fh,03fh	; a1b6  .....???
	defb 0e7h,0f8h,080h,0f0h,0ffh,07dh,07dh,039h	; a1be  .....}}9
	defb 0ffh,07eh,000h,000h,000h,000h,000h,000h	; a1c6  .~......
	defb 01fh,01fh,01fh,01fh,03fh,03fh,03fh,03fh	; a1ce  ....????
	defb 0ffh,080h,0f0h,0ffh,07fh,07dh,07dh,039h	; a1d6  .....}}9
	defb 080h,080h,000h,080h,080h,080h,080h,0c0h	; a1de  ........
	defb 01fh,01fh,01fh,03fh,07fh,07fh,07fh,07fh	; a1e6  ...?....
	defb 003h,001h,001h,0feh,0feh,07eh,03ch,07dh	; a1ee  .....~<}
	defb 03fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh	; a1f6  ?.......
	defb 07fh,07fh,07fh,01fh,0ffh,0f7h,0f7h,0f7h	; a1fe  ........
	defb 03fh,03fh,03fh,07fh,07fh,0ffh,0ffh,0ffh	; a206  ???.....
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a20e  ........
	defb 0f8h,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; a216  ........
	defb 080h,080h,0c0h,0c0h,0c0h,0c0h,080h,080h	; a21e  ........
	defb 0c0h,0c0h,0c0h,0c0h,0e0h,0e0h,0e0h,0e0h	; a226  ........
	defb 07fh,07ch,07ch,0f8h,0f8h,0fch,07fh,00fh	; a22e  .||.....
	defb 0ffh,0ffh,001h,003h,003h,001h,000h,000h	; a236  ........
	defb 0fch,0f8h,0f8h,0ffh,0ffh,0f0h,000h,000h	; a23e  ........
	defb 0ffh,0ffh,07fh,01eh,01eh,03eh,03fh,01fh	; a246  .....>?.
	defb 0ffh,0ffh,078h,078h,078h,0fch,07fh,01fh	; a24e  ..xxx...
	defb 0ffh,07fh,01eh,01eh,03eh,03fh,01fh,003h	; a256  ....>?..
	defb 0ffh,0ffh,0ffh,01eh,01eh,03fh,0c0h,0f0h	; a25e  .....?..
	defb 0e0h,0c0h,0c0h,000h,000h,000h,0c0h,0c0h	; a266  ........
	defb 0ffh,00fh,001h,001h,001h,003h,003h,003h	; a26e  ........
	defb 0ffh,0f0h,0e0h,0e0h,0e0h,0f8h,0feh,0feh	; a276  ........
	defb 001h,007h,00fh,00fh,00fh,00fh,00fh,00fh	; a27e  ........
	defb 0fch,0c0h,0c0h,0c0h,0c0h,0ffh,0c0h,0ffh	; a286  ........
	defb 000h,0c0h,000h,0c0h,000h,0c0h,000h,0c0h	; a28e  ........
	defb 00fh,00fh,007h,0f8h,01fh,007h,003h,003h	; a296  ........
	defb 03fh,03fh,03fh,07eh,0ffh,0ffh,0ffh,0ffh	; a29e  ???~....
	defb 000h,0c0h,000h,0c0h,000h,000h,0e0h,0e0h	; a2a6  ........
	defb 000h,000h,000h,000h,000h,000h,0c0h,0e0h	; a2ae  ........
	defb 03fh,03fh,03fh,03fh,03fh,07eh,0feh,0f0h	; a2b6  ?????~..
	defb 000h,0c0h,000h,0c0h,000h,0c0h,000h,000h	; a2be  ........
	defb 003h,003h,003h,003h,003h,001h,001h,001h	; a2c6  ........
	defb 0ffh,0ffh,09fh,0e3h,0fch,0fch,0f0h,0f8h	; a2ce  ........
	defb 0e0h,0e0h,0e0h,0e0h,0f0h,0fch,0fch,0fch	; a2d6  ........
	defb 0e0h,0e0h,0e0h,0e0h,0c0h,000h,000h,000h	; a2de  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0c3h,03fh	; a2e6  .......?
	defb 007h,00fh,00fh,01fh,01fh,03fh,03fh,07fh	; a2ee  .....??.
	defb 0f0h,0f8h,0ffh,00fh,0ffh,0ffh,0ffh,0ffh	; a2f6  ........
	defb 0ffh,0ffh,0ffh,0ffh,0f3h,07bh,039h,03dh	; a2fe  .....{9=
	defb 001h,001h,003h,003h,003h,003h,003h,003h	; a306  ........
	defb 0ffh,007h,003h,003h,003h,003h,001h,0ffh	; a30e  ........
	defb 0fch,0f8h,0fch,0feh,0efh,0efh,0c7h,0ffh	; a316  ........
	defb 0ffh,0ffh,0ffh,0feh,0fch,03fh,00fh,001h	; a31e  .....?..
	defb 001h,001h,003h,003h,003h,007h,007h,007h	; a326  ........
	defb 001h,001h,001h,001h,003h,00fh,03fh,03fh	; a32e  ......??
	defb 0ffh,03eh,03eh,03eh,0fch,0feh,0ffh,01fh	; a336  .>>>....
	defb 07fh,07ch,07ch,0f8h,0f8h,0fch,080h,0e0h	; a33e  .||.....
	defb 003h,003h,007h,007h,00fh,00fh,001h,000h	; a346  ........
	defb 0ffh,0c0h,0c0h,0c0h,0c0h,0e0h,0f0h,078h	; a34e  .......x
	defb 0fch,078h,078h,0f8h,0fch,03ch,01eh,00eh	; a356  .xx..<..
	defb 01fh,01fh,03fh,0feh,0fch,078h,03eh,00fh	; a35e  ..?..x>.
	defb 0ffh,080h,00fh,001h,007h,007h,007h,000h	; a366  ........
	defb 0ffh,0ffh,0feh,0f0h,0e0h,0e0h,0fch,03ch	; a36e  .......<
	defb 0ffh,0ffh,00fh,03fh,07eh,07fh,00fh,001h	; a376  ...?~...
	defb 0feh,0feh,0f0h,000h,000h,000h,0c0h,0c0h	; a37e  ........

; ----------------------------------------------------------------------
; DATOS colores_luchador_der: Con repeticiones; la E es el suelo
;   0xa386..0xa573  (493 bytes)
DATA_colores_luchador_der:
	defb 081h,00eh,003h,04eh,041h,002h,04eh,0feh,081h,0feh,003h,0feh,04eh,084h,04eh,081h	; a386  ...NA.N.....N.N.
	defb 0feh,081h,0f4h,005h,01eh,04eh,003h,041h,04eh,084h,04eh,003h,04eh,041h,001h,04eh	; a396  .....N.AN.N.NA.N
	defb 0f4h,001h,0feh,04eh,081h,01eh,001h,01eh,041h,085h,04eh,081h,0f4h,081h,041h,001h	; a3a6  ...N....A.N...A.
	defb 041h,04eh,081h,0f4h,001h,04eh,01eh,081h,01eh,001h,04eh,0feh,081h,0feh,084h,07eh	; a3b6  AN...N....N....~
	defb 002h,04eh,041h,081h,0f4h,001h,0f4h,0feh,003h,01eh,04eh,001h,04eh,0beh,002h,041h	; a3c6  .NA.......N.N..A
	defb 04eh,001h,041h,0b4h,081h,0b4h,083h,04eh,001h,0f4h,0feh,081h,0fah,082h,0feh,081h	; a3d6  N.A....N........
	defb 0f1h,088h,0feh,001h,0fah,0f7h,082h,07eh,001h,07eh,0f7h,081h,04eh,081h,0beh,001h	; a3e6  .......~.~..N...
	defb 0beh,08eh,081h,08eh,081h,0f4h,001h,0f4h,0fbh,082h,0f9h,084h,0feh,081h,0beh,001h	; a3f6  ................
	defb 0beh,08eh,082h,08eh,001h,0f4h,0fah,083h,0f9h,082h,0feh,082h,08eh,082h,0feh,001h	; a406  ................
	defb 0feh,0f8h,081h,0f8h,084h,07eh,081h,0beh,001h,0beh,09eh,082h,09eh,001h,0b4h,0fbh	; a416  .....~..........
	defb 081h,0fbh,081h,0f7h,081h,07eh,084h,0feh,081h,08eh,083h,01eh,001h,08eh,098h,001h	; a426  .....~..........
	defb 098h,01eh,082h,0f1h,081h,09eh,001h,09eh,0feh,082h,0feh,001h,098h,087h,001h,087h	; a436  ................
	defb 061h,001h,01eh,0f1h,081h,0f1h,083h,07eh,001h,0f7h,0feh,001h,097h,087h,001h,087h	; a446  a......~........
	defb 071h,081h,071h,001h,071h,0f1h,081h,09eh,001h,09eh,0feh,082h,0feh,084h,07eh,001h	; a456  q.q.q.........~.
	defb 0f1h,081h,081h,098h,001h,01eh,0f1h,081h,0f1h,001h,0feh,09eh,081h,09eh,082h,0feh	; a466  ................
	defb 081h,09eh,001h,09eh,01eh,082h,01eh,081h,07eh,001h,087h,0f1h,082h,0f1h,001h,01eh	; a476  ........~.......
	defb 0feh,099h,0feh,082h,0beh,081h,0feh,001h,0feh,0beh,081h,0beh,081h,0bbh,081h,0feh	; a486  ................
	defb 083h,0beh,081h,0feh,083h,0beh,081h,0feh,083h,0beh,081h,0feh,082h,0beh,081h,0bbh	; a496  ................
	defb 081h,0feh,001h,0feh,0beh,082h,0beh,081h,0feh,083h,0beh,081h,0feh,083h,0beh,001h	; a4a6  ................
	defb 0feh,0beh,083h,0beh,084h,01eh,001h,04eh,0f4h,081h,0f4h,002h,0f4h,04eh,001h,04eh	; a4b6  .......N.....N.N
	defb 0feh,081h,0feh,002h,0feh,04eh,084h,01eh,083h,041h,001h,04eh,0f4h,081h,01eh,001h	; a4c6  .....N...A.N....
	defb 01eh,041h,081h,04eh,081h,0feh,084h,07eh,083h,01eh,081h,0f7h,082h,041h,001h,04eh	; a4d6  .A.N...~.....A.N
	defb 0feh,081h,0feh,083h,0feh,001h,0f1h,081h,084h,0feh,084h,07eh,082h,0f7h,001h,0f7h	; a4e6  ...........~....
	defb 08eh,081h,08eh,081h,0feh,081h,0f1h,001h,0f1h,0f8h,081h,098h,083h,0feh,081h,09eh	; a4f6  ................
	defb 084h,08eh,081h,0fah,083h,0f8h,083h,0feh,001h,0f7h,07eh,082h,08eh,001h,01eh,0f1h	; a506  ..........~.....
	defb 081h,0f1h,081h,098h,001h,09eh,0f9h,082h,0feh,081h,08eh,081h,01eh,081h,0f1h,001h	; a516  ................
	defb 0f1h,0feh,001h,09eh,041h,082h,0f1h,001h,0f1h,0feh,001h,09eh,01eh,083h,0feh,082h	; a526  ....A...........
	defb 08eh,082h,0f1h,082h,07eh,001h,0f7h,0feh,08ch,0feh,081h,0beh,081h,0feh,083h,0beh	; a536  ....~...........
	defb 001h,0feh,0beh,083h,0beh,081h,0feh,001h,0feh,0beh,082h,0beh,001h,0feh,0fbh,001h	; a546  ................
	defb 0feh,0beh,082h,0beh,001h,0feh,0beh,083h,0beh,001h,0feh,0beh,083h,0beh,084h,0beh	; a556  ................
	defb 001h,0feh,0beh,082h,0beh,081h,0bbh,001h,0feh,0beh,083h,0beh,000h	; a566  .............

; ----------------------------------------------------------------------
; DATOS colores_luchador_izq: Con repeticiones; la F es la ropa
;   0xa573..0xa75f  (492 bytes)
DATA_colores_luchador_izq:
	defb 085h,04eh,003h,041h,04eh,005h,01eh,04eh,001h,04eh,0feh,081h,0feh,002h,0feh,04eh	; a573  .N.AN..N.N.....N
	defb 003h,04eh,041h,083h,0feh,081h,0f4h,087h,04eh,001h,0f4h,0feh,002h,041h,04eh,001h	; a583  .NA.....N....AN.
	defb 041h,0b4h,081h,0b4h,003h,01eh,04eh,001h,04eh,0beh,001h,0feh,04eh,081h,01eh,001h	; a593  A.....N.N...N...
	defb 01eh,041h,081h,04eh,003h,04eh,041h,001h,04eh,0f4h,002h,04eh,041h,081h,0f4h,001h	; a5a3  .A.N.NA.N..NA...
	defb 0f4h,0feh,084h,07eh,001h,04eh,01eh,081h,01eh,001h,04eh,0feh,081h,0feh,081h,0f4h	; a5b3  ...~.N....N.....
	defb 081h,041h,001h,041h,04eh,081h,0f4h,084h,04eh,082h,0feh,001h,0feh,0f7h,081h,087h	; a5c3  .A.AN...N.......
	defb 001h,0b4h,0b1h,081h,0b1h,001h,091h,098h,081h,098h,081h,0beh,001h,0beh,09eh,082h	; a5d3  ................
	defb 09eh,084h,0feh,081h,0fah,082h,0feh,081h,0f1h,084h,07eh,082h,0feh,001h,0feh,0f8h	; a5e3  ..........~.....
	defb 081h,0f8h,082h,0feh,082h,08eh,001h,0f4h,0fah,083h,0f9h,081h,0beh,001h,0beh,08eh	; a5f3  ................
	defb 082h,08eh,084h,0feh,081h,0f4h,001h,0f4h,0fbh,082h,0f9h,081h,04eh,081h,0beh,001h	; a603  ............N...
	defb 0beh,08eh,081h,08eh,082h,07eh,082h,0feh,081h,087h,081h,071h,001h,071h,01eh,081h	; a613  .....~.....q.q..
	defb 01eh,081h,098h,001h,098h,041h,082h,041h,081h,09eh,001h,09eh,04eh,082h,04eh,001h	; a623  .....A.A....N.N.
	defb 0feh,09eh,081h,09eh,082h,01eh,001h,0f1h,081h,081h,098h,001h,04eh,041h,081h,041h	; a633  ............NA.A
	defb 084h,07eh,081h,09eh,001h,09eh,01eh,082h,01eh,001h,08eh,098h,001h,098h,04eh,082h	; a643  .~............N.
	defb 041h,081h,08eh,083h,04eh,081h,09eh,001h,09eh,01eh,082h,01eh,001h,097h,087h,001h	; a653  A...N...........
	defb 087h,074h,081h,074h,001h,074h,041h,083h,07eh,001h,07eh,01eh,001h,098h,087h,001h	; a663  .t.t.tA.~.~.....
	defb 087h,064h,001h,04eh,041h,081h,041h,090h,01eh,001h,04eh,01eh,083h,01eh,001h,01eh	; a673  .d.NA.A...N.....
	defb 0beh,083h,0beh,081h,01eh,083h,0beh,081h,01eh,083h,0beh,081h,01eh,001h,01eh,0beh	; a683  ................
	defb 082h,0beh,081h,01eh,082h,0beh,081h,0bbh,081h,01eh,083h,0beh,081h,01eh,001h,01eh	; a693  ................
	defb 0beh,081h,0beh,081h,0bbh,082h,01eh,082h,0beh,081h,01eh,083h,0beh,081h,01eh,083h	; a6a3  ................
	defb 0beh,001h,04eh,0feh,081h,0feh,002h,0feh,04eh,001h,04eh,0f4h,081h,0f4h,002h,0f4h	; a6b3  ..N.....N.N.....
	defb 04eh,084h,01eh,081h,01eh,001h,01eh,041h,081h,04eh,081h,0feh,082h,041h,001h,04eh	; a6c3  N......A.N...A.N
	defb 0feh,081h,0feh,083h,01eh,081h,0f7h,084h,07eh,083h,041h,001h,04eh,0f4h,084h,01eh	; a6d3  ........~.A.N...
	defb 083h,0feh,081h,09eh,081h,0feh,081h,0f1h,001h,0f1h,0f8h,081h,098h,082h,0f7h,001h	; a6e3  ................
	defb 0f7h,08eh,081h,08eh,084h,07eh,083h,0feh,001h,0f1h,081h,084h,0feh,081h,098h,001h	; a6f3  .....~..........
	defb 09eh,091h,082h,01eh,082h,08eh,082h,041h,001h,09eh,01eh,083h,01eh,001h,09eh,041h	; a703  .......A.......A
	defb 082h,041h,001h,041h,01eh,081h,08eh,081h,04eh,081h,041h,001h,041h,01eh,082h,08eh	; a713  .A.A....N.A.A...
	defb 001h,04eh,041h,081h,041h,088h,01eh,001h,01eh,0beh,083h,0beh,001h,01eh,0beh,082h	; a723  .NA.A...........
	defb 0beh,081h,0bbh,084h,0beh,001h,01eh,0beh,083h,0beh,001h,01eh,0beh,083h,0beh,001h	; a733  ................
	defb 01eh,0beh,083h,0beh,001h,01eh,0a1h,001h,01eh,0beh,082h,0beh,081h,01eh,001h,01eh	; a743  ................
	defb 0beh,082h,0beh,081h,01eh,083h,0beh,082h,01eh,082h,0beh,000h	; a753  ............

; ----------------------------------------------------------------------
; DATOS dibujos_se_va_izq: 34 caracteres: el que se marcha
;   0xa75f..0xa86f  (272 bytes)
DATA_dibujos_se_va_izq:
	defb 000h,000h,000h,000h,003h,00fh,01fh,01fh	; a75f  ........
	defb 000h,000h,000h,0f8h,0feh,07fh,03fh,018h	; a767  ......?.
	defb 01fh,00fh,03fh,007h,03fh,007h,01fh,003h	; a76f  ..?.?...
	defb 007h,01ch,0fch,0f0h,0f8h,0ffh,003h,007h	; a777  ........
	defb 000h,080h,080h,080h,0c0h,0f0h,0fch,0fch	; a77f  ........
	defb 00fh,001h,001h,001h,001h,001h,001h,001h	; a787  ........
	defb 007h,00fh,00fh,03fh,01fh,00fh,007h,003h	; a78f  ...?....
	defb 0feh,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; a797  ........
	defb 001h,001h,000h,001h,001h,001h,001h,003h	; a79f  ........
	defb 0feh,0feh,0feh,0f8h,0ffh,0efh,0efh,0efh	; a7a7  ........
	defb 0feh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,0feh	; a7af  ........
	defb 001h,001h,003h,003h,003h,003h,001h,001h	; a7b7  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a7bf  ........
	defb 0feh,03eh,03eh,01fh,01fh,03fh,001h,007h	; a7c7  .>>..?..
	defb 0ffh,07ch,07ch,07ch,03fh,07fh,0ffh,0f8h	; a7cf  .|||?...
	defb 000h,000h,000h,000h,000h,001h,001h,003h	; a7d7  ........
	defb 000h,000h,000h,000h,0fah,0fah,0fah,01ah	; a7df  ........
	defb 000h,000h,000h,000h,000h,0c0h,0e0h,0f0h	; a7e7  ........
	defb 003h,007h,007h,007h,007h,007h,003h,001h	; a7ef  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh	; a7f7  ........
	defb 0f8h,0fch,0feh,0ffh,0ffh,00fh,03fh,07fh	; a7ff  ......?.
	defb 000h,000h,000h,000h,000h,000h,0c0h,0c0h	; a807  ........
	defb 001h,000h,000h,000h,000h,000h,000h,000h	; a80f  ........
	defb 057h,05fh,00fh,00fh,01fh,01fh,01fh,01fh	; a817  W_......
	defb 07fh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh,03fh	; a81f  .......?
	defb 0e0h,0e0h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h	; a827  ........
	defb 01fh,01fh,00fh,00fh,01fh,01fh,01fh,03fh	; a82f  .......?
	defb 0f0h,0e0h,0e0h,00fh,00fh,00fh,00fh,070h	; a837  .......p
	defb 0e0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f8h	; a83f  ........
	defb 01fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; a847  .???????
	defb 0f8h,0f8h,0fch,0fch,0fch,0fch,0feh,0feh	; a84f  ........
	defb 03fh,01fh,01fh,0ffh,0ffh,00fh,000h,000h	; a857  ?.......
	defb 0ffh,0ffh,080h,0c0h,0c0h,080h,000h,000h	; a85f  ........
	defb 0feh,03eh,03eh,01fh,01fh,03fh,0feh,0f0h	; a867  .>>..?..

; ----------------------------------------------------------------------
; DATOS colores_se_va_izq: Con repeticiones
;   0xa86f..0xa910  (161 bytes)
DATA_colores_se_va_izq:
	defb 084h,04eh,082h,0feh,001h,0feh,0f4h,081h,0f4h,084h,04eh,081h,0f4h,081h,041h,001h	; a86f  .N........N...A.
	defb 041h,04eh,081h,0f4h,081h,04eh,081h,01eh,001h,04eh,0feh,081h,0feh,081h,04eh,001h	; a87f  AN...N...N....N.
	defb 04eh,0beh,001h,0beh,08eh,081h,08eh,081h,0f4h,001h,0f4h,0fbh,082h,0f9h,084h,0feh	; a88f  N...............
	defb 081h,08eh,083h,04eh,001h,098h,087h,001h,087h,064h,001h,04eh,041h,081h,041h,083h	; a89f  ...N.....d.NA.A.
	defb 07eh,001h,071h,01eh,088h,01eh,001h,01eh,0beh,082h,0beh,081h,0bbh,001h,01eh,0beh	; a8af  ~.q.............
	defb 083h,0beh,083h,0feh,001h,0feh,04eh,082h,00eh,082h,0f4h,084h,01eh,088h,04eh,001h	; a8bf  ......N.......N.
	defb 01eh,04eh,081h,04eh,001h,04eh,0f4h,081h,0f4h,084h,0feh,085h,04eh,001h,04eh,0beh	; a8cf  .N.N.N......N.N.
	defb 082h,09eh,001h,0f4h,0feh,082h,0feh,081h,0f9h,084h,0feh,001h,09eh,08eh,001h,08eh	; a8df  ................
	defb 06eh,082h,04eh,001h,097h,087h,001h,087h,074h,081h,074h,001h,074h,041h,083h,07eh	; a8ef  n.N.....t.t.tA.~
	defb 001h,07eh,01eh,089h,01eh,083h,0beh,081h,01eh,083h,0beh,001h,01eh,0beh,083h,0beh	; a8ff  .~..............
	defb 000h	; a90f

; ----------------------------------------------------------------------
; DATOS dibujos_se_va_der_2: 35 caracteres: el ganador al marcharse
;   0xa910..0xaa28  (280 bytes)
DATA_dibujos_se_va_der_2:
	defb 000h,000h,003h,007h,007h,00fh,00fh,00fh	; a910  ........
	defb 000h,000h,0ffh,0f0h,0e0h,0c0h,0c0h,0c0h	; a918  ........
	defb 000h,000h,000h,0c0h,040h,0e0h,040h,0e0h	; a920  ....@.@.
	defb 000h,000h,000h,007h,01fh,03fh,03fh,03fh	; a928  .....???
	defb 000h,000h,000h,0e0h,0f8h,0fch,0fch,0fch	; a930  ........
	defb 00fh,00fh,00fh,00fh,01fh,03fh,0ffh,01eh	; a938  .....?..
	defb 0c0h,0c0h,0c0h,0c0h,0e0h,0f0h,003h,003h	; a940  ........
	defb 040h,0e0h,040h,0e0h,040h,0c0h,0e0h,0c0h	; a948  @.@.@...
	defb 03fh,03fh,03fh,03fh,03fh,01fh,0e1h,07fh	; a950  ?????...
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0f8h,0feh	; a958  ........
	defb 07fh,07fh,0ffh,0ffh,0ffh,0ffh,003h,001h	; a960  ........
	defb 038h,07ch,07fh,07fh,07fh,03fh,03fh,03fh	; a968  8|...???
	defb 0c0h,0e0h,0e0h,0f0h,0f0h,0f0h,0f0h,0f0h	; a970  ........
	defb 00fh,07fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh	; a978  ........
	defb 0e0h,0f0h,0fch,0ffh,0ffh,0ffh,0ffh,07fh	; a980  ........
	defb 000h,07eh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a988  .~......
	defb 001h,001h,001h,001h,001h,003h,03fh,03fh	; a990  ......??
	defb 01fh,01fh,00fh,007h,080h,081h,081h,081h	; a998  ........
	defb 0f0h,0e0h,0e0h,0c0h,0e0h,0e0h,0f0h,0f0h	; a9a0  ........
	defb 0ffh,0f0h,0f8h,0ffh,0f0h,0ffh,0ffh,0ffh	; a9a8  ........
	defb 08fh,0ffh,0ffh,0ffh,0ffh,00ch,084h,0c6h	; a9b0  ........
	defb 07eh,080h,080h,000h,080h,080h,080h,080h	; a9b8  ~.......
	defb 03fh,03fh,03fh,03fh,07fh,07fh,0ffh,0ffh	; a9c0  ????....
	defb 0c3h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a9c8  ........
	defb 0f8h,0f8h,0fch,0fch,0fch,0fch,0fch,0fch	; a9d0  ........
	defb 000h,001h,001h,003h,003h,003h,007h,007h	; a9d8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a9e0  ........
	defb 0c2h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; a9e8  ........
	defb 0c0h,000h,000h,000h,000h,000h,000h,000h	; a9f0  ........
	defb 0ffh,07fh,07ch,07ch,0f8h,0f8h,0fch,07fh	; a9f8  ..||....
	defb 0ffh,0ffh,0ffh,001h,003h,003h,001h,000h	; aa00  ........
	defb 0fch,0fch,0f8h,0f8h,0ffh,0ffh,0f0h,000h	; aa08  ........
	defb 007h,000h,000h,000h,000h,000h,000h,000h	; aa10  ........
	defb 0ffh,0ffh,03eh,03eh,03eh,0fch,0feh,0ffh	; aa18  ..>>>...
	defb 0ffh,0ffh,07ch,07ch,0f8h,0f8h,0fch,080h	; aa20  ..||....

; ----------------------------------------------------------------------
; DATOS colores_se_va_der: Con repeticiones
;   0xaa28..0xab70  (328 bytes)
DATA_colores_se_va_der:
	defb 084h,04eh,082h,0feh,001h,0feh,0f4h,081h,0f4h,084h,04eh,081h,0f4h,081h,041h,001h	; aa28  .N........N...A.
	defb 041h,04eh,081h,0f4h,081h,04eh,081h,01eh,001h,04eh,0feh,081h,0feh,081h,04eh,001h	; aa38  AN...N...N....N.
	defb 04eh,0beh,001h,0beh,08eh,081h,08eh,081h,0f4h,001h,0f4h,0fbh,082h,0f9h,084h,0feh	; aa48  N...............
	defb 081h,08eh,083h,01eh,001h,098h,087h,001h,087h,061h,001h,01eh,01fh,081h,01fh,083h	; aa58  .........a......
	defb 07eh,001h,07fh,0feh,088h,0feh,001h,0feh,0beh,082h,0beh,081h,0bbh,001h,0feh,0beh	; aa68  ~...............
	defb 083h,0beh,083h,0feh,001h,0feh,04eh,082h,00eh,082h,0f4h,084h,01eh,088h,04eh,001h	; aa78  ......N.......N.
	defb 01eh,04eh,081h,04eh,001h,04eh,0f4h,081h,0f4h,084h,0feh,085h,04eh,001h,04eh,0beh	; aa88  .N.N.N......N.N.
	defb 082h,09eh,001h,0f4h,0feh,082h,0feh,081h,0f9h,084h,0feh,001h,09eh,08eh,001h,08eh	; aa98  ................
	defb 06eh,082h,01eh,001h,097h,087h,001h,087h,071h,081h,071h,001h,071h,01fh,083h,07eh	; aaa8  n.......q.q.q..~
	defb 001h,07eh,0feh,089h,0feh,083h,0beh,081h,0feh,083h,0beh,001h,0feh,0beh,083h,0beh	; aab8  .~..............
	defb 085h,04eh,003h,04eh,041h,005h,04eh,01eh,081h,04eh,082h,0feh,082h,04eh,002h,041h	; aac8  .N.NA.N..N...N.A
	defb 04eh,083h,04eh,001h,04eh,0f4h,003h,04eh,041h,081h,0b4h,003h,04eh,01eh,081h,04eh	; aad8  N.N.N..NA...N..N
	defb 001h,04eh,0feh,001h,04eh,01eh,081h,01eh,005h,041h,04eh,083h,0feh,081h,087h,081h	; aae8  .N..N....AN.....
	defb 0b4h,081h,0b1h,001h,0b1h,098h,081h,098h,082h,0beh,082h,09eh,001h,04eh,0feh,083h	; aaf8  .............N..
	defb 0feh,001h,0f4h,0fah,001h,0fah,0feh,081h,0feh,001h,0feh,0f1h,084h,07eh,082h,087h	; ab08  .............~..
	defb 081h,0f7h,081h,0feh,082h,098h,082h,0f1h,082h,09eh,082h,01eh,001h,0feh,098h,001h	; ab18  ................
	defb 098h,09eh,001h,0f9h,0feh,081h,0feh,001h,0f1h,08eh,081h,08eh,001h,08eh,0f1h,081h	; ab28  ................
	defb 0f1h,001h,07eh,08eh,081h,08eh,082h,01eh,084h,0feh,001h,0f1h,0feh,083h,0feh,001h	; ab38  ..~.............
	defb 01eh,0feh,08bh,0feh,001h,0f1h,0feh,083h,0feh,084h,01eh,081h,0feh,083h,0beh,081h	; ab48  ................
	defb 0feh,001h,0feh,0beh,082h,0beh,081h,0feh,001h,0feh,0beh,082h,0beh,084h,0feh,081h	; ab58  ................
	defb 0feh,083h,0beh,081h,0feh,083h,0beh,000h	; ab68  ........

; ----------------------------------------------------------------------
; DATOS colores_chica_der: Con repeticiones: los del segundo peinado cuando es
;   el de la derecha
;   0xab70..0xab8c  (28 bytes)
DATA_colores_chica_der:
	defb 095h,0feh,001h,0feh,0beh,001h,0beh,0aeh,081h,0beh,081h,0feh,001h,0feh,0beh,082h	; ab70  ................
	defb 0beh,081h,0feh,001h,0feh,0beh,001h,0beh,0aeh,081h,0beh,000h	; ab80  ............

; ----------------------------------------------------------------------
; DATOS dibujos_sin_casco: 46 caracteres: de frente, con casco y sin el
;   0xab8c..0xacfc  (368 bytes)
DATA_dibujos_sin_casco:
	defb 000h,000h,000h,001h,003h,003h,003h,003h	; ab8c  ........
	defb 000h,000h,07eh,0ffh,0c3h,0ffh,000h,0ffh	; ab94  ..~.....
	defb 000h,000h,000h,080h,0c0h,0c0h,0c0h,0c0h	; ab9c  ........
	defb 000h,000h,000h,000h,000h,03eh,0ffh,002h	; aba4  .....>..
	defb 000h,000h,000h,000h,000h,000h,000h,080h	; abac  ........
	defb 000h,000h,008h,00ch,004h,000h,000h,001h	; abb4  ........
	defb 000h,000h,000h,000h,03eh,0ffh,002h,00eh	; abbc  ....>...
	defb 000h,000h,000h,00ch,018h,000h,080h,080h	; abc4  ........
	defb 000h,000h,000h,000h,000h,000h,000h,001h	; abcc  ........
	defb 000h,000h,000h,000h,000h,07eh,0ffh,020h	; abd4  .....~. 
	defb 000h,000h,008h,00ch,004h,000h,001h,001h	; abdc  ........
	defb 002h,006h,004h,000h,07eh,0ffh,020h,028h	; abe4  ....~. (
	defb 003h,003h,003h,003h,003h,001h,003h,03fh	; abec  .......?
	defb 000h,0ffh,000h,0ffh,000h,0ffh,0c3h,03ch	; abf4  .......<
	defb 0c0h,0c0h,0c0h,0c0h,0c0h,080h,0c0h,0fch	; abfc  ........
	defb 001h,001h,001h,001h,001h,000h,000h,000h	; ac04  ........
	defb 00eh,0ffh,099h,066h,0e7h,0e7h,0e7h,07eh	; ac0c  ...f...~
	defb 080h,080h,080h,080h,080h,000h,000h,000h	; ac14  ........
	defb 001h,001h,001h,001h,000h,00ch,018h,000h	; ac1c  ........
	defb 0ffh,066h,099h,0ffh,0ffh,0e7h,07eh,03ch	; ac24  .f....~<
	defb 080h,080h,080h,080h,010h,018h,008h,000h	; ac2c  ........
	defb 001h,003h,003h,007h,007h,007h,005h,005h	; ac34  ........
	defb 028h,0ffh,099h,066h,0e7h,0e7h,0e7h,07eh	; ac3c  (..f...~
	defb 080h,0c0h,0c0h,0e0h,0e0h,0e0h,0a0h,0a0h	; ac44  ........
	defb 003h,003h,007h,007h,007h,007h,005h,005h	; ac4c  ........
	defb 07eh,066h,099h,0ffh,0ffh,0e7h,07eh,03ch	; ac54  ~f....~<
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0e0h,0a0h,0a0h	; ac5c  ........
	defb 03fh,01fh,03fh,07fh,07fh,0feh,0feh,0feh	; ac64  ?.?.....
	defb 03ch,018h,0ffh,0fch,0feh,0ffh,0ffh,0feh	; ac6c  <.......
	defb 0fch,0f8h,0fch,0feh,0feh,07fh,07fh,07fh	; ac74  ........
	defb 00fh,07eh,0ffh,0c3h,081h,081h,081h,081h	; ac7c  .~......
	defb 03ch,018h,0ffh,0fch,0feh,0ffh,0ffh,0feh	; ac84  <.......
	defb 0e0h,0f8h,0fch,0feh,0feh,07fh,07fh,07fh	; ac8c  ........
	defb 03ch,018h,0ffh,0fch,0feh,0ffh,0ffh,0feh	; ac94  <.......
	defb 0feh,0f0h,080h,0ffh,0ffh,0ffh,07eh,03ch	; ac9c  ......~<
	defb 0fch,0ffh,0ffh,0ffh,07eh,07eh,07eh,03ch	; aca4  ....~~~<
	defb 07fh,01fh,001h,0ffh,0ffh,0ffh,07eh,03ch	; acac  ......~<
	defb 081h,081h,081h,0c3h,0fch,0fch,0fch,07ch	; acb4  .......|
	defb 00fh,00fh,01fh,01fh,01fh,01fh,01fh,01fh	; acbc  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; acc4  ........
	defb 0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; accc  ........
	defb 00fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; acd4  ........
	defb 0f0h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; acdc  ........
	defb 01fh,01fh,00fh,001h,001h,001h,007h,007h	; ace4  ........
	defb 0ffh,0ffh,0ffh,0e7h,0e7h,0e7h,0e7h,0e7h	; acec  ........
	defb 0f8h,0f8h,0f0h,080h,080h,080h,0e0h,0e0h	; acf4  ........

; ----------------------------------------------------------------------
; DATOS colores_sin_casco: Con repeticiones
;   0xacfc..0xad86  (138 bytes)
DATA_colores_sin_casco:
	defb 086h,04eh,001h,04eh,01eh,081h,01eh,084h,04eh,083h,01eh,001h,01eh,0b1h,084h,01eh	; acfc  .N.N....N.......
	defb 083h,0feh,084h,01eh,081h,0b1h,083h,0feh,088h,01eh,001h,01eh,0b1h,083h,0feh,081h	; ad0c  ................
	defb 01eh,082h,0feh,081h,01eh,081h,0b1h,084h,04eh,083h,01eh,001h,04eh,0b4h,084h,04eh	; ad1c  ........N...N..N
	defb 081h,01eh,083h,0beh,001h,0b1h,0beh,001h,0b1h,0fbh,081h,0b9h,001h,0b9h,0beh,081h	; ad2c  ................
	defb 01eh,083h,0beh,001h,01eh,0beh,081h,0beh,082h,0feh,001h,0beh,0fbh,001h,0b1h,0beh	; ad3c  ................
	defb 001h,0beh,0b9h,081h,0beh,001h,01eh,0beh,081h,0beh,082h,0feh,001h,01eh,09eh,001h	; ad4c  ................
	defb 09eh,01eh,082h,01eh,001h,0b1h,0beh,001h,0b1h,0fbh,081h,0b9h,001h,0b9h,0b1h,001h	; ad5c  ................
	defb 01eh,09eh,001h,09eh,01eh,082h,01eh,081h,09eh,083h,01eh,001h,0b1h,0fbh,001h,0b1h	; ad6c  ................
	defb 0beh,001h,0beh,0b9h,081h,0b1h,081h,09eh,083h,01eh	; ad7c  ..........

; ----------------------------------------------------------------------
; DATOS colores_sin_casco_rival: Con repeticiones; la F es la ropa del rival
;   0xad86..0xae06  (128 bytes)
DATA_colores_sin_casco_rival:
	defb 001h,04eh,0feh,081h,0feh,001h,0feh,0f9h,081h,0f9h,081h,0bah,001h,0aeh,098h,001h	; ad86  .N..............
	defb 098h,09eh,001h,09eh,098h,001h,04eh,0feh,081h,0feh,001h,0feh,0f8h,081h,0f8h,001h	; ad96  ......N.........
	defb 0feh,04eh,081h,04eh,002h,041h,04eh,001h,0bah,0fah,001h,0aeh,098h,001h,098h,09eh	; ada6  .N.N.AN.........
	defb 001h,09eh,098h,082h,0feh,001h,0feh,0f8h,081h,0f8h,081h,0fah,001h,0aeh,098h,001h	; adb6  ................
	defb 098h,09eh,001h,09eh,098h,001h,0f9h,0f7h,001h,0f7h,07eh,082h,07eh,001h,098h,08eh	; adc6  ..........~.~...
	defb 081h,04eh,082h,041h,001h,0f8h,0f7h,001h,0f7h,07eh,082h,07eh,002h,041h,04eh,081h	; add6  .N.A.....~.~.AN.
	defb 074h,001h,074h,07eh,095h,01eh,001h,01eh,0beh,001h,0beh,0aeh,081h,0beh,081h,01eh	; ade6  t.t~............
	defb 001h,01eh,0beh,082h,0beh,081h,01eh,001h,01eh,0beh,001h,0beh,0aeh,081h,0beh,000h	; adf6  ................

; ----------------------------------------------------------------------
; DATOS dibujos_silueta: 105 caracteres: el rival a oscuras
;   0xae06..0xb14e  (840 bytes)
DATA_dibujos_silueta:
	defb 000h,003h,004h,004h,008h,008h,008h,008h	; ae06  ........
	defb 000h,0ffh,00fh,010h,03fh,020h,03fh,020h	; ae0e  ....? ? 
	defb 000h,000h,0c0h,040h,0e0h,040h,0e0h,040h	; ae16  ...@.@.@
	defb 000h,000h,007h,018h,020h,020h,020h,03fh	; ae1e  ....   ?
	defb 000h,000h,0f0h,08fh,084h,087h,084h,087h	; ae26  ........
	defb 000h,000h,000h,000h,01fh,020h,0f1h,09ah	; ae2e  ..... ..
	defb 000h,000h,000h,000h,080h,0c0h,020h,010h	; ae36  ...... .
	defb 008h,008h,008h,010h,020h,040h,0ceh,031h	; ae3e  .... @.1
	defb 03fh,020h,03fh,010h,00fh,000h,038h,045h	; ae46  ? ?...8E
	defb 0e0h,040h,0e0h,080h,0c0h,020h,0c0h,040h	; ae4e  .@... .@
	defb 020h,03fh,020h,020h,011h,0feh,060h,01fh	; ae56   ?  ..`.
	defb 084h,087h,084h,087h,004h,007h,0e2h,019h	; ae5e  ........
	defb 084h,087h,084h,087h,00ch,030h,0c0h,000h	; ae66  .....0..
	defb 07eh,0c3h,081h,081h,081h,081h,0c3h,07eh	; ae6e  ~......~
	defb 084h,087h,084h,087h,004h,007h,0f2h,009h	; ae76  ........
	defb 001h,001h,001h,001h,002h,00ch,030h,020h	; ae7e  ......0 
	defb 0cch,068h,030h,010h,0a0h,040h,040h,020h	; ae86  .h0..@@ 
	defb 010h,008h,004h,004h,018h,02ch,064h,0b0h	; ae8e  .....,d.
	defb 020h,040h,040h,080h,080h,080h,07eh,0c3h	; ae96   @@...~.
	defb 083h,040h,020h,03fh,040h,040h,080h,080h	; ae9e  .@ ?@@..
	defb 020h,010h,010h,0f0h,010h,010h,010h,010h	; aea6   .......
	defb 010h,020h,020h,020h,020h,020h,020h,020h	; aeae  .       
	defb 005h,003h,001h,000h,000h,080h,070h,04fh	; aeb6  ......pO
	defb 000h,000h,07eh,0c3h,081h,081h,081h,081h	; aebe  ..~.....
	defb 010h,020h,020h,020h,020h,020h,020h,03fh	; aec6  .      ?
	defb 000h,000h,000h,000h,003h,00ch,030h,0c0h	; aece  ......0.
	defb 080h,040h,040h,080h,080h,080h,080h,080h	; aed6  .@@.....
	defb 010h,020h,020h,024h,022h,022h,022h,021h	; aede  .  $"""!
	defb 007h,004h,002h,002h,002h,002h,002h,0fch	; aee6  ........
	defb 000h,080h,080h,080h,080h,080h,080h,080h	; aeee  ........
	defb 040h,040h,040h,080h,080h,080h,080h,0c0h	; aef6  @@@.....
	defb 021h,011h,013h,00ch,008h,010h,020h,0c0h	; aefe  !..... .
	defb 090h,040h,000h,080h,080h,080h,080h,080h	; af06  .@......
	defb 0c0h,0a0h,060h,020h,020h,020h,040h,0c0h	; af0e  ..`   @.
	defb 081h,081h,081h,0c3h,07eh,020h,020h,020h	; af16  ....~   
	defb 080h,0c0h,07fh,080h,081h,081h,042h,03ch	; af1e  ......B<
	defb 020h,020h,0c0h,020h,020h,090h,090h,078h	; af26    .  ..x
	defb 01fh,010h,01fh,010h,020h,020h,020h,020h	; af2e  ....    
	defb 081h,001h,0ffh,081h,081h,085h,045h,03bh	; af36  ......E;
	defb 0c3h,07eh,000h,000h,000h,000h,000h,000h	; af3e  .~......
	defb 000h,001h,0ffh,081h,081h,085h,045h,03bh	; af46  ......E;
	defb 080h,080h,000h,080h,080h,080h,040h,0c0h	; af4e  ......@.
	defb 086h,082h,083h,082h,0c6h,0fch,044h,03bh	; af56  ......D;
	defb 07fh,0c3h,081h,081h,081h,0c3h,07eh,040h	; af5e  ......~@
	defb 000h,080h,061h,01fh,082h,082h,045h,039h	; af66  ..a...E9
	defb 080h,000h,0ffh,080h,082h,082h,045h,039h	; af6e  ......E9
	defb 020h,020h,020h,040h,040h,080h,080h,080h	; af76     @@...
	defb 008h,004h,004h,004h,004h,004h,004h,004h	; af7e  ........
	defb 080h,080h,040h,040h,040h,040h,080h,080h	; af86  ..@@@@..
	defb 020h,020h,040h,040h,080h,080h,080h,080h	; af8e    @@....
	defb 040h,040h,040h,040h,020h,020h,020h,020h	; af96  @@@@    
	defb 001h,001h,001h,001h,001h,001h,001h,001h	; af9e  ........
	defb 080h,080h,080h,080h,080h,080h,080h,080h	; afa6  ........
	defb 07fh,044h,044h,088h,088h,084h,073h,00fh	; afae  .DD...s.
	defb 000h,0ffh,001h,002h,002h,001h,000h,000h	; afb6  ........
	defb 004h,0f8h,00ch,003h,00fh,0f0h,000h,000h	; afbe  ........
	defb 080h,080h,07fh,012h,012h,022h,021h,01fh	; afc6  ....."!.
	defb 001h,0ffh,048h,048h,048h,084h,083h,0ffh	; afce  ..HHH...
	defb 080h,07fh,012h,012h,022h,021h,018h,007h	; afd6  ...."!..
	defb 000h,000h,0ffh,022h,022h,041h,0c0h,07fh	; afde  ...""A..
	defb 020h,040h,0c0h,000h,000h,000h,0c0h,0c0h	; afe6   @......
	defb 0f0h,00fh,001h,001h,001h,002h,002h,003h	; afee  ........
	defb 00fh,0f0h,020h,020h,020h,018h,006h,0feh	; aff6  ..   ...
	defb 001h,006h,008h,008h,008h,00fh,008h,00fh	; affe  ........
	defb 0fch,023h,021h,021h,021h,0e1h,021h,0e1h	; b006  .#!!!.!.
	defb 000h,0c0h,000h,0c0h,000h,0c0h,000h,0c0h	; b00e  ........
	defb 000h,000h,0f0h,09fh,084h,087h,084h,087h	; b016  ........
	defb 008h,008h,004h,0ffh,018h,007h,002h,002h	; b01e  ........
	defb 021h,021h,041h,081h,0ffh,001h,000h,000h	; b026  !!A.....
	defb 000h,0c0h,000h,0c0h,000h,000h,0efh,018h	; b02e  ........
	defb 000h,000h,000h,000h,000h,000h,0c0h,060h	; b036  .......`
	defb 008h,008h,004h,0fbh,018h,006h,003h,002h	; b03e  ........
	defb 021h,021h,021h,0c1h,001h,001h,0c2h,03fh	; b046  !!!....?
	defb 000h,0c0h,000h,0c0h,000h,0c0h,000h,000h	; b04e  ........
	defb 060h,040h,040h,080h,080h,080h,080h,080h	; b056  `@@.....
	defb 002h,002h,002h,002h,002h,001h,001h,001h	; b05e  ........
	defb 000h,060h,01ch,003h,001h,002h,0fch,000h	; b066  .`......
	defb 010h,010h,010h,098h,07fh,004h,004h,004h	; b06e  ........
	defb 020h,020h,020h,060h,0c0h,000h,000h,000h	; b076     `....
	defb 007h,000h,000h,000h,000h,000h,00fh,071h	; b07e  .......q
	defb 004h,008h,008h,010h,010h,020h,020h,040h	; b086  .....  @
	defb 001h,000h,000h,000h,000h,000h,01fh,0e1h	; b08e  ........
	defb 0ffh,080h,0f0h,08fh,081h,080h,080h,080h	; b096  ........
	defb 080h,000h,001h,0ffh,004h,082h,042h,03dh	; b09e  ......B=
	defb 001h,001h,002h,002h,002h,002h,002h,002h	; b0a6  ........
	defb 0ffh,008h,004h,004h,004h,004h,006h,003h	; b0ae  ........
	defb 004h,0f8h,004h,002h,011h,011h,03dh,0e7h	; b0b6  ......=.
	defb 081h,001h,001h,0feh,004h,0c3h,031h,00fh	; b0be  ......1.
	defb 001h,001h,001h,0feh,004h,0c3h,031h,00fh	; b0c6  ......1.
	defb 001h,001h,002h,002h,002h,004h,004h,007h	; b0ce  ........
	defb 080h,080h,040h,040h,040h,040h,080h,080h	; b0d6  ..@@@@..
	defb 001h,001h,001h,001h,002h,00ch,030h,020h	; b0de  ......0 
	defb 080h,080h,080h,040h,040h,040h,080h,080h	; b0e6  ...@@@..
	defb 001h,001h,001h,001h,001h,001h,001h,001h	; b0ee  ........
	defb 0ffh,022h,042h,044h,084h,082h,0f1h,01eh	; b0f6  ."BD....
	defb 0ffh,044h,044h,088h,088h,084h,083h,0ffh	; b0fe  .DD.....
	defb 002h,002h,004h,004h,008h,00eh,001h,000h	; b106  ........
	defb 0ffh,040h,040h,040h,040h,020h,090h,078h	; b10e  .@@@@ .x
	defb 0ffh,048h,048h,088h,0c4h,024h,012h,00eh	; b116  .HH..$..
	defb 01fh,010h,021h,0c2h,084h,044h,032h,00fh	; b11e  ..!..D2.
	defb 080h,0f0h,00fh,001h,006h,004h,007h,000h	; b126  ........
	defb 001h,001h,0feh,010h,020h,020h,09ch,07ch	; b12e  ....  .|
	defb 000h,0f0h,00fh,001h,006h,004h,007h,000h	; b136  ........
	defb 000h,0ffh,008h,031h,042h,071h,00eh,001h	; b13e  ...1Bq..
	defb 002h,00eh,0f0h,000h,000h,000h,0c0h,0c0h	; b146  ........

; ----------------------------------------------------------------------
; DATOS textos_titulo: Los tres del titulo: cuantos, y de cada uno donde,
;   cuantas letras y las letras
;   0xb14e..0xb185  (55 bytes)
DATA_textos_titulo:
	defb 003h	; b14e
	defw 039e7h	; b14f
	defb 011h	; b151
	defb 001h,020h,01ch,011h,029h,02fh,02fh,020h,025h,023h,018h,02fh,001h,02fh,01bh,015h,029h	; b152  . ..)// %#././..)
	defw 03a47h	; b163
	defb 011h	; b165
	defb 002h,020h,01ch,011h,029h,02fh,02fh,020h,025h,023h,018h,02fh,002h,02fh,01bh,015h,029h	; b166  . ..)// %#././..)
	defw 03acah	; b177
	defb 00bh	; b179
	defb 02bh,02fh,023h,015h,017h,011h,02fh,001h,009h,008h,006h	; b17a  +/#.../....

; ----------------------------------------------------------------------
; DATOS textos_un_jugador: Los del menu de un jugador: cuantos, y de cada uno
;   donde, cuantas letras y las letras
;   0xb185..0xb1f1  (108 bytes)
DATA_textos_un_jugador:
	defb 009h	; b185
	defw 03889h	; b186
	defb 00dh	; b188
	defb 001h,02fh,020h,01ch,011h,029h,02fh,023h,015h,01ch,015h,013h,024h	; b189  ./ ..)/#....$
	defw 0398ah	; b196
	defb 00ch	; b198
	defb 01ch,015h,026h,015h,01ch,02fh,023h,015h,01ch,015h,013h,024h	; b199  ..&../#....$
	defw 039cah	; b1a5
	defb 009h	; b1a7
	defb 02eh,02fh,01ch,015h,026h,015h,01ch,02fh,001h	; b1a8  ./..&../.
	defw 039ech	; b1b1
	defb 007h	; b1b3
	defb 01ch,015h,026h,015h,01ch,02fh,002h	; b1b4
	defw 03a0ch	; b1bb
	defb 007h	; b1bd
	defb 01ch,015h,026h,015h,01ch,02fh,003h	; b1be
	defw 03a2ch	; b1c5
	defb 007h	; b1c7
	defb 01ch,015h,026h,015h,01ch,02fh,004h	; b1c8
	defw 03a4ch	; b1cf
	defb 007h	; b1d1
	defb 01ch,015h,026h,015h,01ch,02fh,005h	; b1d2
	defw 03a6ch	; b1d9
	defb 007h	; b1db
	defb 01ch,015h,026h,015h,01ch,02fh,006h	; b1dc
	defw 03acah	; b1e3
	defb 00bh	; b1e5
	defb 02bh,02fh,023h,015h,017h,011h,02fh,001h,009h,008h,006h	; b1e6  +/#.../....

; ----------------------------------------------------------------------
; DATOS textos_dos_jugadores: Los del menu de dos: cuantos, y de cada uno
;   donde, cuantas letras y las letras
;   0xb1f1..0xb210  (31 bytes)
DATA_textos_dos_jugadores:
	defb 002h	; b1f1
	defw 03889h	; b1f2
	defb 00dh	; b1f4
	defb 002h,02fh,020h,01ch,011h,029h,02fh,023h,015h,01ch,015h,013h,024h	; b1f5  ./ ..)/#....$
	defw 03acah	; b202
	defb 00bh	; b204
	defb 02bh,02fh,023h,015h,017h,011h,02fh,001h,009h,008h,006h	; b205  +/#.../....

; ----------------------------------------------------------------------
; DATOS nombres_individual: 個人戦, dos filas de seis
;   0xb210..0xb21c  (12 bytes)
DATA_nombres_individual:
	defb 030h,031h,034h,035h,040h,041h	; b210
	defb 032h,033h,036h,037h,042h,043h	; b216

; ----------------------------------------------------------------------
; DATOS nombres_equipos: 団体戦 y la flecha, dos filas de ocho
;   0xb21c..0xb22c  (16 bytes)
DATA_nombres_equipos:
	defb 00ch,02fh,038h,039h,03ch,03dh,040h,041h	; b21c  ./89<=@A
	defb 00dh,02fh,03ah,03bh,03eh,03fh,042h,043h	; b224  ./:;>?BC

; ----------------------------------------------------------------------
; DATOS dibujos_men: 18 caracteres: los brazos arriba
;   0xb22c..0xb2bc  (144 bytes)
DATA_dibujos_men:
	defb 000h,000h,007h,01fh,03fh,03fh,03fh,03fh	; b22c  ....????
	defb 03fh,07fh,07fh,07fh,03fh,01fh,01fh,03fh	; b234  ?...?..?
	defb 080h,0c0h,0c0h,0c0h,0c0h,080h,080h,0c0h	; b23c  ........
	defb 03fh,03fh,03fh,03fh,03fh,0e1h,07fh,01fh	; b244  ?????...
	defb 03fh,03fh,03fh,03fh,03fh,07fh,07fh,0ffh	; b24c  ?????...
	defb 0c0h,0c0h,080h,0c0h,0c0h,0c0h,080h,080h	; b254  ........
	defb 01fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; b25c  .???????
	defb 0ffh,0ffh,0ffh,0feh,0fch,0f8h,0e0h,0c0h	; b264  ........
	defb 080h,000h,000h,080h,080h,080h,080h,080h	; b26c  ........
	defb 01fh,01fh,01fh,01fh,03fh,03fh,03fh,03fh	; b274  ....????
	defb 0ffh,0c0h,0f0h,0ffh,07dh,07dh,07dh,039h	; b27c  ....}}}9
	defb 080h,080h,000h,080h,080h,080h,080h,0c0h	; b284  ........
	defb 03fh,03fh,07fh,07fh,0ffh,0ffh,0ffh,0ffh	; b28c  ??......
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b294  ........
	defb 0c0h,0c0h,0c0h,0c0h,0e0h,0e0h,0e0h,0e0h	; b29c  ........
	defb 0ffh,07fh,01eh,01eh,03fh,03fh,01fh,003h	; b2a4  ....??..
	defb 0ffh,0ffh,0ffh,03eh,03eh,0ffh,0ffh,0ffh	; b2ac  ...>>...
	defb 0e0h,0c0h,0c0h,000h,000h,000h,0c0h,0c0h	; b2b4  ........

; ----------------------------------------------------------------------
; DATOS colores_men: Con repeticiones
;   0xb2bc..0xb310  (84 bytes)
DATA_colores_men:
	defb 002h,04eh,0feh,081h,0feh,001h,0feh,04eh,081h,07eh,083h,074h,084h,07eh,001h,0feh	; b2bc  .N.....N.~.t.~..
	defb 04eh,081h,01eh,001h,01eh,041h,081h,04eh,081h,074h,082h,0f4h,001h,0f4h,0feh,081h	; b2cc  N....A.N.t......
	defb 07eh,088h,0feh,001h,0feh,0f6h,082h,0f6h,081h,0feh,083h,06eh,081h,09eh,001h,09eh	; b2dc  ~..........n....
	defb 01eh,082h,01eh,001h,06eh,096h,001h,096h,04eh,082h,041h,081h,06eh,083h,04eh,088h	; b2ec  ....n...N.A.n.N.
	defb 01eh,001h,04eh,01eh,084h,01eh,083h,0beh,081h,01eh,001h,01eh,0beh,082h,0beh,082h	; b2fc  ..N.............
	defb 01eh,082h,0beh,000h	; b30c

; ----------------------------------------------------------------------
; DATOS colores_men_der: Con repeticiones: el resto, a la derecha
;   0xb310..0xb338  (40 bytes)
DATA_colores_men_der:
	defb 081h,09eh,001h,09eh,0feh,082h,0feh,001h,06eh,096h,001h,096h,01eh,082h,01fh,081h	; b310  ........n.......
	defb 06eh,083h,01eh,088h,0feh,001h,01eh,0feh,084h,0feh,083h,0beh,081h,0feh,001h,0feh	; b320  n...............
	defb 0beh,082h,0beh,082h,0feh,082h,0beh,000h	; b330  ........

; ----------------------------------------------------------------------
; DATOS dibujos_men_silueta: 17 caracteres
;   0xb338..0xb3c0  (136 bytes)
DATA_dibujos_men_silueta:
	defb 000h,000h,007h,018h,020h,020h,020h,03fh	; b338  ....   ?
	defb 01fh,020h,0e0h,0a0h,0a0h,0b0h,090h,0b0h	; b340  . ......
	defb 080h,040h,040h,040h,0c0h,080h,080h,0c0h	; b348  .@@@....
	defb 020h,03fh,020h,020h,011h,0feh,060h,01fh	; b350   ?  ..`.
	defb 0a0h,0bfh,0a0h,0a0h,0a0h,040h,040h,080h	; b358  .....@@.
	defb 040h,0c0h,080h,040h,040h,040h,080h,080h	; b360  @..@@@..
	defb 010h,020h,020h,020h,020h,020h,020h,03fh	; b368  .      ?
	defb 000h,001h,001h,002h,004h,018h,020h,0c0h	; b370  ...... .
	defb 080h,000h,000h,080h,080h,080h,080h,080h	; b378  ........
	defb 010h,010h,01fh,010h,020h,020h,020h,020h	; b380  ....    
	defb 000h,000h,0ffh,083h,042h,042h,042h,03ch	; b388  ....BBB<
	defb 080h,080h,000h,080h,080h,080h,080h,0c0h	; b390  ........
	defb 020h,020h,040h,040h,080h,080h,080h,080h	; b398    @@....
	defb 040h,040h,040h,040h,020h,020h,020h,020h	; b3a0  @@@@    
	defb 080h,07fh,012h,012h,022h,021h,01ch,003h	; b3a8  ...."!..
	defb 000h,000h,0ffh,022h,022h,041h,0c0h,07fh	; b3b0  ...""A..
	defb 020h,040h,0c0h,000h,000h,000h,0c0h,0c0h	; b3b8   @......

; ----------------------------------------------------------------------
; DATOS figura_der_recibe_kote: Seis filas de 4
;   0xb3c0..0xb3d8  (24 bytes)
DATA_figura_der_recibe_kote:
	defb 0eah,001h,000h,0eah	; b3c0
	defb 0eah,003h,002h,0eah	; b3c4
	defb 00ch,00bh,00ah,0eah	; b3c8
	defb 01ah,019h,018h,0eah	; b3cc
	defb 028h,027h,027h,026h	; b3d0
	defb 037h,036h,035h,0eah	; b3d4

; ----------------------------------------------------------------------
; DATOS figura_der_recibe_do: Seis filas de 4
;   0xb3d8..0xb3f0  (24 bytes)
DATA_figura_der_recibe_do:
	defb 0eah,001h,000h,0eah	; b3d8
	defb 0eah,004h,002h,0eah	; b3dc
	defb 00fh,00eh,00ah,00dh	; b3e0
	defb 0eah,01dh,01ch,01bh	; b3e4
	defb 02ch,02bh,02ah,029h	; b3e8
	defb 03ah,039h,038h,0eah	; b3ec

; ----------------------------------------------------------------------
; DATOS figura_der_recibe_tsuki: Seis filas de 4
;   0xb3f0..0xb408  (24 bytes)
DATA_figura_der_recibe_tsuki:
	defb 0eah,0eah,0eah,0eah	; b3f0
	defb 0eah,0eah,0eah,0eah	; b3f4
	defb 0eah,0eah,006h,005h	; b3f8
	defb 013h,012h,011h,010h	; b3fc
	defb 021h,020h,01fh,01eh	; b400
	defb 030h,02fh,02eh,02dh	; b404

; ----------------------------------------------------------------------
; DATOS figura_der_recibe_men: Seis filas de 4
;   0xb408..0xb420  (24 bytes)
DATA_figura_der_recibe_men:
	defb 0eah,0eah,0eah,0eah	; b408
	defb 0eah,0eah,0eah,0eah	; b40c
	defb 009h,008h,007h,0eah	; b410
	defb 017h,016h,015h,014h	; b414
	defb 025h,024h,023h,022h	; b418
	defb 034h,033h,032h,031h	; b41c

; ----------------------------------------------------------------------
; DATOS figura_izq_recibe_kote: Seis filas de 4
;   0xb420..0xb438  (24 bytes)
DATA_figura_izq_recibe_kote:
	defb 0eah,061h,062h,0eah	; b420
	defb 0eah,063h,064h,0eah	; b424
	defb 0eah,06bh,06ch,06dh	; b428
	defb 0eah,079h,07ah,07bh	; b42c
	defb 087h,088h,088h,089h	; b430
	defb 0eah,096h,097h,098h	; b434

; ----------------------------------------------------------------------
; DATOS figura_izq_recibe_do: Seis filas de 4
;   0xb438..0xb450  (24 bytes)
DATA_figura_izq_recibe_do:
	defb 0eah,061h,062h,0eah	; b438
	defb 0eah,063h,065h,0eah	; b43c
	defb 06eh,06bh,06fh,070h	; b440
	defb 07ch,07dh,07eh,0eah	; b444
	defb 08ah,08bh,08ch,08dh	; b448
	defb 0eah,099h,09ah,09bh	; b44c

; ----------------------------------------------------------------------
; DATOS figura_izq_recibe_tsuki: Seis filas de 4
;   0xb450..0xb468  (24 bytes)
DATA_figura_izq_recibe_tsuki:
	defb 0eah,0eah,0eah,0eah	; b450
	defb 0eah,0eah,0eah,0eah	; b454
	defb 066h,067h,0eah,0eah	; b458
	defb 071h,072h,073h,074h	; b45c
	defb 07fh,080h,081h,082h	; b460
	defb 08eh,08fh,090h,091h	; b464

; ----------------------------------------------------------------------
; DATOS figura_izq_recibe_men: Seis filas de 4
;   0xb468..0xb480  (24 bytes)
DATA_figura_izq_recibe_men:
	defb 0eah,0eah,0eah,0eah	; b468
	defb 0eah,0eah,0eah,0eah	; b46c
	defb 0eah,068h,069h,06ah	; b470
	defb 075h,076h,077h,078h	; b474
	defb 083h,084h,085h,086h	; b478
	defb 092h,093h,094h,095h	; b47c

; ----------------------------------------------------------------------
; DATOS dibujos_recibe: 59 caracteres: el que recibe un golpe
;   0xb480..0xb658  (472 bytes)
DATA_dibujos_recibe:
	defb 000h,000h,007h,01fh,03fh,03fh,03fh,03fh	; b480  ....????
	defb 000h,000h,0e0h,0f8h,0fch,0fch,0fch,0fch	; b488  ........
	defb 03fh,03fh,03fh,03fh,03fh,0e1h,07fh,01fh	; b490  ?????...
	defb 0fch,0fch,0fch,0fch,0fch,0f8h,0fch,0e0h	; b498  ........
	defb 0fch,0fch,0fch,0fch,0fch,0f8h,0feh,0f0h	; b4a0  ........
	defb 007h,01fh,03fh,03fh,03fh,03fh,03fh,03fh	; b4a8  ..??????
	defb 0e0h,0f8h,0fch,0fch,0fch,0fch,0fch,0fch	; b4b0  ........
	defb 000h,000h,01fh,07fh,0ffh,0ffh,0ffh,0ffh	; b4b8  ........
	defb 000h,000h,0f8h,0feh,0ffh,0ffh,0ffh,0ffh	; b4c0  ........
	defb 000h,000h,000h,000h,0e0h,000h,0e0h,000h	; b4c8  ........
	defb 07fh,07fh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b4d0  ........
	defb 0f8h,0f8h,0fch,0fch,0ffh,0ffh,0ffh,0ffh	; b4d8  ........
	defb 000h,000h,000h,000h,07eh,0ffh,0ffh,0ffh	; b4e0  ....~...
	defb 000h,000h,000h,000h,001h,001h,003h,003h	; b4e8  ........
	defb 0f8h,0feh,0ffh,0ffh,0ffh,0ffh,07fh,08fh	; b4f0  ........
	defb 07eh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07eh	; b4f8  ~......~
	defb 03fh,03fh,03fh,0e1h,03fh,01fh,03fh,03fh	; b500  ???.?.??
	defb 0fch,0fch,0fch,0f8h,0feh,0e3h,0ffh,0ffh	; b508  ........
	defb 000h,000h,000h,000h,000h,0feh,0ffh,0ffh	; b510  ........
	defb 000h,000h,000h,000h,000h,000h,060h,060h	; b518  ......``
	defb 000h,000h,003h,001h,000h,000h,000h,000h	; b520  ........
	defb 0ffh,0ffh,081h,0ffh,001h,01fh,0ffh,0ffh	; b528  ........
	defb 0ffh,0ffh,0ffh,0ffh,0f0h,0ffh,0ffh,0ffh	; b530  ........
	defb 0e0h,000h,0e0h,000h,0e0h,07eh,0ffh,0ffh	; b538  .....~..
	defb 0f0h,0f8h,0ffh,00fh,0ffh,0ffh,0ffh,0ffh	; b540  ........
	defb 07fh,01fh,007h,0ffh,0f3h,07bh,039h,03dh	; b548  .....{9=
	defb 0ffh,0ffh,0ffh,0feh,080h,080h,080h,0c0h	; b550  ........
	defb 003h,003h,003h,003h,007h,007h,007h,007h	; b558  ........
	defb 0ffh,0ffh,0feh,0fch,007h,07dh,03eh,01eh	; b560  .....}>.
	defb 0f8h,0f8h,0f8h,0f0h,0e0h,0f0h,0f8h,0f8h	; b568  ........
	defb 03fh,03fh,03fh,03fh,03fh,01fh,01fh,01fh	; b570  ?????...
	defb 0ffh,0ffh,0ffh,07fh,08fh,0f0h,0ffh,0f0h	; b578  ........
	defb 0ffh,080h,080h,080h,0e0h,0c0h,080h,080h	; b580  ........
	defb 060h,0f0h,0f0h,0f0h,080h,0c0h,0c6h,0e6h	; b588  `.......
	defb 001h,001h,001h,001h,001h,001h,001h,001h	; b590  ........
	defb 0ffh,0ffh,00fh,0f8h,0fch,0feh,001h,0ffh	; b598  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0c3h,0fbh,078h	; b5a0  .......x
	defb 0ffh,0ffh,07eh,0e0h,0e0h,0c0h,0f8h,0c0h	; b5a8  ..~.....
	defb 001h,001h,003h,003h,007h,007h,007h,007h	; b5b0  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; b5b8  ........
	defb 080h,080h,0c0h,0c0h,0c0h,0c0h,080h,080h	; b5c0  ........
	defb 003h,003h,003h,001h,001h,000h,000h,000h	; b5c8  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,07fh	; b5d0  ........
	defb 0fch,0feh,0feh,0ffh,0ffh,0ffh,001h,00fh	; b5d8  ........
	defb 000h,000h,000h,000h,0c0h,080h,000h,000h	; b5e0  ........
	defb 01fh,01fh,00fh,00fh,00fh,00fh,007h,000h	; b5e8  ........
	defb 0f0h,007h,001h,0ffh,0ffh,0ffh,0ffh,0ffh	; b5f0  ........
	defb 0f0h,0e0h,080h,0feh,0feh,0fch,0f0h,000h	; b5f8  ........
	defb 0feh,0feh,0fch,07ch,038h,038h,000h,000h	; b600  ...|88..
	defb 00bh,00fh,007h,003h,000h,000h,000h,000h	; b608  ........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,03eh,07fh,07fh	; b610  .....>..
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,07fh,0fch,07fh	; b618  ........
	defb 0e4h,0fch,0fch,0f8h,0c0h,000h,000h,000h	; b620  ........
	defb 0ffh,03ch,03ch,07ch,0fch,0feh,0ffh,00fh	; b628  .<<|....
	defb 07fh,03eh,03eh,07eh,0fch,0feh,0ffh,0ffh	; b630  .>>~....
	defb 000h,000h,000h,000h,000h,000h,0c0h,0c0h	; b638  ........
	defb 007h,007h,003h,003h,003h,001h,001h,001h	; b640  ........
	defb 08fh,0c7h,0dfh,0fbh,0f3h,0e3h,080h,080h	; b648  ........
	defb 0b0h,0f0h,0e0h,0c0h,080h,000h,000h,000h	; b650  ........

; ----------------------------------------------------------------------
; DATOS colores_recibe: Con repeticiones
;   0xb658..0xb772  (282 bytes)
DATA_colores_recibe:
	defb 002h,04eh,0feh,081h,0feh,002h,0feh,04eh,003h,04eh,041h,001h,0feh,04eh,081h,01eh	; b658  .N.....N.NA..N..
	defb 001h,01eh,041h,081h,04eh,003h,04eh,041h,001h,04eh,0f4h,003h,04eh,041h,001h,04eh	; b668  ..A.N.NA.N..NA.N
	defb 0f4h,001h,04eh,0feh,081h,0feh,001h,04eh,0feh,001h,04eh,01eh,004h,04eh,041h,002h	; b678  ..N....N..N..NA.
	defb 04eh,0feh,002h,0feh,04eh,084h,04eh,084h,01eh,084h,0feh,081h,0fah,081h,0f6h,082h	; b688  N...N.N.........
	defb 0feh,084h,07eh,087h,0feh,081h,0f1h,084h,07eh,081h,01eh,001h,01eh,041h,081h,04eh	; b698  ..~.....~....A.N
	defb 081h,0feh,002h,04eh,041h,001h,04eh,0f4h,081h,0feh,084h,07eh,084h,0beh,084h,04eh	; b6a8  ...NA.N....~...N
	defb 081h,01eh,001h,041h,04eh,081h,0f4h,081h,0feh,082h,04eh,001h,0f4h,0feh,081h,0feh	; b6b8  ...AN.....N.....
	defb 082h,01eh,001h,01eh,07eh,081h,07eh,081h,096h,001h,09eh,091h,082h,01eh,081h,0f6h	; b6c8  ....~.~.........
	defb 001h,0f6h,06eh,082h,041h,082h,07eh,082h,04eh,081h,09eh,001h,09eh,01eh,082h,01eh	; b6d8  ..n.A.~.N.......
	defb 081h,09eh,081h,096h,001h,064h,041h,081h,041h,082h,06eh,001h,06eh,04eh,081h,04eh	; b6e8  .....dA.A.n.nN.N
	defb 083h,0feh,001h,0feh,09eh,081h,0feh,001h,0feh,0f1h,001h,0f1h,0f6h,001h,06eh,096h	; b6f8  ..............n.
	defb 001h,07eh,0f7h,081h,0f7h,082h,041h,082h,0beh,081h,01eh,081h,0beh,081h,0feh,082h	; b708  .~....A.........
	defb 09eh,081h,01eh,081h,0feh,001h,0f9h,096h,081h,096h,001h,041h,01eh,081h,0feh,001h	; b718  ...........A....
	defb 0feh,06eh,001h,06eh,064h,081h,041h,081h,07eh,001h,07eh,06eh,001h,06eh,064h,001h	; b728  .n.nd.A.~.~n.nd.
	defb 04eh,01eh,097h,01eh,081h,0b1h,084h,01eh,081h,09eh,083h,01eh,001h,094h,041h,001h	; b738  N.............A.
	defb 041h,01eh,082h,01eh,081h,041h,001h,041h,01eh,082h,01eh,084h,0beh,086h,01eh,001h	; b748  A....A.A........
	defb 01eh,0beh,081h,0beh,082h,01eh,001h,01eh,0beh,081h,0beh,084h,01eh,001h,01eh,0beh	; b758  ................
	defb 083h,0beh,001h,01eh,0beh,083h,0beh,090h,0beh,000h	; b768  ..........

; ----------------------------------------------------------------------
; DATOS colores_recibe_der: Con repeticiones: el resto, a la derecha
;   0xb772..0xb815  (163 bytes)
DATA_colores_recibe_der:
	defb 081h,096h,001h,09eh,09fh,082h,0feh,081h,0f6h,001h,0f6h,06eh,082h,01fh,082h,07eh	; b772  ...........n...~
	defb 082h,01eh,081h,09eh,001h,09eh,0feh,082h,0feh,081h,09eh,081h,096h,001h,061h,01fh	; b782  ..............a.
	defb 081h,01fh,082h,06eh,001h,06eh,01eh,081h,01eh,083h,0feh,001h,0feh,09eh,081h,0feh	; b792  ...n.n..........
	defb 001h,0feh,0f1h,001h,0f1h,0f6h,001h,06eh,096h,001h,07eh,0f7h,081h,0f7h,082h,01fh	; b7a2  .......n..~.....
	defb 082h,0beh,081h,0feh,081h,0beh,081h,0feh,082h,09eh,081h,0feh,081h,0feh,001h,0f9h	; b7b2  ................
	defb 096h,081h,096h,001h,01fh,0feh,081h,0feh,001h,0feh,06eh,001h,06eh,061h,081h,01fh	; b7c2  ..........n.na..
	defb 081h,07eh,001h,07eh,06eh,001h,06eh,061h,001h,01eh,0feh,097h,0feh,081h,0bfh,084h	; b7d2  .~.~n.na........
	defb 0feh,081h,09eh,083h,0feh,001h,091h,01fh,001h,01fh,0feh,082h,0feh,081h,01fh,001h	; b7e2  ................
	defb 01fh,0feh,082h,0feh,084h,0beh,086h,0feh,001h,0feh,0beh,081h,0beh,082h,0feh,001h	; b7f2  ................
	defb 0feh,0beh,081h,0beh,084h,0feh,001h,0feh,0beh,083h,0beh,001h,0feh,0beh,083h,0beh	; b802  ................
	defb 090h,0beh,000h	; b812

; ----------------------------------------------------------------------
; DATOS sprites_banderas: El palo y el pano
;   0xb815..0xb855  (64 bytes)
DATA_sprites_banderas:
	defb 000h,000h,000h,000h,000h,000h,000h,001h,003h,003h,000h,000h,000h,000h,000h,000h	; b815  ................
	defb 003h,007h,00eh,01ch,038h,070h,0e0h,0c0h,080h,000h,000h,000h,000h,000h,000h,000h	; b825  ....8p..........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,001h,001h,001h	; b835  ................
	defb 000h,000h,000h,008h,018h,038h,078h,0f8h,0f8h,0f8h,0f8h,0f8h,0f0h,0e0h,080h,000h	; b845  .....8x.........

; ----------------------------------------------------------------------
; DATOS sprites_varios: El liston y la estrella
;   0xb855..0xb8b5  (96 bytes)
DATA_sprites_varios:
	defb 080h,080h,080h,080h,080h,080h,080h,080h,080h,080h,080h,080h,080h,080h,080h,080h	; b855  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b865  ................
	defb 000h,000h,005h,002h,0a5h,041h,0a0h,010h,008h,004h,002h,001h,000h,000h,000h,000h	; b875  .....A..........
	defb 014h,008h,014h,008h,008h,008h,088h,089h,049h,042h,000h,000h,000h,000h,000h,000h	; b885  ........IB......
	defb 014h,008h,014h,008h,008h,008h,088h,089h,049h,042h,000h,000h,000h,000h,000h,000h	; b895  ........IB......
	defb 000h,000h,050h,020h,050h,085h,082h,005h,008h,010h,020h,040h,000h,000h,000h,000h	; b8a5  ..P P..... @....

; ----------------------------------------------------------------------
; DATOS sprites_espada: 22 trozos de espada
;   0xb8b5..0xbb75  (704 bytes)
DATA_sprites_espada:
	defb 000h,000h,000h,078h,0f8h,078h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8b5  ...x.x..........
	defb 000h,000h,000h,00fh,00fh,01fh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8c5  ................
	defb 000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8d5  ................
	defb 000h,000h,000h,0fch,0feh,0fch,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8e5  ................
	defb 000h,000h,000h,078h,0f8h,078h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b8f5  ...x.x..........
	defb 000h,000h,007h,007h,007h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b905  ................
	defb 000h,007h,0ffh,0ffh,0f8h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b915  ................
	defb 006h,0ffh,0feh,0f8h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b925  ................
	defb 000h,000h,000h,03fh,07fh,03fh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b935  ...?.?..........
	defb 000h,000h,000h,0fch,0fch,0f8h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b945  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b955  ................
	defb 000h,000h,000h,006h,007h,006h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b965  ................
	defb 003h,007h,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b975  ................
	defb 000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b985  ................
	defb 000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b995  ................
	defb 000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b9a5  ................
	defb 000h,000h,0c0h,0f0h,0fch,03ch,00ch,000h,000h,000h,000h,000h,000h,000h,000h,000h	; b9b5  .....<..........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,002h,003h,007h,001h,000h,000h,000h,000h	; b9c5  ................
	defb 000h,080h,0e0h,0f8h,07eh,01fh,007h,001h,000h,000h,000h,000h,000h,000h,000h,000h	; b9d5  ....~...........
	defb 000h,000h,000h,000h,000h,080h,0e0h,0f8h,07eh,01fh,007h,000h,000h,000h,000h,000h	; b9e5  ........~.......
	defb 000h,000h,000h,000h,000h,000h,000h,000h,078h,0f8h,078h,000h,000h,000h,000h,000h	; b9f5  ........x.x.....
	defb 000h,000h,000h,000h,000h,000h,000h,000h,007h,007h,007h,000h,000h,000h,000h,000h	; ba05  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h	; ba15  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0feh,0ffh,0feh,000h,000h,000h,000h,000h	; ba25  ................
	defb 000h,000h,000h,000h,000h,000h,001h,00fh,01fh,01eh,030h,000h,000h,000h,000h,000h	; ba35  ..........0.....
	defb 000h,000h,000h,000h,000h,000h,0c0h,0c0h,0c0h,000h,000h,000h,000h,000h,000h,000h	; ba45  ................
	defb 000h,000h,000h,000h,000h,000h,07fh,0ffh,0efh,000h,000h,000h,000h,000h,000h,000h	; ba55  ................
	defb 000h,000h,000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h	; ba65  ................
	defb 000h,000h,000h,000h,000h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba75  ................
	defb 000h,000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba85  ................
	defb 000h,000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h	; ba95  ................
	defb 000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; baa5  ................
	defb 000h,000h,000h,03fh,07fh,03fh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bab5  ...?.?..........
	defb 000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bac5  ................
	defb 000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bad5  ................
	defb 000h,000h,000h,0f0h,0f0h,0f0h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bae5  ................
	defb 000h,000h,078h,0fch,07ch,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; baf5  ..x.|...........
	defb 000h,000h,000h,003h,003h,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb05  ................
	defb 000h,000h,000h,0fch,0ffh,0ffh,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb15  ................
	defb 000h,000h,000h,000h,0fch,0feh,0fch,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb25  ................
	defb 000h,000h,000h,07ch,0fch,07ch,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb35  ...|.|..........
	defb 000h,000h,000h,003h,003h,003h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb45  ................
	defb 000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb55  ................
	defb 000h,000h,000h,0feh,0ffh,0feh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb65  ................

; ----------------------------------------------------------------------
; DATOS sprites_espada_por_pasos: Las que se suben a los sprites 98 a A4 segun
;   la postura
;   0xbb75..0xbd4b  (470 bytes)
DATA_sprites_espada_por_pasos:
	defb 00eh,00fh,007h,003h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bb75  ................
	defb 000h,000h,080h,0e0h,0f0h,0f8h,07ch,01fh,00fh,007h,003h,000h,000h,000h,000h,000h	; bb85  ......|.........
	defb 080h,0c0h,0e0h,0f0h,078h,03ch,01eh,00fh,006h,000h,000h,000h,000h,000h,000h,000h	; bb95  ....x<..........
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bba5  ................
	defb 000h,000h,000h,000h,008h,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch	; bbb5  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bbc5  ................
	defb 01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch	; bbd5  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,03fh,07fh,03fh,000h,000h,000h,000h,000h	; bbe5  ........?.?.....
	defb 000h,000h,000h,000h,000h,000h,000h,003h,0ffh,0ffh,0fch,000h,000h,000h,000h,000h	; bbf5  ................
	defb 000h,000h,000h,000h,000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h	; bc05  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,080h,000h,000h,000h,000h,000h,000h	; bc15  ................
	defb 008h,01ch,01ch,00eh,00eh,00eh,00eh,007h,007h,007h,007h,000h,000h,000h,000h,000h	; bc25  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,003h,003h,003h,003h,001h	; bc35  ................
	defb 001h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h,080h,080h,080h,080h,0c0h	; bc45  ................
	defb 0c0h,0c0h,0c0h,0e0h,0e0h,0e0h,0e0h,070h,070h,070h,070h,000h,000h,000h,000h,000h	; bc55  .......pppp.....
	defb 000h,000h,01fh,03fh,01fh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc65  ...?............
	defb 000h,000h,0feh,0ffh,0ffh,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc75  ................
	defb 000h,000h,0feh,0ffh,0ffh,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bc85  ................
	defb 000h,000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,001h,000h,000h,000h,000h	; bc95  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0fch,0ffh,0ffh,003h,000h,000h	; bca5  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0f0h,0ffh,0ffh,00fh,000h	; bcb5  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0ffh,0ffh,01fh	; bcc5  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bcd5  ................
	defb 000h,000h,000h,000h,010h,038h,038h,038h,038h,038h,038h,038h,038h,038h,038h,038h	; bce5  .....88888888888
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bcf5  ................
	defb 038h,038h,038h,038h,038h,038h,038h,038h,038h,038h,018h,000h,000h,000h,000h,000h	; bd05  8888888888......
	defb 000h,000h,000h,000h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd15  ................
	defb 000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd25  ................
	defb 000h,000h,0ffh,0ffh,0ffh,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; bd35  ................
	defb 000h,000h,080h,0ffh,0ffh,03fh	; bd45

; ----------------------------------------------------------------------
; DATOS cartel_x2: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbd4b..0xbd66  (27 bytes)
DATA_cartel_x2:
	defb 000h,000h,000h,000h,000h,000h,044h,028h,010h,028h,044h,000h,000h,000h,000h,000h	; bd4b  ......D(.(D.....
	defb 000h,000h,000h,000h,000h,070h,050h,010h,020h,040h,070h	; bd5b  .....pP. @p

; ----------------------------------------------------------------------
; DATOS cartel_x3: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbd66..0xbd81  (27 bytes)
DATA_cartel_x3:
	defb 000h,000h,000h,000h,000h,000h,044h,028h,010h,028h,044h,000h,000h,000h,000h,000h	; bd66  ......D(.(D.....
	defb 000h,000h,000h,000h,000h,070h,050h,030h,010h,050h,070h	; bd76  .....pP0.Pp

; ----------------------------------------------------------------------
; DATOS cartel_x5: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbd81..0xbd9c  (27 bytes)
DATA_cartel_x5:
	defb 000h,000h,000h,000h,000h,000h,044h,028h,010h,028h,044h,000h,000h,000h,000h,000h	; bd81  ......D(.(D.....
	defb 000h,000h,000h,000h,000h,070h,040h,070h,010h,050h,070h	; bd91  .....p@p.Pp

; ----------------------------------------------------------------------
; DATOS cartel_x10: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbd9c..0xbdb7  (27 bytes)
DATA_cartel_x10:
	defb 000h,000h,000h,000h,000h,000h,044h,028h,010h,028h,044h,000h,000h,000h,000h,000h	; bd9c  ......D(.(D.....
	defb 000h,000h,000h,000h,000h,0b8h,0a8h,0a8h,0a8h,0a8h,0b8h	; bdac  ...........

; ----------------------------------------------------------------------
; DATOS cartel_100: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbdb7..0xbdd2  (27 bytes)
DATA_cartel_100:
	defb 000h,000h,000h,000h,000h,00bh,00ah,00ah,00ah,00ah,00bh,000h,000h,000h,000h,000h	; bdb7  ................
	defb 000h,000h,000h,000h,000h,0b8h,0a8h,0a8h,0a8h,0a8h,0b8h	; bdc7  ...........

; ----------------------------------------------------------------------
; DATOS cartel_200: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbdd2..0xbded  (27 bytes)
DATA_cartel_200:
	defb 000h,000h,000h,000h,000h,03bh,02ah,00ah,012h,022h,03bh,000h,000h,000h,000h,000h	; bdd2  .....;*..";.....
	defb 000h,000h,000h,000h,000h,0b8h,0a8h,0a8h,0a8h,0a8h,0b8h	; bde2  ...........

; ----------------------------------------------------------------------
; DATOS cartel_300: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbded..0xbe08  (27 bytes)
DATA_cartel_300:
	defb 000h,000h,000h,000h,000h,03bh,02ah,01ah,00ah,02ah,03bh,000h,000h,000h,000h,000h	; bded  .....;*..*;.....
	defb 000h,000h,000h,000h,000h,0b8h,0a8h,0a8h,0a8h,0a8h,0b8h	; bdfd  ...........

; ----------------------------------------------------------------------
; DATOS cartel_500: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbe08..0xbe23  (27 bytes)
DATA_cartel_500:
	defb 000h,000h,000h,000h,000h,03bh,022h,03ah,00ah,02ah,03bh,000h,000h,000h,000h,000h	; be08  .....;":.*;.....
	defb 000h,000h,000h,000h,000h,0b8h,0a8h,0a8h,0a8h,0a8h,0b8h	; be18  ...........

; ----------------------------------------------------------------------
; DATOS cartel_1000: Un sprite; se copian 32 bytes y los cinco ultimos son del
;   siguiente
;   0xbe23..0xbe43  (32 bytes)
DATA_cartel_1000:
	defb 000h,000h,000h,000h,000h,05dh,055h,055h,055h,055h,05dh,000h,000h,000h,000h,000h	; be23  .....]UUUU].....
	defb 000h,000h,000h,000h,000h,0dch,054h,054h,054h,054h,0dch,000h,000h,000h,000h,000h	; be33  ......TTTT......

; ----------------------------------------------------------------------
; DATOS sprite_espada_final: La espada de quien se quita el casco
;   0xbe43..0xbe63  (32 bytes)
DATA_sprite_espada_final:
	defb 0c0h,0e0h,060h,020h,000h,000h,001h,003h,001h,000h,000h,000h,000h,000h,000h,000h	; be43  ..` ............
	defb 000h,000h,000h,000h,000h,000h,000h,080h,0c0h,0e0h,070h,038h,01ch,00eh,007h,003h	; be53  ..........p8....

; ----------------------------------------------------------------------
; DATOS sprites_perro_1: La silueta y los rasgos
;   0xbe63..0xbea3  (64 bytes)
DATA_sprites_perro_1:
	defb 007h,00fh,00fh,01eh,00eh,061h,0c7h,0c7h,0c7h,067h,03fh,07bh,07dh,0ffh,0b6h,0dbh	; be63  .....a...g?{}...
	defb 01ch,01eh,0feh,0efh,0eeh,0f0h,0fch,0fch,0fch,0fch,0fch,0f8h,0f0h,080h,0c0h,060h	; be73  ...............`
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; be83  ................
	defb 000h,000h,000h,000h,000h,000h,030h,078h,058h,030h,000h,040h,000h,000h,000h,000h	; be93  ......0xX0.@....

; ----------------------------------------------------------------------
; DATOS sprites_perro_2: La silueta y los rasgos
;   0xbea3..0xbee3  (64 bytes)
DATA_sprites_perro_2:
	defb 007h,00fh,00fh,01eh,00eh,001h,027h,077h,067h,067h,03fh,07bh,07dh,07fh,02dh,037h	; bea3  ......'wgg?{}.-7
	defb 01ch,01eh,0feh,0efh,0eeh,0f0h,0fch,0fch,0fch,0fch,0fch,0f8h,0f0h,0c0h,0c0h,040h	; beb3  ...............@
	defb 000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; bec3  ................
	defb 000h,000h,000h,000h,000h,000h,030h,078h,058h,030h,000h,040h,000h,000h,000h,000h	; bed3  ......0xX0.@....

; ----------------------------------------------------------------------
; DATOS sprites_gato_1: La silueta y los rasgos
;   0xbee3..0xbf23  (64 bytes)
DATA_sprites_gato_1:
	defb 004h,00eh,00eh,01fh,01fh,03fh,03fh,03fh,03fh,0bfh,09fh,0c1h,07fh,01fh,034h,028h	; bee3  .....????.....4(
	defb 010h,038h,038h,07ch,0fch,0feh,0feh,0feh,0feh,0feh,0fch,0c0h,0c0h,0c0h,0a0h,0a0h	; bef3  .88|............
	defb 000h,000h,004h,00ch,001h,030h,000h,033h,003h,000h,001h,000h,00ah,000h,000h,000h	; bf03  .....0.3........
	defb 000h,000h,010h,018h,0c0h,086h,000h,066h,060h,080h,040h,000h,000h,000h,000h,000h	; bf13  .......f`.@.....

; ----------------------------------------------------------------------
; DATOS sprites_gato_2: La silueta y los rasgos
;   0xbf23..0xbf63  (64 bytes)
DATA_sprites_gato_2:
	defb 004h,00eh,00eh,01fh,01fh,03fh,03fh,03fh,03fh,0bfh,0dfh,061h,03fh,01fh,01eh,00bh	; bf23  .....????..a?...
	defb 010h,038h,038h,07ch,0fch,0feh,0feh,0feh,0feh,0feh,0fch,0c0h,0c0h,0c0h,080h,000h	; bf33  .88|............
	defb 000h,000h,004h,00ch,001h,030h,000h,033h,003h,000h,001h,000h,00ah,000h,000h,000h	; bf43  .....0.3........
	defb 000h,000h,010h,018h,0c0h,086h,000h,066h,060h,080h,040h,000h,000h,000h,000h,000h	; bf53  .......f`.@.....

; ----------------------------------------------------------------------
; DATOS sprites_raton_1: La silueta y los rasgos
;   0xbf63..0xbfa3  (64 bytes)
DATA_sprites_raton_1:
	defb 060h,090h,097h,09fh,0afh,08fh,08fh,08fh,087h,0ddh,07fh,07fh,07eh,0feh,0a5h,042h	; bf63  `...........~..B
	defb 000h,000h,00eh,09fh,09fh,09fh,09fh,09fh,0feh,0f8h,0f8h,0f0h,0f0h,060h,000h,000h	; bf73  .............`..
	defb 060h,090h,090h,092h,0a7h,087h,087h,082h,080h,0c0h,040h,000h,000h,0c2h,0a5h,042h	; bf83  `.........@....B
	defb 000h,000h,000h,004h,00eh,00eh,00eh,004h,000h,000h,090h,090h,000h,060h,000h,000h	; bf93  .............`..

; ----------------------------------------------------------------------
; DATOS sprites_raton_2: La silueta y los rasgos
;   0xbfa3..0xbfe3  (64 bytes)
DATA_sprites_raton_2:
	defb 000h,000h,007h,06fh,09fh,09fh,0dfh,0afh,087h,08dh,05fh,03fh,03fh,01fh,00eh,00ah	; bfa3  ...o......_??...
	defb 000h,000h,00eh,09fh,09fh,09fh,09fh,09fh,0feh,0f8h,0f8h,0f0h,0f0h,060h,000h,000h	; bfb3  .............`..
	defb 000h,000h,000h,062h,097h,097h,0d7h,0a2h,080h,080h,040h,000h,000h,000h,00ah,00ah	; bfc3  ...b......@.....
	defb 000h,000h,000h,004h,00eh,00eh,00eh,004h,000h,000h,090h,090h,000h,060h,000h,000h	; bfd3  .............`..

; ----------------------------------------------------------------------
; DATOS relleno: 29 bytes a FF
;   0xbfe3..0xc000  (29 bytes)
DATA_relleno:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bfe3  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; bff3  .............
