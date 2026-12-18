# Tehničke odluke i izmene

Zašto je nešto urađeno baš tako, uz kratko objašnjenje. Kolona „Staro rešenje“ opisuje kako se to
radilo u starijim skriptama, a „Forky-Box“ kako se radi sada. Uputstvo za instalaciju je u
[README.md](README.md).

## Bezbednost

| Staro rešenje | Problem | Forky-Box |
|---|---|---|
| `find ~ -type f \| xargs chmod 777` na kraju skripte | Svaki fajl u home-u postaje izvršiv i svako može da ga menja. SSH zbog toga odbija ključeve. | Fajlovi se instaliraju sa `install -m 644/755` i ispravnim vlasnikom. `777` se ne koristi nigde. |
| `chmod 777` na `/usr/bin/debinfo`, `/usr/share/backgrounds`, `/usr/share/icons/...` | Svaki korisnik (i svaki program) može da podmetne izmenjen sistemski fajl. | Sistemski fajlovi imaju vlasnika root i dozvole 755/644. Skripte idu u `/usr/local/bin`. |
| README: `sudo chmod --recursive 777 .` | Nepotrebno i opasno. | Nije potrebno. Dozvole su ispravne već u git-u. |
| obmenu-generator iz OBS repoa za **Debian 10**, sa `[trusted=yes]` i ključem u `trusted.gpg.d` | apt prihvata nepotpisane pakete iz tog repoa, a ključ važi za sve repozitorijume. | Zamenjen sa `forky-appmenu`. Jedini spoljni repo (OnlyOffice, opciono) ima `Signed-By` i pinovanje. |
| `sudo rm -rf /tmp/*` (addy teme) | Briše privremene fajlove drugih programa i korisnika. | Koristi se sopstveni `mktemp -d`, koji se posle briše. |

## Greške zbog kojih nešto nije radilo

| Gde | Greška | Ispravka |
|---|---|---|
| `folder=$(/home/.../.themes)` | Pokušava da *izvrši* direktorijum, pa je `$folder` prazan. DT tema se klonirala u `~/.scripts`, a Openbox tema iz `rc.xml` nije postojala. | Openbox tema **Forky-Dark** je u repozitorijumu. DT tema je opciona i ide u `~/.themes`. |
| mpd / ncmpcpp | Sistemski mpd je slušao na portu 6600 sa `/etc/mpd.conf`. ncmpcpp je tražio port 6601. Korisnički `~/.mpd/mpd.conf` nije koristio niko. | Sistemski servis se gasi, a uključuje se korisnički (`systemctl --user`). Port je 6600, a fascikla sa muzikom se postavlja automatski. |
| `.ncmpcpp/config`, prva linija | `% egrep -v '^#' .ncmpcpp/config` je ostatak komande i nije ispravno podešavanje. | Novi config za ncmpcpp 0.9 (`visualizer_data_source` umesto `visualizer_fifo_path`). |
| Meni „Exit“ i `Win + x` | Pozivaju `obsession-logout`, koji nije instaliran. | Paket `obsession` se sada instalira: `Win + x` i stavka Exit otvaraju obsession-logout (`forky-logout`; dmenu ostaje kao rezerva). Gašenje preko logind-a, bez sudo. |
| Meni „Applications“ i „OBmenu“ | Pozivaju `obamenu` i `obmenu` (ne postoje od Debiana 10). | `forky-appmenu`: aplikacije sa ikonicama, po kategorijama, uključujući Flatpak. |
| `rc.xml` | Zalutalo `5` u `<mousebind …>5`, uključen nepostojeći `debian-menu.xml`. | Očišćeno, XML proveren. |
| `xdg-mime …` i `chmod … ~/.config` pod `sudo` | Pod `sudo` `~` i xdg-mime rade sa **root-ovim** home-om. Podešavanje nikad nije stiglo do korisnika. | Sve korisničko se radi kao korisnik (`sudo -u`). Korisnik se uzima iz `SUDO_USER`, ne iz `logname`. |
| Fiksna putanja do klonirane fascikle (`/home/$(logname)/…`) | Radi samo ako je repo kloniran tačno tu i tim imenom. | Skripta pronalazi sopstvenu fasciklu. |
| `settings_geany` | `darcula.conf` se snima kao `monokai.conf`, `dark.conf` kao `darcula.conf`… | Preuzima se ceo geany-themes repozitorijum, sa ispravnim imenima. |
| `install_compton.sh`, `install_debinfo.sh`, `install_ncmpcpp.sh` | Putanje `~/Baster_Pejax/…` i `~/…/dotfiles/…` ne postoje. | Uklonjeno (sve radi glavna skripta). |
| `install_JetBrains_Mono.sh` | Fiksna putanja `/home/peja/…` i stara verzija fonta. | Paket `fonts-jetbrains-mono`. |
| `logout_dmenu.sh` | Greška u kucanju `sudon`, `kill $(pgrep X)`, pm-utils. | `forky-logout` |
| `install_vim` | `cat a b \| tee b` briše `/etc/vim/vimrc.local` pre čitanja. | Ispravljeno; postojeće linije se čuvaju. |
| `.Xresources` | `Xterm*` umesto `XTerm*` (XTerm ih je ignorisao), `urf8` umesto `utf8`, `;` umesto `:` u prečici, `font-size` ekstenzija koja nije postojala u `ext/`, `xclip` nije bio instaliran. | Ispravljeno. Koriste se ugrađene urxvt funkcije za clipboard i linkove. |
| `.desktop` fajlovi menjani sa `sed` u `/usr/share/applications` | Prvo ažuriranje paketa poništi izmene, a `Icon=` se dodaje pri svakom pokretanju. | Kopije u `~/.local/share/applications` (ncmpcpp, ranger, htop). |
| `echo debinfo >> ~/.bashrc` | Dodaje novu liniju pri svakom pokretanju. | Blok sa markerima koji se zamenjuje. |
| `debinfo` | `$)tput` greška u kucanju, ispis grešaka u konzoli (TTY), krhko čitanje GPU-a. | Prepisan; radi i u TTY-u i pod X-om. |
| `mkdir` bez `-p`, dupli `apt update && upgrade`, `upgrade` umesto `full-upgrade` | Greške pri ponovnom pokretanju i nepotpuna nadogradnja na testing-u. | Skripta je idempotentna i koristi `full-upgrade`. |
| `contrib`/`non-free` zakomentarisani | `ttf-mscorefonts-installer` i `firmware-linux-nonfree` ne mogu da se instaliraju. | Skripta dodaje `contrib non-free non-free-firmware`, u oba formata izvora (`.list` i deb822 `.sources`). Gasi i `cdrom:` stavku koja ruši `apt update`. |
| Žična mreža u `/etc/network/interfaces` | NetworkManager je prikazuje kao „unmanaged“. | Jednostavne DHCP stavke se prepuštaju NetworkManager-u (sa rezervnom kopijom). Wi-Fi i statičke adrese se ne diraju. |
| WPS link `…/10161/wps-office_11.1.0.10161…` | Link više ne radi. | WPS izbačen (za Linux se više ne održava); LibreOffice iz Debiana ili OnlyOffice iz zvaničnog repoa. |
| `picom`/compton autostart | Paket ima XDG autostart, pa bi se pokrenula dva kompozitora. | XDG autostart je isključen; pokreće ga `forky-compositor`. |

## Zamene paketa (ne postoje u Forky-ju ili su zastareli)

| Staro rešenje | Forky-Box | Razlog |
|---|---|---|
| compton, compton-conf | **picom** | compton više ne postoji (zamenjen picom-om). Stari config je imao uklonjene opcije. |
| pulseaudio | **PipeWire** (pipewire-audio, wireplumber) | Podrazumevani zvučni server u Debianu |
| pnmixer | **pasystray** | Radi sa PipeWire-om |
| nitrogen | **Azote** + feh | nitrogen je izbačen iz Debiana |
| policykit-1-gnome | **mate-polkit** (rezervno: lxpolkit, xfce-polkit) | izbačen iz Debiana |
| network-manager-gnome | **network-manager-applet** | preimenovan |
| mlocate | **plocate** | izbačen iz Debiana |
| hddtemp | **lm-sensors** (+ hardinfo2) | izbačen iz Debiana |
| hardinfo | **hardinfo2** | naslednik |
| sxiv | **nsxiv** | naslednik |
| youtube-dl (+ skripta) | **yt-dlp** (+ `update_yt-dlp.sh` preko pipx-a) | youtube-dl ne radi |
| dnsutils | **bind9-dnsutils** | preimenovan |
| xutils | x11-utils, x11-xserver-utils | xutils je prazan prelazni paket |
| pm-utils | systemd (`systemctl suspend/hibernate`) | zastareo |
| resolvconf | (uklonjen) | sukobljava se sa NetworkManager-om |
| doublecmd-common | — (izbačen) | izbačen iz Forky-ja (GTK2) i iz Forky-Box-a; za dva panela PCManFM-Qt ima podeljen prikaz (F6) |
| conky | **conky-all** | `conky` je sada samo izvorni paket; conky-all zbog polutransparentne pozadine (cairo) |
| obmenu-generator, obamenu | **forky-appmenu** | nije u Debianu |
| dt-dark-theme (git) | **dt-dark-theme** (Openbox deo, u repou) | DT repo je arhiviran, zato je Openbox deo teme kopiran u repo i podrazumevan je. Crvena **Forky-Dark** ostaje u ObConf-u. |

## Lakši sistem (po uzoru na Lilidog)

Poređenje sa Lilidog Linux-om (Openbox na Debianu, ~350 MB posle prijave) pokazalo je da Forky-Box
desktop troši približno isto. Jedini stvarni višak je bio mpd koji stalno radi. Zato:

* **mpd na zahtev**: systemd socket aktivacija, pokreće se tek kad se ncmpcpp ili mpc poveže
  (ušteda ~60 MB dok se ne pusti muzika). Socket sluša samo na 127.0.0.1, jer bi Debianov
  `mpd.socket` inače otvorio port 6600 na svim mrežnim adresama.
* **dbus-broker** umesto dbus-daemon-a, za sistem i korisnike.
* **ModemManager** se isključuje ako nema mobilnog modema (pitanje u skripti, ili `--modem`).

## Novo

* **forky-appmenu**: Openbox meni sa svim instaliranim aplikacijama, sa ikonicama iz teme,
  nazivima na srpskom ako ih program ima i keširanjem. `--group Office` / `--group Multimedia`
  daju samo jednu grupu (podmeniji Office i Multimedia u glavnom meniju).
* **forky-compositor**: picom sa glx-om na pravoj grafičkoj kartici. U virtuelnoj mašini i uz
  softversko crtanje (llvmpipe) se ne pokreće sam: na probi u VirtualBox-u prozori su pri
  pomeranju postajali providni, a sa 3D ubrzanjem kursor je kasnio nekoliko sekundi.
  Ručno: Settings → Compositor on.
* LightDM sa temom, ikonicama i pozadinom; Openbox kao podrazumevana sesija.
* Qt programi (PCManFM-Qt, qBittorrent) prate GTK temu.
* PCManFM-Qt: u kontekstnom meniju **Otvori kao administrator** (fascikla ili prazan deo prozora)
  i **Uredi kao administrator** (tekstualni fajlovi, u Geany-ju). Traži lozinku preko lxsudo i
  otvara poseban root prozor sa crvenom trakom „Root Instance“. „Open in Terminal“ sada otvara
  urxvt umesto xterm-a, a arhive xarchiver.
* Root prozori i novi korisnici dobijaju istu temu i ikonice (Arc-Dark, Oxygen).
* **VirtualBox kao glavni način probe**: README vodi korak po korak (podešavanja mašine →
  Debian → Guest Additions CD → skripta), a skripta prepozna VirtualBox i sama instalira
  Guest Additions sa CD-a (Debianovi virtualbox-guest paketi postoje samo u unstable).
* **fastfetch** (naslednik neofetch-a, koji se više ne razvija) za detaljan pregled sistema;
  debinfo i dalje radi pri otvaranju terminala.
* Podrazumevani terminal (x-terminal-emulator) je **Terminator**, sa istim bojama i fontom kao
  urxvt. urxvt ostaje u meniju; njegov daemon se više ne pokreće pri prijavi, nego tek kad zatreba.
  Meni na desni klik ima veća (11 pt) i zelena slova, kao prompt
  (`~/.local/share/themes/Arc-Dark/gtk-3.0/apps/terminator.css`, važi samo za Terminator).
* Tasteri za zvuk (wpctl) i muziku (mpc), `Win + Space` za meni, `Win + c`, `Win + n`, `Win + r`.
* **Print** otvara prozor za izbor snimka (ceo ekran, aktivni prozor ili označeno područje), kao u
  XFCE-u i na Lilidog-u (xfce4-screenshooter, bez preporučenih paketa). Dodata je radnja
  **Kopiraj u clipboard** preko xclip-a, jer ugrađena opcija radi samo uz menadžer clipboard-a.
  Ranije je Print odmah snimao ceo ekran (scrot); `Alt + Print` i `Ctrl + Print` i dalje snimaju odmah.
* **forky-wallpaper**: pozadina prati promenu rezolucije (prozor VirtualBox-a, ARandR, drugi
  monitor). Ranije je feh crtao sliku samo za rezoluciju pri prijavi, pa se posle promene ista
  slika ponavljala kao pločice. Čuvar osluškuje RandR događaje preko xev-a (x11-utils, ~7 MB)
  i ponovo pokreće Azote/feh izbor. U meniju Settings je dodato **Restart wallpaper**.
* **Azote se nije otvarao**: na X11 traži `python3-xlib` (za spisak monitora) i bez njega odmah
  izlazi, a Debianov paket (Trixie 1.14.1, Forky 1.16.0) ga ne navodi ni u zavisnostima ni u
  preporukama. Dodat je u `packages.list`.
* **Azote otvara kolekciju pozadina** (`/usr/share/backgrounds/forky-box`,
  45 pixabay + 5 debian slika), umesto svoje tri probne slike. Azote nema opciju za početnu
  fasciklu, pa je `forky-azote` upisuje u njegova podešavanja dok korisnik ne izabere svoju.
* **Conky**: slova za 1 veća (Sans 11) i **polutransparentna crna pozadina** sa zaobljenim
  uglovima (`forky-bg.lua`, providnost `BG_ALPHA = 0.6`). Ranije je conky tražio providnost od
  kompozitora (ARGB), pa je bez picom-a (u VirtualBox-u) pozadina bila potpuno crna. Sada je conky
  pseudo-providan, a tamni sloj crta Lua/cairo, pa izgleda isto sa kompozitorom i bez njega.
  Zato je `conky-all` umesto `conky-std` (oko 4 MB više RAM-a).
  Slova imaju tanku crnu senku, da na svetlim pozadinama ne izgledaju isprano.
* **Raspored tastature u panelu** (`forky-kbd`, tint2 executor): EN / LAT / ĆIR, klik menja
  raspored. Stari indikator fbxkb više ne postoji. Naslednik gxkb prikazuje zastave (latinica i ćirilica imaju istu) i troši ~80 MB;
  forky-kbd ~11 MB, samo python3 + libX11, a oznaku menja čim X javi promenu (bez proveravanja u krug).
* **Uputstvo za ncmpcpp na srpskom** (`forky-ncmpcpp-help`, `~/.config/ncmpcpp/uputstvo.txt`):
  u Openbox meniju je ncmpcpp sada podmeni (ncmpcpp / Uputstvo), a u ncmpcpp-u F2 prikazuje
  uputstvo u istom prozoru. Tasteri su provereni u izvornom kodu ncmpcpp-a; prikazuje se i
  trenutna fascikla sa muzikom iz mpd.conf.
* **PCManFM-Qt: Dodaj u ncmpcpp / Pusti u ncmpcpp-u** (desni klik na fasciklu ili pesme,
  `forky-mpd-add`). Fascikle iz fascikle sa muzikom dodaju se iz baze mpd-a (tek kopirane se
  same osveže); ostale kao file:// preko lokalnog socket-a mpd-a, po prirodnom redu imena.
  „Pusti“ otvara ncmpcpp (ili ga dovodi napred); naslov prozora je zato uvek „ncmpcpp: Pesma“.
  Pesme koje mpd odbije (oštećene, skriveni `._` fajlovi sa Mac-a) se preskaču, a ostale ulaze —
  ranije je jedna loša pesma zaustavljala celu fasciklu.
* **Firewall (ufw)**: pitanje na početku instalacije (podrazumevano da; `--no-firewall`). Dolazne
  veze zabranjene, odlazne dozvoljene, SSH dozvoljen sa `ufw limit` (port iz `sshd -T`, ili iz
  `sshd_config` kad ssh ne radi). Settings → Firewall (status) prikazuje trenutno stanje, a
  Settings → Firewall (opcije) objašnjava komande (`komanda --> šta radi`).
* **Meni Install (dodatno)** (`forky-install`): naknadna instalacija svega što se pri instalaciji
  preskoči — LibreOffice, OnlyOffice, DeaDBeeF, firewall, modem, Guest Additions, NVIDIA,
  teme, Flatpak, Vim, yt-dlp; ✓ označava instalirano. Skripte se kopiraju u
  `/usr/local/share/forky-box`. Logika firewall-a je premeštena u `scripts/setup_firewall.sh`.
* **DeaDBeeF** (muzički plejer): `scripts/install_deadbeef.sh` iz `.deb`-a u `~/Downloads`, pitanje pri
  instalaciji kad je `.deb` preuzet; **`/opt/*/bin` u PATH-u** (Openbox `environment` i `.bashrc`).
  Izlaz zvuka se postavlja na PipeWire (DeaDBeeF sam bira ALSA), jednom, pa ručni izbor ostaje.
* **VirtualBox, deljene fascikle:** korisnik se dodaje u grupu `vboxsf` i kad su Guest Additions već
  instalirane. mpd dobija dodatak `mpd.service.d/forky-box-vbox.conf` (PrivateUsers=no): vboxsf iz
  Guest Additions daje vlasnika fajla prema namespace-u procesa koji ga prvi otvori, pa su pesme koje
  je mpd prvi otvorio postajale `nobody nogroup` — nečitljive za mpd („cela fascikla odbijena“) i za
  sve ostale programe.
* **ncmpcpp: Q (Shift+q) gasi sve** — zaustavi muziku, zatvori ncmpcpp i ugasi mpd (q samo
  zatvara ncmpcpp, a muzika svira dalje). mpd se ponovo pokreće sam, plejlista ostaje.
* **Prozor za izlaz** (obsession-logout): Debianov GTK3 prevod (20140608-4, zbog izbacivanja GTK2
  iz Forky-ja) crta crn ekran umesto zatamnjene pozadine. Forky-Box ima ispravljenu verziju
  (`extra/obsession`, zakrpa 0004: signal `draw`, ploča u boji teme, Esc zatvara), prevodi je pri
  instalaciji u `/usr/local/bin` (alati za prevođenje se posle uklanjaju). Pre Suspend/Hibernate
  ekran se zaključava (`~/.config/obsession.conf`: `xscreensaver-command -lock`; podrazumevani
  `xlock` nije instaliran). Zakrpa 0005: slova 12 pt u žutoj boji conky-ja (#f4ea07), sve ikonice
  iz teme ikonica (Oxygen) iste veličine, 28 px, red za grešku se pojavljuje samo kad greška postoji.
  Zakrpa 0007: dugme sa fokusom (Enter) ima svetliju pozadinu, žuti okvir i sjaj i podebljana slova
  u svetloj limun boji (#fff59d); dugme pod mišem samo limun slova. Zakrpa 0006: prikazuju se samo radnje koje logind
  dozvoljava (originalna provera je bila tačna za svaki odgovor, pa se npr. Hibernate prikazivao i
  bez dovoljno velikog swap-a).
* **OnlyOffice** kao drugi kancelarijski paket (zvanični repo, `Signed-By` + pin); WPS Office i
  Double Commander izbačeni.
* **VirtualBox Guest Additions** iste verzije kao VirtualBox na domaćinu: verzija se čita iz DMI-ja
  mašine (`vboxVer_…`), Guest Additions sa ubačenog CD-a ili preuzete sa download.virtualbox.org
  (SHA256), pa CD nije obavezan. Ažuriranje iz menija Install (oznaka ↑, `forky-vbox-versions.service`
  pri pokretanju); kad na domaćinu nije najnoviji VirtualBox, prozor kaže šta i odakle da se preuzme.
  Na pravom računaru meni nudi **VirtualBox iz Oracle repoa**. NVIDIA stavka se u VM-u vidi kao napomena.
* **Podsetnik za ažuriranje** (`forky-update-check`): spisak paketa se osvežava jednom dnevno
  (`APT::Periodic::Update-Package-Lists`), a najviše jednom nedeljno, kad ima ažuriranja, prozor nudi
  `apt full-upgrade` u terminalu (`forky-update`; i Settings → Ažuriraj sistem).
* **Panel se vraća sam** (`forky-panel --watch` u autostart-u): tint2 ume da padne u systray delu
  (npr. posle Azote-ove ikonice 1×1 bez kompozitora), pa ga petlja ponovo pokrene za sekundu — kao
  što savetuje autor tint2-a. Settings → Restart panel ne pravi dva panela; kad tint2 pada stalno,
  petlja čeka minut i javi obaveštenjem.
* **Gašenje bez čekanja od 90 s:** mpris-proxy (bluez) pri gašenju ne staje sam, pa je systemd
  čekao 90 s pre nego što ga ubije, a za njim i korisničku sesiju (do ~3 min). Dodatak
  `/etc/systemd/user/mpris-proxy.service.d/forky-box.conf` (`TimeoutStopSec=5s`); Bluetooth
  dugmići za plejer i dalje rade.
* udiskie (automatsko montiranje), dunst (obaveštenja), gsimplecal (kalendar na satu).
* Pitanja na početku, a zatim instalacija bez prekida. Na kraju se prikazuje spisak paketa
  koji nisu pronađeni i zapisnik u `/var/log/forky-box-install.log`.
* Rezervne kopije svih podešavanja koja se menjaju (`*.forky-bak-DATUM`).
