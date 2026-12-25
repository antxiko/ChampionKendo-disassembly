"""Lo que se comprueba ejecutando el cartucho. Hace falta la BIOS (tools/maquina.py): sin ella, falla."""
import hashlib
import os
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import espejo  # noqa: E402
import formatos as F  # noqa: E402
import jugador as J  # noqa: E402
import maquina as M  # noqa: E402
import mide  # noqa: E402
import sonidos  # noqa: E402


class Partidas(unittest.TestCase):
    """Con las teclas y sin tocar la memoria; en cada cuadro parado, la VRAM pintada desde la ROM contra la del cartucho."""

    def juega(self, n, hasta=None):
        m = espejo.Espejo()
        for _ in J.repite(m, n, hasta):
            m.coteja()
        self.assertEqual(m.malos, 0)
        self.assertGreater(m.cotejados, 700)
        return m

    def test_individual(self):
        """Quince combates ganados, con el raton, el gato, el perro y uno a oscuras, y el decimosexto perdido"""
        m = self.juega("individual")
        s = J.lee("individual")["sucesos"]
        self.assertEqual([x[3] for x in s if x[1] == "combate"], [1] * 15)
        self.assertEqual((m.puntos(), m.mem[0xE20B]), (676000, 0x16))

    def test_equipos(self):
        m = self.juega("equipos")
        self.assertEqual((m.puntos(), m.mem[0xE20B]), (176800, 6))

    def test_dos(self):
        self.assertEqual(J.lee("dos")["sucesos"][0][3], 2)
        self.juega("dos")

    def test_dos_equipos(self):
        """Dos empates con prorroga y nueve combates"""
        self.assertEqual([x[3] for x in J.lee("dos_equipos")["sucesos"]], [0, 0, 2, 1, 2, 1, 2, 1, 2, 1, 1])
        self.juega("dos_equipos")

    def test_las_cortas(self):
        for n in ("golpes", "tsuki_izq", "chica", "pierde", "pierde_a_oscuras", "empate", "menus", "muestra"):
            self.juega(n)

    def test_larga(self):
        """Los 105 combates seguidos, sin cotejar: de la ronda 99 se pasa a la 0 y los puntos pasan de 9.999.990 a cero"""
        s = [x for x in J.lee("larga")["sucesos"] if x[1] == "combate"]
        self.assertEqual((len(s), {x[3] for x in s}, s[88][4], s[89][4]), (105, {1}, 0x99, 0))
        self.assertEqual([i + 1 for i in range(1, 105) if s[i][5] < s[i - 1][5]], [76])
        m = M.Maquina()
        for _ in J.repite(m, "larga"):
            pass
        self.assertEqual((m.puntos(), m.mem[0xE20B]), (7466900, 0x16))

    def test_la_otra_mascara_da_la_misma_partida(self):
        """El volcado con 0C en 0x4058: la RAM del juego y la VRAM, iguales al acabar"""
        o = []
        for v in (0xC0, 0x0C):
            r = bytearray(F.ROM)
            r[0x58] = v
            m, h = M.Maquina(bytes(r)), hashlib.md5()
            for i, _ in enumerate(J.repite(m, "pierde")):
                if i % 50 == 0:
                    h.update(bytes(m.mem[0xE000:0xE400]) + bytes(m.vram))
            o.append(h.hexdigest())
        self.assertEqual(*o)

    def test_que_ranura_pide(self):
        """0x4045-0x405D con el cartucho en la subranura 0 a 3 de la ranura 1 ampliada: con C0 pide siempre la 0; con 0C, la buena"""
        from bios import Msx
        for mascara, espera in ((0xC0, [0, 0, 0, 0]), (0x0C, [0, 1, 2, 3])):
            rom = bytearray(F.ROM)
            rom[0x58] = mascara
            o = []
            for sub in range(4):
                z = Msx(bytes(rom), 0x4000)
                z.mem[0xFCC2], z.mem[0xFCC6] = 0x80, sub << 2          # EXPTBL y SLTTBL de la ranura 1
                z.sp, z.pc, z.a = 0xE100, 0x4045, 0x04                 # la ranura 1 en la pagina 1
                while z.pc != 0x405D:
                    z._una()
                self.assertEqual((z.a & 3, z.a >> 7), (1, 1))
                o.append(z.a >> 2 & 3)
            self.assertEqual(o, espera)


class Reglas(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.b = mide.Banco()

    def test_alcances(self):
        """Cada golpe puntua a una sola distancia: seis columnas men, do y kote; ocho el tsuki"""
        for (lado, g), v in mide.alcances(self.b).items():
            bien = 8 if g == "tsuki" else 6
            self.assertEqual([d for d, x in v.items() if x == "punto " + lado], [bien])
            self.assertEqual({v[d] for d in v if d > bien}, {"falla"})
            self.assertEqual({v[d] for d in v if 3 <= d < bien}, {"cerca"})

    def test_choques(self):
        c = mide.choques(self.b)
        for a in ("men", "do"):
            self.assertEqual((c[a, "kote"][7], c[a, "kote"][8], c[a, "tsuki"][9], c[a, "tsuki"][10]), ("punto der", "punto izq", "punto der", "punto izq"))
            self.assertEqual((c["kote", a][7], c["kote", a][8], c["tsuki", a][9], c["tsuki", a][10]), ("punto izq", "punto der", "punto izq", "punto der"))
        for x, y in (("men", "men"), ("men", "do"), ("do", "do"), ("kote", "kote"), ("kote", "tsuki"), ("tsuki", "tsuki")):
            self.assertFalse({"punto der", "punto izq"} & set(c[x, y].values()))

    def test_solo_vale_la_misma_parada(self):
        for i in range(4):
            r = [self.b.prueba(None, i, 8 if i == 3 else 6, cubre_der=j) for j in range(4)]
            self.assertEqual(r, ["para der" if i == j else "punto izq" for j in range(4)])

    def test_el_freno_no_frena(self):
        """0x601F: un tsuki a dos columnas acaba una columna al otro lado del rival"""
        self.assertEqual(self.b.prueba(3, None, 2), "falla")
        self.assertEqual(self.b.m.distancia(), 0xFF)

    def test_teclas_y_mandos(self):
        m = self.b.m
        for i, q in enumerate(("arriba", "abajo", "izquierda", "derecha", "graph", "espacio")):
            for f, d in ((lambda: m.pulsa(q), 0xE020), (lambda: m.pulsa(M.TECLAS_2[q]), 0xE021),
                         (lambda: m.mando(M.MANDO[i]), 0xE020), (lambda: m.mando(M.MANDO[i], puerto=2), 0xE021)):
                m.recupera(self.b.e)
                m.hasta(0x4555)
                f()
                self.assertIsNotNone(m.hasta(0x458A))                  # la interrupcion acaba de leerlos
                self.assertEqual(m.mem[d], 1 << i, (q, hex(d)))
        m.recupera(self.b.e)

    def test_en_tablas_contra_el_ordenador_gana_el_jugador(self):
        """0x7B04, con la misma energia y el reloj a cero"""
        for uno, gana in ((1, 1), (0, 0)):
            m = self.b.m
            m.recupera(self.b.e)
            m.mem[M.MODO] = m.mem[M.MODO] & ~4 | 4 * uno
            m.mem[M.MINUTO], m.mem[M.SEGUNDOS] = 0, 0
            self.assertIsNotNone(m.hasta(0x7ADD))
            self.assertIsNotNone(m.hasta(0x424F if gana else 0x4233))
            self.assertEqual(m.mem[M.GANA], gana)


class Sonido(unittest.TestCase):
    def test_duraciones(self):
        self.assertEqual({n: (len(c), v) for n, d in sonidos.PIEZAS for c, v in [sonidos.captura(d)]},
                         {"musica_combate": (2893, 397), "musica_final": (298, None), "musica_titulo": (342, None), "musica_se_van": (302, None), "fx_punto": (22, None),
                          "fx_falla": (16, None), "fx_poca_energia": (38, None), "fx_quedan_segundos": (62, None), "fx_fin_del_combate": (80, None), "fx_cuenta_puntos": (4, None),
                          "fx_espadas": (14, None)})


if __name__ == "__main__":
    unittest.main()
