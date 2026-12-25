#!/usr/bin/env python3
"""Las imagenes fijas y las animaciones sueltas, desde la ROM: pantallas, luchadores, espada, juez, publico, letras y carteles.

    imagenes.py <carpeta>
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formatos as F  # noqa: E402
import maquina as M  # noqa: E402
import pinta as P  # noqa: E402
import vdp  # noqa: E402
from pinta import D, I  # noqa: E402

GOLPE = ("men", "do", "kote", "tsuki")
POSTURAS = {1: "anda", 2: "saluda", 3: "en_guardia", 4: "men", 5: "do", 6: "kote", 7: "tsuki", 8: "vuelve", 9: "se_va"}
GRIS, FONDO = 14, (60, 60, 90)
CUADRO = 100 * M.CICLOS_CUADRO / 3579545.0


class Sale:
    def __init__(self, carpeta):
        self.c, self.n = carpeta, 0
        os.makedirs(carpeta, exist_ok=True)

    def png(self, nombre, im):
        im.save(os.path.join(self.c, nombre + ".png"), optimize=True)
        self.n += 1

    def gif(self, nombre, ims, cuadros):
        """`cuadros`: lo que dura cada imagen, en cuadros de pantalla"""
        t, marcas = 0, [0]
        for k in cuadros:
            t += k
            marcas.append(round(t * CUADRO))
        ims[0].save(os.path.join(self.c, nombre + ".gif"), save_all=True, append_images=ims[1:], loop=0, disposal=1,
                    duration=[10 * (b - a) for a, b in zip(marcas, marcas[1:])])
        self.n += 1


def grande(p, escala=2, caja=None):
    im = M.imagen(p.imagen())
    return (im.crop(caja) if caja else im).resize(((caja[2] - caja[0] if caja else 256) * escala, (caja[3] - caja[1] if caja else 192) * escala), 0)


# ---------------------------------------------------------------- las pantallas
def sala(modo=0x4D, oscuro=0, victorias=0, nadie=True, **mas):
    """La sala montada como en 0x40CA. `modo` es 0xE000: bit 2, un jugador; bit 3, individual."""
    r = {P.MODO: modo, P.OSCURO: oscuro, 0xE049: victorias, D: 0x20, I: 0xFC, D + 3: 80, I + 3: 80, D + 4: 0x51, I + 4: 0x51, D + 10: 3, I + 10: 3, 0xE00E: 1}
    r.update(mas.get("ram", {}))
    p, q = P.Pintor(), P.ram(r)
    p.registro(0xE2)
    p.letras()
    p.sprites()
    p.barras_y_puestos()
    p.dibujos_sala()
    p.dibujos_der(q)
    p.dibujos_izq(q)
    p.borra()
    p.pared(q)
    p.publico()
    p.rotulos(q)
    if not modo & 8:
        p.rotulos_equipo(q)
    p.juez()
    p.reloj_2_00()
    if modo & 8:
        p.barras(q)
    if modo & 4:
        p.ronda(q)
    p.publico_quieto()
    if oscuro == 4:
        p.anochece(q)
    return p, r


def pantallas(s):
    for n, m in (("titulo", "titulo"), ("menu_un_jugador", "eleccion_1"), ("menu_dos_jugadores", "eleccion_2")):
        p = P.Pintor()
        p.registro(0xE2)
        p.letras()
        p.borra()
        getattr(p, m)()
        if n == "titulo":
            p.color_titulo(P.ram({0xE02C: 2}))
        else:
            p.flecha_clase(P.ram({}))
            if "un_" in n:
                p.luz_nivel_f0()
                p.flecha_nivel(P.ram({}))
                p.luz_clase()
        s.png(n, grande(p))
    for n, modo, o in (("sala_individual", 0x4D, 0), ("sala_por_equipos", 0x45, 0), ("sala_dos_jugadores", 0x49, 0), ("sala_dos_por_equipos", 0x41, 0), ("sala_a_oscuras", 0x4D, 4)):
        p, r = sala(modo, o)
        r[D], r[I] = 21, 8
        p.pinta_der(P.ram(r))
        p.pinta_izq(P.ram(r))
        s.png(n, grande(p))


# ---------------------------------------------------------------- los luchadores
def luchador(lado, k, paso, guardia=None, recibe=None, oscuro=0, victorias=0, espada=None):
    """Un luchador solo sobre el suelo gris. `recibe`: que golpe le dan."""
    p, r = sala(0x4D, oscuro, victorias)
    f, q = (D if lado == "der" else I), P.ram(r)
    p.llena(0x3820, 0x3A60 - 0x3820, 0xEA)
    p.llena(0x3B00, 0x80, 0xF0)
    if oscuro != 4:
        p.llena(0x2000 + 0xEA * 8, 8, 0xEE)
    r[f], r[f + 1], r[f + 10] = 14, paso, k
    if guardia is not None:
        r[f + 7], r[f + 8] = 1, 0x40 | guardia
    if k in (11, 12, 13) or k == 10 and lado == "izq":
        r[0xE00D] = 1 if lado == "der" else 2
        p.sin_casco(q)
    elif k in (9, 10):
        getattr(p, "dibujos_se_va_" + lado)(q)
    elif k == 4 and not paso & 1:
        getattr(p, "dibujos_men_" + lado)(q)
    if recibe is not None:
        getattr(p, "dibujos_cae_" + lado)(q)
        t, e = (0x82BC, 0x82E4) if lado == "der" else (0x82D0, 0x8330)
        p.figura(14, F.W(t + 2 * recibe))
        p.dos_sprites(0x3B00 if lado == "der" else 0x3B08, 14, p.sube_shinai(F.W(e + 4 * recibe + 2 * (paso & 1))))
    else:
        getattr(p, "pinta_" + lado)(q)
    return p


CAJA = (68, 62, 184, 122)


def anima(s, nombre, pasos, cuadros):
    s.gif(nombre, [grande(luchador(**x), 3, CAJA) for x in pasos], cuadros)


def tabla(s, nombre, casos, columnas, escala=2, caja=CAJA):
    from PIL import Image, ImageDraw
    w, h = (caja[2] - caja[0]) * escala, (caja[3] - caja[1]) * escala
    o = Image.new("RGB", (columnas * (w + 4) + 4, -(-len(casos) // columnas) * (h + 18) + 4), FONDO)
    d = ImageDraw.Draw(o)
    for i, (t, x) in enumerate(casos):
        a, b = 4 + i % columnas * (w + 4), 4 + i // columnas * (h + 18)
        d.text((a + 2, b), t, fill="white")
        o.paste(grande(luchador(**x), escala, caja).convert("RGB"), (a, b + 13))
    s.png(nombre, o)


def luchadores(s):
    for lado in ("der", "izq"):
        for k, n in POSTURAS.items():
            c = [30, 30] if 4 <= k <= 7 else [36, 60] if k == 2 else [8, 8]
            anima(s, "anim_%s_%s" % (n, lado), [dict(lado=lado, k=k, paso=x) for x in (0, 1)], c)
        for g, n in enumerate(GOLPE):
            anima(s, "anim_para_%s_%s" % (n, lado), [dict(lado=lado, k=3, paso=x, guardia=g) for x in (0, 1)], [8, 8])
            anima(s, "anim_recibe_%s_%s" % (n, lado), [dict(lado=lado, k=3, paso=x, recibe=g) for x in (0, 1)], [7, 7])
        tabla(s, "luchador_" + lado, [("%s %d" % (n.replace("_", " "), x + 1), dict(lado=lado, k=k, paso=x)) for k, n in POSTURAS.items() for x in (0, 1)], 6)
        tabla(s, "paradas_" + lado, [("para %s %d" % (n, x + 1), dict(lado=lado, k=3, paso=x, guardia=g)) for g, n in enumerate(GOLPE) for x in (0, 1)], 4)
        tabla(s, "recibe_" + lado, [("recibe %s %d" % (n, x + 1), dict(lado=lado, k=3, paso=x, recibe=g)) for g, n in enumerate(GOLPE) for x in (0, 1)], 4)
    for n, lado, k in (("chico", "der", 12), ("rival_chico", "izq", 11), ("rival_chica", "izq", 12), ("chica_sin_usar", "der", 13)):
        anima(s, "anim_sin_casco_" + n, [dict(lado=lado, k=k, paso=x) for x in (0, 1)], [16, 16])
    tabla(s, "debajo_del_casco", [("jugador, con casco", dict(lado="der", k=11, paso=0)), ("jugador", dict(lado="der", k=12, paso=1)), ("jugadora: sin usar", dict(lado="der", k=13, paso=1)),
                                  ("rival, con casco", dict(lado="izq", k=10, paso=0)), ("rival", dict(lado="izq", k=11, paso=1)), ("rival, el secreto", dict(lado="izq", k=12, paso=1))], 3, 3)
    tabla(s, "se_va_ganando", [("paso %d" % (x + 1), dict(lado="der", k=10, paso=x)) for x in (0, 1)], 2, 3)
    anima(s, "anim_se_va_ganando_der", [dict(lado="der", k=10, paso=x) for x in (0, 1)], [8, 8])
    tabla(s, "silueta_a_oscuras", [("%s %d" % (n.replace("_", " "), x + 1), dict(lado="izq", k=k, paso=x, oscuro=4)) for k, n in POSTURAS.items() if k < 9 for x in (0, 1)], 4)
    tabla(s, "ropas_del_rival", [("victorias: %s" % t, dict(lado="izq", k=3, paso=0, victorias=v)) for v, t in enumerate(("0, 4, 8...", "1, 5, 9...", "2, 6, 10...", "3, 7, 11..."))], 4)


# ---------------------------------------------------------------- lo demas
def gritos(s):
    from PIL import Image
    p, r = sala()

    class Z:
        de = 0x38A6
    o = Image.new("RGB", (3 * 232, 2 * 100), FONDO)
    for i in range(6):
        Z.a = i
        p.grito(None, Z)
        o.paste(grande(p, 4, (48, 40, 104, 64)).convert("RGB"), (4 + i % 3 * 232, 2 + i // 3 * 100))
    s.png("gritos", o)


def juez(s):
    from PIL import Image
    o = Image.new("RGB", (4 * 200, 180), FONDO)
    for i in range(4):
        p, r = sala(0x4D, 4 if i == 3 else 0)
        if i in (1, 2):
            (p.punto_der if i == 1 else p.punto_izq)(P.ram(r))
        o.paste(grande(p, 3, (96, 28, 160, 86)).convert("RGB"), (4 + 200 * i, 3))
    s.png("juez", o)


def publico(s):
    from PIL import Image
    o = Image.new("RGB", (516, 3 * 36 + 4), FONDO)
    ims = []
    for i in range(3):
        p, r = sala()
        if i:
            p.publico_salta(P.ram({0xE250: i}))
        ims.append(grande(p, 2, (0, 136, 256, 152)))
        o.paste(ims[-1].convert("RGB"), (2, 2 + 36 * i))
    s.png("publico", o)
    s.gif("anim_publico_salta", ims[1:], [15, 15])


def puestos(s):
    """Los cinco puestos, y los colores del que lucha, el que ha perdido y el que espera."""
    from PIL import Image
    p, r = sala(0x45)
    o = Image.new("RGB", (520, 220), FONDO)
    o.paste(grande(p, 4, (0, 158, 128, 192)).convert("RGB"), (4, 4))
    for i, c in enumerate((0x1F, 0xF1, 0x1D)):
        p.llena(0x3280 + 64 * i, 64, c)
    o.paste(grande(p, 2, (0, 158, 80, 192)).convert("RGB"), (4, 148))
    s.png("puestos", o)


def sprite(d, colores=(15,), escala=4, fondo=GRIS):
    from PIL import Image
    im = Image.new("RGB", (16, 16), vdp.PALETA[fondo])
    for i, c in enumerate(colores):
        for k in range(32):
            v = F.b(d + 32 * i + k)
            for x in range(8):
                if v >> (7 - x) & 1:
                    im.putpixel(((k >> 4) * 8 + x, k & 15), vdp.PALETA[c])
    return im.resize((16 * escala, 16 * escala), 0)


def fila(s, nombre, ims, columnas):
    from PIL import Image
    w, h = ims[0].size
    o = Image.new("RGB", (columnas * (w + 4) + 4, -(-len(ims) // columnas) * (h + 4) + 4), FONDO)
    for i, im in enumerate(ims):
        o.paste(im, (4 + i % columnas * (w + 4), 4 + i // columnas * (h + 4)))
    s.png(nombre, o)


SUBIDAS = (0xBB75, 0xBBA5, 0xBBE5, 0xBC20, 0xBC60, 0xBC9C, 0xBCD5, 0xBD10)                  # las parejas de espada que se cargan segun la postura
ANIMALES = {"raton": (0xBF63, (15, 13)), "gato": (0xBEE3, (15, 1)), "perro": (0xBE63, (8, 1))}


def sueltos(s):
    fila(s, "carteles", [sprite(0xBD4B + 27 * i, (15,), 4, 1) for i in range(9)], 9)
    fila(s, "raton_gato_y_perro", [sprite(d + 64 * i, c, 8) for d, c in ANIMALES.values() for i in (0, 1)], 6)
    for n, (d, c) in ANIMALES.items():
        s.gif("anim_" + n, [sprite(d + 64 * i, c, 8).quantize(16) for i in (0, 1)], [8, 8])
    fila(s, "espada", [sprite(d, (10,), 4, 1) for d in list(range(0xB8B5, 0xBB75, 32)) + [d + k for d in SUBIDAS for k in (0, 32)] + [0xBE43]], 9)
    fila(s, "banderas_y_estrella", [sprite(0xB815, (10,), 6), sprite(0xB835, (8,), 6), sprite(0xB835, (15,), 6), sprite(0xB875, (13,), 6, 1), sprite(0xB895, (10,), 6, 1)], 5)
    from PIL import Image
    p = P.Pintor()
    p.letras()
    p.barras_y_puestos()
    o = Image.new("P", (16 * 8, 3 * 8))
    o.putpalette(M.imagen(bytes(256)).getpalette())
    for i in range(48):
        for k in range(64):
            v = p.v[8 * i + k // 8] >> (7 - k % 8) & 1
            o.putpixel((i % 16 * 8 + k % 8, i // 16 * 8 + k // 8), 15 if v else 1)
    s.png("letras", o.resize((o.width * 4, o.height * 4), 0))
    ims = []
    p, r = sala()
    for e in (80, 60, 40, 39, 25, 15, 14, 7, 0):
        r[D + 3] = r[I + 3] = e
        r[D + 4] = r[I + 4] = 0
        p.energias(P.ram(r))
        ims.append(grande(p, 3, (32, 172, 112, 188)).convert("RGB"))
    fila(s, "barras_de_energia", ims, 3)


def logo(s):
    p = P.Pintor()
    p.registro(0xE2)
    p.letras()
    p.borra()
    p.logo()
    ims = []
    for n in range(72):
        p.colores_logo(P.ram({0xE041: n}))
        ims.append(grande(p, 4, (80, 64, 160, 104)))
    s.gif("anim_logo_sega", ims, [1] * 72)
    s.png("logo_sega", ims[40])


def vencedor(s):
    ims = []
    for c in (0x7E,) + tuple(F.B(0x69DB, 4)):
        p, r = sala(ram={0xE00D: 2})
        p.veredicto(P.ram({**r, 0xE00D: 2}))
        p.llena(0x2800, 0x108, c)
        ims.append(grande(p, 3, (112, 84, 232, 116)))
    s.png("shoubu_ari", ims[0])
    s.gif("anim_shoubu_ari", ims[1:], [8] * 4)


TODO = (pantallas, luchadores, gritos, juez, publico, puestos, sueltos, logo, vencedor)

if __name__ == "__main__":
    s = Sale(sys.argv[1])
    for f in TODO:
        f(s)
    print(s.n, "ficheros")
