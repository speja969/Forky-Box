#!/usr/bin/env bash
# VirtualBox Guest Additions: instalacija i ažuriranje (bolji miš, rezolucija
# koja prati prozor, zajednički clipboard i deljene fascikle).
#
#   sudo ./scripts/install_vbox_guest_additions.sh            instaliraj ili ažuriraj
#   sudo ./scripts/install_vbox_guest_additions.sh --status   samo prikaži verzije
#   sudo ./scripts/install_vbox_guest_additions.sh --force    instaliraj i kad su ažurne
#
# Guest Additions treba da budu iste verzije kao VirtualBox na domaćinu. Skripta
# pročita tu verziju (VirtualBox je upisuje u DMI virtuelne mašine), pa uzme:
#   1. ubačen Guest Additions CD (Devices → Insert Guest Additions CD image), ili
#   2. isti ISO sa download.virtualbox.org (provera SHA256), ako CD nije ubačen.
# Ako na domaćinu nije najnoviji VirtualBox, ispiše šta i odakle da se preuzme.
#
# Debianovi paketi virtualbox-guest-* postoje samo u unstable, zato zvanični ISO.
# forky-box.sh ovo pokreće sam kad prepozna VirtualBox; meni Install (dodatno).

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

MODE="install"
case "${1:-}" in
    --status) MODE="status" ;;
    --force)  MODE="force" ;;
    "") ;;
    *) die "Nepoznata opcija: $1 (--status ili --force)" ;;
esac

virt="$(systemd-detect-virt --vm 2>/dev/null || true)"
[[ ${virt} == oracle ]] || die "Ovo nije VirtualBox virtuelna mašina (pronađeno: ${virt:-none})."

ver_lt() { dpkg --compare-versions "$1" lt "$2"; }

host="$(vbox_host_version)"
ga="$(vbox_ga_version)"
latest="$(vbox_latest_version)"

step "Verzije"
echo "  VirtualBox na domaćinu:   ${host:-nepoznato}"
echo "  Guest Additions u mašini: ${ga:-nisu instalirane}"
echo "  Najnoviji VirtualBox:     ${latest:-nepoznato (nema interneta?)}"

# Uputstvo za domaćina, kad tamo nije najnovija verzija.
host_update_help() {
    cat <<EOF

${C_BOLD}Na domaćinu nije najnoviji VirtualBox (${host} → ${latest}).${C_RESET}
Ažuriranje se radi na domaćinu, ne u ovoj mašini (prvo ugasi sve virtuelne mašine):
  1. Otvori https://www.virtualbox.org/wiki/Downloads
  2. Domaćin Windows: klikni "Windows hosts" → VirtualBox-${latest}-…-Win.exe, pokreni ga
     i potvrđuj podrazumevane izbore (postojeće mašine ostaju).
     Domaćin Linux: "Linux distributions" → paket za svoj Debian (npr. Debian 13), ili
     Oracle repozitorijum (na Forky-Box-u: meni Install (dodatno) → VirtualBox).
  3. Extension Pack (samo ako ga koristiš): na istoj stranici "Accept and download"
     (verzija ${latest}), pa u VirtualBox-u File → Tools → Extensions → Install.
     Besplatan je samo za ličnu i obrazovnu upotrebu (PUEL licenca).
  4. Pokreni mašinu i ponovo ovu stavku: Guest Additions se ažuriraju na ${latest}.
EOF
}

# Novi kerneli traže noviji VirtualBox (Forky: kernel 7.3 od VirtualBox-a 7.2.18).
kernel_warning() {
    local target="$1" k newest=""
    for k in /lib/modules/*/; do
        k="${k%/}"; k="${k##*/}"
        if [[ -z ${newest} ]] || dpkg --compare-versions "${k}" gt "${newest}"; then newest="${k}"; fi
    done
    [[ -n ${target} && -n ${newest} ]] || return 0
    if dpkg --compare-versions "${newest}" ge 7.3 && ver_lt "${target}" 7.2.18; then
        warn "Kernel ${newest} traži Guest Additions 7.2.18 ili noviji (ove su ${target})."
        warn "Prvo ažuriraj VirtualBox na domaćinu, inače moduli neće moći da se naprave."
    fi
}

host_old=""
if [[ -n ${host} && -n ${latest} ]] && ver_lt "${host}" "${latest}"; then
    host_old=1
    host_update_help
fi

if [[ ${MODE} == status ]]; then
    vbox_write_versions
    exit 0
fi

# Da li je posao uopšte potreban?
if [[ -n ${ga} && ${MODE} != force ]]; then
    if [[ -n ${host} ]] && ! ver_lt "${ga}" "${host}"; then
        echo
        msg "Guest Additions su ažurne (${ga}, isto kao VirtualBox na domaćinu)."
        [[ -n ${host_old} ]] && msg "Kad ažuriraš VirtualBox na domaćinu, ponovo pokreni ovu stavku."
        vbox_add_user_to_group || true
        vbox_write_versions
        exit 0
    fi
    [[ -z ${host} ]] && warn "Verzija domaćina nije poznata; koristiću ubačen CD."
fi

target="${host:-}"
kernel_warning "${target:-${ga:-}}"

work="$(mktemp -d)"
mnt="${work}/mnt"
mkdir -p "${mnt}"
cleanup() { umount "${mnt}" 2>/dev/null || true; rm -rf -- "${work}"; }
trap cleanup EXIT

# 1. Ubačen CD (uvek iste verzije kao VirtualBox na domaćinu)
run=""
if run="$(vbox_ga_find_cd "${mnt}")"; then
    msg "Koristim ubačen Guest Additions CD."
elif [[ -n ${target} ]]; then
    # 2. ISO sa download.virtualbox.org, iste verzije kao domaćin
    step "Preuzimanje Guest Additions ${target}"
    install_pkgs ca-certificates curl
    iso="VBoxGuestAdditions_${target}.iso"
    curl -fL --progress-bar -o "${work}/${iso}" "${VBOX_DL}/${target}/${iso}" \
        || die "Preuzimanje nije uspelo: ${VBOX_DL}/${target}/${iso}
Ubaci CD (Devices → Insert Guest Additions CD image) pa pokreni ponovo."
    curl -fsSL -o "${work}/SHA256SUMS" "${VBOX_DL}/${target}/SHA256SUMS" \
        || die "Ne mogu da preuzmem SHA256SUMS za proveru."
    ( cd "${work}" && grep -E "[ *]${iso}\$" SHA256SUMS | sed 's/ \*/  /' | sha256sum -c --quiet - ) \
        || die "Provera SHA256 nije prošla: preuzeti ISO nije ispravan."
    msg "ISO proveren (SHA256)."
    mount -o loop,ro "${work}/${iso}" "${mnt}" || die "Ne mogu da montiram ${iso}."
    run="${mnt}/VBoxLinuxAdditions.run"
    [[ -f ${run} ]] || die "Na ISO-u nema VBoxLinuxAdditions.run."
else
    die "Guest Additions CD nije ubačen, a verzija domaćina nije poznata.
U prozoru mašine: Devices → Insert Guest Additions CD image, pa ponovo pokreni."
fi

step "Alati za prevođenje modula (build-essential, dkms, kernel headeri)"
arch="$(dpkg --print-architecture)"
install_pkgs build-essential dkms "linux-headers-${arch}" bzip2
# Headeri za kernel koji sada radi (posle prelaska na Forky ih ponekad više nema;
# tada se moduli prave za novi kernel, koji se pokreće posle restarta).
pkg_available "linux-headers-$(uname -r)" && install_pkgs "linux-headers-$(uname -r)"

step "Instalacija Guest Additions"
# Stare Guest Additions instaler sam uklanja. Izlazni kod 2 = "važi posle restarta".
rc=0
sh "${run}" --nox11 || rc=$?
if (( rc != 0 && rc != 2 )); then
    die "Instalacija Guest Additions nije uspela (kod ${rc}). Pogledaj /var/log/vboxadd-setup.log"
fi

# Moduli za sve instalirane kernele (i za novi kernel posle prelaska na Forky).
if [[ -x /sbin/rcvboxadd ]]; then
    /sbin/rcvboxadd quicksetup all || warn "rcvboxadd quicksetup nije uspeo za sve kernele."
fi

# Deljene fascikle (Settings → Shared Folders u VirtualBox-u)
vbox_add_user_to_group || true
vbox_write_versions

msg "Guest Additions $(vbox_ga_version) su instalirane. Restartuj mašinu: sudo reboot"
