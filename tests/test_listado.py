"""Lo que se comprueba leyendo la ROM y el listado, sin ejecutar el juego. Sin numpy ni PIL."""
import hashlib
import json
import os
import re
import sys
import unittest

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(RAIZ, "tools"))
import formatos as F  # noqa: E402
import partituras as P  # noqa: E402
from formatos import B, ROM, W, b, texto  # noqa: E402


def lee(*r):
    with open(os.path.join(RAIZ, *r), encoding="utf-8") as f:
        return f.read()


class Listado(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.asm = lee("src", "kendo.asm")
        cls.notas = lee("src", "kendo.notes")
        cls.traza = json.loads(lee("work", "kendo.trace.json"))
        cls.ins = {}
        for ln in cls.asm.splitlines():
            m = re.match(r"\t(?!def)([^;]*);([0-9a-f]{4})\b(.*)", ln)
            if m:
                cls.ins[int(m.group(2), 16)] = (re.sub(r"\s+", " ", m.group(1)).strip(), m.group(3).strip())

    def test_la_rom(self):
        self.assertEqual(hashlib.sha256(ROM).hexdigest(), "cb2cc9d898caee7416b526d2850a28bea6c68d5416e33586fa7c52df99e0d924")
        self.assertEqual((B(0x4000, 2), W(0x4002)), (b"AB", 0x4010))

    def test_cobertura(self):
        cod = sum(z - a for k, a, z in self.traza["blocks"] if k == "c")
        self.assertEqual((cod, 0x8000 - cod), (14440, 18328))
        self.assertEqual(len(self.ins), 6912)
        self.assertGreater(sum(";" in c for _, c in self.ins.values()) / len(self.ins), 0.50)

    def test_datos_sin_huecos_ni_pisados(self):
        v = [0] * 0x8000
        for a, z in [(a, z) for k, a, z in self.traza["blocks"] if k == "c"] + [(int(a, 16), int(z, 16)) for a, z in re.findall(r"^D 0x(\w+) 0x(\w+)", self.notas, re.M)]:
            for i in range(a, z):
                v[i - 0x4000] += 1
        self.assertEqual([hex(i + 0x4000) for i, n in enumerate(v) if n != 1], [])

    def test_mascara_de_la_ranura(self):
        self.assertEqual(self.ins[0x4057][0], "and 0c0h")

    def test_quien_firma(self):
        self.assertEqual([t for _, _, t in F.lista(0xB14E)], ["1PLAY  PUSH 1 KEY", "2PLAY  PUSH 2 KEY", "(C) SEGA 1986"])
        for x in ("PONY", "CANYON", "HAL"):
            self.assertNotIn(bytes(ord(c) - 65 + 0x11 for c in x), ROM)

    def test_textos(self):
        self.assertEqual([t for _, _, t in F.lista(0xB185)], ["1 PLAY SELECT", "LEVEL SELECT", "> LEVEL 1"] + ["LEVEL %d" % i for i in range(2, 7)] + ["(C) SEGA 1986"])
        self.assertEqual([t for _, _, t in F.lista(0xB1F1)], ["2 PLAY SELECT", "(C) SEGA 1986"])
        self.assertEqual([texto(a, n) for a, n in ((0x5481, 4), (0x5489, 5), (0x548E, 3), (0x5491, 4), (0x5495, 3), (0x5498, 3), (0x549B, 3), (0x551A, 8), (0x5522, 8), (0x552A, 8))],
                         ["TIME", "SCORE", "HI-", "PLYR", "1UP", "2UP", "CPU", "PLAYER 1", "PLAYER 2", "COMPUTER"])

    def test_lo_que_vale_cada_golpe(self):
        self.assertEqual([int("%x" % W(W(0x83B2 + 2 * i) + 1)) * 10 for i in range(4)], [500, 500, 300, 1000])
        self.assertEqual([int("%x" % W(W(0x83C6 + 2 * i) + 1)) * 10 for i in range(4)], [200, 200, 300, 100])
        self.assertEqual((list(B(0x83A2, 4)), list(B(0x839E, 4))), ([25, 20, 15, 30], [3, 2, 1, 4]))
        self.assertEqual((list(B(0x670E, 4)), list(B(0x6712, 4))), ([2, 2, 1, 3], [1, 1, 0, 2]))

    def test_el_ordenador(self):
        self.assertEqual(list(B(0x6C61, 11)), [16, 19, 19, 21, 23, 24, 26, 26, 29, 31, 31])
        self.assertEqual(list(B(0x6C56, 11)), [20, 20, 20, 25, 25, 25, 25, 25, 30, 30, 30])
        self.assertEqual(list(B(0x6C82, 11)), [19, 19, 19, 23, 23, 23, 26, 26, 26, 29, 31])
        self.assertEqual([W(0x6C40 + 2 * i) for i in range(11)], [0x6A55] * 10 + [0x6A6C])

    def test_premios(self):
        self.assertEqual(list(B(0x5423, 5)), [1, 2, 3, 5, 10])
        self.assertEqual([int("%x" % v) for v in B(0x5474, 5)], [10, 8, 7, 6, 5])

    def test_la_chica_del_jugador_no_la_pide_nadie(self):
        """La postura 13 existe en las tablas de la derecha, y ninguna instruccion escribe 0x0D en la postura."""
        self.assertEqual((W(0x6772 + 48), W(0x6772 + 50)), (0x98C7, 0x98CA))
        p = [v[0] for v in self.ins.values() if re.match(r"ld \(ix\+(00a|04a)h\),", v[0])]
        self.assertFalse([x for x in p if x.endswith("00dh")])
        self.assertEqual(sum(v[0] == "ld a,00dh" for v in self.ins.values()), 0)

    def test_restos(self):
        self.assertEqual(B(0x73D9, 4), bytes.fromhex("9fbfdfff"))
        destinos = {int(m.group(1), 16) for v in self.ins.values() for m in [re.search(r"0([4-8][0-9a-f]{3})h", v[0])] if m}
        for a in (0x5586, 0x6B0D, 0x721A, 0x739B, 0x73CA, 0x73D9, 0x7D25, 0x7E2F):
            self.assertNotIn(a, destinos)

    def test_sonidos(self):
        el = P.mapa()
        u = {a + k for a, n in el.items() for k in range(n)} | {c + k for c in P.CABECERAS.values() for k in range(1 + 9 * b(c))}
        self.assertEqual([a for a in range(0x748E, 0x7A02) if a not in u], [])
        pedidos = {v[0] for a, v in self.ins.items() if re.match(r"ld a,08[0-9a-f]h$", v[0]) and "ld (0e300h),a" in [self.ins.get(a + 2, ("",))[0]]}
        self.assertEqual(sorted(x[6:8] for x in pedidos), ["80", "81", "82", "83", "85", "86", "87", "88", "89", "8a", "8b", "8c"])
        self.assertNotIn("ld a,084h", pedidos)

    def test_nada_de_otros_juegos(self):
        for f in ["src/kendo.notes", "src/kendo.entries", "Makefile"] + ["tools/" + x for x in os.listdir(os.path.join(RAIZ, "tools")) if x.endswith((".py", ".c"))]:
            t = lee(*f.split("/")).lower()
            for x in ("butamaru", "zoom 909", "zoom909", "boxeo", "boxing", "nodriza", "hal laboratory"):
                self.assertNotIn(x, t, f)


if __name__ == "__main__":
    unittest.main()
