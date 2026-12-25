#!/usr/bin/env python3
"""Las pantallas de Champion Kendo dibujadas desde la ROM: cada metodo hace lo que la rutina de esa direccion y pinta en una VRAM propia.

El cartucho no se ejecuta aqui. Los metodos que dependen de la partida reciben `r`, que da el byte de RAM de una direccion (la de la maquina
cuando se coteja, tools/espejo.py, o la que ponga quien llama, `ram({...})`), y los que en el juego reciben algo en un registro, `z`.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402

B, b, W = F.B, F.b, F.W
NOMBRES, SPRITES = 0x3800, 0x3B00
D, I = 0xE100, 0xE140                                                  # la ficha del luchador de la derecha y la del de la izquierda
MODO, OSCURO = 0xE000, 0xE052                                          # 0xE052: 4, el combate a oscuras


def ram(valores):
    """Una RAM de mentira: lo que no se diga vale cero."""
    return lambda a: valores.get(a, 0)


class Pintor:
    def __init__(self):
        self.v = bytearray(0x4000)
        self.r = bytearray(8)
        for i in range(8):                                             # 0x4066: parejas valor, registro
            self.r[b(0x4067 + 2 * i) & 7] = b(0x4066 + 2 * i)
        self.r[1] |= 0x40

    # ------------------------------------------------------------ lo basico
    def pon(self, d, datos):
        """0x55A0"""
        for i, x in enumerate(datos):
            self.v[d + i & 0x3FFF] = x

    def llena(self, d, n, x):
        """0x5767"""
        self.pon(d, bytes([x]) * n)

    def bloque(self, dst, d, filas, cols):
        """0x5756"""
        for i in range(filas):
            self.pon(dst + 32 * i, B(d + cols * i, cols))

    def rep(self, dst, d):
        """0x55B8"""
        self.pon(dst, F.repeticiones(d)[0])

    def rival(self, dst, d, r):
        """0x55E2: la F de los datos es el color de la ropa del rival, que cambia con cada victoria"""
        self.pon(dst, F.cambia(F.repeticiones(d)[0], 0x0F, F.COLOR_RIVAL[r(0xE049) & 3]))

    def noche(self, dst, d):
        """0x5670: a oscuras, el fondo (la E) es negro"""
        self.pon(dst, F.cambia(F.repeticiones(d)[0], 0x0E, 1))

    def espejo(self, dst, d, n):
        """0x578C: n caracteres mirando al otro lado"""
        self.pon(dst, bytes(F.espejo(x) for x in B(d, 8 * n)))

    def registro(self, v):
        """0x5821 y 0x583E: el registro 1, con la pantalla apagada o encendida"""
        self.r[1] = v

    def lista(self, d):
        """0x5855"""
        n, d = b(d), d + 1
        for _ in range(n):
            self.pon(W(d), B(d + 3, b(d + 2)))
            d += 3 + b(d + 2)

    # ------------------------------------------------------------ juegos de caracteres y de sprites
    def borra(self, *_):
        """0x5806"""
        self.llena(SPRITES, 0x100, 0xF0)
        self.llena(NOMBRES, 0x300, 0x2F)

    def letras(self, *_):
        """0x45D2, 0x45E6 y 0x45FA"""
        for t, n in ((0, 0x21F), (0x0800, 0x21F), (0x1000, 0x180)):
            self.pon(t, B(0x87D6, n))
            self.llena(0x2000 + t, n, 0xF1)

    def sprites(self, *_):
        """0x460E"""
        self.pon(0x1800, B(0xB815, 0x40))
        self.pon(0x1840, F.sprite_vuelto(0xB815) + F.sprite_vuelto(0xB835))
        self.pon(0x18E0, B(0xB855, 0x60))
        self.pon(0x1980, B(0xB8B5, 0x2C0))
        self.pon(0x1C40, B(0xBB75, 0x40))
        self.pon(0x1C80, F.sprite_vuelto(0xBB75) + F.sprite_vuelto(0xBB95))
        self.llena(SPRITES, 0x500, 0xF0)

    def barras_y_puestos(self, *_):
        """0x4695"""
        for t in (0x1180, 0x1200):
            self.pon(t, B(0x89F4, 0x48))
            self.llena(0x2000 + t, 0x48, 0x51)
        for j in range(2):
            for i in range(10):
                self.pon(0x1280 + 0x140 * j + 32 * i, B(W(0x553C + 2 * i), 32))
        self.puestos_color()

    def puestos_color(self, *_):
        """0x46E4"""
        self.llena(0x3280, 0x280, 0x1F)

    def titulo(self, *_):
        """0x4BDF"""
        self.llena(0x3920, 0x60, 0x2F)
        self.llena(0x2180, 0x180, 0)
        self.rep(0x0180, 0x9416)
        self.rep(0x0980, 0x9416)
        self.llena(0x2300, 0x168, 0x90)
        self.llena(0x2C68, 0x2D0, 0x90)
        self.bloque(0x3826, 0x934E, 5, 13)
        self.bloque(0x38AB, 0x938F, 9, 15)
        self.lista(0xB14E)

    def color_titulo(self, r, z=None):
        """0x51F7: cada diez cuadros, otro color"""
        self.llena(0x2180, 0x180, b(0x5428 + (r(0xE02C) + 1 & 3)))

    def eleccion(self, d):
        """0x4C15 (un jugador, 0xB185) y 0x4C42 (dos, 0xB1F1)"""
        for t in (0x0180, 0x0980):
            self.pon(t, B(0x8955, 0xA0))
            self.llena(0x2000 + t, 0xA0, 0xF1)
        self.lista(d)
        self.bloque(0x38C9, 0xB21C, 2, 8)
        self.bloque(0x392B, 0xB210, 2, 6)

    def eleccion_1(self, *_):
        self.eleccion(0xB185)

    def eleccion_2(self, *_):
        self.eleccion(0xB1F1)

    def flecha_clase(self, r, z=None):
        """0x4A02 con A a cero: la flecha de dos filas, en la clase de combate"""
        for i in range(5):
            self.llena(0x38C9 + 32 * i, 1, 0x2F)
        self.bloque(0x38C9 + 0x60 * (r(0xE009) & 1), 0x5532, 2, 1)

    def flecha_nivel(self, r, z=None):
        for i in range(6):
            self.llena(0x39CA + 32 * i, 1, 0x2F)
        self.llena(0x39CA + 32 * (r(0xE00A) & 7), 1, 0x2E)

    def flecha(self, r, z):
        (self.flecha_nivel if z.a else self.flecha_clase)(r)

    def luz_clase(self, *_):
        """0x49CF"""
        self.llena(0x2060, 0x10, 0x90)
        self.llena(0x2860, 0x10, 0x90)

    def luz_nivel(self, c):
        self.llena(0x2970, 8, c)
        self.llena(0x3170, 8, c)

    def luz_nivel_d0(self, *_):
        self.luz_nivel(0xD0)

    def luz_nivel_0(self, *_):
        self.luz_nivel(0)

    def luz_nivel_f0(self, *_):
        self.luz_nivel(0xF0)

    # ------------------------------------------------------------ la sala
    def dibujos_sala(self, *_):
        """0x4769, sin los luchadores"""
        self.pon(0x0180, B(0x8D36, 0x148))
        self.colores_gritos()
        for t in (0, 0x0800):
            self.pon(0x0600 + t, B(0x9210, 0x78))
            self.espejo(0x0678 + t, 0x9230, 0x0B)
            self.pon(0x06D0 + t, B(0x9288, 0x18))
            self.rep(0x2600 + t, 0x92A0)
        for t in (0, 0x0800, 0x1000):
            self.rep(0x0740 + t, 0x8C8C)
            self.rep(0x2740 + t, 0x8D03)

    def colores_gritos(self, *_):
        """0x4784"""
        self.rep(0x2180, 0x8E7E)

    def publico(self, *_):
        """0x4C72: los colores del publico y de su ropa, y el sprite que tapa al publico"""
        self.pon(0x3B68, B(0x5534, 8))
        self.pon(0x1500, B(0x8F64, 0x188))
        self.rep(0x3500, 0x90EC)

    def pared(self, r, z=None):
        """0x4DA2"""
        self.llena(0x3840, 0x20, 0xF7)
        self.llena(0x3860, 0x80, 0xEC)
        self.llena(0x38E0, 0x120, 0xEA)
        self.llena(0x3900, 0x20, 0xEF)
        self.llena(0x3A00, 0x20, 0xEF)
        self.llena(0x3A60, 0xA0, 0xF4)
        self.bloque(0x3840, 0x549E, 6, 2)
        self.bloque(0x38FE, 0x54AA, 1, 2)
        for d in (0x3843, 0x384D, 0x3857):
            self.bloque(d, 0x54AC, 2, 6)
        self.poste_izq()
        self.poste_der()
        if not r(MODO) & 8:                                            # combate por equipos: los puestos: 大将, 副将, 中堅, 次鋒 y 先鋒
            for k, d in enumerate((0x3A81, 0x3A84, 0x3A87, 0x3A8A, 0x3A8D)):
                self.bloque(d, 0x54CA + 8 * k, 4, 2)
            for k, d in enumerate((0x3A9D, 0x3A9A, 0x3A97, 0x3A94, 0x3A91)):
                self.bloque(d, 0x54F2 + 8 * k, 4, 2)

    def poste_izq(self, *_):
        """0x4EA4"""
        self.bloque(0x3900, 0x54B8, 3, 3)

    def poste_der(self, *_):
        """0x4EB0"""
        self.bloque(0x391D, 0x54C1, 3, 3)

    def time(self, *_):
        self.bloque(0x3877, 0x5481, 1, 4)

    def reloj_2_00(self, *_):
        """0x4CEC"""
        self.bloque(0x3897, 0x5485, 1, 4)

    def reloj_puntos(self, *_):
        """0x4CF8: solo los dos puntos"""
        self.pon(0x3897, B(0x5488, 1))

    def rotulos(self, r, z=None):
        """0x4D04"""
        self.time()
        self.reloj_2_00()
        self.pon(0x3828, b"\0")
        self.pon(0x383C, b"\0")
        if r(MODO) & 4:
            self.pon(0x3802, B(0x548E, 3))
            self.pon(0x3805, B(0x5489, 5))
            self.pon(0x3817, B(0x5489, 5))
        else:
            self.pon(0x3802, B(0x5522, 8))
            self.pon(0x3816, B(0x551A, 8))

    def rotulos_equipo(self, r, z=None):
        """0x4D6E"""
        uno = r(MODO) & 4
        self.pon(0x380C, B(0x549B if uno else 0x5498, 3))
        self.pon(0x3811, B(0x5491, 4) if uno else B(0x5495, 3))

    def reloj_a_cero(self, *_):
        """0x4FB6"""
        self.llena(0x3896, 4, 0xEC)

    def barras(self, r, z=None):
        """0x4FCF"""
        self.llena(0x3000, 0x180, 0xF2)
        if not r(0xE04C):
            for d, c in ((0x3180, D + 4), (0x3200, I + 4)):
                if r(c) != 0x51:
                    self.llena(d, 0x48, 0x51)
        self.llena(0x3AD2, 10, 0x38)
        self.llena(0x3AC4, 10, 0x48)
        self.pon(0x3A93, B(0x551A, 8))
        self.pon(0x3A85, B(0x552A if r(MODO) & 4 else 0x5522, 8))

    def energia(self, d, vacio, e):
        """0x6D0E y 0x6D3C: diez caracteres de ocho puntos, de derecha a izquierda"""
        for i in range(10):
            c = 0x49 - 8 * i
            self.pon(d + i, [vacio if e < c else vacio + min(8, e - c + 1)])

    def energias(self, r, z=None):
        """0x6CF2: solo si han cambiado (bit 6 de 0xE01A)"""
        self.energia(0x3AC4, 0x40, r(I + 3))
        self.energia(0x3AD2, 0x30, r(D + 3))
        for d, f in ((0x3180, D), (0x3200, I)):
            e = r(f + 3)
            c = 0x81 if e < 0x0F else 0xB1 if e < 0x28 else 0x51
            if c != r(f + 4) and not r(0xE04C):
                self.llena(d, 0x48, c)

    def reloj(self, r, z=None):
        """0x4B9D"""
        m, s = r(0xE010), r(0xE011)
        if m >> 4:
            self.pon(0x3896, [m >> 4])
        self.pon(0x3897, [m & 15])
        self.pon(0x3899, [s >> 4, s & 15])

    def puntos(self, d, tres):
        """0x59C6: seis cifras; los ceros de delante no se ven. `tres`: los bytes, del mas bajo al mas alto"""
        if not any(tres):
            return
        t = "%02x%02x%02x" % tuple(reversed(tres))
        k = len(t) - len(t.lstrip("0"))
        self.pon(d - 5, [0x2F] * k + [int(x) for x in t[k:]])

    def marcador_der(self, r, z=None):
        """0x59B7"""
        self.puntos(0x383B, [r(0xE203 + i) for i in range(3)])

    def marcador_izq(self, r, z=None):
        """0x59C0"""
        self.puntos(0x3827, [r(0xE207 + i) for i in range(3)])

    def record(self, r, z=None):
        """0x59AE"""
        self.puntos(0x3827, [r(0xE003 + i) for i in range(3)])

    def ronda(self, r, z=None):
        """0x53DA: "RD." y dos cifras"""
        self.pon(0x3864, B(0x541A, 3))
        n = r(0xE00E)
        self.pon(0x3867, [n >> 4 or 0x2F, n & 15])

    def sin_circulos(self, *_):
        """0x5199"""
        self.llena(0x382C, 9, 0x2F)

    def circulo_der(self, r, z=None):
        self.circulo(r, 0x0A, 0x0B)

    def circulo_izq(self, r, z=None):
        self.circulo(r, 0x0B, 0x0A)

    def circulo(self, r, izq, der):
        """0x7FC5 y 0x7FEA: un circulo a quien puntua y una cruz al otro, en los combates por equipos"""
        if not r(MODO) & 8:
            d = r(0xE007) | r(0xE008) << 8
            self.pon(d, [izq])
            self.pon(d + 6, [der])

    def puesto(self, r, z=None):
        """0x5211: parpadea el numero del que lucha"""
        if r(MODO) & 8 or r(0xE028) or r(0xE012):
            return
        c = 0xF1 if r(0xE011) & 1 else 0x1F
        self.llena(0x3280 + 64 * (4 - r(0xE00C)), 64, c)
        self.llena(0x33C0 + 64 * (4 - r(0xE00B)), 64, c)

    def color_puesto_der(self, r, z):
        """0x5FA7"""
        self.llena(0x34C0 - 64 * z.l, 64, z.a)

    def color_puesto_izq(self, r, z):
        """0x5FB6"""
        self.llena(0x3380 - 64 * z.l, 64, z.a)

    # ------------------------------------------------------------ el juez
    def juez(self, r=None, z=None):
        """0x51C6 y 0x51A7: de pie; a oscuras, solo los ojos"""
        self.pon(0x3B40, B(0x542C, 16))
        self.juez_cuerpo(r)

    def juez_cuerpo(self, r=None):
        self.bloque(0x388E, 0x91D4, 5, 3)

    def juez_con_noche(self, r, z=None):
        self.pon(0x3B40, B(0x542C, 16))
        self.bloque(0x388E, 0x9201 if r(OSCURO) == 4 else 0x91D4, 5, 3)

    def punto_izq(self, r, z=None):
        """0x8024: la bandera del de la izquierda"""
        self.pon(0x3B40, B(0x838E, 4))
        self.pon(0x3B48, B(0x8392, 4))
        self.bloque(0x388E, 0x9201 if r(OSCURO) == 4 else 0x91F2, 5, 3)

    def punto_der(self, r, z=None):
        """0x804D"""
        self.pon(0x3B44, B(0x8396, 4))
        self.pon(0x3B4C, B(0x839A, 4))
        self.bloque(0x388E, 0x9201 if r(OSCURO) == 4 else 0x91E3, 5, 3)

    def grito(self, r, z):
        """0x636C: A, la palabra; DE, donde"""
        self.bloque(z.de, W(0x6716 + 2 * z.a), 3, 7)

    def grito_juez(self, r, z):
        """0x6369"""
        self.bloque(0x38A6, W(0x6716 + 2 * z.a), 3, 7)

    def sin_gritos(self, *_):
        """0x7F63"""
        self.bloque(0x38A6, 0x83E2, 3, 7)
        self.bloque(0x38B3, 0x83E2, 3, 7)

    # ------------------------------------------------------------ los luchadores
    def dibujos_der(self, r, z=None):
        """0x651C"""
        self.pon(0x0800, B(0x9D9E, 0x308))
        self.colores_der(0x2800, 0xA386, r)

    def colores_der(self, dst, d, r):
        """0x652E"""
        (self.noche if r(OSCURO) == 4 else self.rep)(dst, d)

    def dibujos_izq(self, r, z=None):
        """0x6544"""
        self.pon(0x0B08, B(0xA0A6, 0x2E0))
        self.rival(0x2B08, 0xA573, r)

    def ropa_izq(self, r, z=None):
        """0x6550"""
        self.rival(0x2B08, 0xA573, r)

    def dibujos_izq_noche(self, *_):
        """0x6C24: a oscuras, el rival es una silueta"""
        self.pon(0x0B08, B(0xAE06, 0x348))
        self.llena(0x2B08, 0x348, 0xF1)

    def dibujos_se_va_der(self, r, z=None):
        """0x6559"""
        self.espejo(0x0800, 0xA75F, 0x22)
        self.pon(0x0910, B(0xA910, 0x118))
        self.colores_der(0x2800, 0xAA28, r)

    def dibujos_se_va_izq(self, r, z=None):
        """0x6581"""
        self.pon(0x0B08, B(0xA75F, 0x110))
        self.rival(0x2B08, 0xA86F, r)

    def dibujos_men_der(self, r, z=None):
        """0x6038: el golpe hacia arriba lleva dibujos aparte"""
        self.espejo(0x0800, 0xB22C, 0x12)
        self.colores_der(0x2800, 0xB2BC, r)
        self.colores_der(0x2848, 0xB310, r)

    def dibujos_men_izq(self, r, z=None):
        """0x60E9 y 0x6101"""
        if r(OSCURO) == 4:
            self.pon(0x0B08, B(0xB338, 0x88))
        else:
            self.pon(0x0B08, B(0xB22C, 0x90))
            self.rival(0x2B08, 0xB2BC, r)

    def dibujos_cae_der(self, r, z=None):
        """0x81EF"""
        self.espejo(0x0800, 0xB480, 0x3B)
        self.colores_der(0x2800, 0xB658, r)
        self.colores_der(0x28C0, 0xB772, r)

    def dibujos_cae_izq(self, r, z=None):
        """0x8260"""
        self.pon(0x0B08, B(0xB480, 0x1D8))
        self.rival(0x2B08, 0xB658, r)

    def figura(self, x, d):
        """0x5BC5 y 0x5B4E: ancho y seis filas de caracteres, recortadas por los dos lados. Al salir por la derecha, de un dibujo de tres columnas
        se ve una menos de las que caben: 0x5BD1 cuenta como si fuera de cuatro y 0x5BF6 le quita una despues"""
        x -= 256 * (x > 127)
        n, dib = b(d), W(d + 1)
        for f in range(6):
            for c in range(min(n, 32 - x - (n == 3))):
                if x + c >= 0:
                    self.v[0x3920 + 32 * f + x + c] = b(dib + n * f + c)

    def quita_figura(self, x, paso, der):
        """0x5AD5 y 0x5A97"""
        x, n = x - 256 * (x > 127), 4 if paso & 1 else 3
        if x + n <= 0:
            return
        for f in range(6):
            for c in range(n):
                if 0 <= x + c < 32:
                    self.v[0x3920 + 32 * f + x + c] = 0xEA
        if der and x >= 0x1A:
            self.poste_der()
        if not der and x < 2:
            self.poste_izq()

    def quita_der(self, r, z=None):
        if r(D) < 0x20:
            self.quita_figura(r(D), r(D + 1), True)

    def quita_izq(self, r, z=None):
        self.quita_figura(r(I), r(I + 1), False)

    def sube_shinai(self, d):
        """0x65F6: 0 o 1 (vuelto), el dibujo y que pareja de sprites. Devuelve lo que sigue"""
        s = W(d + 1)
        self.pon(0x1D00 if b(d + 3) else 0x1CC0, F.sprite_vuelto(s) + F.sprite_vuelto(s + 32) if b(d) else B(s, 64))
        return d + 4

    def dos_sprites(self, dst, x, d):
        """0x6488: y, columna respecto al luchador, dibujo y color, dos veces; el que se sale de la pantalla no se ve"""
        x -= 256 * (x > 127)
        for i in range(2):
            y, dx, n, c = B(d + 4 * i, 4)
            q = 8 * x + dx - 256 * (dx > 127)
            self.pon(dst + 4 * i, [y, q, n, c] if 0 <= q < 256 else [y, 0, 0, 0])

    def shinai(self, dst, x, t):
        """0x6467 y 0x64F8: el primer byte dice si hay que subir antes el dibujo"""
        d = W(t) + 1
        if not b(W(t)):
            d = self.sube_shinai(d)
        self.dos_sprites(dst, x, d)

    def en_guardia(self, r, f, dst, t):
        """0x6596 y 0x65A8: la espada de quien se cubre"""
        if r(f + 8) & 0x40:
            self.dos_sprites(dst, r(f), self.sube_shinai(W(t + 4 * (r(f + 8) & 3) + 2 * (r(f + 1) & 1))))

    def pinta_der(self, r, z=None):
        """0x5BA5"""
        k = 2 * (r(D + 10) - 1) + (r(D + 1) & 1)
        if r(D + 7):
            self.en_guardia(r, D, 0x3B00, 0x662A)
        else:
            self.shinai(0x3B00, r(D), 0x67A6 + 2 * k)
        self.figura(r(D), W(0x6772 + 2 * k))

    def pinta_izq(self, r, z=None):
        """0x5B16"""
        k = 2 * (r(I + 10) - 1) + (r(I + 1) & 1)
        if r(I + 7):
            self.en_guardia(r, I, 0x3B08, 0x669A)
        else:
            self.shinai(0x3B08, r(I), 0x67DA + 2 * k)
        self.figura(r(I), W((0x6752 if r(OSCURO) == 4 else 0x6722) + 2 * k))

    def guardia_der(self, r, z=None):
        self.en_guardia(r, D, 0x3B00, 0x662A)

    def guardia_izq(self, r, z=None):
        self.en_guardia(r, I, 0x3B08, 0x669A)

    def figura_cae_der(self, r, z):
        """0x5BC5, el que recibe el golpe"""
        self.figura(r(D), z.hl)

    def figura_cae_izq(self, r, z):
        self.figura(r(I), z.hl)

    def shinai_cae(self, r, z):
        """0x65B8: la espada se va"""
        x, paso = z.c, z.b
        self.dos_sprites(z.de, x, self.sube_shinai(W(z.hl + 4 * (z.a & 3) + 2 * (paso & 1))))

    def estrella(self, r, z):
        """0x8076"""
        self.dos_sprites(0x3B20, z.b, 0x83DA)

    def sin_estrella(self, *_):
        """0x8082"""
        self.llena(0x3B20, 8, 0xF0)

    def quita_sprites_der(self, *_):
        """0x5264"""
        self.llena(0x3B00, 8, 0xF0)

    def quita_sprites_izq(self, *_):
        """0x526F"""
        self.llena(0x3B08, 8, 0xF0)

    # ------------------------------------------------------------ los premios
    def cartel_premio(self, r, z=None):
        """0x808D"""
        n = r(OSCURO)
        if n:
            self.pon(0x18A0, B(W(0x837C + 2 * (n - 1 & 3)), 32))
        self.pon(0x1880, B(W(0x8384 + 2 * r(0xE053)), 32))

    def premio(self, r, x):
        """0x80D0"""
        if r(OSCURO):
            self.dos_sprites(0x3B60, x, 0x83AA)
            return
        y, dx, n, c = B(0x83A6, 4)
        x -= 256 * (x > 127)
        q = 8 * x + dx - 256 * (dx > 127)
        if 0 <= q < 256:
            self.pon(0x3B60, [y, q, n, c])
        else:                                                          # 0x812D: si se sale, se quitan los dos y queda la linea del primero
            self.sin_premio()

    def premio_der(self, r, z=None):
        """0x80C4"""
        self.cartel_premio(r)
        if r(MODO) & 1:
            self.premio(r, r(D))

    def premio_izq(self, r, z=None):
        """0x80E5"""
        self.cartel_premio(r)
        if r(MODO) & 1 and not r(MODO) & 4:
            self.premio(r, r(I))

    def sin_premio(self, *_):
        """0x80B9"""
        self.llena(0x3B60, 8, 0xF0)

    # ------------------------------------------------------------ el que cruza la sala
    def dibujo_animal(self, d):
        """0x57A8"""
        s = W(d + 1)
        self.pon(0x1FC0, F.sprite_vuelto(s) + F.sprite_vuelto(s + 32) if b(d) else B(s, 64))

    def sube_animal(self, r, z):
        self.dibujo_animal(z.de)

    def animal(self, r, z=None):
        """0x83F7, ya con lo que ha calculado: 0xE240, dos sprites"""
        self.pon(0x3B70, [r(0xE240 + i) for i in range(8)])

    def sin_animal(self, *_):
        """0x8753"""
        self.llena(0x3B70, 8, 0xF0)

    # ------------------------------------------------------------ la noche y el publico
    def anochece(self, r, z=None):
        """0x6B86"""
        self.juez_con_noche(r)
        for d, n in ((0x2740, 0xC0), (0x2F40, 0xC0), (0x3740, 0x60)):
            self.llena(d, n, 0x11)
        self.dibujos_izq_noche()
        self.noche(0x2800, 0xA386)
        self.pon(0x2180, F.solo(F.repeticiones(0x8E7E)[0], 0x0F, 1))
        self.llena(0x3500, 0x188, 0x11)

    def amanece(self, r, z=None):
        """0x6BB9"""
        self.pon(0x0E00, B(0x9210, 0x90))
        for d in (0x2740, 0x2F40, 0x3740):
            self.rep(d, 0x8D03)
        self.juez_con_noche(r)
        self.dibujos_izq(r)
        self.rep(0x2800, 0xA386)
        self.colores_gritos()
        self.rep(0x3500, 0x90EC)

    def publico_quieto(self, *_):
        """0x53B0"""
        self.bloque(0x3A20, 0x8EA4, 2, 32)

    def publico_salta(self, r, z=None):
        """0x65DC"""
        self.bloque(0x3A20, 0x8EE4 if r(0xE250) + 1 & 1 else 0x8F24, 2, 32)

    # ------------------------------------------------------------ el final
    def veredicto(self, r, z=None):
        """0x52A0: el rotulo del final, en la mitad del que ha ganado"""
        der = r(0xE00D) == 1
        base = 0x0B08 if der else 0x0800
        self.pon(base, B(0x8B84, 0x108))
        self.llena(0x2000 + base, 0x108, 0x71 if r(OSCURO) == 4 else 0x7E)
        self.bloque(0x3963 if der else 0x396F, 0x8B5D if der else 0x8B36, 3, 13)

    def sin_casco(self, r, z=None):
        """0x61AB: los dibujos de quien se quita el casco"""
        self.pon(0x1880, B(0xBE43, 32))
        if r(0xE00D) == 1:
            self.pon(0x0800, B(0xAB8C, 0x170))
            self.rep(0x2800, 0xACFC)
            self.rep(0x2930, 0xAB70)
        else:
            self.pon(0x0B08, B(0xAB8C, 0x170))
            self.rep(0x2B08, 0xACFC)
            if r(MODO) & 4:
                self.rival(0x2BE0, 0xAD86, r)

    def brilla_der(self, r, z):
        """0x6199: el rotulo del final cambia de color"""
        self.llena(0x2800, 0x108, z.a)

    def brilla_izq(self, r, z):
        """0x61A2"""
        self.llena(0x2B08, 0x108, z.a)

    # ------------------------------------------------------------ el logotipo
    def logo(self, *_):
        """0x6DF0"""
        self.pon(0x0E40, B(0x6EC5, 0xC0))
        self.bloque(0x392B, 0x6E4D, 3, 8)

    def colores_logo(self, r, z=None):
        """0x6E15: tres filas de ocho caracteres; los ocho llevan los mismos ocho colores y cada fila sigue por donde iba la anterior"""
        n = r(0xE041)
        for f in range(3):
            self.pon(0x2E40 + 64 * f, B(0x6E65 + n + 8 * f, 8) * 8)

    def imagen(self, sprites=True, de=None):
        """256 x 192 indices de color"""
        import ctypes as ct
        from maquina import biblioteca
        o = (ct.c_uint8 * (256 * 192))()
        biblioteca().pantalla_de(o, bytes(self.v), bytes(self.r), int(sprites))
        return bytes(o)
