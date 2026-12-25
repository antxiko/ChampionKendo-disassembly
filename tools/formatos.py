"""Los formatos de Champion Kendo: donde esta cada cosa en la ROM y como se lee. No ejecuta nada."""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(RAIZ, "kendo.rom"), "rb") as _f:
    ROM = _f.read()


def b(d):
    return ROM[d - 0x4000]


def B(d, n):
    return ROM[d - 0x4000:d - 0x4000 + n]


def W(d):
    return b(d) | b(d + 1) << 8


def espejo(v):
    return int("{:08b}".format(v)[::-1], 2)


def repeticiones(d):
    """0x55B8: n y un byte (bit 7 puesto) o n y dos bytes; lo repite 2n veces o n parejas. Un cero acaba. Devuelve (datos, final)."""
    o = bytearray()
    while b(d):
        n = b(d)
        if n & 0x80:
            o += bytes([b(d + 1)]) * (2 * (n & 0x7F))
            d += 2
        else:
            o += B(d + 1, 2) * n
            d += 3
    return bytes(o), d + 1


# los tres cambios de color: (cifra que cambia o None, la que se queda o None)
def cambia(datos, de, a):
    """0x55E2 (de=F) y 0x5670 (de=E): la mitad de byte que vale `de` pasa a ser `a`."""
    f = lambda v: a if v == de else v                                  # noqa: E731
    return bytes(f(v >> 4) << 4 | f(v & 15) for v in datos)


def solo(datos, que, a):
    """0x56E3: todo lo que no vale `que` pasa a ser `a`."""
    f = lambda v: v if v == que else a                                 # noqa: E731
    return bytes(f(v >> 4) << 4 | f(v & 15) for v in datos)


def sprite_vuelto(d):
    """0x57F0: un sprite de 16 x 16 mirando al otro lado."""
    v = bytes(espejo(x) for x in B(d, 32))
    return v[16:] + v[:16]


COLOR_RIVAL = (0x0F, 0x0D, 0x0B, 0x03)                                 # 0x55E8: segun las victorias (0xE049)
SIGNOS = {0x0C: "-", 0x0D: "-", 0x10: "-", 0x2B: "(C)", 0x2C: ":", 0x2D: "'", 0x2E: ">", 0x2F: " "}


def letra(c):
    if c < 10:
        return chr(48 + c)
    if 0x11 <= c < 0x2B:
        return chr(65 + c - 0x11)
    return SIGNOS.get(c, "<%02X>" % c)


def texto(d, n):
    return "".join(letra(c) for c in B(d, n))


def lista(d):
    """0x5855: cuantos, y de cada uno donde, cuanto y las letras: [(direccion, VRAM, texto)]"""
    n, o = b(d), []
    d += 1
    for _ in range(n):
        o.append((d + 3, W(d), texto(d + 3, b(d + 2))))
        d += 3 + b(d + 2)
    return o
