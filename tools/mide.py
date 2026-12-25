#!/usr/bin/env python3
"""Alcances y choques, medidos en el cartucho: se da el golpe con las teclas y, un cuadro antes de que se decida, se pone a los dos a la
distancia que se quiere probar (es lo unico que se toca en la memoria)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402
from jugador import GOLPES, LUCHA, PARA_DER, PARA_IZQ, PUNTO_DER, PUNTO_IZQ  # noqa: E402

FALLA_DER, FALLA_IZQ, FALLAN, CHOCAN, NADA, CERCA_DER, CERCA_IZQ = 0x7D53, 0x7E40, 0x7E5C, 0x7F02, 0x7F1F, 0x7D2F, 0x7E39
SALIDAS = {PUNTO_DER: "punto der", PUNTO_IZQ: "punto izq", PARA_DER: "para der", PARA_IZQ: "para izq", FALLA_DER: "falla", FALLA_IZQ: "falla", FALLAN: "fallan",
           CHOCAN: "nada", NADA: "nada", CERCA_DER: "cerca", CERCA_IZQ: "cerca"}
NOMBRES = ("men", "do", "kote", "tsuki")


class Banco:
    def __init__(self):
        self.m = m = M.Maquina()
        m.enciende()
        m.empieza(jugadores=2)
        while not m.mem[M.MODO] & 0x20:
            m.cuadros(1)
        m.hasta(LUCHA)
        self.e = m.guarda()

    def prueba(self, der, izq, d, cubre_der=None, cubre_izq=None):
        """`der` e `izq`, el golpe de cada uno (0 a 3 o None); `cubre_*`, que para cada uno; `d`, columnas entre los dos antes del ultimo paso."""
        m = self.m
        m.recupera(self.e)
        t = []
        for g, c, izquierda in ((der, cubre_der, 0), (izq, cubre_izq, 1)):
            q = [GOLPES[g], "espacio"] if g is not None else [GOLPES[c], "graph"] if c is not None else []
            t += [M.TECLAS_2[x] for x in q] if izquierda else q
        m.cuadros(1)
        m.pulsa(*t)
        m.cuadros(3)
        m.pulsa()
        f = M.DER if der is not None else M.IZQ
        while m.mem[f + M.TIRA] != 29:
            assert m.hasta(LUCHA, tope=80) is not None
        m.mem[M.IZQ], m.mem[M.DER], m.mem[M.IZQ + M.PASO], m.mem[M.DER + M.PASO] = 8, 8 + d, 0, 0
        return SALIDAS[m.hasta(*SALIDAS, tope=20)]


def alcances(b):
    """{(lado, golpe): {distancia: que pasa}}"""
    o = {}
    for g in range(4):
        o["der", NOMBRES[g]] = {d: b.prueba(g, None, d) for d in range(2, 12)}
        o["izq", NOMBRES[g]] = {d: b.prueba(None, g, d) for d in range(2, 12)}
    return o


def choques(b):
    return {(NOMBRES[i], NOMBRES[j]): {d: b.prueba(i, j, d) for d in range(3, 15)} for i in range(4) for j in range(4)}


if __name__ == "__main__":
    b = Banco()
    for k, v in alcances(b).items():
        print(*k, v)
    for k, v in choques(b).items():
        print(*k, v)
    for i in range(4):
        print("golpe", NOMBRES[i], "para", [b.prueba(None, i, {0: 6, 1: 6, 2: 6, 3: 8}[i], cubre_der=j) for j in range(4)])
