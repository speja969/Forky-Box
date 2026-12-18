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
| 0005 | Forky-Box | slova 12 pt, žuta `#f4ea07` (kao conky); ikonice iz teme ikonica, sve 28 px (`system-reboot` i `system-suspend-hibernate`, a slike iz paketa obsession samo kao rezerva); red za grešku skriven dok greške nema |
| 0006 | Forky-Box | prikazuju se samo radnje koje logind dozvoljava (`yes` ili `challenge`); originalna provera `g_strcmp0(s, "yes") \|\| g_strcmp0(s, "challenge")` bila je tačna za svaki odgovor, pa su se prikazivala i dugmad koja ne rade (npr. Hibernate bez dovoljno velikog swap-a) |
| 0007 | Forky-Box | dugme sa fokusom (ono što radi Enter) jasno istaknuto: pozadina `#5c6375`, žuti okvir 1 px i žuti sjaj, podebljana slova u svetloj limun boji `#fff59d`; dugme pod mišem dobija samo limun slova (bez sjaja), pa se ne meša sa dugmetom za Enter |

`config.h` ima `PREFIX "/usr"`, pa program koristi slike dugmadi i prevode iz Debianovog paketa
`obsession` (`/usr/share/obsession/images`, `/usr/share/locale`). Taj paket zato ostaje
instaliran, a ovaj program ide u `/usr/local/bin/obsession-logout`, koji je u PATH-u ispred
`/usr/bin`.

## Izgled

Podrazumevane vrednosti su na početku `obsession-logout.c` (`FB_FONT_SIZE`, `FB_TEXT_COLOR`,
`FB_HOVER_COLOR`, `FB_FOCUS_BG`, `FB_FOCUS_BORDER`, `FB_FOCUS_GLOW`, `FB_ICON_PX`). Slova i dugme sa
fokusom mogu da se promene i bez ponovnog prevođenja, u `~/.config/gtk-3.0/gtk.css` (ima prednost nad
programom; važi od sledećeg otvaranja prozora). Ako se menja boja slova, treba navesti i redove za
`:hover`/`:focus`, inače i dugme sa fokusom dobija novu boju:

```css
#obsession-panel label { font-size: 13pt; color: #4cd472; }
#obsession-panel button:hover label, #obsession-panel button:focus label { color: #ffffff; }
#obsession-panel button:focus { background-color: #5294e2; border-color: #ffffff;
                                box-shadow: 0 0 6px 1px alpha(#ffffff, 0.6); }
```

Veličina ikonica se menja samo u `FB_ICON_PX` (pa `sudo ./scripts/build_obsession.sh`).

## Koje dugme se prikazuje

Shutdown, Reboot, Suspend i Hibernate samo kad logind kaže `yes` ili `challenge` (radnja posle
unosa lozinke). Provera ručno: `busctl call org.freedesktop.login1 /org/freedesktop/login1
org.freedesktop.login1.Manager CanHibernate` (isto `CanPowerOff`, `CanReboot`, `CanSuspend`);
odgovor `na` ili `no` znači da dugmeta nema. Switch User se prikazuje uz LightDM (`dm-tool`).

## Prevođenje

`scripts/build_obsession.sh` (poziva ga `forky-box.sh`): privremeno instalira alate i -dev
pakete, prevede samo `obsession-logout`, instalira ga i ukloni pakete koje je sam dodao.
Isti program radi i na Trixie-ju i na Forky-ju (libgtk-3.so.0), pa prelaz Trixie → Forky ne
traži ništa.

Kad Debian ispravi svoj paket, ova verzija može da se ukloni:
`sudo rm /usr/local/bin/obsession-logout`.
