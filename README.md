## **Forky-Box**
### *Debian Forky (testing) sa Openbox WM*

**Forky-Box** je laka Openbox distribucija zasnovana na Debianu. Cilj joj je efikasnost: brz
sistem sa što manjom potrošnjom memorije, bez žrtvovanja vizuelnog identiteta. Svaki deo desktopa
ima svoj karakter, a zajedno čine skladnu celinu.

Forky-Box je inspirisan sjajnim [Lilidog Linux-om](https://lilidog.org/) i projektom
[debian-openbox](https://github.com/leomarcov/debian-openbox) Leonarda Marka.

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

### 2. Virtuelna mašina (VirtualBox)

Na pravom računaru preskoči ovaj korak i za instalaciju napravi butabilni USB
(Rufus, Etcher ili Ventoy).

**Prvo ažuriraj VirtualBox na domaćinu** na najnoviju verziju (Forky kernel 7.3 traži
VirtualBox 7.2.18 ili noviji; Guest Additions u mašini se uvek uzimaju iste verzije kao
VirtualBox na domaćinu):

1. Otvori <https://www.virtualbox.org/wiki/Downloads>.
2. Domaćin **Windows**: klikni **Windows hosts** → preuzima se `VirtualBox-VERZIJA-BUILD-Win.exe`;
   pokreni ga i potvrđuj podrazumevane izbore (postojeće mašine ostaju, ali ih pre toga ugasi).
   Domaćin **Linux**: **Linux distributions** → paket za svoj Debian (npr. Debian 13), ili
   Oracle repozitorijum (na Forky-Box-u: meni **Install (dodatno) → VirtualBox (Oracle)**).
3. **Extension Pack** (samo ako ti treba, npr. web kamera domaćina ili RDP): na istoj stranici
   „Accept and download“, iste verzije kao VirtualBox, pa u VirtualBox-u
   File → Tools → Extensions → Install. Besplatan je samo za ličnu i obrazovnu upotrebu (PUEL).

Pri pravljenju nove mašine (New), pre prvog pokretanja:

| Podešavanje | Vrednost |
|---|---|
| ISO Image | Debian netinst iz koraka 1; **Skip Unattended Installation** uključeno |
| Base Memory | najmanje **2048 MB** (4096 MB ako možeš) |
| Processors | najmanje **2** |
| Hard Disk | najmanje **25 GB** |
| Settings → Display → Graphics Controller | **VMSVGA** |
| Settings → Display → Video Memory | **128 MB** |
| Settings → Display → Enable 3D Acceleration | **isključeno** (sa njim kursor kasni nekoliko sekundi) |

### 3. Instalacija Debiana

1. Instalirati na odabranu particiju (ili virtuelni disk) metodom INSTALL ili GRAPHICAL INSTALL.
1. Izostaviti _ROOT_ lozinku, tako da _USER_ automatski dobije _SUDO_ ovlašćenja.
1. Na pitanje koje grafičko okruženje da se instalira (_Tasksel_) ne izabrati nijedno.
   Ostaviti štiklirano samo _SSH server_ i _standard system utilities_.
1. Posle restarta butuje se u konzolu (_TTY_), gde se unose korisničko ime i lozinka.

### 4. Forky-Box

**U VirtualBox-u** skripta sama instalira Guest Additions (bolji miš, rezolucija koja prati
veličinu prozora, zajednički clipboard, deljene fascikle), iste verzije kao VirtualBox na
domaćinu: verziju domaćina čita iz same mašine, pa Guest Additions uzme sa ubačenog CD-a
(**Devices → Insert Guest Additions CD image**) ili ih preuzme sa download.virtualbox.org
(uz SHA256 proveru). CD zato nije obavezan.

```bash
sudo apt update && sudo apt install git
git clone https://github.com/speja969/Forky-Box.git
cd Forky-Box
sudo ./forky-box.sh
sudo reboot
```

Nije potreban `chmod 777`. Skripta se pokreće iz fascikle u koju je klonirana, ma gde ona bila.

Na početku skripta postavi nekoliko pitanja (kancelarijski paket, prelazak sa Trixie na Forky,
dodatne teme, mobilni modem, u VirtualBox-u i Guest Additions CD), pa dalje radi sama. Tokom instalacije Microsoft fontova pojaviće se licenca:
strelicama izaberi `<Ok>` i `<Yes>`. Zapisnik instalacije je u `/var/log/forky-box-install.log`.

Posle restarta pojavljuje se LightDM. Prijavi se i dobijaš Openbox sesiju.

### Opcije skripte

| Opcija | Šta radi |
|---|---|
| `-y`, `--yes` | bez pitanja, prihvata podrazumevane odgovore |
| `--office=libreoffice` / `onlyoffice` / `none` | izbor kancelarijskog paketa |
| `--upgrade-to-forky` | na Trixie sistemu prelazi na Forky bez pitanja |
| `--extra-themes` | instalira i DT Dark temu i addy kolekcije tema |
| `--modem` | zadržava ModemManager (3G/4G/5G modem); bez ove opcije se isključuje |
| `--no-firewall` | ne uključuje firewall (ufw se instalira, ali ostaje isključen) |
| `-h`, `--help` | pomoć |

Skripta može da se pokrene ponovo, na primer posle izmene `packages.list`. Pre izmene postojećih
podešavanja pravi rezervne kopije sa nastavkom `.forky-bak-DATUM` (za fajlove iz
`/etc/apt/sources.list.d` i sličnih fascikli u `/var/backups/forky-box`).

---

## LibreOffice ili OnlyOffice

* **LibreOffice** (podrazumevano): iz Debiana, zajedno sa srpskim prevodom i rečnikom.
* **OnlyOffice**: iz zvaničnog repozitorijuma OnlyOffice-a (`download.onlyoffice.com`, potpisan
  ključem i pinovan, pa iz njega dolaze samo OnlyOffice paketi). Najbolje radi sa MS formatima
  (docx, xlsx, pptx), ali je veći i troši više memorije. Repozitorijum je isti za sva Debian
  izdanja, pa prelaz Trixie → Forky ne traži nikakvu izmenu, a program se ažurira sa sistemom.
  Samo za amd64. Uklanjanje: `sudo ./scripts/install_onlyoffice.sh --remove`.
* Drugi paket može da se doda i kasnije: meni **Install (dodatno)**.

U Openbox meniju, podmeni **Office** prikazuje ono što je instalirano; dok nema nijednog, nudi
instalaciju LibreOffice-a ili OnlyOffice-a.

WPS Office i Double Commander više nisu deo Forky-Box-a (WPS za Linux se više ne održava; za dva
panela PCManFM-Qt ima podeljen prikaz, **F6**). Sa postojeće mašine se uklanjaju ovako (prvi red
samo ako je WPS instaliran):

```bash
sudo apt purge wps-office
sudo apt purge 'doublecmd-*'
sudo rm -f /etc/apt/sources.list.d/doublecmd-obs.sources /etc/apt/preferences.d/doublecmd-obs.pref \
           /etc/apt/keyrings/doublecmd-obs.gpg
sudo apt update
```

---

## Prečice na tastaturi

| Prečica | Radnja | | Prečica | Radnja |
|---|---|---|---|---|
| `Win + m` | dmenu (pokretanje programa) | | `Win + d` | prikaži radnu površinu |
| `Win + r` | gmrun | | `Win + l` | zaključaj ekran |
| `Win + Space` | Openbox meni | | `Win + x` | prozor za izlaz (obsession-logout) |
| `Win + t` | Terminator | | `Win + Esc` | ubij prozor (xkill) |
| `Win + f` | PCManFM-Qt | | `Win + ←/→/↑/↓` | prozor na levu/desnu/gornju/donju polovinu |
| `Win + Enter` | preko celog ekrana / nazad | | `Alt + Num 1-9` | prozor u polovinu ili ugao ekrana |
| | | | `Alt + Num 5` | maksimizuj |
| `Win + w` | Firefox ESR | | `Ctrl + Alt + ←/→` | prethodna/sledeća radna površina |
| `Win + e` | Geany | | `Win + F1…F4` | radna površina 1–4 |
| `Win + h` | htop | | `Print` | snimak ekrana, uz izbor (vidi ispod) |
| `Win + n` | ncmpcpp | | `Alt + Print` | odmah snimi aktivni prozor |
| `Win + v` | jačina zvuka (pavucontrol) | | `Ctrl + Print` | odmah snimi označeni deo |
| `Alt + Shift` | US / srpska latinica / ćirilica (oznaka u panelu) | | `Ctrl + Alt + Backspace` | izlaz iz Openboxa |

Multimedijalni tasteri (jačina zvuka, play/pauza, sledeća/prethodna) rade odmah.

Svaki novi prozor programa otvara se **na sredini ekrana, veličine 2/3** širine i visine
(bez panela). Odatle ga tasterima iznad šalješ gde hoćeš. Dijalozi (Save as, lozinke, poruke)
ostaju svoje veličine. Pravilo je na kraju `~/.config/openbox/rc.xml` (odeljak `<applications>`),
zajedno sa izuzecima (gmrun, prozor za izlaz, Firefox slika-u-slici).

U panelu, levo od sata, piše trenutni raspored tastature: **EN**, **LAT** ili **ĆIR**. Klik na
oznaku prebacuje na sledeći raspored (desni klik i točkić nazad), a menja se i na `Alt + Shift`.

**Print** otvara prozor (xfce4-screenshooter, kao u XFCE-u i na Lilidog-u) u kome se bira šta se
snima: **ceo ekran**, **aktivni prozor** ili **označeno područje**, uz kašnjenje i kursor. Posle
toga se bira šta se radi sa snimkom: **sačuvaj**, **otvori u programu** ili prilagođena radnja
**Kopiraj u clipboard**. `Alt + Print` i `Ctrl + Print` snimaju odmah, bez pitanja, i otvaraju
snimak u nsxiv-u.

Snimci ekrana se čuvaju u `~/Slike/Screenshots` (ili `~/Pictures/Screenshots`).

---

## Programi

| Namena | Program | Napomena |
|---|---|---|
| Prozori | Openbox, ObConf | tema **dt-dark-theme** (DT, zelena), u ObConf-u i **Forky-Dark** (crvena) |
| Panel | tint2 | kalendar na klik na sat (gsimplecal); ako tint2 padne, `forky-panel` ga vrati za sekundu (Settings → Restart panel ga pokreće ponovo ručno) |
| Kompozitor | **picom** | zamena za compton, sam bira glx ili xrender |
| Prijava | LightDM + GTK greeter | Arc-Dark, Oxygen ikonice, pozadina |
| Teme | Arc-Dark; ikonice **Oxygen** (KDE), Papirus-Dark, Numix | Qt programi prate GTK temu; tema ikonica se menja u lxappearance |
| Pozadina | **Azote** + feh | zamena za nitrogen; Settings → Wallpaper (Azote) otvara kolekciju pozadina (`/usr/share/backgrounds/forky-box`: pixabay + debian). Posle promene rezolucije pozadina se sama prilagodi (forky-wallpaper), ručno: Settings → Restart wallpaper |
| Terminal | **Terminator** (podrazumevani), urxvt | Dracula boje, JetBrains Mono; meni na desni klik sa većim zelenim slovima i senkom |
| Fajlovi | PCManFM-Qt, ranger | detaljna lista, slova 11 pt, žuti nazivi, meni na desni klik zelen sa zelenim okvirom (`~/.config/pcmanfm-qt/forky-box.qss`); desni klik: **Otvori kao administrator**, **Uredi kao administrator**, **Dodaj u ncmpcpp**, **Pusti u ncmpcpp-u** |
| Editori | Geany (+ šeme boja), Mousepad, micro | |
| Internet | Firefox ESR, qBittorrent | |
| Muzika | **mpd + ncmpcpp** | mpd se pokreće tek kad zatreba; vizualizator radi |
| Video | VLC, mpv, **yt-dlp** | yt-dlp je zamena za youtube-dl |
| Zvuk | **PipeWire**, pavucontrol, **pasystray** | zamena za pulseaudio i pnmixer |
| Slike | **nsxiv**, Mirage, scrot, xfce4-screenshooter | nsxiv je naslednik sxiv-a; xfce4-screenshooter je prozor za `Print` |
| Sistem | htop, **hardinfo2**, **lm-sensors**, gnome-disks, Timeshift, BleachBit, Synaptic, gdebi | |
| Info o sistemu | **debinfo** (pri otvaranju terminala), **fastfetch** | fastfetch je naslednik neofetch-a, za detaljniji pregled |
| Mreža | NetworkManager + **network-manager-applet**, nmap, **bind9-dnsutils** | |
| Ostalo | conky (polutransparentna crna pozadina, radi i bez kompozitora), xscreensaver, udiskie, dunst, **plocate**, xfburn, SimpleScreenRecorder | |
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

**Uputstvo za ncmpcpp na srpskom** (fascikla sa muzikom, ekrani, plejlista, puštanje, kad nešto ne
radi): desni klik na radnu površinu → **ncmpcpp → Uputstvo**, ili **F2** u samom ncmpcpp-u (q vraća
nazad). Tekst je u `~/.config/ncmpcpp/uputstvo.txt` i možeš da ga dopuniš svojim beleškama.

**Iz PCManFM-Qt-a**: desni klik na fasciklu ili pesme → **Dodaj u ncmpcpp** (na kraj plejliste; ako
ništa ne svira, krene prva dodata) ili **Pusti u ncmpcpp-u** (zameni plejlistu, pusti i otvori ncmpcpp,
ili ga dovede napred ako je već otvoren). Radi i za
fascikle van fascikle sa muzikom (USB, drugi disk), sa svim podfasciklama.

### Firewall (ufw)

Skripta na početku pita da li da uključi firewall (podrazumevano: da). Podešavanje:

- **dolazne veze zabranjene**, odlazne dozvoljene: web, ažuriranja, torrenti i sve što računar sam
  započne radi normalno, a spolja niko ne može da se poveže;
- **SSH dozvoljen** (ako je instaliran *SSH server*), uz zaštitu od pogađanja lozinke: najviše 6
  novih veza za 30 sekundi sa iste adrese. Port se čita iz podešavanja SSH servera;
- veze unutar računara (npr. ncmpcpp → mpd) i otkrivanje uređaja u mreži (mDNS) rade.

- **Settings → Firewall (status)**: trenutno stanje ovog računara (uključen ili isključen, šta važi
  za dolazne i odlazne veze, aktivna pravila). Traži lozinku.
- **Settings → Firewall (opcije)**: objašnjenje komandi, u obliku `komanda --> šta radi`
  (otvaranje porta, brisanje pravila, SSH samo iz kućne mreže, vraćanje na početno stanje...).

### Ažuriranje sistema

Sistem jednom dnevno sam osveži spisak paketa (`apt-daily.timer`; ništa ne preuzima i ne
instalira). **Najviše jednom nedeljno**, kad ima ažuriranja, pojavi se prozor
„Ažuriranje sistema“ sa brojem i spiskom paketa (i napomenom kad su VirtualBox Guest Additions
zastarele):

- **Ažuriraj** otvara terminal i pokreće `apt full-upgrade` (apt pokaže šta menja i pita pre nego
  što počne; traži lozinku), pa Flatpak programe ako ih ima. Na kraju kaže ako treba restart (nov
  kernel). Sledeće pitanje je za nedelju dana.
- **Podseti me sutra** (ili Esc) pita ponovo sutra.

Ručno, bilo kad: **Settings → Ažuriraj sistem** (`forky-update`). Provera odmah:
`forky-update-check --now`; isključivanje podsetnika: `forky-update-check --off` (`--on` ga vraća).

### Prozor za izlaz (Win + x)

**obsession-logout** zatamni radnu površinu i ponudi Shutdown, Reboot, Suspend, Hibernate i
Logout (samo ono što sistem dozvoljava); **Esc** ili Cancel ga zatvara, a pre Suspend/Hibernate
ekran se zaključa (`~/.config/obsession.conf`). Debian je obsession za Forky prebacio na GTK3, ali
taj prevod umesto zatamnjene pozadine crta crn ekran, pa Forky-Box ima svoju ispravljenu verziju
(`extra/obsession`, prevodi se pri instalaciji u `/usr/local/bin`; ista radi na Trixie-ju i na
Forky-ju). Slova su 12 pt, žuta kao conky, a ikonice 28 px; dugme koje radi Enter (na početku
Shutdown) ima žuti okvir i sjaj i podebljana limun slova. Izgled se menja i bez ponovnog prevođenja,
u `~/.config/gtk-3.0/gtk.css`. Detalji: [extra/obsession/FORKY-BOX.md](extra/obsession/FORKY-BOX.md).
Na postojećoj mašini: `sudo ./scripts/build_obsession.sh`.

---

## Naknadna instalacija: meni Install (dodatno)

Sve što se pri instalaciji preskoči, ili se kasnije predomisliš, dodaje se iz menija
**Install (dodatno)** (desni klik na radnu površinu). Već instalirano je označeno sa ✓.
Klik na stavku otvara prozor sa objašnjenjem, pita za potvrdu i traži lozinku.

| Grupa | Stavke |
|---|---|
| Programi | LibreOffice, OnlyOffice, DeaDBeeF |
| Sistem | Firewall (ufw), Modem (3G/4G/5G), VirtualBox Guest Additions (samo u VirtualBox-u; ↑ kad ima novija), VirtualBox (Oracle; samo na pravom računaru), NVIDIA drajver (samo sa NVIDIA karticom; inače siva napomena) |
| Dodaci | dodatne teme, Flatpak + Flathub, Vim sa dodacima, yt-dlp (najnovija verzija) |

**DeaDBeeF** (muzički plejer) nije u Debianu: prvo se sa njegovog sajta preuzme
`.deb` u `~/Downloads` (prozor nudi da otvori stranicu za preuzimanje), pa se izabere stavka u
meniju. Ako je `.deb` već preuzet kad pokreneš `forky-box.sh`, skripta pita da ga instalira odmah.
DeaDBeeF se instalira u `/opt/deadbeef`; Forky-Box svaku fasciklu `/opt/<program>/bin` dodaje u
PATH, pa radi i komanda `deadbeef`. Zvuk ide preko PipeWire-a, kao i ostatak sistema (DeaDBeeF sam
bira ALSA); drugi izlaz se bira u Edit → Preferences → Sound i taj izbor ostaje i posle ponovne
instalacije.

Meni koristi iste skripte kao instalacija, iz `/usr/local/share/forky-box` (radi i kad se
`~/Forky-Box` obriše). Iste skripte mogu da se pokrenu i ručno, iz fascikle Forky-Box-a:

## Dodatne skripte (`scripts/`)

| Skripta | Šta radi |
|---|---|
| `sudo ./scripts/install_libreoffice.sh` | LibreOffice sa srpskim jezikom i pravopisom |
| `sudo ./scripts/install_onlyoffice.sh` | OnlyOffice iz zvaničnog repoa (`--remove` za uklanjanje) |
| `sudo ./scripts/install_deadbeef.sh` | DeaDBeeF iz preuzetog `.deb` fajla (u `/opt/deadbeef`) |
| `sudo ./scripts/setup_firewall.sh` | firewall kao u Forky-Box-u (dolazno zabranjeno, SSH dozvoljen) |
| `sudo ./scripts/build_obsession.sh` | prozor za izlaz, Forky-Box verzija (`--remove` vraća Debianovu) |
| `sudo ./scripts/install_vbox_guest_additions.sh` | VirtualBox Guest Additions: instalacija ili ažuriranje (CD ili preuzimanje; `--status`) |
| `sudo ./scripts/install_virtualbox.sh` | VirtualBox iz Oracle repoa, na pravom računaru (`--remove` za uklanjanje) |
| `sudo ./scripts/install_nvidia_driver.sh` | NVIDIA drajver (preko nvidia-detect) |
| `sudo ./scripts/install_flatpak.sh` | Flatpak + Flathub |
| `sudo ./scripts/install_vim.sh` | Vim sa dodacima (NERDTree, fzf, coc.nvim, teme) |
| `sudo ./scripts/install_extra_themes.sh` | DT Dark i addy-dclxvi Openbox/GTK teme |
| `./scripts/update_yt-dlp.sh` | najnoviji yt-dlp preko pipx-a (bez sudo) |

Saveti (swap fajl, sudo bez lozinke, senzori, Wi-Fi, testing) su u [docs/SAVETI.md](docs/SAVETI.md).

---

## Napomene za VirtualBox

* Podešavanja mašine i Guest Additions su u koracima 2 i 4 instalacije.
* Guest Additions naknadno ili **ažuriranje**: meni **Install (dodatno) → VirtualBox Guest
  Additions** (ili `sudo ./scripts/install_vbox_guest_additions.sh`), pa `sudo reboot`. Stavka
  dobija oznaku **↑** kad je VirtualBox na domaćinu noviji od Guest Additions u mašini. Prozor
  prikaže sve tri verzije (domaćin, mašina, najnovija) i, kad na domaćinu nije najnoviji
  VirtualBox, napiše šta i odakle da preuzmeš. Samo provera: `--status`.
* Ručno, bez Forky-Box-a (iste komande koje skripta radi; `7.2.22` zameni verzijom domaćina,
  koju daje `sudo dmidecode -t 11` → `vboxVer_…`):
  ```bash
  sudo apt install build-essential dkms linux-headers-amd64 bzip2 curl
  curl -fLO https://download.virtualbox.org/virtualbox/7.2.22/VBoxGuestAdditions_7.2.22.iso
  curl -fsSL https://download.virtualbox.org/virtualbox/7.2.22/SHA256SUMS | grep VBoxGuestAdditions_7.2.22.iso | sha256sum -c
  sudo mount -o loop,ro VBoxGuestAdditions_7.2.22.iso /mnt
  sudo sh /mnt/VBoxLinuxAdditions.run --nox11
  sudo umount /mnt && sudo reboot
  ```
* Deljene fascikle (Settings → Shared Folders) vidiš u `/media/sf_IME`; skripta te već dodaje
  u grupu `vboxsf`.
* mpd u VirtualBox-u radi bez sopstvenog korisničkog namespace-a
  (`~/.config/systemd/user/mpd.service.d/forky-box-vbox.conf`). Inače fajl iz deljene fascikle
  koji mpd prvi otvori postaje `nobody nogroup` i više ga niko ne može da čita (ni ncmpcpp, ni
  DeaDBeeF). Ako se to već desilo: `sync; echo 2 | sudo tee /proc/sys/vm/drop_caches` ili restart.
* U virtuelnoj mašini kompozitor (picom) se ne pokreće sam, jer u VirtualBox-u pravi probleme
  (providni prozori, kursor koji kasni). Ručno: Settings → Compositor on.
* Bez 3D ubrzanja pomeranje prozora malo kasni. To je osobina VirtualBox-a, ne Forky-Box-a;
  na pravom računaru tog kašnjenja nema.

---

## Struktura repozitorijuma

```
forky-box.sh          glavna instalaciona skripta
packages.list         spisak paketa (po grupama)
lib/common.sh         zajedničke funkcije
bin/                  pomoćni programi -> /usr/local/bin
                      (debinfo, screeny, forky-screenshot, forky-wallpaper,
                       forky-azote, forky-kbd, forky-ncmpcpp-help,
                       forky-mpd-add, forky-firewall, forky-firewall-opcije,
                       forky-install, forky-logout, forky-compositor,
                       forky-appmenu, forky-panel, forky-update, forky-update-check,
                       forky-vbox-versions, conky-session)
dotfiles/             podešavanja -> home korisnika
themes/               Openbox teme: dt-dark-theme (podrazumevana), Forky-Dark
wallpapers/           pozadine -> /usr/share/backgrounds/forky-box
scripts/              dodatne instalacije
extra/                obsession (prozor za izlaz, ispravljen za GTK3), VirtualBox dodaci
docs/                 saveti i slika ekrana
IZMENE.md             tehničke odluke: zašto je nešto urađeno baš tako
LICENSE               GNU GPL, verzija 3
```

## Zasluge

* conky-session i Vim podešavanja: Leonardo Marco ([debian-openbox](https://github.com/leomarcov/debian-openbox)), GPL-3.0
* keyboard-select (urxvt): Bert Muennich ([urxvt-perls](https://github.com/muennich/urxvt-perls)), GPL-2.0
* screeny: Addy ([addy-dclxvi](https://github.com/addy-dclxvi))
* obsession-logout: Fabrice Thiroux ([obsession](https://bitbucket.org/fabriceT/obsession)), GPL-3+; GTK3 zakrpe iz Debiana (Fabien Givors) i Forky-Box
* Pozadine: [Pixabay](https://pixabay.com)

## Licenca

Forky-Box je slobodan softver pod licencom **GNU General Public License, verzija 3** (GPL-3.0),
vidi [LICENSE](LICENSE). Delovi drugih autora (navedeni u Zaslugama), teme i pozadine zadržavaju
svoje licence.
