# Under the hood

## Rebuilding the ROM

The image is not distributed. With yours in the root as `kendo.rom` (32,768 bytes, sha1 `f9e9a6e517ee0b9b3147abb6144b31ed2ca8dbda`):

    make comprueba    # the sha256 of the dump
    make              # the listing, the byte for byte rebuild and the checks
    make test         # the tests (the ones on the game need gcc and an MSX BIOS)
    make web          # the pages, with Jekyll

The listing, the names and the comments are in Spanish.

## The figures

| | |
|---|---|
| bytes | 32,768 |
| of which, code | 14,440 |
| and data, named | 18,328 |
| unidentified bytes | 0 |
| instructions | 6,912 |
| commented instructions | 3,564 (51.6%) |
| routines and labels | 827 |

## The checks

In **thirteen games**, the screen painted from the ROM and that of the cartridge running: 0 bytes of difference. The longest one alone is 346,018 frames.

The pace is measured on our emulator, not on an MSX.

## How the fighters are made

**They are not sprites**: they are part of the background, 3 or 4 squares wide by 6 high. Only the sword is a sprite, or two. The opponent's clothes change colour on the fly, while being copied.

## The relatives

The sound engine shares nearly half with Champion Ice Hockey, Doki Doki Penguin Land, Zoom 909 and Bank Panic, all by Sega. It also carries the four bytes that silence a chip the MSX does not have.

## The memory

| Zone | What is there |
|---|---|
| 0xE000 | which kind of game it is |
| 0xE00A | the level |
| 0xE010 | the minutes and the seconds |
| 0xE049 | the opponents beaten: the clothes |
| 0xE04E | the toughness |
| 0xE058 | whether the next fight is in the dark |
| 0xE100 | the fighter on the right |
| 0xE140 | the one on the left |
| 0xE203 | the points |
