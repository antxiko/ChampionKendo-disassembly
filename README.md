# Champion Kendo - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Champion Kendo** (Sega / Pony Canyon, 1986) for the MSX, a 32 KB cartridge.

- **100 %** of the binary explained: 14,440 bytes of code and 18,328 of named data; not one byte unassigned.
- **51.6 %** of the instructions commented, 827 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- At what distance each blow scores and what beats what: [THE BLOWS](docs/THE-BLOWS.md). How often the computer gets it right at each level: [THE OPPONENT](docs/THE-OPPONENT.md).
- The mouse, the cat, the dog and the fight in the dark: [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on an MSX emulated by us.

The site: <https://antxiko.github.io/ChampionKendo-disassembly/>
(in Spanish: <https://antxiko.github.io/ChampionKendo-disassembly/es/>).

## Rebuilding it

The image of the original is not distributed. Put yours in the root as `kendo.rom` (sha1 `f9e9a6e5...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
