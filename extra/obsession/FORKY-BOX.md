# obsession-logout — Forky-Box verzija

Prozor za izlaz (Super + x, meni Exit). Izvorni program: **obsession** 20140608,
Fabrice Thiroux (<https://bitbucket.org/fabriceT/obsession>), GPL-3+; deo koda potiče iz
lxsession-logout (LXDE), GPL-2+. Licenca: `COPYING`, Debianov opis autora: `patches/debian-copyright`.

## Zašto fork

Debian je u verziji 20140608-4 (17.11.2025, bug #967665) prebacio obsession sa GTK2 na GTK3,
jer GTK2 odlazi iz Debiana 14 (Forky). Taj prevod samo uključuje `ENABLE_GTK3`, a kod i dalje
crta pozadinu preko GTK2 signala `expose_event`, koji u GTK3 ne postoji. Rezultat: umesto
zatamnjene radne površine ekran je potpuno crn, a iza dugmadi nema tamne ploče.

## Šta je ovde

Izvorni kod 20140608 sa primenjenim zakrpama iz `patches/`:

| Zakrpa | Odakle | Šta radi |
|---|---|---|
| 0001, 0002, 0003 | Debian 20140608-4 | čišćenje, cross build, GTK3 |
| 0004 | Forky-Box | GTK3: pozadina preko signala `draw`, ploča u boji teme (`@theme_bg_color`), **Esc zatvara prozor** |

`config.h` ima `PREFIX "/usr"`, pa program koristi slike dugmadi i prevode iz Debianovog paketa
`obsession` (`/usr/share/obsession/images`, `/usr/share/locale`). Taj paket zato ostaje
instaliran, a ovaj program ide u `/usr/local/bin/obsession-logout`, koji je u PATH-u ispred
`/usr/bin`.

## Prevođenje

`scripts/build_obsession.sh` (poziva ga `forky-box.sh`): privremeno instalira alate i -dev
pakete, prevede samo `obsession-logout`, instalira ga i ukloni pakete koje je sam dodao.
Isti program radi i na Trixie-ju i na Forky-ju (libgtk-3.so.0), pa prelaz Trixie → Forky ne
traži ništa.

Kad Debian ispravi svoj paket, ova verzija može da se ukloni:
`sudo rm /usr/local/bin/obsession-logout`.
