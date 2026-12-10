#!/usr/bin/env bash
# =============================================================================
#  Forky-Box — Debian Forky (testing) + Openbox
#  Naslednik projekta Bullseye_Box.
#
#  Pokretanje (kao običan korisnik, iz klonirane fascikle):
#      sudo ./forky-box.sh
#
#  Opcije:
#      -y, --yes               bez pitanja, prihvata podrazumevane odgovore
#      --office=IZBOR          wps | libreoffice | none
#      --no-doublecmd          ne instaliraj Double Commander iz upstream repoa
#      --upgrade-to-forky      ako je sistem Trixie (13), prebaci ga na Forky
#      --extra-themes          instaliraj i dodatne teme (DT dark, addy kolekcije)
#      --modem                 zadrži ModemManager (3G/4G/5G modem); inače se gasi
#      --no-firewall           ne uključuj firewall (ufw se ipak instalira)
#      -h, --help              ova pomoć
# =============================================================================

set -Euo pipefail

FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
# shellcheck source=lib/common.sh
source "${FB_DIR}/lib/common.sh"

PKG_LIST="${FB_DIR}/packages.list"
DEFAULT_WALLPAPER="/usr/share/backgrounds/forky-box/pixabay/bridge-2936500_1920.jpg"   # isto i u bin/forky-wallpaper
LIGHTDM_WALLPAPER="/usr/share/backgrounds/forky-box/debian/lightdm_login.jpg"

OPT_OFFICE=""
OPT_DOUBLECMD="ask"
OPT_UPGRADE="ask"
OPT_EXTRA_THEMES="ask"
OPT_MODEM="ask"
OPT_FIREWALL="ask"
OPT_DEADBEEF="ask"
OPT_VBOX_GA="no"
LOG_FILE="/var/log/forky-box-install.log"

usage() { sed -n '3,17p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0; }

parse_args() {
    local arg
    for arg in "$@"; do
        case "${arg}" in
            -y|--yes)            ASSUME_YES=1 ;;
            --office=*)          OPT_OFFICE="${arg#*=}" ;;
            --no-doublecmd)      OPT_DOUBLECMD="no" ;;
            --upgrade-to-forky)  OPT_UPGRADE="yes" ;;
            --extra-themes)      OPT_EXTRA_THEMES="yes" ;;
            --modem)             OPT_MODEM="yes" ;;
            --no-firewall)       OPT_FIREWALL="no" ;;
            -h|--help)           usage ;;
            *) die "Nepoznata opcija: ${arg} (pogledaj --help)" ;;
        esac
    done
    case "${OPT_OFFICE}" in
        ""|wps|libreoffice|none) ;;
        *) die "--office mora biti wps, libreoffice ili none" ;;
    esac
}

start_logging() {
    # 3 i 4 čuvaju pravi terminal (za dijalog sa licencom MS fontova).
    exec 3>&1 4>&2
    exec > >(tee -a "${LOG_FILE}") 2>&1
    trap 'warn "Komanda nije uspela (linija ${LINENO}): ${BASH_COMMAND}"' ERR
    msg "Forky-Box instalacija, $(date '+%d.%m.%Y. %H:%M')"
}

# =============================================================================
# 1. Provera sistema
# =============================================================================
check_system() {
    step "Provera sistema"
    [[ -r /etc/os-release ]] || die "Nema /etc/os-release — ovo nije Debian?"
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ ${ID:-} == debian ]] || die "Forky-Box je namenjen Debianu (pronađeno: ${ID:-?})."

    FB_CODENAME="${VERSION_CODENAME:-}"
    if [[ -z ${FB_CODENAME} ]]; then
        # Na testing/sid sistemima VERSION_CODENAME ponekad nedostaje.
        FB_CODENAME="$(awk -F/ '{print $1}' /etc/debian_version)"
    fi
    msg "Sistem: ${PRETTY_NAME:-Debian} (${FB_CODENAME}), korisnik: ${TARGET_USER}"

    case "${FB_CODENAME}" in
        forky|sid) ;;
        trixie)
            if [[ ${OPT_UPGRADE} == ask ]]; then
                warn "Ovo je Debian 13 (Trixie). Forky-Box je pravljen za Forky (testing)."
                warn "Prelazak na testing se ne može vratiti nazad."
                if [[ ${ASSUME_YES} != 1 ]] && ask_yes_no "Prebaciti sistem na Forky?" d; then
                    OPT_UPGRADE=yes
                else
                    OPT_UPGRADE=no
                fi
            fi
            [[ ${OPT_UPGRADE} == yes ]] || note "Sistem ostaje na Trixie; neki paketi možda neće biti dostupni."
            ;;
        *)
            die "Podržani su Debian Forky (testing) i Trixie (13). Pronađeno: ${FB_CODENAME}."
            ;;
    esac

    FB_ARCH="$(dpkg --print-architecture)"
    [[ ${FB_ARCH} == amd64 ]] || note "Arhitektura ${FB_ARCH}: WPS Office i Double Commander iz upstream repoa postoje samo za amd64."

    if ! getent hosts deb.debian.org >/dev/null 2>&1; then
        die "Nema interneta (ne mogu da pronađem deb.debian.org). Poveži se i pokušaj ponovo."
    fi
}

# =============================================================================
# 2. Izbori na početku (da instalacija posle može da teče bez prekida)
# =============================================================================
ask_questions() {
    step "Podešavanja instalacije"
    local downloads deb_found=""
    downloads="${TARGET_HOME}/Downloads"
    compgen -G "${downloads}/wps-office*.deb" >/dev/null && deb_found=1
    compgen -G "${FB_DIR}/wps-office*.deb" >/dev/null && deb_found=1

    if [[ -z ${OPT_OFFICE} ]]; then
        local default=libreoffice
        [[ -n ${deb_found} ]] && default=wps
        echo "WPS Office nije u Debianu i nema stalan link za preuzimanje."
        echo "Za WPS: preuzmi .deb sa https://www.wps.com/office/linux/ u ~/Downloads pre pokretanja."
        [[ -n ${deb_found} ]] && msg "Pronađen WPS .deb paket."
        OPT_OFFICE="$(ask_choice "Kancelarijski paket:" "${default}" wps libreoffice none)"
    fi
    msg "Kancelarijski paket: ${OPT_OFFICE}"

    if [[ ${OPT_DOUBLECMD} == ask ]]; then
        OPT_DOUBLECMD=yes
    fi

    if [[ ${OPT_EXTRA_THEMES} == ask ]]; then
        if ask_yes_no "Instalirati i dodatne teme (DT dark, addy Openbox/GTK kolekcije sa GitHub/GitLab)?" n; then
            OPT_EXTRA_THEMES=yes
        else
            OPT_EXTRA_THEMES=no
        fi
    fi

    ask_vbox_guest_additions

    if [[ ${OPT_MODEM} == ask ]]; then
        if ask_yes_no "Koristiš li 3G/4G/5G modem (mobilni internet preko USB modema ili SIM kartice)?" n; then
            OPT_MODEM=yes
        else
            OPT_MODEM=no
        fi
    fi

    # DeaDBeeF (muzički plejer, nije u Debianu): pita se samo ako je .deb već preuzet;
    # inače se instalira kasnije iz menija Install (dodatno).
    if [[ ${OPT_DEADBEEF} == ask ]]; then
        OPT_DEADBEEF=no
        if compgen -G "${downloads}/deadbeef*.deb" >/dev/null \
           || compgen -G "$(user_xdg_dir DOWNLOAD)/deadbeef*.deb" >/dev/null \
           || compgen -G "${FB_DIR}/deadbeef*.deb" >/dev/null; then
            ask_yes_no "Pronađen je DeaDBeeF .deb (muzički plejer). Instalirati ga?" d && OPT_DEADBEEF=yes
        fi
    fi

    if [[ ${OPT_FIREWALL} == ask ]]; then
        if ask_yes_no "Uključiti firewall (ufw)? Dolazne veze se zabranjuju, osim SSH-a." d; then
            OPT_FIREWALL=yes
        else
            OPT_FIREWALL=no
        fi
    fi
}

# VirtualBox: Guest Additions se instaliraju sa CD-a koji se ubacuje u VirtualBox-u.
# Pitanje je na početku, da bi instalacija posle tekla bez prekida.
ask_vbox_guest_additions() {
    [[ $(systemd-detect-virt --vm 2>/dev/null || true) == oracle ]] || return 0
    if vbox_ga_installed; then
        msg "VirtualBox: Guest Additions su već instalirane."
        vbox_add_user_to_group || true
        return 0
    fi
    msg "Ovo je VirtualBox. Guest Additions (bolji miš, rezolucija, clipboard) instaliraju se sa CD-a."
    local mnt run reply
    mnt="$(mktemp -d)"
    while true; do
        if run="$(vbox_ga_find_cd "${mnt}")"; then
            umount "${mnt}" 2>/dev/null || true
            msg "Guest Additions CD je pronađen (${run##*/}); instaliraće se posle paketa."
            OPT_VBOX_GA=yes
            break
        fi
        if [[ ${ASSUME_YES} == 1 || ! -t 0 ]]; then
            note "Guest Additions CD nije ubačen. Kasnije: Devices → Insert Guest Additions CD image, pa sudo ./scripts/install_vbox_guest_additions.sh"
            break
        fi
        echo "U prozoru virtuelne mašine izaberi: Devices → Insert Guest Additions CD image"
        read -r -p "Pa pritisni Enter (ili upiši n da preskočiš Guest Additions): " reply || reply=n
        if [[ ${reply,,} == n* ]]; then
            note "Guest Additions preskočene. Kasnije: sudo ./scripts/install_vbox_guest_additions.sh"
            break
        fi
    done
    rmdir "${mnt}" 2>/dev/null || true
}

install_vbox_guest_additions() {
    [[ ${OPT_VBOX_GA} == yes ]] || return 0
    step "VirtualBox Guest Additions"
    FORKY_USER="${TARGET_USER}" bash "${FB_DIR}/scripts/install_vbox_guest_additions.sh" \
        || note "Guest Additions nisu instalirane. Pokušaj ručno: sudo ./scripts/install_vbox_guest_additions.sh"
}

# =============================================================================
# 3. APT izvori: contrib, non-free, non-free-firmware (+ opciono Trixie -> Forky)
# =============================================================================
FB_COMPONENTS="main contrib non-free non-free-firmware"

# Jednolinijski format (/etc/apt/sources.list, *.list)
fix_oneline_sources() {
    local file="$1" upgrade="$2" tmp
    tmp="$(mktemp)"
    awk -v comps="${FB_COMPONENTS}" -v upgrade="${upgrade}" '
        function is_debian(uri) {
            return (uri ~ /debian\.(org|net)/ || uri ~ /\/debian(-security)?\/?$/)
        }
        /^[[:space:]]*deb(-src)?[[:space:]]+cdrom:/ {
            print "# [forky-box] iskljuceno (instalacioni medij): " $0; next
        }
        /^[[:space:]]*deb(-src)?[[:space:]]/ {
            n = split($0, f, /[[:space:]]+/)
            i = (f[1] == "") ? 2 : 1          # preskoci vodeci razmak
            type = f[i]; i++
            opts = ""
            if (f[i] ~ /^\[/) {
                while (i <= n) { opts = opts (opts == "" ? "" : " ") f[i]; if (f[i] ~ /\]$/) { i++; break }; i++ }
            }
            uri = f[i]; suite = f[i + 1]
            if (!is_debian(uri)) { print; next }
            if (upgrade == "yes") {
                if (suite ~ /-backports$/) { print "# [forky-box] backports ne postoji za testing: " $0; next }
                sub(/^(trixie|stable)/, "forky", suite)
            }
            have = ""; comment = ""
            line = type (opts == "" ? "" : " " opts) " " uri " " suite
            for (j = i + 2; j <= n; j++) {
                if (f[j] ~ /^#/) { for (; j <= n; j++) comment = comment " " f[j]; break }
                if (f[j] == "") continue
                have = have " " f[j] " "
                line = line " " f[j]
            }
            m = split(comps, c, " ")
            for (j = 1; j <= m; j++) if (index(have, " " c[j] " ") == 0) line = line " " c[j]
            print line comment; next
        }
        { print }
    ' "${file}" > "${tmp}" && cat "${tmp}" > "${file}"
    rm -f -- "${tmp}"
}

# deb822 format (*.sources)
fix_deb822_sources() {
    local file="$1" upgrade="$2" tmp
    tmp="$(mktemp)"
    awk -v comps="${FB_COMPONENTS}" -v upgrade="${upgrade}" '
        function flush(   k, isdeb, line, have, m, c, j, s, out, ns, parts) {
            if (cnt == 0) return
            isdeb = 0
            for (k = 1; k <= cnt; k++)
                if (buf[k] ~ /^URIs:/ && (buf[k] ~ /debian\.(org|net)/ || buf[k] ~ /\/debian(-security)?\/?([[:space:]]|$)/)) isdeb = 1
            for (k = 1; k <= cnt; k++) {
                line = buf[k]
                if (isdeb && line ~ /^Components:/) {
                    have = " " substr(line, 12) " "
                    m = split(comps, c, " ")
                    for (j = 1; j <= m; j++) if (index(have, " " c[j] " ") == 0) line = line " " c[j]
                }
                if (isdeb && upgrade == "yes" && line ~ /^Suites:/) {
                    ns = split(substr(line, 8), parts, /[[:space:]]+/)
                    out = "Suites:"
                    for (j = 1; j <= ns; j++) {
                        s = parts[j]
                        if (s == "") continue
                        if (s ~ /-backports$/) continue
                        sub(/^(trixie|stable)/, "forky", s)
                        out = out " " s
                    }
                    line = out
                }
                print line
            }
            cnt = 0
        }
        /^[[:space:]]*$/ { flush(); print; next }
        { buf[++cnt] = $0 }
        END { flush() }
    ' "${file}" > "${tmp}" && cat "${tmp}" > "${file}"
    rm -f -- "${tmp}"
}

configure_apt_sources() {
    step "APT izvori (contrib, non-free, non-free-firmware)"
    local f upgrade=no
    [[ ${OPT_UPGRADE} == yes ]] && upgrade=yes
    shopt -s nullglob
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.list; do
        [[ -s ${f} ]] || continue
        backup_original "${f}"
        fix_oneline_sources "${f}" "${upgrade}"
        msg "Ažuriran: ${f}"
    done
    for f in /etc/apt/sources.list.d/*.sources; do
        grep -qiE '^URIs:.*debian' "${f}" || continue
        backup_original "${f}"
        fix_deb822_sources "${f}" "${upgrade}"
        msg "Ažuriran: ${f}"
    done
    shopt -u nullglob

    apt_update || die "apt-get update nije uspeo. Proveri izvore u /etc/apt (originali: *.forky-bak-* i /var/backups/forky-box)."
    step "Nadogradnja sistema (full-upgrade)"
    apt-get full-upgrade "${APT_OPTS[@]}" || die "apt-get full-upgrade nije uspeo."
}

# =============================================================================
# 4. Paketi
# =============================================================================
# Unapred odgovori na debconf pitanja koja bi prekinula instalaciju.
# (Licenca za MS fontove se namerno NE prihvata automatski.)
preseed_debconf() {
    debconf-set-selections <<'EOF'
iperf3 iperf3/start_daemon boolean false
EOF
}

install_packages() {
    step "Instalacija paketa"
    # iperf3 dolazi uz hardinfo2 (test brzine mreže); ne treba da radi kao server.
    preseed_debconf
    local section
    for section in osnova zvuk izgled aplikacije sistem; do
        msg "Grupa: ${section}"
        install_section "${PKG_LIST}" "${section}"
    done
    install_section "${PKG_LIST}" bez_preporuka --no-recommends

    step "Microsoft fontovi (pojaviće se licenca — prihvati je strelicama i Enter)"
    # Direktno na terminal, da bi debconf dijalog radio normalno.
    install_section "${PKG_LIST}" ms_fontovi --no-recommends >&3 2>&4

    # Ako je pulseaudio ostao sa starog sistema, PipeWire ga zamenjuje.
    if pkg_installed pulseaudio && pkg_installed pipewire-pulse; then
        apt-get purge "${APT_OPTS[@]}" pulseaudio || true
    fi
}

install_doublecmd() {
    step "Double Commander"
    local p
    if p="$(pick_pkg 'doublecmd-qt|doublecmd-gtk')"; then
        install_pkgs "${p}"
        return
    fi
    if [[ ${OPT_DOUBLECMD} != yes ]]; then
        note "Double Commander nije instaliran (nije u Forky-ju). Kasnije: sudo ./scripts/install_doublecmd.sh"
        return
    fi
    msg "Double Commander trenutno nije u Forky-ju; instaliram ga iz zvaničnog upstream repoa."
    bash "${FB_DIR}/scripts/install_doublecmd.sh" \
        || note "Double Commander nije instaliran. Pokušaj ručno: sudo ./scripts/install_doublecmd.sh"
}

install_office() {
    step "Kancelarijski paket: ${OPT_OFFICE}"
    case "${OPT_OFFICE}" in
        libreoffice)
            install_section "${PKG_LIST}" libreoffice
            ;;
        wps)
            FORKY_USER="${TARGET_USER}" bash "${FB_DIR}/scripts/install_wps_office.sh" \
                || note "WPS Office nije instaliran. Preuzmi .deb u ~/Downloads i pokreni: sudo ./scripts/install_wps_office.sh"
            ;;
        none) msg "Preskačem." ;;
    esac
}

install_deadbeef() {
    [[ ${OPT_DEADBEEF} == yes ]] || return 0
    step "DeaDBeeF"
    FORKY_USER="${TARGET_USER}" bash "${FB_DIR}/scripts/install_deadbeef.sh" \
        || note "DeaDBeeF nije instaliran. Kasnije: meni Install (dodatno) → DeaDBeeF"
}

# =============================================================================
# 5. Sistemska podešavanja
# =============================================================================
install_system_files() {
    step "Sistemski fajlovi (skripte, teme, pozadine, ikonice)"
    local f

    # Pomoćne skripte -> /usr/local/bin (vlasnik root, 755; ne 777)
    for f in "${FB_DIR}"/bin/*; do
        [[ -f ${f} ]] || continue
        install -m 755 -o root -g root -- "${f}" "/usr/local/bin/$(basename -- "${f}")"
    done
    # Stari debinfo iz Bullseye_Box-a (bio je u /usr/bin sa dozvolama 777)
    if [[ -f /usr/bin/debinfo ]] && ! dpkg -S /usr/bin/debinfo >/dev/null 2>&1; then
        rm -f /usr/bin/debinfo
    fi

    # Openbox tema
    rm -rf /usr/share/themes/Forky-Dark
    cp -r -- "${FB_DIR}/themes/Forky-Dark" /usr/share/themes/
    chmod -R u=rwX,go=rX /usr/share/themes/Forky-Dark

    # Pozadine
    install -d -m 755 /usr/share/backgrounds/forky-box
    cp -r -- "${FB_DIR}/wallpapers/." /usr/share/backgrounds/forky-box/
    chown -R root:root /usr/share/backgrounds/forky-box
    chmod -R u=rwX,go=rX /usr/share/backgrounds/forky-box

    # Ikonica za ncmpcpp (u hicolor temu, ne direktno u /usr/share/icons)
    install -D -m 644 "${FB_DIR}/icons/ncmpcpp-48.png" /usr/local/share/icons/hicolor/48x48/apps/ncmpcpp.png
    install -D -m 644 "${FB_DIR}/icons/ncmpcpp-64.png" /usr/local/share/icons/hicolor/64x64/apps/ncmpcpp.png

    # Skripte za naknadnu instalaciju (meni Install (dodatno) → forky-install),
    # da rade i kad se fascikla ~/Forky-Box obriše.
    local share=/usr/local/share/forky-box
    install -d -m 755 "${share}"
    rm -rf -- "${share:?}/scripts" "${share:?}/lib"
    cp -r -- "${FB_DIR}/scripts" "${FB_DIR}/lib" "${share}/"
    install -m 644 -- "${FB_DIR}/packages.list" "${share}/packages.list"
    chown -R root:root "${share}"
    chmod -R u=rwX,go=rX "${share}"
}

# Podrazumevani izgled za ceo sistem: važi za root prozore ("Otvori kao
# administrator", Synaptic...) i za nove korisnike.
configure_system_defaults() {
    step "Podrazumevani izgled za root i nove korisnike"
    local gtk=/etc/gtk-3.0/settings.ini
    install -d -m 755 /etc/gtk-3.0
    [[ -e ${gtk} ]] || printf '[Settings]\n' > "${gtk}"
    backup_original "${gtk}"
    set_ini_key "${gtk}" Settings gtk-theme-name "Arc-Dark"
    set_ini_key "${gtk}" Settings gtk-icon-theme-name "Papirus-Dark"
    set_ini_key "${gtk}" Settings gtk-font-name "Ubuntu 10"
    set_ini_key "${gtk}" Settings gtk-application-prefer-dark-theme "true"

    # PCManFM-Qt ovo čita kad korisnik (npr. root) nema svoj settings.conf
    install -d -m 755 /etc/xdg/pcmanfm-qt/default
    cat > /etc/xdg/pcmanfm-qt/default/settings.conf <<'EOF'
# Forky-Box: podrazumevana podešavanja PCManFM-Qt-a (za root i nove korisnike)
[System]
SuCommand=lxsudo dbus-run-session -- %s
Terminal=x-terminal-emulator
Archiver=xarchiver
FallbackIconThemeName=Papirus-Dark
EOF
}

configure_terminal_alternative() {
    step "Podrazumevani terminal (x-terminal-emulator -> Terminator)"
    # urxvt ostaje dostupan (urxvtcd sam pokreće urxvtd kad zatreba),
    # a može se izabrati i u Settings -> Alternatives.
    [[ -x /usr/bin/urxvtcd ]] && \
        update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/bin/urxvtcd 40
    if [[ -x /usr/bin/terminator ]]; then
        update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/bin/terminator 60
        update-alternatives --set x-terminal-emulator /usr/bin/terminator
    else
        note "Terminator nije instaliran; x-terminal-emulator nije menjan."
    fi
}

configure_lightdm() {
    step "LightDM (sesija Openbox, tema, pozadina)"
    install -d -m 755 /etc/lightdm/lightdm.conf.d
    cat > /etc/lightdm/lightdm.conf.d/50-forky-box.conf <<'EOF'
# Forky-Box
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=openbox
EOF
    local conf=/etc/lightdm/lightdm-gtk-greeter.conf
    if [[ -f ${conf} ]]; then
        backup_original "${conf}"
        set_ini_key "${conf}" greeter background "${LIGHTDM_WALLPAPER}"
        set_ini_key "${conf}" greeter theme-name "Arc-Dark"
        set_ini_key "${conf}" greeter icon-theme-name "Papirus-Dark"
        set_ini_key "${conf}" greeter font-name "Ubuntu 11"
        set_ini_key "${conf}" greeter clock-format "%H:%M  %d.%m.%Y."
        set_ini_key "${conf}" greeter indicators "~host;~spacer;~clock;~spacer;~layout;~session;~power"
    else
        note "Nema ${conf} — LightDM GTK greeter nije instaliran?"
    fi
    systemctl set-default graphical.target >/dev/null
}

configure_mpd_system() {
    # Debianov sistemski mpd zauzima port 6600 i ne koristi korisnikov config.
    # Muzika se pušta preko korisničkog servisa (systemctl --user), pa sistemski gasimo.
    if systemctl list-unit-files mpd.service >/dev/null 2>&1; then
        systemctl disable --now mpd.service mpd.socket >/dev/null 2>&1 || true
        msg "Sistemski mpd servis je isključen (koristi se korisnički)."
    fi
}

# Lakši sistem, kao na Lilidog-u:
#  - dbus-broker umesto dbus-daemon-a (brži i štedljiviji, radi posle restarta)
#  - ModemManager se gasi ako nema mobilnog modema (kablovski/Wi-Fi internet)
configure_system_services() {
    step "Sistemski servisi (dbus-broker, ModemManager)"
    # dbus-broker se instalira POSLEDNJI: do restarta i dalje radi stari dbus-daemon,
    # pa svaki paket koji posle njega dođe izazove poruku "Job for dbus-broker.service
    # failed". Ta poruka je tada bezopasna; ovako se pojavi samo jednom.
    if ! pkg_installed dbus-broker; then
        msg "Instaliram dbus-broker. Poruka 'Job for dbus-broker.service failed' je očekivana do restarta."
        install_pkgs dbus-broker
    fi
    if pkg_installed dbus-broker; then
        systemctl enable dbus-broker.service >/dev/null 2>&1 || true
        systemctl --global enable dbus-broker.service >/dev/null 2>&1 || true
        msg "dbus-broker je uključen (važi posle restarta)."
    fi
    if [[ ${OPT_MODEM} == no ]] && systemctl list-unit-files ModemManager.service >/dev/null 2>&1; then
        systemctl disable --now ModemManager.service >/dev/null 2>&1 || true
        systemctl mask ModemManager.service >/dev/null 2>&1 || true
        msg "ModemManager je isključen (vraćanje: sudo systemctl unmask ModemManager && sudo systemctl enable --now ModemManager)."
    fi
}

configure_firewall() {
    step "Firewall (ufw)"
    if [[ ${OPT_FIREWALL} == no ]]; then
        msg "Firewall nije uključen (po izboru). Kasnije: meni Install (dodatno) → Firewall"
        return 0
    fi
    bash "${FB_DIR}/scripts/setup_firewall.sh" \
        || note "Firewall nije podešen. Kasnije: meni Install (dodatno) → Firewall"
}

configure_network_manager() {
    # Interfejsi iz /etc/network/interfaces su "unmanaged" u NetworkManager-u,
    # pa nm-applet ne može da ih kontroliše. Jednostavne DHCP žične stavke
    # prepuštamo NetworkManager-u; Wi-Fi sa lozinkom ostavljamo netaknut.
    local f=/etc/network/interfaces
    [[ -f ${f} ]] || return 0
    pkg_installed network-manager || return 0
    if grep -qE '^[[:space:]]*wpa-|^[[:space:]]*wireless-' "${f}"; then
        note "U ${f} je podešen Wi-Fi; ostavljen je. Ako nm-applet prikazuje 'unmanaged', pogledaj docs/SAVETI.md."
        return 0
    fi
    # Menjamo samo ako postoji DHCP interfejs (osim lo) i nema statičkih adresa.
    if ! awk '$1 == "iface" && $2 != "lo" && $4 == "dhcp" { found = 1 } END { exit !found }' "${f}"; then
        return 0
    fi
    if awk '$1 == "iface" && $2 != "lo" && $4 == "static" { found = 1 } END { exit !found }' "${f}"; then
        note "U ${f} postoji statička adresa; ostavljen je netaknut."
        return 0
    fi
    backup_path "${f}"
    awk '
        function off(line) { print "# [forky-box] NetworkManager: " line }
        $1 == "auto" || $1 == "allow-hotplug" {
            keep = 1
            for (i = 2; i <= NF; i++) if ($i != "lo") keep = 0
            if (keep) print; else off($0)
            next
        }
        $1 == "iface" { inblock = ($2 != "lo"); if (inblock) off($0); else print; next }
        $1 == "source" || $1 == "source-directory" || $1 == "mapping" { inblock = 0; print; next }
        inblock && NF > 0 && $1 !~ /^#/ { off($0); next }
        { print }
    ' "$(backup_dest "${f}")" > "${f}"
    msg "Žična mreža iz ${f} prepuštena NetworkManager-u (važi posle restarta)."
}

# =============================================================================
# 6. Korisnička podešavanja
# =============================================================================
install_dotfiles() {
    step "Podešavanja za korisnika ${TARGET_USER}"
    local src rel dst mode

    as_user xdg-user-dirs-update >/dev/null 2>&1 || true
    MUSIC_DIR="$(user_xdg_dir MUSIC)"
    local d
    for d in "${MUSIC_DIR}" "${TARGET_HOME}/.local/bin" "${TARGET_HOME}/.local/share/mpd/playlists"; do
        user_mkdir "${d}"
    done

    # Šabloni (@HOME@, @USER@, @MUSIC_DIR@, @WALLPAPER@) se popunjavaju pre
    # poređenja, pa ponovno pokretanje ne pravi suvišne rezervne kopije.
    local tmp
    tmp="$(mktemp)"
    while IFS= read -r -d '' src; do
        rel="${src#"${FB_DIR}/dotfiles/"}"
        dst="${TARGET_HOME}/${rel}"
        mode=644
        [[ -x ${src} ]] && mode=755
        cp -- "${src}" "${tmp}"
        if grep -q '@[A-Z_]*@' "${tmp}"; then
            fill_placeholders "${tmp}" "HOME=${TARGET_HOME}" "USER=${TARGET_USER}" \
                "MUSIC_DIR=${MUSIC_DIR}" "WALLPAPER=${DEFAULT_WALLPAPER}"
        fi
        [[ ${rel} == .config/openbox/menu.xml ]] && write_office_menu "${tmp}"
        user_install_file "${tmp}" "${dst}" "${mode}"
    done < <(find "${FB_DIR}/dotfiles" -type f -print0)
    rm -f -- "${tmp}"

    install_geany_colorschemes
    configure_user_services
    configure_user_defaults
    configure_bashrc
}

# Ubacuje stavke za izabrani kancelarijski paket u Openbox meni (FAJL).
write_office_menu() {
    local menu="$1" office_items="" tmp
    case "${OPT_OFFICE}" in
        wps)
            office_items='		<item label="WPS Writer"><action name="Execute"><command>wps</command></action></item>
		<item label="WPS Spreadsheets"><action name="Execute"><command>et</command></action></item>
		<item label="WPS Presentation"><action name="Execute"><command>wpp</command></action></item>
		<item label="WPS PDF"><action name="Execute"><command>wpspdf</command></action></item>
		<separator/>'
            ;;
        libreoffice)
            office_items='		<item label="LibreOffice Writer"><action name="Execute"><command>libreoffice --writer</command></action></item>
		<item label="LibreOffice Calc"><action name="Execute"><command>libreoffice --calc</command></action></item>
		<item label="LibreOffice Impress"><action name="Execute"><command>libreoffice --impress</command></action></item>
		<separator/>'
            ;;
    esac
    tmp="$(mktemp)"
    awk -v items="${office_items}" '
        /@OFFICE_MENU@/ { if (items != "") print items; next }
        { print }
    ' "${menu}" > "${tmp}" && cat "${tmp}" > "${menu}"
    rm -f -- "${tmp}"
}

install_geany_colorschemes() {
    local tmp dst="${TARGET_HOME}/.config/geany/colorschemes"
    tmp="$(as_user mktemp -d)"
    if as_user git clone --quiet --depth 1 https://github.com/geany/geany-themes.git "${tmp}/geany-themes"; then
        user_mkdir "${dst}"
        as_user cp -- "${tmp}"/geany-themes/colorschemes/*.conf "${dst}/"
        msg "Geany šeme boja: $(find "${dst}" -name '*.conf' | wc -l)"
    else
        note "Geany šeme boja nisu preuzete (GitHub nedostupan?)."
    fi
    rm -rf -- "${tmp}"
}

configure_user_services() {
    # mpd se pokreće NA ZAHTEV (systemd socket aktivacija): tek kad se ncmpcpp ili
    # mpc poveže na 127.0.0.1:6600. Do tada ne zauzima memoriju (~60 MB).
    # Ograničenje na lokalni računar je u ~/.config/systemd/user/mpd.socket.d/.
    local udir=""
    [[ -f /usr/lib/systemd/user/mpd.socket ]] && udir=/usr/lib/systemd/user
    [[ -z ${udir} && -f /lib/systemd/user/mpd.socket ]] && udir=/lib/systemd/user
    if [[ -n ${udir} ]]; then
        local wants="${TARGET_HOME}/.config/systemd/user"
        rm -f -- "${wants}/default.target.wants/mpd.service"   # stara verzija: stalno uključen
        user_mkdir "${wants}/sockets.target.wants"
        if as_user ln -sfn "${udir}/mpd.socket" "${wants}/sockets.target.wants/mpd.socket"; then
            msg "mpd: pokreće se na zahtev (mpd.socket)."
        else
            note "mpd.socket nije uključen; ručno: systemctl --user enable --now mpd.socket"
        fi
    else
        note "mpd korisnički socket nije pronađen; ncmpcpp neće imati server."
    fi

    # VirtualBox: mpd bez PrivateUsers, inače fajlove iz deljenih fascikli koje mpd
    # prvi otvori niko više ne može da čita (objašnjenje je u samom fajlu).
    if [[ $(systemd-detect-virt --vm 2>/dev/null || true) == oracle ]]; then
        user_mkdir "${TARGET_HOME}/.config/systemd/user/mpd.service.d"
        as_user tee "${TARGET_HOME}/.config/systemd/user/mpd.service.d/forky-box-vbox.conf" \
            < "${FB_DIR}/extra/virtualbox/mpd-vbox.conf" >/dev/null
        msg "mpd: podešen za deljene fascikle VirtualBox-a."
    fi

    # picom pokreće forky-compositor (bira glx ili xrender), pa isključujemo
    # njegov XDG autostart da ne bi radila dva kompozitora.
    local autostart="${TARGET_HOME}/.config/autostart"
    user_mkdir "${autostart}"
    local name
    for name in picom compton; do
        printf '[Desktop Entry]\nType=Application\nName=%s\nHidden=true\n' "${name}" \
            | as_user tee "${autostart}/${name}.desktop" >/dev/null
    done
}

configure_user_defaults() {
    # Podrazumevani fajl menadžer (u Bullseye_Box-u se ovo izvršavalo kao root)
    as_user xdg-mime default pcmanfm-qt.desktop inode/directory 2>/dev/null || true

    # PCManFM-Qt: root prozor preko lxsudo (kao u LXQt-u), "Open in Terminal" u
    # našem terminalu (podrazumevano je xterm) i xarchiver za arhive.
    # Menjaju se samo ovi ključevi; ostala podešavanja korisnika ostaju.
    local pcm="${TARGET_HOME}/.config/pcmanfm-qt/default/settings.conf"
    user_mkdir "$(dirname -- "${pcm}")"
    [[ -e ${pcm} ]] || as_user touch -- "${pcm}"
    set_ini_key "${pcm}" System SuCommand "lxsudo dbus-run-session -- %s"
    set_ini_key "${pcm}" System Terminal "x-terminal-emulator"
    set_ini_key "${pcm}" System Archiver "xarchiver"
    set_ini_key "${pcm}" System FallbackIconThemeName "Papirus-Dark"
    local img
    for img in image/png image/jpeg image/gif image/webp image/bmp image/tiff; do
        as_user xdg-mime default nsxiv.desktop "${img}" 2>/dev/null || true
    done

    # Azote se otvara u kolekciji pozadina (/usr/share/backgrounds/forky-box),
    # dok korisnik ne izabere svoju fasciklu.
    as_user /usr/local/bin/forky-azote --seed || true
}

configure_bashrc() {
    set_managed_block "${TARGET_HOME}/.bashrc" '# Ovaj blok održava Forky-Box (forky-box.sh); izmene van njega se čuvaju.
case ":${PATH}:" in *":${HOME}/.local/bin:"*) ;; *) PATH="${HOME}/.local/bin:${PATH}" ;; esac
# Programi iz /opt (npr. /opt/deadbeef/bin) na kraj PATH-a
for forky_dir in /opt/*/bin; do
    [[ -d ${forky_dir} ]] || continue
    case ":${PATH}:" in *":${forky_dir}:"*) ;; *) PATH="${PATH}:${forky_dir}" ;; esac
done
unset forky_dir
# Informacije o sistemu pri otvaranju terminala
if [[ $- == *i* ]] && command -v debinfo >/dev/null 2>&1; then
    debinfo
fi'
}

install_extra_themes() {
    [[ ${OPT_EXTRA_THEMES} == yes ]] || return 0
    step "Dodatne teme"
    FORKY_USER="${TARGET_USER}" bash "${FB_DIR}/scripts/install_extra_themes.sh" \
        || note "Dodatne teme nisu instalirane."
}

# =============================================================================
# 7. Kraj
# =============================================================================
summary() {
    step "Gotovo"
    if (( ${#FB_MISSING_PKGS[@]} )); then
        warn "Paketi kojih trenutno nema u izvorima (preskočeni): ${FB_MISSING_PKGS[*]}"
    fi
    if (( ${#FB_FAILED_PKGS[@]} )); then
        warn "Paketi čija instalacija nije uspela: ${FB_FAILED_PKGS[*]}"
    fi
    local n
    for n in "${FB_NOTES[@]}"; do warn "${n}"; done
    msg "Zapisnik instalacije: ${LOG_FILE}"
    msg "Restartuj računar: sudo reboot"
}

main() {
    parse_args "$@"
    require_root
    detect_target_user
    start_logging
    check_system
    ask_questions
    configure_apt_sources
    install_packages
    install_doublecmd
    install_office
    install_deadbeef
    install_vbox_guest_additions
    install_system_files
    configure_system_defaults
    configure_terminal_alternative
    configure_lightdm
    configure_mpd_system
    configure_system_services
    configure_firewall
    configure_network_manager
    install_dotfiles
    install_extra_themes
    summary
}

# Kad se fajl uključi sa "source" (testovi), ništa se ne pokreće.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    main "$@"
fi
