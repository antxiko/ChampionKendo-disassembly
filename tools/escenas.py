#!/usr/bin/env python3
"""Los GIF: trozos de las partidas de tools/partidas, repetidas con las teclas y pintadas desde la ROM (tools/pinta.py). En cada cuadro se
compara lo pintado con la VRAM del cartucho; si algo no coincide, se para.

    escenas.py <carpeta> [partida...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import espejo  # noqa: E402
import jugador as J  # noqa: E402
import maquina as M  # noqa: E402

CENTESIMAS = 100 * M.CICLOS_CUADRO / 3579545.0
CADA = 3                                                               # de cada tres cuadros, uno al GIF: 20 imagenes por segundo


class Trozo:
    """`empieza` y `acaba` miran la RAM en cada cuadro; `dura`, cuadros como mucho; `antes`, los que se guardan de antes de empezar."""

    def __init__(self, nombre, empieza, dura, acaba=None, antes=0, cada=CADA, caja=None, escala=2, cola=0):
        self.n, self.empieza, self.dura, self.acaba, self.antes, self.cada, self.caja, self.escala = nombre, empieza, dura, acaba, antes, cada, caja, escala
        self.cola, self.im, self.previas, self.desde, self.hasta = cola, [], [], None, None

    def mira(self, m, t):
        if self.hasta is not None and t > self.hasta:
            return True
        toca = t % self.cada == 0
        if self.desde is None:
            if self.empieza(m.mem, t):
                self.desde, self.hasta = t, t + self.dura
                self.im = [x for x in self.previas if x[0] >= t - self.antes]
            elif toca and self.antes:
                self.previas = (self.previas + [(t, m.dibujo())])[-(self.antes // self.cada + 2):]
        if self.desde is not None:
            if toca:
                self.im.append((t, m.dibujo()))
            if self.acaba and self.acaba(m.mem, t) and t > self.desde + 2:
                self.hasta, self.acaba = min(self.hasta, t + self.cola), None
        return False


def gif(ruta, cuadros, final=80, escala=2, caja=None):
    """Imagenes seguidas iguales se juntan; el tiempo se redondea acumulado, no imagen a imagen."""
    w, h = 256, 192
    if caja:                                                           # puntos: x, y, ancho, alto
        x, y, w, h = caja
        cuadros = [(t, b"".join(p[256 * f + x:256 * f + x + w] for f in range(y, y + h))) for t, p in cuadros]
    juntos = []
    for t, p in cuadros:
        if not juntos or juntos[-1][1] != p:
            juntos.append((t, p))
    t0 = juntos[0][0]
    marcas = [round((t - t0) * CENTESIMAS) for t, _ in juntos] + [round((cuadros[-1][0] - t0) * CENTESIMAS) + final]
    ims = [M.imagen(p, w).resize((w * escala, h * escala), 0) for _, p in juntos]
    ims[0].save(ruta, save_all=True, append_images=ims[1:], duration=[10 * (b - a) for a, b in zip(marcas, marcas[1:])], loop=0, disposal=1)
    return len(ims), marcas[-1] / 100


def rueda(partida, trozos, carpeta):
    m = espejo.Espejo()
    fin = J.lee(partida)["fin"]
    vivos = list(trozos)
    for _ in J.repite(m, partida):
        m.coteja()
        assert not m.malos, partida
        vivos = [t for t in vivos if not t.mira(m, m.cuadro)]
        if not vivos:
            break
    for t in trozos:
        assert t.im, t.n
        k = gif(os.path.join(carpeta, t.n + ".gif"), t.im, escala=t.escala, caja=t.caja)
        print("%-28s %-12s %6d a %6d de %6d  %4d imagenes %6.1f s %8d bytes" % (t.n, partida, t.desde - t.antes, t.im[-1][0], fin, *k, os.path.getsize(os.path.join(carpeta, t.n + ".gif"))), flush=True)
    return m.cotejados


def cuando(p, *que):
    """Los cuadros de los sucesos que empiezan asi."""
    return [x[0] for x in J.lee(p)["sucesos"] if tuple(x[1:1 + len(que)]) == que]


def desde(t):
    return lambda r, c: c >= t


def suceso(p, que, nombre, antes=52, despues=135):
    t = cuando(p, que)[0]
    return Trozo(nombre, desde(t - antes), antes + despues)


def ronda(n):
    """El combate n, en BCD, ya corriendo"""
    return lambda r, t: r[M.RONDA] == n and r[M.MODO] & 0x20


def escenas():
    corre = lambda r, t: r[M.MODO] & 0x21 == 0x21                      # noqa: E731
    n = ("men", "do", "kote", "tsuki")
    ind = {i: cuando("individual", "combate", i)[0] for i in range(1, 16)}
    eq = {i: cuando("equipos", "combate", i)[0] for i in range(1, 14)}
    pierde = cuando("individual", "sin tocar nada")[0]
    fin2, fin1, ch = J.lee("dos_equipos")["sucesos"][-1][0], cuando("dos", "combate")[0], cuando("chica", "pierde")[0]
    osc = cuando("pierde_a_oscuras", "sin tocar nada")[0]
    return {
        "muestra": [Trozo("rotulo_sega", lambda r, t: r[0xE300] == 0x80 and r[M.MODO] & 0x10 and t > 90, 400, lambda r, t: r[0xE040] == 1, cada=2, caja=(80, 64, 96, 40), escala=4),
                    Trozo("titulo", desde(420), 420), Trozo("muestra", lambda r, t: r[M.MODO] & 0x31 == 0x20, 720, antes=140)],
        "golpes": [suceso("golpes", "da_%s_1" % g, "golpe_%s_derecha" % g) for g in n] + [suceso("golpes", "da_%s_2" % g, "golpe_%s_izquierda" % g) for g in n[:3]]
        + [suceso("golpes", "para_%s_%d" % (g, k), "parada_%s_%s" % (g, "por_la_derecha" if k == 2 else "por_la_izquierda")) for g in n for k in (1, 2)]
        + [suceso("golpes", "falla", "golpe_que_no_llega"), suceso("golpes", "a_la_vez", "los_dos_a_la_vez")],
        "tsuki_izq": [suceso("tsuki_izq", "da_tsuki_2", "golpe_tsuki_izquierda"), suceso("tsuki_izq", "pausa", "pausa", 60, 200)],
        "individual": [Trozo("entran_y_saludan", lambda r, t: r[M.MODO] & 1 and r[M.RONDA] == 1, 560, corre, cola=60),
                       Trozo("combate_individual", ronda(1), ind[1] - 900, antes=30), Trozo("raton", lambda r, t: r[M.OSCURO] == 1, 420, antes=20), Trozo("gato", lambda r, t: r[M.OSCURO] == 2, 420, antes=20),
                       Trozo("perro", lambda r, t: r[M.OSCURO] == 3, 420, antes=20), Trozo("gana_y_cuenta", desde(ind[1] - 90), 900, lambda r, t: r[M.RONDA] == 2),
                       Trozo("a_oscuras", ronda(6), 780, antes=60), Trozo("vuelve_la_luz", desde(ind[6] - 60), 1900, lambda r, t: r[M.RONDA] == 7 and r[M.MODO] & 0x20, cola=60),
                       Trozo("pierde_y_final", desde(pierde - 90), 1100, lambda r, t: t > pierde + 60 and not r[M.MODO] & 1)],
        "equipos": [Trozo("combate_por_equipos", corre, eq[1] - 500, antes=60), Trozo("entra_otro", desde(eq[1] - 60), 900, lambda r, t: t > eq[1] + 300 and corre(r, t)),
                    Trozo("pierde_un_luchador", desde(eq[3] - 90), 700, lambda r, t: t > eq[3] + 300 and corre(r, t)), Trozo("gana_al_equipo", desde(eq[6] - 90), 1100, lambda r, t: r[M.RONDA] == 4)],
        "dos": [Trozo("final_gana_el_2", desde(fin1 - 90), 1500, lambda r, t: t > fin1 + 60 and not r[M.MODO] & 1)],
        "dos_equipos": [Trozo("prorroga", desde(8389 - 200), 800, antes=0), Trozo("final_gana_el_1", desde(fin2 - 90), 1700, lambda r, t: t > fin2 + 60 and not r[M.MODO] & 1)],
        "pierde_a_oscuras": [Trozo("final_a_oscuras", desde(cuando("pierde_a_oscuras", "sin tocar nada")[0] - 90), 1100, lambda r, t: t > osc + 60 and not r[M.MODO] & 1)],
        "menus": [Trozo("eligiendo", desde(cuando("menus", "menu")[0] - 10), 1000, lambda r, t: r[M.MODO] & 1)],
        "chica": [Trozo("final_chica", desde(ch - 90), 1500, lambda r, t: t > ch + 60 and not r[M.MODO] & 1)],
        "larga": [Trozo("ronda_99_y_0", desde(cuando("larga", "combate", 89)[0] - 120), 1900, lambda r, t: r[M.RONDA] == 0 and r[M.MODO] & 0x20, cola=60)],
    }


def main(carpeta, *cuales):
    os.makedirs(carpeta, exist_ok=True)
    n = sum(rueda(p, t, carpeta) for p, t in escenas().items() if not cuales or p in cuales)
    print(n, "cuadros pintados desde la ROM, ninguno distinto de la VRAM del cartucho")


if __name__ == "__main__":
    main(*sys.argv[1:])
