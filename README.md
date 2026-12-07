## **Forky-Box**
### *Debian Forky (testing) sa Openbox WM*

Naslednik projekta [Bullseye_Box](https://github.com/speja969/Bullseye_Box): isti lagani Openbox
desktop, isti programi (ili najbliže zamene tamo gde stari više ne postoje), prilagođen Debianu 14
„Forky“ i očišćen od grešaka iz starog repozitorijuma. Spisak svih izmena je u [IZMENE.md](IZMENE.md).

![Forky-Box](docs/screenshot.jpg)

---

## Instalacija

### 1. Debian ISO

Od Debiana 12 zvanični ISO već sadrži firmware, pa nije potreban poseban „non-free“ ISO.
Izaberi jedan od dva puta:

* **A) Preporučeno:** stabilni Debian 13 „Trixie“ netinst sa
  <https://www.debian.org/distrib/netinst>. Skripta posle sama prebacuje sistem na Forky
  (pita pre toga). Stabilni instaler je pouzdaniji od testing instalera.
* **B)** Testing netinst (nedeljni build):
  <https://cdimage.debian.org/cdimage/weekly-builds/amd64/iso-cd/debian-testing-amd64-netinst.iso>

### 2. Instalacija Debiana

1. Pomoću Rufusa, Etchera ili Ventoya napraviti butabilni USB.
1. Instalirati na odabranu particiju metodom INSTALL ili GRAPHICAL INSTALL.
1. Izostaviti _ROOT_ lozinku, tako da _USER_ automatski dobije _SUDO_ ovlašćenja.
1. Na pitanje koje grafičko okruženje da se instalira (_Tasksel_) ne izabrati nijedno.
   Ostaviti štiklirano samo _SSH server_ i _standard system utilities_.
1. Posle restarta butuje se u konzolu (_TTY_), gde se unose korisničko ime i lozinka.

### 3. Forky-Box

```bash
sudo apt update && sudo apt install git
git clone https://github.com/speja969/Forky-Box.git
cd Forky-Box
sudo ./forky-box.sh
sudo reboot
```

Nije potreban `chmod 777`. Skripta se pokreće iz fascikle u koju je klonirana, ma gde ona bila.

Na početku skripta postavi nekoliko pitanja (kancelarijski paket, prelazak sa Trixie na Forky,
dodatne teme, mobilni modem), pa dalje radi sama. Tokom instalacije Microsoft fontova pojaviće se licenca:
strelicama izaberi `<Ok>` i `<Yes>`. Zapisnik instalacije je u `/var/log/forky-box-install.log`.

Posle restarta pojavljuje se LightDM. Prijavi se i dobijaš Openbox sesiju.

### Opcije skripte

| Opcija | Šta radi |
|---|---|
| `-y`, `--yes` | bez pitanja, prihvata podrazumevane odgovore |
| `--office=wps` / `libreoffice` / `none` | izbor kancelarijskog paketa |
| `--upgrade-to-forky` | na Trixie sistemu prelazi na Forky bez pitanja |
| `--no-doublecmd` | ne dodaje upstream repozitorijum za Double Commander |
| `--extra-themes` | instalira i DT Dark temu i addy kolekcije tema |
| `--modem` | zadržava ModemManager (3G/4G/5G modem); bez ove opcije se isključuje |
| `-h`, `--help` | pomoć |

Skripta može da se pokrene ponovo, na primer posle izmene `packages.list`. Pre izmene postojećih
podešavanja pravi rezervne kopije sa nastavkom `.forky-bak-DATUM` (za fajlove iz
`/etc/apt/sources.list.d` i sličnih fascikli u `/var/backups/forky-box`).

---

## WPS Office ili LibreOffice

WPS Office nije u Debianu, a direktni linkovi za preuzimanje se menjaju sa svakim izdanjem.
Zbog toga je link u Bullseye_Box-u prestao da radi.

* **WPS:** na <https://www.wps.com/office/linux/> preuzmi „Deb Package“ u `~/Downloads`, pa pokreni
  `sudo ./scripts/install_wps_office.sh`. Skripta instalira i fontove koji WPS-u nedostaju.
  Ako je `.deb` već u `~/Downloads` kad pokreneš `forky-box.sh`, WPS je podrazumevani izbor.
* **LibreOffice:** instalira se iz Debiana, zajedno sa srpskim prevodom i rečnikom.

Openbox meni dobija stavke za paket koji izabereš.

## Double Commander

Double Commander je izbačen iz Forky-ja zbog zavisnosti od GTK2. Skripta ga zato instalira iz
**zvaničnog upstream repozitorijuma** (openSUSE Build Service, `home:Alexx2000`), u Qt6 verziji.
Repozitorijum je potpisan ključem i pinovan, pa iz njega dolaze samo paketi Double Commandera.
Kad se Double Commander vrati u Debian:

```bash
sudo ./scripts/install_doublecmd.sh --remove
sudo apt install doublecmd-qt
```

---

## Prečice na tastaturi

| Prečica | Radnja | | Prečica | Radnja |
|---|---|---|---|---|
| `Win + m` | dmenu (pokretanje programa) | | `Win + d` | prikaži radnu površinu |
| `Win + r` | gmrun | | `Win + l` | zaključaj ekran |
| `Win + Space` | Openbox meni | | `Win + x` | meni za odjavu i gašenje |
| `Win + t` | Terminator | | `Win + Esc` | ubij prozor (xkill) |
| `Win + f` | PCManFM-Qt | | `Alt + Num 1-9` | prozor u polovinu ili ugao ekrana |
| `Win + c` | Double Commander | | `Alt + Num 5` | maksimizuj |
| `Win + w` | Firefox ESR | | `Ctrl + Alt + ←/→` | prethodna/sledeća radna površina |
| `Win + e` | Geany | | `Win + F1…F4` | radna površina 1–4 |
| `Win + h` | htop | | `Print` | snimak ekrana |
| `Win + n` | ncmpcpp | | `Alt + Print` | snimak aktivnog prozora |
| `Win + v` | jačina zvuka (pavucontrol) | | `Ctrl + Print` | snimak označenog dela |
| `Alt + Shift` | US / srpska latinica / ćirilica | | `Ctrl + Alt + Backspace` | izlaz iz Openboxa |

Multimedijalni tasteri (jačina zvuka, play/pauza, sledeća/prethodna) rade odmah.

Snimci ekrana se čuvaju u `~/Slike/Screenshots` (ili `~/Pictures/Screenshots`).

---

## Programi

| Namena | Program | Napomena |
|---|---|---|
| Prozori | Openbox, ObConf | tema **Forky-Dark** (u repozitorijumu) |
| Panel | tint2 | kalendar na klik na sat (gsimplecal) |
| Kompozitor | **picom** | zamena za compton, sam bira glx ili xrender |
| Prijava | LightDM + GTK greeter | Arc-Dark, Papirus-Dark, pozadina |
| Teme | Arc-Dark, Papirus-Dark, Numix | Qt programi prate GTK temu |
| Pozadina | **Azote** + feh | zamena za nitrogen |
| Terminal | **Terminator** (podrazumevani), urxvt | Dracula boje, JetBrains Mono |
| Fajlovi | PCManFM-Qt, Double Commander, ranger | desni klik: **Otvori kao administrator**, **Uredi kao administrator** |
| Editori | Geany (+ šeme boja), Mousepad, micro | |
| Internet | Firefox ESR, qBittorrent | |
| Muzika | **mpd + ncmpcpp** | mpd se pokreće tek kad zatreba; vizualizator radi |
| Video | VLC, mpv, **yt-dlp** | yt-dlp je zamena za youtube-dl |
| Zvuk | **PipeWire**, pavucontrol, **pasystray** | zamena za pulseaudio i pnmixer |
| Slike | **nsxiv**, Mirage, scrot | nsxiv je naslednik sxiv-a |
| Sistem | htop, **hardinfo2**, **lm-sensors**, gnome-disks, Timeshift, BleachBit, Synaptic, gdebi | |
| Info o sistemu | **debinfo** (pri otvaranju terminala), **fastfetch** | fastfetch je naslednik neofetch-a, za detaljniji pregled |
| Mreža | NetworkManager + **network-manager-applet**, nmap, **bind9-dnsutils** | |
| Ostalo | conky, xscreensaver, udiskie, dunst, **plocate**, xfburn, SimpleScreenRecorder | |
| Pozadina sistema | **dbus-broker** | brža i štedljivija zamena za dbus-daemon (kao na Lilidog-u); poruka „Job for dbus-broker.service failed“ tokom instalacije je očekivana, radi posle restarta |

Spisak paketa je u [`packages.list`](packages.list). Gde je napisano `nsxiv|sxiv`, instalira se prvi
paket koji postoji u Forky-ju, pa skripta radi i kad se testing promeni. Paketi kojih nema se
preskaču i prikazuju na kraju instalacije.

### Muzika (mpd + ncmpcpp)

mpd ne radi stalno, nego se pokreće tek kad otvoriš ncmpcpp (`Win + n`) ili pritisneš Play. Do tada
ne zauzima memoriju, a posle radi do odjave. Sluša samo na ovom računaru (127.0.0.1:6600).

Fascikla sa muzikom se podešava automatski (`~/Muzika` ili `~/Music`). Ako hoćeš drugu, promeni
`music_directory` u `~/.config/mpd/mpd.conf` i `mpd_music_dir` u `~/.config/ncmpcpp/config`, pa
pokreni `systemctl --user restart mpd`. U ncmpcpp-u taster `u` osvežava bazu, a `8` otvara vizualizator.

---

## Dodatne skripte (`scripts/`)

| Skripta | Šta radi |
|---|---|
| `sudo ./scripts/install_wps_office.sh` | WPS Office iz preuzetog `.deb` fajla + fontovi |
| `sudo ./scripts/install_doublecmd.sh` | Double Commander iz upstream repoa (`--remove` za uklanjanje) |
| `sudo ./scripts/install_nvidia_driver.sh` | NVIDIA drajver (preko nvidia-detect) |
| `sudo ./scripts/install_flatpak.sh` | Flatpak + Flathub |
| `sudo ./scripts/install_vim.sh` | Vim sa dodacima (NERDTree, fzf, coc.nvim, teme) |
| `sudo ./scripts/install_extra_themes.sh` | DT Dark i addy-dclxvi Openbox/GTK teme |
| `./scripts/update_yt-dlp.sh` | najnoviji yt-dlp preko pipx-a (bez sudo) |

Saveti (swap fajl, sudo bez lozinke, senzori, Wi-Fi, testing) su u [docs/SAVETI.md](docs/SAVETI.md).

---

## Instalacija u VirtualBox-u

* Posle koraka 2, pre `forky-box.sh`, instaliraj Guest Additions:
  ```bash
  sudo apt install build-essential dkms linux-headers-amd64
  # Devices → Insert Guest Additions CD image, pa:
  sudo mount /dev/cdrom /mnt && sudo sh /mnt/VBoxLinuxAdditions.run
  ```
* Za deljene fascikle: `sudo adduser $USER vboxsf`
* Bez 3D ubrzanja kompozitor (picom) se ne pokreće, jer bi prozori pri pomeranju postajali
  providni. Za glatkije pomeranje prozora u VirtualBox-u: Display → Graphics Controller
  **VMSVGA**, Video Memory **128 MB**, uključi **Enable 3D Acceleration**, i daj mašini bar
  **2 procesora** (System → Processor).

---

## Struktura repozitorijuma

```
forky-box.sh          glavna instalaciona skripta
packages.list         spisak paketa (po grupama)
lib/common.sh         zajedničke funkcije
bin/                  pomoćni programi -> /usr/local/bin
                      (debinfo, screeny, forky-logout, forky-compositor,
                       forky-appmenu, conky-session)
dotfiles/             podešavanja -> home korisnika
themes/Forky-Dark/    Openbox tema
wallpapers/           pozadine -> /usr/share/backgrounds/forky-box
scripts/              dodatne instalacije
docs/                 saveti i slika ekrana
```

## Zasluge

* conky-session i Vim podešavanja: Leonardo Marco ([debian-openbox](https://github.com/leomarcov/debian-openbox)), GPL-3.0
* keyboard-select (urxvt): Bert Muennich ([urxvt-perls](https://github.com/muennich/urxvt-perls)), GPL-2.0
* screeny: Addy ([addy-dclxvi](https://github.com/addy-dclxvi))
* Pozadine: [Pixabay](https://pixabay.com)
