#!/usr/bin/env python3
"""Las musicas y los ruidos, sacados ejecutando el motor del cartucho: el numero en 0xE300 y luego la rutina de cada cuadro (0x6F85), sesenta
veces por segundo. Lo que escribe en el PSG va a tools/psg_sintesis.py.

Uso: sonidos.py <carpeta_mp3>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import formatos as F  # noqa: E402
from bios import Msx  # noqa: E402

PIEZAS = [("musica_combate", 0x81), ("musica_final", 0x82), ("musica_titulo", 0x83), ("musica_se_van", 0x85), ("fx_punto", 0x86), ("fx_falla", 0x87),
          ("fx_poca_energia", 0x88), ("fx_quedan_segundos", 0x89), ("fx_fin_del_combate", 0x8A), ("fx_cuenta_puntos", 0x8B), ("fx_espadas", 0x8C)]


class Motor(Msx):
    def __init__(self):
        super().__init__(F.ROM, 0x4000)
        self.escr = []

    def _bios(self):
        if self.pc == 0x0093:
            self.escr.append((self.a & 15, self.e))
        super()._bios()

    def cuadro(self):
        self.escr = []
        self.llama(0x6F85)
        return self.escr


CALLA = [(8, 0), (9, 0), (10, 0)]


def captura(n):
    """(cuadros, cuadro al que vuelve o None)"""
    m = Motor()
    m.mem[0xE300] = n
    out, vistos = [], {}
    while True:
        out.append(m.cuadro())
        r = m.mem
        if not any(r[0xE304 + 28 * i] & 0x80 for i in range(5)):
            return out + [CALLA], None
        e = bytes(r[0xE300:0xE390])
        if e in vistos:
            return out, vistos[e]
        vistos[e] = len(out)
        assert len(out) < 30000, hex(n)


def mp3s(carpeta):
    import psg_sintesis as ps
    os.makedirs(carpeta, exist_ok=True)
    for n, d in PIEZAS:
        c, vuelta = captura(d)
        assert not ps.sonido_mudo(c), n
        print("%-24s %02X %5d cuadros, %5.1f s%s" % (n, d, len(c), len(c) / 60, "" if vuelta is None else ", vuelve al %d (%.1f s de bucle)" % (vuelta, (len(c) - vuelta) / 60)), flush=True)
        c, k = ps.desarrolla(c, vuelta)
        ps.a_mp3(ps.sintetiza(c + [[]] * (0 if k else 12), 60, {7: 0xB8}), os.path.join(carpeta, n + ".mp3"), k)


if __name__ == "__main__":
    mp3s(sys.argv[1] if len(sys.argv) > 1 else "work/web")
