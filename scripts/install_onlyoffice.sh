#!/usr/bin/env bash
# OnlyOffice Desktop Editors iz zvaničnog repozitorijuma OnlyOffice-a.
#
#   sudo ./scripts/install_onlyoffice.sh            instaliraj
#   sudo ./scripts/install_onlyoffice.sh --remove   ukloni program i repozitorijum
#
# OnlyOffice nije u Debianu. Repozitorijum ima jedan suite ("squeeze") za sva
# Debian izdanja, pa prelaz Trixie → Forky ne traži nikakvu izmenu, a program
# se ažurira zajedno sa sistemom (apt). Pin propušta iz tog repoa samo
# OnlyOffice pakete. Samo za amd64.
#
# Poziva ga meni Install (dodatno) → OnlyOffice i forky-box.sh --office=onlyoffice.

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

REPO_URL="https://download.onlyoffice.com/repo/debian"
KEY_URL="https://download.onlyoffice.com/GPG-KEY-ONLYOFFICE"
# Rezerva: isti ključ sa Ubuntu servera ključeva (HTTPS umesto hkp:80 iz uputstva).
KEY_URL2="https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x8320CA65CB2DE8E5"
KEY_ID="8320CA65CB2DE8E5"     # Ascensio System Limited (ONLYOFFICE) <support@onlyoffice.com>
KEYRING="/etc/apt/keyrings/onlyoffice.gpg"
SOURCES="/etc/apt/sources.list.d/onlyoffice.sources"
PIN="/etc/apt/preferences.d/onlyoffice.pref"

if [[ ${1:-} == --remove ]]; then
    apt-get purge -y onlyoffice-desktopeditors || true
    rm -f -- "${SOURCES}" "${PIN}" "${KEYRING}"
    apt-get update || true
    msg "OnlyOffice i njegov repozitorijum su uklonjeni."
    exit 0
fi

[[ $(dpkg --print-architecture) == amd64 ]] || die "OnlyOffice repozitorijum postoji samo za amd64."

apt-get install -y ca-certificates curl gpg

step "Ključ repozitorijuma"
install -d -m 755 /etc/apt/keyrings
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT
curl -fsSL "${KEY_URL}" -o "${tmp}/key.asc" \
    || curl -fsSL "${KEY_URL2}" -o "${tmp}/key.asc" \
    || die "Ne mogu da preuzmem ključ OnlyOffice repozitorijuma."
gpg --dearmor < "${tmp}/key.asc" > "${tmp}/key.gpg" || die "Ključ nije ispravan."
# Proveri da je to baš ključ OnlyOffice repozitorijuma.
gpg --show-keys --with-colons "${tmp}/key.gpg" 2>/dev/null \
    | awk -F: '$1 == "fpr" {print $10}' | grep -qi "${KEY_ID}\$" \
    || die "Preuzeti ključ nije ključ OnlyOffice repozitorijuma (${KEY_ID})."
install -m 644 "${tmp}/key.gpg" "${KEYRING}"

step "Repozitorijum"
cat > "${SOURCES}" <<EOF
# OnlyOffice — zvanični repozitorijum (Forky-Box, scripts/install_onlyoffice.sh)
Types: deb
URIs: ${REPO_URL}
Suites: squeeze
Components: main
Architectures: amd64
Signed-By: ${KEYRING}
EOF

# Iz ovog repoa uzimaju se samo paketi OnlyOffice-a.
cat > "${PIN}" <<'EOF'
Package: onlyoffice-*
Pin: origin "download.onlyoffice.com"
Pin-Priority: 500

Package: *
Pin: origin "download.onlyoffice.com"
Pin-Priority: 1
EOF

apt-get update || die "apt-get update nije uspeo."

step "Instalacija"
apt-get install -y onlyoffice-desktopeditors || die "Instalacija OnlyOffice-a nije uspela."
msg "OnlyOffice je instaliran (meni Office; komanda: desktopeditors)."
msg "Ažurira se zajedno sa sistemom (sudo apt update && sudo apt full-upgrade)."
