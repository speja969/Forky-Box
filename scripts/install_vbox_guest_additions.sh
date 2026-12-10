#!/usr/bin/env bash
# VirtualBox Guest Additions (bolji miš, promena rezolucije sa prozorom,
# zajednički clipboard i deljene fascikle).
#
# Debianovi paketi virtualbox-guest-* postoje samo u unstable, pa se koristi
# zvanični Guest Additions CD iz VirtualBox-a:
#   1. U prozoru virtuelne mašine: Devices → Insert Guest Additions CD image
#   2. sudo ./scripts/install_vbox_guest_additions.sh
#   3. sudo reboot
#
# forky-box.sh ovo pokreće sam kad prepozna VirtualBox.

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

virt="$(systemd-detect-virt --vm 2>/dev/null || true)"
[[ ${virt} == oracle ]] || die "Ovo nije VirtualBox virtuelna mašina (pronađeno: ${virt:-none})."

if vbox_ga_installed; then
    msg "Guest Additions su već instalirane."
    vbox_add_user_to_group
    exit 0
fi

mnt="$(mktemp -d)"
cleanup() { umount "${mnt}" 2>/dev/null || true; rmdir "${mnt}" 2>/dev/null || true; }
trap cleanup EXIT

run="$(vbox_ga_find_cd "${mnt}")" \
    || die "Guest Additions CD nije ubačen. U prozoru mašine: Devices → Insert Guest Additions CD image, pa ponovo pokreni."

step "Alati za prevođenje modula (build-essential, dkms, kernel headeri)"
arch="$(dpkg --print-architecture)"
install_pkgs build-essential dkms "linux-headers-${arch}" bzip2
# Headeri za kernel koji sada radi (posle prelaska na Forky ih ponekad više nema;
# tada se moduli prave za novi kernel, koji se pokreće posle restarta).
pkg_available "linux-headers-$(uname -r)" && install_pkgs "linux-headers-$(uname -r)"

step "Instalacija Guest Additions sa CD-a"
# Izlazni kod 2 znači "instalirano, moduli važe posle restarta".
sh "${run}" --nox11
rc=$?
if (( rc != 0 && rc != 2 )); then
    die "Instalacija Guest Additions nije uspela (kod ${rc}). Pogledaj /var/log/vboxadd-setup.log"
fi

# Moduli za sve instalirane kernele (i za novi kernel posle prelaska na Forky).
if [[ -x /sbin/rcvboxadd ]]; then
    /sbin/rcvboxadd quicksetup all || warn "rcvboxadd quicksetup nije uspeo za sve kernele."
fi

# Deljene fascikle (Settings → Shared Folders u VirtualBox-u)
vbox_add_user_to_group || true

msg "Guest Additions su instalirane. Restartuj mašinu: sudo reboot"
