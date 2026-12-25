#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Champion Kendo'
EDITOR = 'Sega'
ANIO = 1986
REPOSITORIO = 'https://github.com/antxiko/ChampionKendo-disassembly'
SHA1 = 'f9e9a6e517ee0b9b3147abb6144b31ed2ca8dbda'
TAM = 32768
CODIGO = 14440
DATOS = 18328
RUTINAS = 827
INSTRUCCIONES = 6912
COMENTARIOS = 3564


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Champion Kendo</em> es un juego de Sega de 1986 para MSX. Todos los derechos sobre el juego siguen siendo de sus '
       'titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen del original no se '
       'distribuye.',
 'en': '<em>Champion Kendo</em> is a 1986 Sega game for the MSX. All rights in the game remain with their holders. This is '
       'preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Champion Kendo - desensamblado comentado',
        'claim': 'Kendo, la esgrima japonesa. Los luchadores andan solos, y t&uacute; decides <b>cu&aacute;ndo y c&oacute;mo '
                 'golpear</b>: aqu&iacute; est&aacute; a qu&eacute; distancia punt&uacute;a cada golpe. Y sus secretos: <b>un '
                 'rat&oacute;n, un gato y un perro</b> que multiplican los puntos, <b>un combate a oscuras</b> que los '
                 'multiplica por diez, y qui&eacute;n hay a veces debajo del casco.',
        'ficha': ['Sega - <b>(c) 1986</b>',
                  'editado por <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Volcado <b>f9e9a6e5...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro. Los combates est&aacute;n jugados solo con las teclas.'},
 'en': {'titulo': 'Champion Kendo - commented disassembly',
        'claim': 'Kendo, Japanese fencing. The fighters walk on their own, and you decide <b>when and how to strike</b>: here is '
                 'the distance at which each blow scores. And its secrets: <b>a mouse, a cat and a dog</b> that multiply the '
                 'points, <b>a fight in the dark</b> that multiplies them by ten, and who is sometimes under the helmet.',
        'ficha': ['Sega - <b>(c) 1986</b>',
                  'published by <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Dump <b>f9e9a6e5...</b>'],
        'aviso': '<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or '
                 '<b>running it</b> on an emulator of ours. The fights are played with the keys alone.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'the four kinds of game, the controls and the energy',
   'las cuatro partidas, los controles y la energ&iacute;a'),
  ('THE-BLOWS.html',
   'LOS-GOLPES.html',
   'The blows',
   'Los golpes',
   'what each one is worth, from how far it lands and how to block it',
   'cu&aacute;nto vale cada uno, desde d&oacute;nde llega y c&oacute;mo se para'),
  ('THE-OPPONENT.html',
   'EL-RIVAL.html',
   'The opponent',
   'El rival',
   'how the computer fights and what changes with the level',
   'c&oacute;mo pelea el ordenador y qu&eacute; cambia con el nivel'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'The pictures',
   'Los dibujos',
   'the hall, the fighters, the judge and the crowd',
   'la sala, los luchadores, el juez y el p&uacute;blico'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'the four tunes and the effects, in MP3',
   'las cuatro m&uacute;sicas y los efectos, en MP3'),
  ('THE-TEXTS.html',
   'LOS-TEXTOS.html',
   'The texts',
   'Los textos',
   'all of them, in Japanese and translated',
   'todos, en japon&eacute;s y traducidos')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the three animals, the fight in the dark, the girl who never appears and a wrong byte',
   'los tres animales, el combate a oscuras, la chica que no sale y un byte equivocado')],
 [('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   'rebuilding the ROM, the figures and the memory',
   'rehacer la ROM, las cifras y la memoria')]]

VIEJAS = {}

LOGOTIPO = 'titulo.png'
