#!/usr/bin/env python3
"""El cartucho y tools/pinta.py a la vez: cuando el cartucho llega a una rutina que escribe en la VRAM, el pintor hace lo mismo por su cuenta.
Despues se comparan las dos VRAM.

    espejo.py            el rotulo, el titulo y las muestras
    espejo.py partida    una de tools/jugador.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402
from pinta import Pintor  # noqa: E402

RUTINAS = {
    0x5806: "borra", 0x45D2: "letras", 0x460E: "sprites", 0x4695: "barras_y_puestos", 0x46E4: "puestos_color", 0x4BDF: "titulo", 0x51F7: "color_titulo",
    0x4C15: "eleccion_1", 0x4C42: "eleccion_2", 0x4A02: "flecha", 0x49CF: "luz_clase", 0x49E5: "luz_nivel_d0", 0x49E9: "luz_nivel_0", 0x49ED: "luz_nivel_f0",
    0x4769: "dibujos_sala", 0x4C72: "publico", 0x4CA5: "publico", 0x4DA2: "pared", 0x4D04: "rotulos", 0x4D6E: "rotulos_equipo", 0x4CEC: "reloj_2_00",
    0x4CF8: "reloj_puntos", 0x4FB6: "reloj_a_cero", 0x4FCF: "barras", 0x6CF7: "energias", 0x4B9D: "reloj", 0x59AE: "record", 0x59B7: "marcador_der",
    0x59C0: "marcador_izq", 0x53DA: "ronda", 0x5199: "sin_circulos", 0x7FC9: "circulo_der", 0x7FEE: "circulo_izq", 0x5211: "puesto", 0x5FA7: "color_puesto_der",
    0x5FB6: "color_puesto_izq", 0x51C6: "juez", 0x51A7: "juez_con_noche", 0x8024: "punto_izq", 0x804D: "punto_der", 0x636C: "grito", 0x7F63: "sin_gritos",
    0x651C: "dibujos_der", 0x6544: "dibujos_izq", 0x6550: "ropa_izq", 0x6C24: "dibujos_izq_noche", 0x6559: "dibujos_se_va_der", 0x6581: "dibujos_se_va_izq",
    0x6038: "dibujos_men_der", 0x60E2: "dibujos_men_izq", 0x81EF: "dibujos_cae_der", 0x8260: "dibujos_cae_izq", 0x5AD5: "quita_der", 0x5A97: "quita_izq",
    0x5BA5: "pinta_der", 0x5B16: "pinta_izq", 0x5D84: "guardia_der", 0x5DE0: "guardia_izq", 0x821A: "figura_cae_der", 0x8283: "figura_cae_izq",
    0x822F: "shinai_cae", 0x8298: "shinai_cae", 0x8076: "estrella", 0x8082: "sin_estrella", 0x5264: "quita_sprites_der", 0x526F: "quita_sprites_izq",
    0x80C4: "premio_der", 0x80E5: "premio_izq", 0x80B9: "sin_premio", 0x57A8: "sube_animal", 0x875E: "animal", 0x8753: "sin_animal", 0x6B86: "anochece",
    0x6BB9: "amanece", 0x53B0: "publico_quieto", 0x65DC: "publico_salta", 0x52A0: "veredicto", 0x61AB: "sin_casco", 0x6199: "brilla_der", 0x61A2: "brilla_izq",
    0x6DF0: "logo", 0x6E15: "colores_logo"}
SUELTAS = {0x5031: lambda p, z: p.pon(0x3B23, [z.a]), 0x5047: lambda p, z: p.pon(0x3B27, [z.a]),       # la estrella: dos colores al azar
           0x5821: lambda p, z: p.registro(0xA2), 0x583E: lambda p, z: p.registro(0xE2),
           0x45AC: lambda p, z: p.registro(z.a)}                       # la interrupcion lo repone desde 0xE031
FIN = 0x3B80                                                           # detras no hay nada que se vea


class Espejo(M.Maquina):
    def __init__(self, rom=None):
        super().__init__(rom)
        self.p = Pintor()
        self.hechas = set()
        self.cotejados = self.malos = 0
        self.pisadas = []
        self.aqui = {**{a: (lambda p, z, r, n=n: getattr(p, n)(r, z)) for a, n in RUTINAS.items()},
                     **{a: (lambda p, z, r, f=f: f(p, z)) for a, f in SUELTAS.items()}}
        for a in (*self.aqui, M.CUADRO):
            self._para[a] = 1

    def _corre(self, tope, *finales):
        """Hasta una de `finales`, atendiendo por el camino a las rutinas que pintan."""
        for a in finales:
            self._para[a] = 1
        fin = self.cuadro + tope
        r = self.mem.__getitem__
        while self.cuadro < fin:
            self.d.corre(fin - self.cuadro)
            a = self._parado.value
            if a < 0:
                break
            if a in self.aqui:
                self.hechas.add(a)
                self.aqui[a](self.p, self.z, r)
            if a == M.CUADRO:
                self.pisada()
            if a in finales:
                break
        for x in finales:
            self._para[x] = int(x in self.aqui or x == M.CUADRO)
        return self._parado.value if self._parado.value in finales else None

    def pisada(self):
        """Un fallo del cartucho: al sumar puntos escribe las cifras con las interrupciones abiertas (0x50FE, 0x5142). Si la interrupcion llega
        cuando 0x5767 ya ha dado la direccion de la VRAM, o medio dado, y aun no el dato, la cambia: la cifra cae donde acabo la interrupcion, en 0x3B28 (la
        linea de un sprite que no se ve), y en su sitio se queda la de antes."""
        z, pila = self.z, [self.w(self.z.sp + 2 * i) for i in range(3)]
        dada = 0x5A1C <= pila[0] < 0x5A21 and pila[1] == 0x5771 or pila[0] == 0x5771 or pila[0] == 0x5585 and pila[1] == 0x576E or 0x557F <= pila[0] < 0x5585 and pila[2] == 0x576E
        if dada and z.de == 1:
            self.pisadas.append((self.cuadro, z.hl, z.b))
            self.p.v[z.hl] = self.vram[z.hl]
            self.p.v[0x3B28] = z.b

    def hasta(self, *dirs, tope=20000):
        if dirs == (M.F.W(0x4002),):                                   # al llegar a INIT, la VRAM es la que ha dejado la BIOS
            a = self._corre(tope, *dirs)
            self.p.v[:] = bytes(self.vram)
            return a
        return self._corre(tope, *dirs)

    def cuadros(self, n):
        self._corre(n)

    def vueltas(self, n, *finales, cual=M.CUADRO):
        for _ in range(n):
            a = self._corre(20000, cual, *finales)
            if a != cual:
                return a
        return cual

    def quieto(self):
        """En 0x45C1, si lo que se ha interrumpido es un halt: el programa no esta pintando nada."""
        return self.mem[(self.w(self.z.sp) - 1) & 0xFFFF] == 0x76 if self.w(self.z.sp) >= 0xC000 else self.cartucho[self.w(self.z.sp) - 0x4001] == 0x76

    def distintos(self):
        v, p = bytes(self.vram)[:FIN], bytes(self.p.v[:FIN])
        return [] if v == p else [i for i in range(FIN) if v[i] != p[i]]

    def coteja(self, avisa=8):
        """Si el programa esta quieto, compara las dos VRAM y el registro 1."""
        if not self.quieto():
            return
        self.cotejados += 1
        d = self.distintos()
        if (self.vr[1] ^ self.p.r[1]) & 0x40:
            d = ["R1"] + d
        if d:
            self.malos += 1
            if self.malos <= avisa:
                print("cuadro %d (0x%04X): %d distintos, %s" % (self.cuadro, self.w(self.z.sp), len(d), " ".join(x if x == "R1" else "%04X" % x for x in d[:12])))

    def dibujo(self):
        """256 x 192 indices de color, desde la VRAM del pintor."""
        import ctypes as ct
        o = (ct.c_uint8 * (256 * 192))()
        self.d.pantalla_de(o, (ct.c_uint8 * 0x4000).from_buffer(self.p.v), (ct.c_uint8 * 8).from_buffer(self.p.r), 1)
        return bytes(o)


if __name__ == "__main__":
    m = Espejo()
    if len(sys.argv) > 1:
        import jugador
        for _ in jugador.repite(m, sys.argv[1]):
            m.coteja()
    else:
        m.enciende()
        for _ in range(9000):
            m.vueltas(1)
            m.coteja()
    print("%d cuadros cotejados, %d con algo distinto; %d sitios de %d" % (m.cotejados, m.malos, len(m.hechas), len(m.aqui)))
    print("pisadas:", ["%d %04X %d" % x for x in m.pisadas])
    print("sin pasar:", " ".join("%04X" % a for a in sorted(set(m.aqui) - m.hechas)))
