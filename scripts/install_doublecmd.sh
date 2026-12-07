#!/usr/bin/env bash
# Double Commander iz zvaničnog upstream repoa (openSUSE Build Service, home:Alexx2000).
#
# Double Commander je izbačen iz Debian testing-a (Forky) zbog zavisnosti od GTK2.
# Ova skripta dodaje upstream repozitorijum sa potpisanim ključem (bez trusted=yes)
# i pinuje ga tako da iz njega dolaze SAMO paketi Double Commandera.
#
#   sudo ./scripts/install_doublecmd.sh            instaliraj (Qt6 verzija)
#   sudo ./scripts/install_doublecmd.sh --remove   ukloni program i repozitorijum
#
# Kad se doublecmd vrati u Debian, dovoljno je:  sudo ./scripts/install_doublecmd.sh --remove
# pa  sudo apt install doublecmd-qt

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

OBS_DIST="${DOUBLECMD_OBS_DIST:-Debian_13}"
BASE_URL="https://download.opensuse.org/repositories/home:/Alexx2000/${OBS_DIST}"
KEYRING="/etc/apt/keyrings/doublecmd-obs.gpg"
SOURCES="/etc/apt/sources.list.d/doublecmd-obs.sources"
PIN="/etc/apt/preferences.d/doublecmd-obs.pref"

if [[ ${1:-} == --remove ]]; then
    apt-get purge -y 'doublecmd-*' || true
    rm -f -- "${SOURCES}" "${PIN}" "${KEYRING}"
    apt-get update
    msg "Double Commander i upstream repozitorijum su uklonjeni."
    exit 0
fi

[[ $(dpkg --print-architecture) == amd64 ]] || die "Upstream paketi postoje samo za amd64."

apt-get install -y ca-certificates curl gpg

step "Ključ repozitorijuma"
install -d -m 755 /etc/apt/keyrings
tmp="$(mktemp)"
curl -fsSL "${BASE_URL}/Release.key" -o "${tmp}" || die "Ne mogu da preuzmem ${BASE_URL}/Release.key"
gpg --dearmor < "${tmp}" > "${tmp}.gpg" || die "Ključ nije ispravan."
install -m 644 "${tmp}.gpg" "${KEYRING}"
rm -f -- "${tmp}" "${tmp}.gpg"

step "Repozitorijum ${OBS_DIST}"
cat > "${SOURCES}" <<EOF
# Double Commander — upstream (Forky-Box, scripts/install_doublecmd.sh)
Types: deb
URIs: ${BASE_URL}/
Suites: /
Signed-By: ${KEYRING}
EOF

# Iz ovog repoa uzimaju se samo paketi Double Commandera i njegove biblioteke.
cat > "${PIN}" <<'EOF'
Package: doublecmd-* libqt6pas* libqt5pas* libunrar*
Pin: origin "download.opensuse.org"
Pin-Priority: 500

Package: *
Pin: origin "download.opensuse.org"
Pin-Priority: 1
EOF

apt-get update || die "apt-get update nije uspeo."

step "Instalacija"
for p in doublecmd-qt6 doublecmd-qt doublecmd-gtk; do
    if pkg_available "${p}" && apt-get install -y "${p}"; then
        msg "Instaliran ${p}."
        exit 0
    fi
done
die "Nijedna verzija Double Commandera nije mogla da se instalira."
