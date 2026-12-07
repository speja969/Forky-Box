# Saveti posle instalacije

Ovo je ažurirana verzija beleški iz `after_install`, `kvantum` i `install_nvidia_driver` iz Bullseye_Box-a.

## Forky je „testing“

* Nadogradnja: `sudo apt update && sudo apt full-upgrade` (na testing-u uvek `full-upgrade`).
* Preporučeno je da instaliraš `apt-listbugs` i `apt-listchanges`. Pre nadogradnje upozoravaju
  na poznate ozbiljne greške u paketima:
  ```bash
  sudo apt install apt-listbugs apt-listchanges
  ```
* Pre većih nadogradnji napravi snimak sistema u **Timeshift-u**.
* Kad Forky postane stabilan (Debian 14), sistem ostaje na „forky“ i ne prelazi sam na
  sledeći testing, jer izvori koriste ime izdanja.

## Swap fajl (ako pri instalaciji nije napravljena swap particija)

```bash
sudo fallocate -l 2G /swapfile          # ili: sudo dd if=/dev/zero of=/swapfile bs=1M count=2048
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap defaults 0 0' | sudo tee -a /etc/fstab
swapon --show                           # provera
```

Koliko često se koristi swap (podrazumevano 60, manje znači ređe):
```bash
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-swappiness.conf
sudo sysctl --system
```

Brisanje swap fajla: `sudo swapoff /swapfile`, zatim ukloni liniju iz `/etc/fstab` i pokreni
`sudo rm /swapfile`.

## sudo bez lozinke (po želji)

Nemoj da menjaš `/etc/sudoers` direktno. Koristi poseban fajl i `visudo`, jer `visudo` proverava sintaksu:
```bash
sudo visudo -f /etc/sudoers.d/90-$USER
# upiši:  tvoje_ime ALL=(ALL) NOPASSWD: ALL
```

## Temperature (umesto hddtemp)

```bash
sudo sensors-detect      # jednom, odgovori podrazumevano (Enter)
sensors                  # temperature procesora, diskova (drivetemp), ploče
```
Za temperaturu diskova učitaj modul: `echo drivetemp | sudo tee /etc/modules-load.d/drivetemp.conf`.

## Qt teme

Qt programi već prate GTK temu (`QT_QPA_PLATFORMTHEME=gtk3` u `~/.config/openbox/environment`).
Za ručno podešavanje fontova i boja:
```bash
sudo apt install qt6ct qt5ct
# u ~/.config/openbox/environment zameni gtk3 sa qt6ct, pa se odjavi i prijavi
```
Za Kvantum teme: `sudo apt install qt6-style-kvantum`, zatim u `qt6ct` izaberi stil `kvantum`.

## NVIDIA

`sudo ./scripts/install_nvidia_driver.sh` sam bira drajver preko `nvidia-detect`.
Ako su fontovi u Qt programima posle toga premali, podesi ih u `qt6ct` (vidi iznad).

## Wi-Fi i „unmanaged“ u nm-applet-u

Ako je mreža podešena pri instalaciji Debiana kroz `/etc/network/interfaces`, NetworkManager
je ne kontroliše. Skripta to sama ispravlja za žičnu DHCP mrežu. Za Wi-Fi:

1. Otvori `/etc/network/interfaces` (`sudo micro /etc/network/interfaces`).
1. Zakomentariši (`#`) linije za Wi-Fi interfejs (`allow-hotplug wlp…`, `iface wlp…`, `wpa-…`).
   Liniju `lo` ostavi.
1. Restartuj računar i poveži se preko ikonice mreže u panelu.

## Servisi koje Forky-Box menja

* **mpd** se pokreće na zahtev. Stanje: `systemctl --user status mpd.socket mpd`.
  Ako hoćeš da radi stalno od prijave: `systemctl --user enable --now mpd.service`.
* **dbus-broker**: provera `systemctl status dbus-broker`. Povratak na standardni dbus-daemon:
  `sudo systemctl disable dbus-broker && sudo systemctl --global disable dbus-broker`, pa restart.
* **ModemManager** (ako si kasnije nabavio 3G/4G/5G modem):
  `sudo systemctl unmask ModemManager && sudo systemctl enable --now ModemManager`

## Raspored tastature

`Alt + Shift` menja US → srpsku latinicu → srpsku ćirilicu; lampica Scroll Lock svetli kad nije US.
Podešava se u `~/.config/openbox/autostart` (linija `setxkbmap`).

## Openbox

* Meni: `~/.config/openbox/menu.xml`, prečice: `~/.config/openbox/rc.xml`.
  Posle izmene izaberi Settings → Reconfigure Openbox.
* Programi koji se pokreću pri prijavi: `~/.config/openbox/autostart`.
* Pozadina: Settings → Wallpaper (Azote). Pozadine su u `/usr/share/backgrounds/forky-box`.
