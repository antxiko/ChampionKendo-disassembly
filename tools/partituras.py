"""Recorre las partituras del motor de sonido: de cada sonido, sus voces y los bytes que lee cada una. No ejecuta nada."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from formatos import W, b  # noqa: E402

# bytes que siguen a cada orden, E0 a ED (tabla 0x72DA)
PARAMETROS = {0: 1, 1: 1, 2: 0, 3: 0, 4: 1, 5: 2, 6: 0, 7: 0, 8: 0, 9: 0, 10: 2, 11: 0, 12: 4, 13: 1}
CABECERAS = {1: 0x748E, 2: 0x75FC, 3: 0x7683, 4: 0x7701, 6: 0x7900, 7: 0x7929, 8: 0x7940, 9: 0x7958, 10: 0x7982, 11: 0x79CB, 12: 0x79D8}
NOTAS, VOLUMENES, VIBRATOS, FIN = 0x73DD, 0x7A02, 0x7AC6, 0x7ADD


def lee_voz(p, marcas):
    """{direccion: cuantos bytes} de una partitura, siguiendo saltos, llamadas y repeticiones."""
    o, st = {}, [(p, marcas & 8, marcas & 32)]
    while st:
        p, suelto, desliza = st.pop()
        while p not in o:
            c = b(p)
            if c >= 0xE0:
                k = c & 31
                n = 1 + PARAMETROS[k]
                o[p] = n
                suelto = 1 if k == 8 else 0 if k == 9 else suelto
                desliza = 1 if k == 6 else 0 if k == 7 else desliza
                if k in (2, 11):
                    break
                if k == 5:
                    p = W(p + 1)
                    continue
                if k in (10, 12):
                    st.append((W(p + (1 if k == 10 else 3)), suelto, desliza))
            elif suelto:
                n = 5 if desliza else 3
            elif c < 0x80:
                n = 1
            else:
                n = 2 if desliza else 1
                if desliza or b(p + n) < 0x80:
                    n += 1
            o[p] = n
            p += n
    return o


def voces(n):
    c = CABECERAS[n]
    return [(b(c + 1 + 9 * i), b(c + 2 + 9 * i), W(c + 4 + 9 * i)) for i in range(b(c))]


def mapa():
    v = {}
    for n in CABECERAS:
        for marcas, _, p in voces(n):
            v.update(lee_voz(p, marcas))
    return v


if __name__ == "__main__":
    m = mapa()
    for n in CABECERAS:
        c = CABECERAS[n]
        print("%X %04X" % (n, c), [bytes(b(c + 1 + 9 * i + k) for k in range(9)).hex(" ") for i in range(b(c))])
    usados = {a + k for a, n in m.items() for k in range(n)} | {c + k for c in CABECERAS.values() for k in range(1 + 9 * b(c))}
    libres = [a for a in range(0x748E, 0x7A02) if a not in usados]
    print("sin leer:", [("%04X" % a) for a in libres])
    print("volumenes", ["%04X" % W(VOLUMENES + 2 * i) for i in range(16)], "vibratos", ["%04X" % W(VIBRATOS + 2 * i) for i in range(4)])
