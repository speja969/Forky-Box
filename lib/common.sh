# shellcheck shell=bash
# Forky-Box: zajedničke funkcije za sve instalacione skripte.
# Ovaj fajl se uključuje (source), ne pokreće se direktno.

# ---------------------------------------------------------------------------
# Ispis
# ---------------------------------------------------------------------------
if [[ -t 1 ]]; then
    C_RESET=$'\e[0m'; C_BOLD=$'\e[1m'; C_RED=$'\e[31m'
    C_GREEN=$'\e[32m'; C_YELLOW=$'\e[33m'; C_BLUE=$'\e[34m'
else
    C_RESET=''; C_BOLD=''; C_RED=''; C_GREEN=''; C_YELLOW=''; C_BLUE=''
fi

step() { printf '\n%s==> %s%s\n' "${C_BOLD}${C_BLUE}" "$*" "${C_RESET}"; }
msg()  { printf '%s[+]%s %s\n' "${C_GREEN}" "${C_RESET}" "$*"; }
warn() { printf '%s[!]%s %s\n' "${C_YELLOW}" "${C_RESET}" "$*" >&2; }
die()  { printf '%s[x] GREŠKA:%s %s\n' "${C_RED}" "${C_RESET}" "$*" >&2; exit 1; }

# Upozorenja koja se ponavljaju na kraju instalacije
declare -a FB_NOTES=()
note() { FB_NOTES+=("$*"); warn "$*"; }

# ---------------------------------------------------------------------------
# Korisnik za koga se sistem podešava
# ---------------------------------------------------------------------------
require_root() {
    [[ ${EUID} -eq 0 ]] || die "Pokreni skriptu sa sudo: sudo $0"
}

# Postavlja TARGET_USER, TARGET_GROUP i TARGET_HOME.
# Korisnik se uzima iz SUDO_USER (ne iz logname, koji ne radi u svim terminalima).
detect_target_user() {
    TARGET_USER="${FORKY_USER:-${SUDO_USER:-}}"
    if [[ -z ${TARGET_USER} || ${TARGET_USER} == root ]]; then
        die "Skriptu pokreni kao običan korisnik preko sudo (npr. 'sudo ./forky-box.sh'), ne kao root."
    fi
    id "${TARGET_USER}" >/dev/null 2>&1 || die "Korisnik '${TARGET_USER}' ne postoji."
    TARGET_GROUP="$(id -gn "${TARGET_USER}")"
    TARGET_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6)"
    [[ -d ${TARGET_HOME} ]] || die "Home direktorijum '${TARGET_HOME}' ne postoji."
    export TARGET_USER TARGET_GROUP TARGET_HOME
}

# Pokreće komandu kao ciljni korisnik, sa njegovim HOME-om.
as_user() {
    sudo -u "${TARGET_USER}" -H -- "$@"
}

# ---------------------------------------------------------------------------
# Pitanja (ASSUME_YES=1 => prihvata podrazumevani odgovor)
# ---------------------------------------------------------------------------
ASSUME_YES="${ASSUME_YES:-0}"

# ask_yes_no "Pitanje" [d|n]  -> vraća 0 za DA
ask_yes_no() {
    local question="$1" default="${2:-d}" reply prompt
    if [[ ${default} == d ]]; then prompt='[D/n]'; else prompt='[d/N]'; fi
    if [[ ${ASSUME_YES} == 1 || ! -t 0 ]]; then
        printf '%s %s %s\n' "${question}" "${prompt}" "(podrazumevano: ${default})"
        [[ ${default} == d ]]
        return
    fi
    while true; do
        read -r -p "${question} ${prompt} " reply || reply=''
        reply="${reply,,}"
        [[ -z ${reply} ]] && reply="${default}"
        case "${reply}" in
            d|da|y|yes) return 0 ;;
            n|ne|no)    return 1 ;;
            *) echo "Odgovori sa d (da) ili n (ne)." ;;
        esac
    done
}

# ask_choice "Pitanje" default opcija1 opcija2 ...  -> ispisuje izabranu opciju
ask_choice() {
    local question="$1" default="$2" reply i
    shift 2
    local -a options=("$@")
    if [[ ${ASSUME_YES} == 1 || ! -t 0 ]]; then
        printf '%s\n' "${default}"
        return
    fi
    {
        echo "${question}"
        for i in "${!options[@]}"; do
            printf '  %d) %s\n' "$((i + 1))" "${options[$i]}"
        done
    } >&2
    while true; do
        read -r -p "Izbor [podrazumevano: ${default}]: " reply || reply=''
        [[ -z ${reply} ]] && { printf '%s\n' "${default}"; return; }
        if [[ ${reply} =~ ^[0-9]+$ ]] && (( reply >= 1 && reply <= ${#options[@]} )); then
            printf '%s\n' "${options[$((reply - 1))]}"
            return
        fi
        echo "Unesi broj od 1 do ${#options[@]}." >&2
    done
}

# ---------------------------------------------------------------------------
# APT
# ---------------------------------------------------------------------------
APT_OPTS=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

apt_update() { apt-get update; }

# Da li paket ima kandidata za instalaciju u trenutnim izvorima?
pkg_available() {
    local cand
    cand="$(apt-cache policy -- "$1" 2>/dev/null | awk '/Candidate:/ {print $2; exit}')"
    [[ -n ${cand} && ${cand} != "(none)" ]]
}

pkg_installed() {
    dpkg-query -W -f='${Status}' -- "$1" 2>/dev/null | grep -q '^install ok installed$'
}

# Od "a|b|c" vraća prvi paket koji postoji u izvorima (ili ništa).
pick_pkg() {
    local alt
    local -a alts
    IFS='|' read -r -a alts <<< "$1"
    for alt in "${alts[@]}"; do
        alt="${alt// /}"
        [[ -z ${alt} ]] && continue
        if pkg_available "${alt}"; then
            printf '%s\n' "${alt}"
            return 0
        fi
    done
    return 1
}

# Čita jednu sekciju iz packages.list i ispisuje stavke (jedna po redu).
read_pkg_section() {
    local file="$1" section="$2"
    awk -v want="[${section}]" '
        /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
        /^\[.*\]$/ { cur = $0; next }
        cur == want { sub(/[[:space:]]+#.*$/, ""); gsub(/[[:space:]]/, ""); print }
    ' "${file}"
}

declare -a FB_MISSING_PKGS=() FB_FAILED_PKGS=()

# install_pkgs [--no-recommends] stavka...
# Stavka može biti "paket" ili "a|b|c". Paketi koji ne postoje se preskaču i
# beleže; ako grupna instalacija ne uspe, paketi se instaliraju jedan po jedan.
install_pkgs() {
    local -a extra=() resolved=()
    local item p
    if [[ ${1:-} == --no-recommends ]]; then
        extra=(--no-install-recommends)
        shift
    fi
    for item in "$@"; do
        if p="$(pick_pkg "${item}")"; then
            resolved+=("${p}")
            [[ ${item} == *"|"* && ${item%%|*} != "${p}" ]] && msg "Umesto '${item%%|*}' instaliram '${p}'."
        else
            FB_MISSING_PKGS+=("${item}")
            warn "Nije pronađen u izvorima: ${item}"
        fi
    done
    (( ${#resolved[@]} )) || return 0
    if ! apt-get install "${APT_OPTS[@]}" "${extra[@]}" "${resolved[@]}"; then
        warn "Grupna instalacija nije uspela, pokušavam paket po paket..."
        for p in "${resolved[@]}"; do
            apt-get install "${APT_OPTS[@]}" "${extra[@]}" "${p}" || FB_FAILED_PKGS+=("${p}")
        done
    fi
}

install_section() {
    local file="$1" section="$2"
    shift 2
    local -a items=()
    mapfile -t items < <(read_pkg_section "${file}" "${section}")
    (( ${#items[@]} )) || { warn "Sekcija [${section}] je prazna."; return 0; }
    install_pkgs "$@" "${items[@]}"
}

# ---------------------------------------------------------------------------
# Fajlovi
# ---------------------------------------------------------------------------
BACKUP_STAMP="${BACKUP_STAMP:-$(date +%Y%m%d-%H%M%S)}"

# Gde ide rezervna kopija. Za *.d direktorijume (npr. /etc/apt/sources.list.d)
# kopija ide u /var/backups/forky-box, jer bi je apt inače prijavljivao pri svakom
# pokretanju ("Ignoring file ... invalid filename extension").
backup_dest() {
    local path="$1" stamp="${2:-${BACKUP_STAMP}}"
    case "${path}" in
        /etc/*.d/*) printf '/var/backups/forky-box/%s.forky-bak-%s\n' "${path//\//_}" "${stamp}" ;;
        *)          printf '%s.forky-bak-%s\n' "${path}" "${stamp}" ;;
    esac
}

# Pravi rezervnu kopiju postojećeg fajla/direktorijuma (jednom po pokretanju).
backup_path() {
    local path="$1" dest
    dest="$(backup_dest "${path}")"
    if [[ -e ${path} && ! -e ${dest} ]]; then
        mkdir -p -- "$(dirname -- "${dest}")"
        cp -a -- "${path}" "${dest}"
        msg "Rezervna kopija: ${dest}"
    fi
}

# Kao backup_path, ali samo ako još ne postoji nijedna Forky-Box kopija
# (za sistemske fajlove čuva se original pre prve izmene).
backup_original() {
    local path="$1"
    compgen -G "$(backup_dest "${path}" '*')" >/dev/null && return 0
    backup_path "${path}"
}

# Pravi direktorijum u home-u ciljnog korisnika (sa svim roditeljima), sa
# korisnikom kao vlasnikom. Ako je neki od njih ostao u vlasništvu root-a
# (npr. posle ranijeg "sudo mkdir"), vraća ga korisniku.
user_mkdir() {
    local dir="$1" path part
    local -a parts
    if [[ ${dir} != "${TARGET_HOME}"/* ]]; then
        as_user mkdir -p -- "${dir}"
        return
    fi
    path="${TARGET_HOME}"
    IFS=/ read -r -a parts <<< "${dir#"${TARGET_HOME}"/}"
    for part in "${parts[@]}"; do
        [[ -z ${part} ]] && continue
        path="${path}/${part}"
        if [[ -L ${path} ]]; then
            continue
        elif [[ ! -e ${path} ]]; then
            mkdir -m 755 -- "${path}" || return 1
            chown "${TARGET_USER}:${TARGET_GROUP}" -- "${path}"
        elif [[ -d ${path} && $(stat -c %u -- "${path}") == 0 ]]; then
            chown "${TARGET_USER}:${TARGET_GROUP}" -- "${path}"
        fi
    done
}

# Kopira fajl u home ciljnog korisnika sa ispravnim vlasnikom i dozvolama.
# user_install_file IZVOR CILJ [MOD]
user_install_file() {
    local src="$1" dst="$2" mode="${3:-644}"
    user_mkdir "$(dirname -- "${dst}")" || return 1
    if [[ -e ${dst} ]] && ! cmp -s -- "${src}" "${dst}"; then
        backup_path "${dst}"
    fi
    install -o "${TARGET_USER}" -g "${TARGET_GROUP}" -m "${mode}" -- "${src}" "${dst}"
}

# Zamenjuje @PLACEHOLDER@ vrednosti u fajlu ciljnog korisnika.
# fill_placeholders FAJL KLJUČ=VREDNOST ...
fill_placeholders() {
    local file="$1" kv key val
    shift
    for kv in "$@"; do
        key="${kv%%=*}"
        val="${kv#*=}"
        val="${val//\\/\\\\}"
        val="${val//&/\\&}"
        val="${val//|/\\|}"
        sed -i "s|@${key}@|${val}|g" -- "${file}"
    done
}

# Dodaje blok teksta između markera; ponovno pokretanje zamenjuje stari blok.
# set_managed_block FAJL TEKST
set_managed_block() {
    local file="$1" text="$2"
    local begin='# >>> forky-box >>>' end='# <<< forky-box <<<'
    local tmp
    [[ -e ${file} ]] || as_user touch -- "${file}"
    tmp="$(mktemp)"
    awk -v b="${begin}" -v e="${end}" '
        $0 == b { skip = 1; next }
        $0 == e { skip = 0; next }
        !skip { print }
    ' "${file}" > "${tmp}"
    { cat "${tmp}"; printf '%s\n%s\n%s\n' "${begin}" "${text}" "${end}"; } > "${file}"
    rm -f -- "${tmp}"
    chown "${TARGET_USER}:${TARGET_GROUP}" -- "${file}"
}

# Postavlja kljuc=vrednost u [sekciji] INI fajla (pravi sekciju ako ne postoji).
set_ini_key() {
    local file="$1" section="$2" key="$3" value="$4"
    local tmp
    tmp="$(mktemp)"
    awk -v sec="[${section}]" -v key="${key}" -v val="${value}" '
        BEGIN { insec = 0; done = 0 }
        /^\[.*\]/ {
            if (insec && !done) { print key "=" val; done = 1 }
            insec = ($0 == sec)
            print; next
        }
        insec && !done && ($0 ~ "^[#[:space:]]*" key "[[:space:]]*=") { print key "=" val; done = 1; next }
        { print }
        END {
            if (!done) {
                if (!insec) print "\n" sec
                print key "=" val
            }
        }
    ' "${file}" > "${tmp}"
    cat "${tmp}" > "${file}"
    rm -f -- "${tmp}"
}

# Vraća XDG korisnički direktorijum (npr. MUSIC -> /home/x/Muzika).
user_xdg_dir() {
    local kind="$1" dir
    dir="$(as_user xdg-user-dir "${kind}" 2>/dev/null || true)"
    if [[ -z ${dir} || ${dir} == "${TARGET_HOME}" || ${dir} == "${TARGET_HOME}/" ]]; then
        case "${kind}" in
            MUSIC)    dir="${TARGET_HOME}/Music" ;;
            PICTURES) dir="${TARGET_HOME}/Pictures" ;;
            DOWNLOAD) dir="${TARGET_HOME}/Downloads" ;;
            *)        dir="${TARGET_HOME}" ;;
        esac
    fi
    printf '%s\n' "${dir}"
}

# ---------------------------------------------------------------------------
# VirtualBox Guest Additions
# ---------------------------------------------------------------------------
vbox_ga_installed() {
    [[ -x /usr/sbin/VBoxService ]] || compgen -G '/opt/VBoxGuestAdditions-*' >/dev/null
}

VBOX_DL="https://download.virtualbox.org/virtualbox"

# Verzija instaliranih Guest Additions (npr. 7.2.22), iz /opt/VBoxGuestAdditions-*
# (ne traži root). Prazno ako nisu instalirane.
vbox_ga_version() {
    local d v="" best=""
    for d in /opt/VBoxGuestAdditions-*; do
        [[ -d ${d} ]] || continue
        v="${d##*/VBoxGuestAdditions-}"
        if [[ -z ${best} ]] || dpkg --compare-versions "${v}" gt "${best}"; then best="${v}"; fi
    done
    if [[ -z ${best} ]] && command -v VBoxControl >/dev/null 2>&1; then
        best="$(VBoxControl --version 2>/dev/null | grep -oE '^[0-9]+\.[0-9]+\.[0-9]+' | head -n 1)"
    fi
    printf '%s\n' "${best}"
}

# Verzija VirtualBox-a na domaćinu (traži root). VirtualBox je upisuje u DMI
# (tip 11: "vboxVer_7.2.22"), pa radi i pre instalacije Guest Additions.
# Rezerva: guest property koju čita VBoxControl. Prazno ako se ne zna.
vbox_host_version() {
    local v=""
    v="$(grep -aohE 'vboxVer_[0-9]+\.[0-9]+\.[0-9]+' /sys/firmware/dmi/tables/DMI \
             /sys/firmware/dmi/entries/11-*/raw 2>/dev/null | head -n 1 | sed 's/^vboxVer_//')"
    if [[ -z ${v} ]] && command -v dmidecode >/dev/null 2>&1; then
        v="$(dmidecode -t 11 2>/dev/null | grep -oE 'vboxVer_[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 | sed 's/^vboxVer_//')"
    fi
    if [[ -z ${v} ]] && command -v VBoxControl >/dev/null 2>&1; then
        v="$(VBoxControl --nologo guestproperty get /VirtualBox/HostInfo/VBoxVer 2>/dev/null \
             | sed -n 's/^Value: *\([0-9][0-9.]*\).*/\1/p' | head -n 1)"
    fi
    printf '%s\n' "${v}"
}

# Najnovija verzija VirtualBox-a sa sajta (veća od LATEST.TXT i LATEST-STABLE.TXT).
vbox_latest_version() {
    local f v best=""
    for f in LATEST.TXT LATEST-STABLE.TXT; do
        v="$(curl -fsSL --max-time 15 "${VBOX_DL}/${f}" 2>/dev/null | tr -d '[:space:]')"
        [[ ${v} =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || continue
        if [[ -z ${best} ]] || dpkg --compare-versions "${v}" gt "${best}"; then best="${v}"; fi
    done
    printf '%s\n' "${best}"
}

# Zapis za meni Install (dodatno): oznaka ↑ kad su Guest Additions starije od
# VirtualBox-a na domaćinu (meni radi bez lozinke, a verzija domaćina traži root).
vbox_write_versions() {
    install -d -m 755 /run/forky-box
    printf 'HOST=%s\nGA=%s\n' "$(vbox_host_version)" "$(vbox_ga_version)" > /run/forky-box/vbox-versions
    chmod 644 /run/forky-box/vbox-versions
}

# Deljene fascikle (/media/sf_*) su root:vboxsf 0770: korisnik mora biti u grupi vboxsf.
# Grupu pravi instalacija Guest Additions; važi od sledeće prijave.
vbox_add_user_to_group() {
    getent group vboxsf >/dev/null || return 0
    id -nG "${TARGET_USER}" | tr ' ' '\n' | grep -qx vboxsf && return 0
    usermod -aG vboxsf "${TARGET_USER}" && msg "Korisnik ${TARGET_USER} dodat u grupu vboxsf (deljene fascikle, posle odjave/prijave)."
}

# Traži VBoxLinuxAdditions.run na ubačenom Guest Additions CD-u. Ako CD nije
# montiran, montira ga (samo za čitanje) u zadati prazan direktorijum.
# Ispisuje putanju do .run fajla; vraća 1 ako CD nije ubačen.
vbox_ga_find_cd() {
    local mnt="$1" f dev
    for f in /media/cdrom*/VBoxLinuxAdditions.run /media/*/VBox_GAs_*/VBoxLinuxAdditions.run \
             /mnt/VBoxLinuxAdditions.run; do
        [[ -f ${f} ]] && { printf '%s\n' "${f}"; return 0; }
    done
    for dev in /dev/sr0 /dev/sr1 /dev/cdrom; do
        [[ -b ${dev} ]] || continue
        if mount -o ro "${dev}" "${mnt}" 2>/dev/null; then
            if [[ -f ${mnt}/VBoxLinuxAdditions.run ]]; then
                printf '%s\n' "${mnt}/VBoxLinuxAdditions.run"
                return 0
            fi
            umount "${mnt}" 2>/dev/null || true
        fi
    done
    return 1
}
