#!/usr/bin/env python3
"""Juega solo con las teclas. Para decidir prueba cada golpe y cada parada en una copia de la maquina y se queda con lo que sale bien; lo que se
guarda es que teclas habia apretadas y desde que cuadro, y al repetirla no se copia ni se toca nada.

    jugador.py nombre            busca la partida y la deja en tools/partidas/<nombre>.json
    jugador.py nombre repite     la repite y cuenta como acaba

Un golpe es una direccion y el boton de atacar (espacio) a la vez; una parada, la direccion y GRAPH. El programa solo mira las teclas en el
cuadro en que cambian (0x4431), asi que cada orden son dos cuadros apretada y luego nada.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import maquina as M  # noqa: E402

CARPETA = os.path.join(M.AQUI, "partidas")
GOLPES = ("arriba", "abajo", "izquierda", "derecha")                   # men, do, kote y tsuki
PUNTO_DER, PUNTO_IZQ, PARA_IZQ, PARA_DER = 0x7CB1, 0x7DC9, 0x7C69, 0x7D7F     # puntua el de la derecha, el de la izquierda; para uno, para el otro
LUCHA, OTRA_VEZ = 0x44A6, 0x40A8                                       # una vuelta del combate; el juego ha acabado


class Partida:
    def __init__(self, m, **como):
        self.m, self.teclas, self.sucesos, self.como = m, [], [], como

    def pon(self, *que):
        """Cambia las teclas justo al empezar el cuadro siguiente, y lo apunta."""
        self.m.cuadros(1)
        self.teclas.append((self.m.cuadro, list(que)))
        self.m.pulsa(*que)

    def anda(self, n, *paradas):
        return self.m.hasta(*paradas, tope=n) if paradas else self.m.cuadros(n)

    def toca(self, *que, dura=4):
        self.pon(*que)
        self.anda(dura)
        self.pon()
        self.anda(dura)

    # ------------------------------------------------------------ los menus
    def empieza(self):
        """El recorrido de Maquina.empieza, apuntando las teclas."""
        c, m = self.como, self.m
        assert m.hasta(0x482C) is not None
        self.anda(20 + c.get("espera", 0))
        self.toca(str(c.get("jugadores", 1)))
        assert m.hasta(0x48A8) is not None
        self.anda(4)
        if c.get("individual", True):
            self.toca("abajo")
            self.anda(45)                                                  # 0x478D: la espera del menu, que no mira las teclas
        if c.get("jugadores", 1) == 1:
            self.toca("espacio")
            self.anda(45)
            for _ in range(c.get("nivel", 1) - 1):
                self.toca("abajo")
                self.anda(45)
        self.pon("espacio")
        assert m.hasta(0x4110) is not None
        self.pon()

    # ------------------------------------------------------------ probar
    def prueba(self, *que, n=46, mas=()):
        """Que pasa si ahora se aprieta eso dos cuadros y luego nada: la direccion por la que se resuelve, o None."""
        m = self.m
        e = m.guarda_corto()
        if que:
            m.cuadros(1)
            m.pulsa(*que)
            r = m.hasta(PUNTO_DER, PUNTO_IZQ, PARA_IZQ, PARA_DER, *mas, tope=3)
            m.pulsa()
            n -= 3
        else:
            r = None
        r = r or m.hasta(PUNTO_DER, PUNTO_IZQ, PARA_IZQ, PARA_DER, *mas, tope=n)
        m.recupera_corto(e)
        return r

    def busca(self, orden, lado=1):
        """Teclas para este momento. Primero, no encajar; luego, el primer golpe de `orden` que llegue."""
        t = (lambda *q: q) if lado == 1 else (lambda *q: tuple(M.TECLAS_2[x] for x in q))
        mio, suyo, para = (PUNTO_DER, PUNTO_IZQ, PARA_DER) if lado == 1 else (PUNTO_IZQ, PUNTO_DER, PARA_IZQ)
        nada = self.prueba()
        if nada in (suyo, None):
            for g in orden:
                if self.prueba(*t(g, "espacio")) == mio:
                    return t(g, "espacio")
        if nada == suyo:
            for g in GOLPES:
                if self.prueba(*t(g, "graph")) == para:
                    return t(g, "graph")
            todo = [(self.prueba(*t(g, x)), g, x) for x in (("graph", "espacio") if orden else ("graph",)) for g in GOLPES]
            for quiero in ((None, para), (mio,) if orden else ()):                      # ni parandolo: al menos, que no llegue
                for a, g, x in todo:
                    if a in quiero:
                        return t(g, x)
        return ()

    # ------------------------------------------------------------ un combate
    def combate(self, orden=GOLPES, ultimo=None, reserva=34, entera=False, segura=True, lado=1, tope=0):
        """Hasta que acabe. `orden`: los golpes por preferencia (ninguno, solo se cubre), o una funcion que los da. `ultimo`: el golpe
        que lo gana no se da hasta que queden esos segundos (al rival se le deja en `reserva` de energia: fallar tambien le cansa) y, si `entera`, hasta tener toda la energia. `segura`: si se cubre. `lado`: que luchador lleva; el otro, a dos jugadores, no
        hace nada. `tope`: cuadros como mucho. Devuelve 0xE00D: 1, gana el de la derecha; 2, el otro; 0, empate."""
        m, r, fin = self.m, self.m.mem, self.m.cuadro + tope
        yo, otro = (M.DER, M.IZQ) if lado == 1 else (M.IZQ, M.DER)
        while True:
            a = self.anda(3000, LUCHA, 0x7AFC, 0x7B35, 0x7B37, OTRA_VEZ)
            if a is None or a == OTRA_VEZ:
                return a and 0
            if a != LUCHA:
                self.anda(1)
                return r[M.GANA]
            if tope and m.cuadro >= fin:
                return None
            if r[M.MODO] & 0x20 == 0 or r[yo + M.TIRA] or r[yo + M.CUBRE] or m.cuadro & 1:
                continue
            quiere = orden(r) if callable(orden) else orden
            quedan = r[M.MINUTO] * 60 + (r[M.SEGUNDOS] >> 4) * 10 + (r[M.SEGUNDOS] & 15)
            if ultimo is not None and (quedan > ultimo or entera and r[yo + M.ENERGIA] < 80) and (r[otro + M.ENERGIA] <= reserva if r[M.MODO] & 8 else r[yo + M.PUNTOS]):
                quiere = ()
            t = self.busca(quiere, lado) if segura or quiere else ()
            if t:
                self.pon(*t)
                a = self.anda(2, 0x7AFC, 0x7B35, 0x7B37)
                self.pon()
        return None

    def apunta(self, *que):
        r = self.m.mem
        self.sucesos.append((self.m.cuadro, *que, r[M.RONDA], self.m.puntos(), r[M.DER + M.ENERGIA], r[M.IZQ + M.ENERGIA], r[M.MINUTO], r[M.SEGUNDOS], r[M.OSCURO]))
        print(*self.sucesos[-1], flush=True)

    def guarda(self, nombre, **mas):
        os.makedirs(CARPETA, exist_ok=True)
        with open(os.path.join(CARPETA, nombre + ".json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump({"como": self.como, "fin": self.m.cuadro, **mas, "teclas": self.teclas, "sucesos": self.sucesos}, f, separators=(",", ":"))


def lee(nombre):
    with open(os.path.join(CARPETA, nombre + ".json"), encoding="utf-8") as f:
        return json.load(f)


def repite(m, nombre, hasta=None):
    """La partida entera desde que se enciende el ordenador, cuadro a cuadro, sin tocar nada mas que las teclas."""
    p = lee(nombre)
    cola = list(p["teclas"])
    m.enciende()
    fin = hasta or p["fin"]
    while m.cuadro < fin:
        a = m.hasta(M.CUADRO, tope=(cola[0][0] if cola else fin) - m.cuadro)
        if a is None and cola:                                         # el principio justo del cuadro en que se toco una tecla
            m.pulsa(*cola.pop(0)[1])
        if a is not None:
            yield p


# ---------------------------------------------------------------- las partidas
def kote_do_kote(r):
    """Kote, do y kote seguidos hacen cruzar al primero (0x816F): 0xE24E lleva la cuenta."""
    return GOLPES if r[0xE24A] else ("abajo",) if r[0xE24E] == 1 else ("izquierda",)


def intenta(p, i, *planes, quiero=lambda p, g: g == 1):
    """Juega el combate con el primer plan que lo deje como se quiere; si no sale, vuelve al principio del combate y prueba el siguiente."""
    e, n, k = p.m.guarda_corto(), len(p.teclas), len(p.sucesos)
    for plan in planes + tuple({"orden": o} for o in (("arriba", "abajo"), ("izquierda", "abajo"), ("derecha",), ("abajo", "izquierda"))):
        g = p.combate(**plan)
        if quiero(p, g):
            p.apunta("combate", i, g)
            return g
        print("   no", plan, g, p.m.mem[M.DER + M.ENERGIA], p.m.mem[M.IZQ + M.ENERGIA], "%x:%02x" % (p.m.mem[M.MINUTO], p.m.mem[M.SEGUNDOS]))
        p.m.recupera_corto(e)
        del p.teclas[n:], p.sucesos[k:]
    raise AssertionError("combate %d" % i)


NOCHE = [{"ultimo": u, "orden": o} for u in (9, 8, 7, 6, 5) for o in (GOLPES, ("derecha", "arriba", "abajo"), ("izquierda", "arriba"))]


def de_noche(p, g):
    """Ganado en los nueve ultimos segundos: el siguiente es a oscuras (0x4163)."""
    r = p.m.mem
    return g == 1 and not r[M.MINUTO] and 1 <= r[M.SEGUNDOS] <= 9


def entero(p, g):
    """Ganado con toda la energia y menos de 1:30 en el reloj: en el siguiente cruza el gato (0x7B04)."""
    r = p.m.mem
    return g == 1 and r[M.DER + M.ENERGIA] == 80 and (not r[M.MINUTO] or r[M.SEGUNDOS] < 0x30)


def individual(p):
    """Un jugador, combate individual, desde el nivel 1: sale todo lo que puede cruzar la sala, el combate a oscuras, y al final pierde."""
    planes = {1: {"orden": kote_do_kote}}
    for i in range(1, 16):
        if i == 2:
            intenta(p, i, *[{"ultimo": u, "entera": True} for u in range(85, 60, -3)], quiero=entero)
        elif i == 3:
            intenta(p, i, *[{"ultimo": u, "reserva": 60} for u in range(52, 20, -3)], quiero=lambda p, g: g == 1 and not p.m.mem[M.MINUTO])
        elif i == 5:
            intenta(p, i, *NOCHE, quiero=de_noche)
        else:
            intenta(p, i, planes.get(i, {}), {})
    pierde(p)


def pierde(p):
    """Se deja ganar, y sigue hasta que el juego vuelve al rotulo de Sega."""
    while True:
        g = p.combate(orden=(), segura=False)
        p.apunta("sin tocar nada", 0, g)
        if g == 2 and (p.m.mem[M.MODO] & 8 or p.m.mem[M.CAEN_DER] >= 4):
            break
    assert p.m.hasta(OTRA_VEZ, tope=9000)
    p.apunta("fin", 0, 0)
    p.anda(400)


def larga(p):
    """Lo mismo, 105 combates: de RD. 99 se pasa a RD. 0."""
    for i in range(1, 106):
        intenta(p, i, {"ultimo": 12} if i % 3 == 0 else {}, {})
    pierde(p)


def equipos(p):
    """Un jugador, por equipos: gana a dos equipos de cinco, perdiendo dos luchadores por el camino, y luego pierde."""
    n = 0
    while p.m.mem[M.VICTORIAS] < 2:
        n += 1
        g = p.combate(orden=(), segura=False) if n in (3, 9) else p.combate(ultimo=20 if n in (5, 6) else None)
        p.apunta("combate", n, g)
    pierde(p)


def dos(p):
    """Dos jugadores, individual: gana el 2, que solo aprieta teclas suyas."""
    p.apunta("combate", 1, p.combate(lado=2))
    assert p.m.hasta(OTRA_VEZ, tope=9000)
    p.anda(400)


def dos_equipos(p):
    """Dos jugadores, por equipos: se turnan hasta que uno se queda sin gente. Uno de los combates se deja empatar dos veces."""
    p.apunta("empate", 1, p.combate(orden=(), segura=False))
    p.apunta("empate", 1, p.combate(orden=(), segura=False))
    for i in range(1, 10):
        g = p.combate(lado=1 + (i % 2))
        p.apunta("combate", i, g)
        if max(p.m.mem[M.CAEN_DER], p.m.mem[M.CAEN_IZQ]) >= 4:
            break
    while p.anda(3000, OTRA_VEZ, LUCHA) != OTRA_VEZ:
        g = p.combate()
        p.apunta("combate", 0, g)
    p.anda(400)


def espera_que(p, bien, *que, tope=1500):
    """Deja andar a los dos hasta que apretar eso acabe en una de las direcciones de `bien`, y entonces lo aprieta."""
    m = p.m
    fin = m.cuadro + tope
    while m.cuadro < fin:
        assert p.anda(3000, LUCHA) is not None
        r = m.mem
        if r[M.MODO] & 0x20 and not any(r[f + c] for f in (M.DER, M.IZQ) for c in (M.TIRA, M.CUBRE)) and p.prueba(*que, mas=bien) in bien:
            p.pon(*que)
            p.anda(2)
            p.pon()
            return
    raise AssertionError(que)


def golpes(p):
    """Dos jugadores, individual: cada golpe por cada lado, cada parada, un fallo y un choque. Con las teclas de los dos."""
    m = p.m
    dos = lambda *q: tuple(M.TECLAS_2[x] for x in q)                   # noqa: E731

    def acaba(t):
        a = p.anda(90, PUNTO_DER, PUNTO_IZQ, PARA_DER, PARA_IZQ, 0x7D53, 0x7E40, 0x7F02, 0x7F1F, 0x7E5C)
        p.apunta(t, 0, a or 0)
        p.anda(150)
    n = ("men", "do", "kote", "tsuki")

    def para(i, lado):
        g = GOLPES[i]
        tira, cubre, bien = ((g, "espacio"), dos(g, "graph"), PARA_IZQ) if lado == 1 else (dos(g, "espacio"), (g, "graph"), PARA_DER)
        espera_que(p, (PUNTO_DER, PUNTO_IZQ), *tira)
        while p.prueba(*cubre) != bien:
            p.anda(1)
            assert m.mem[(M.DER if lado == 1 else M.IZQ) + M.TIRA] < 29, "no se puede parar"
        p.pon(*cubre)
        p.anda(2)
        p.pon()
        acaba("para_%s_%d" % (n[i], lado))
    for i in range(4):
        espera_que(p, (PUNTO_DER,), GOLPES[i], "espacio")
        acaba("da_%s_1" % n[i])
        para(i, 2)
        if i < 3:
            espera_que(p, (PUNTO_IZQ,), *dos(GOLPES[i], "espacio"))
            acaba("da_%s_2" % n[i])
        para(i, 1)
        if i == 0:
            espera_que(p, (0x7D53,), "arriba", "espacio")
            acaba("falla")
        if i == 1:
            espera_que(p, (PUNTO_DER,), "arriba", "espacio")
            p.pon(*dos("arriba", "espacio"))
            p.anda(2)
            p.pon()
            acaba("a_la_vez")


def tsuki_izq(p):
    """Dos jugadores, por equipos: el tsuki del de la izquierda, y una pausa."""
    espera_que(p, (PUNTO_IZQ,), *(M.TECLAS_2[x] for x in ("derecha", "espacio")))
    a = p.anda(60, PUNTO_IZQ)
    p.apunta("da_tsuki_2", 0, a or 0)
    p.anda(400)
    p.toca("stop")
    p.apunta("pausa", 0, 0)
    p.anda(120)
    p.toca("stop")
    p.anda(200)


def chica(p):
    """Un jugador que pierde cuando la ultima cifra de los segundos es la de los millares de sus puntos (0x6227)."""
    r = p.m.mem
    while not r[M.MODO] & 0x20:
        p.anda(1)
    e, n = p.m.guarda_corto(), len(p.teclas)
    for tope, orden in [(t, (o,)) for t in range(100, 1900, 150) for o in GOLPES]:
        p.combate(tope=tope, orden=orden)
        if p.combate(orden=(), segura=False) == 2 and r[M.SEGUNDOS] & 15 == r[0xE204] & 15:
            p.apunta("pierde", tope, 2)
            assert p.m.hasta(OTRA_VEZ, tope=9000)
            p.apunta("fin", 0, 0)
            p.anda(200)
            return
        p.m.recupera_corto(e)
        del p.teclas[n:]
    raise AssertionError("no sale")


def muestra(p):
    """Nadie toca nada: rotulo, titulo, muestra y otra vez."""
    p.anda(3000)


def pierde_a_oscuras(p):
    """Un jugador: gana el primero en los nueve ultimos segundos y pierde el segundo, a oscuras."""
    intenta(p, 1, *NOCHE, quiero=de_noche)
    pierde(p)


def empate(p):
    """Dos jugadores, individual: nadie toca nada hasta 0:00, y en la prorroga gana el 1."""
    p.apunta("empate", 1, p.combate(orden=(), segura=False))
    p.anda(900)
    p.apunta("combate", 1, p.combate())
    assert p.m.hasta(OTRA_VEZ, tope=9000)
    p.anda(100)


def menus(p):
    """Se salta el rotulo, sale de la muestra con un boton, da la vuelta a los niveles y deja que el tiempo elija."""
    m = p.m
    p.anda(20)
    p.toca("espacio")
    assert m.hasta(0x482C) is not None
    p.apunta("titulo", 0, 0)
    while not m.mem[M.MODO] & 0x20:
        p.anda(1)
    p.anda(200)
    p.toca("espacio")
    assert m.hasta(0x482C) is not None
    p.apunta("de la muestra al titulo", 0, 0)
    p.anda(30)
    p.toca("1")
    assert m.hasta(0x48A8) is not None
    p.anda(4)
    p.apunta("menu", 0, 0)
    for q in ("abajo", "abajo", "abajo"):
        p.toca(q)
        p.anda(45)
    while m.mem[M.CLASE] < 0x80:                                       # la clase, por tiempo
        p.anda(1)
    p.anda(45)
    for q in ("arriba", "arriba", "abajo", "abajo"):
        p.toca(q)
        p.anda(45)
    assert m.hasta(0x4110, tope=2000) is not None                      # y el nivel tambien
    p.apunta("a jugar", 0, 0)
    p.anda(400)


PARTIDAS = {"pierde_a_oscuras": (pierde_a_oscuras, {"espera": 5}), "empate": (empate, {"jugadores": 2}), "menus": (menus, None), "golpes": (golpes, {"jugadores": 2}), "tsuki_izq": (tsuki_izq, {"jugadores": 2, "individual": False}), "chica": (chica, {"nivel": 6}), "muestra": (muestra, None),
            "individual": (individual, {}), "larga": (larga, {"nivel": 6, "espera": 7}), "equipos": (equipos, {"individual": False, "nivel": 2}),
            "dos": (dos, {"jugadores": 2}), "dos_equipos": (dos_equipos, {"jugadores": 2, "individual": False}), "pierde": (pierde, {"nivel": 6, "espera": 3})}


def juega(nombre):
    f, como = PARTIDAS[nombre]
    m = M.Maquina()
    m.enciende()
    p = Partida(m, **(como or {}))
    if como is not None:
        p.empieza()
    f(p)
    p.pon()
    p.guarda(nombre)


if __name__ == "__main__":
    if sys.argv[2:] == ["repite"]:
        m = M.Maquina()
        for _ in repite(m, sys.argv[1]):
            pass
        print(m.cuadro, "cuadros; ronda", m.mem[M.RONDA], "puntos", m.puntos(), m.puntos(2))
    else:
        juega(sys.argv[1])
