#!/usr/bin/env bash
# VirtualBox (Oracle) na pravom računaru, iz zvaničnog Oracle repozitorijuma.
#
#   sudo ./scripts/install_virtualbox.sh            instaliraj najnoviji VirtualBox
#   sudo ./scripts/install_virtualbox.sh --remove   ukloni program i repozitorijum
#
# VirtualBox nije u Debian stable/testing (samo u unstable), pa se uzima Oracle
# repozitorijum (Signed-By, pin samo za pakete virtualbox-*). Oracle ima Debian
# 13 (trixie) i starije; na Forky-ju (testing) se koristi trixie. Posle toga se
# VirtualBox ažurira zajedno sa sistemom (apt). Nove grane (7.3, 8.0…) Oracle
# daje kao nov paket: tada ponovo pokreni ovu skriptu.
#
# U virtuelnoj mašini ovo nema smisla: tamo idu Guest Additions.

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

REPO_URL="https://download.virtualbox.org/virtualbox/debian"
KEY_URL="https://www.virtualbox.org/download/oracle_vbox_2016.asc"
KEY_FPR="B9F8D658297AF3EFC18D5CDFA2F683C52980AECF"   # Oracle Corporation (VirtualBox archive signing key)
KEYRING="/etc/apt/keyrings/oracle-virtualbox-2016.gpg"
SOURCES="/etc/apt/sources.list.d/virtualbox.sources"
PIN="/etc/apt/preferences.d/virtualbox.pref"

if [[ ${1:-} == --remove ]]; then
    mapfile -t pkgs < <(dpkg-query -W -f='${Package}\n' 'virtualbox-[0-9]*' 2>/dev/null)
    (( ${#pkgs[@]} )) && apt-get purge -y "${pkgs[@]}"
    rm -f -- "${SOURCES}" "${PIN}" "${KEYRING}"
    apt-get update || true
    msg "VirtualBox i Oracle repozitorijum su uklonjeni (virtuelne mašine u ~/VirtualBox VMs ostaju)."
    exit 0
fi

virt="$(systemd-detect-virt --vm 2>/dev/null || true)"
[[ -z ${virt} || ${virt} == none ]] || die "Ovo je virtuelna mašina (${virt}). VirtualBox se instalira na domaćinu."
[[ $(dpkg --print-architecture) == amd64 ]] || die "Oracle repozitorijum za Debian postoji samo za amd64."

# Suite: Oracle nema testing, pa Forky koristi trixie.
codename="$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release)"
case "${codename}" in
    bookworm|bullseye|trixie) suite="${codename}" ;;
    *) suite="trixie" ;;
esac

apt-get install -y ca-certificates curl gpg

step "Ključ Oracle repozitorijuma"
install -d -m 755 /etc/apt/keyrings
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT
curl -fsSL "${KEY_URL}" -o "${tmp}/key.asc" || die "Ne mogu da preuzmem ${KEY_URL}"
gpg --dearmor < "${tmp}/key.asc" > "${tmp}/key.gpg" || die "Ključ nije ispravan."
gpg --show-keys --with-colons "${tmp}/key.gpg" 2>/dev/null \
    | awk -F: '$1 == "fpr" {print $10}' | grep -qix "${KEY_FPR}" \
    || die "Preuzeti ključ nije Oracle VirtualBox ključ (${KEY_FPR})."
install -m 644 "${tmp}/key.gpg" "${KEYRING}"

step "Repozitorijum (${suite})"
cat > "${SOURCES}" <<EOF
# VirtualBox — Oracle repozitorijum (Forky-Box, scripts/install_virtualbox.sh)
Types: deb
URIs: ${REPO_URL}
Suites: ${suite}
Components: contrib
Architectures: amd64
Signed-By: ${KEYRING}
EOF

# Iz ovog repoa uzimaju se samo paketi VirtualBox-a.
cat > "${PIN}" <<'EOF'
Package: virtualbox-*
Pin: origin "download.virtualbox.org"
Pin-Priority: 500

Package: *
Pin: origin "download.virtualbox.org"
Pin-Priority: 1
EOF

apt-get update || die "apt-get update nije uspeo."

step "Alati za modul jezgra (vboxdrv)"
install_pkgs build-essential dkms "linux-headers-$(dpkg --print-architecture)"
pkg_available "linux-headers-$(uname -r)" && install_pkgs "linux-headers-$(uname -r)"

step "Instalacija"
# Najnovija grana koju repo nudi (virtualbox-7.2, virtualbox-7.3…)
pkg="$(apt-cache pkgnames virtualbox- 2>/dev/null | grep -E '^virtualbox-[0-9]+\.[0-9]+$' | sort -V | tail -n 1)"
[[ -n ${pkg} ]] || die "U Oracle repozitorijumu nije pronađen paket virtualbox-X.Y."
# Starija grana (npr. virtualbox-7.1) se uklanja: dve grane ne mogu zajedno.
mapfile -t old < <(dpkg-query -W -f='${Package}\n' 'virtualbox-[0-9]*' 2>/dev/null | grep -vx "${pkg}")
(( ${#old[@]} )) && apt-get purge -y "${old[@]}"
apt-get install -y "${pkg}" || die "Instalacija ${pkg} nije uspela."

# Pristup USB uređajima iz virtuelnih mašina
if getent group vboxusers >/dev/null; then
    usermod -aG vboxusers "${TARGET_USER}" && msg "Korisnik ${TARGET_USER} dodat u grupu vboxusers (važi posle odjave/prijave)."
fi

ver="$(VBoxManage --version 2>/dev/null | grep -oE '^[0-9]+\.[0-9]+\.[0-9]+' || true)"
msg "Instaliran ${pkg}${ver:+ (${ver})}. Ažurira se zajedno sa sistemom (apt)."
cat <<EOF

Extension Pack (nije obavezan; besplatan samo za ličnu i obrazovnu upotrebu, PUEL licenca):
  https://www.virtualbox.org/wiki/Downloads → "Accept and download" (verzija ${ver:-ista kao VirtualBox}),
  pa u VirtualBox-u File → Tools → Extensions → Install.
Guest Additions za mašine dolaze uz VirtualBox: u prozoru mašine Devices → Insert Guest Additions CD image.
EOF
