#!/usr/bin/env bash
# WPS Office + fontovi koji mu nedostaju (simboli za formule i sl.).
#
# WPS nije u Debianu, a direktni linkovi za preuzimanje se menjaju sa svakim
# izdanjem (zato je link u Bullseye_Box-u prestao da radi). Postupak:
#   1. Na https://www.wps.com/office/linux/ izaberi "Deb Package" i sačuvaj ga
#      u ~/Downloads (ili ~/Preuzimanja).
#   2. sudo ./scripts/install_wps_office.sh            (pronalazi najnoviji .deb)
#      sudo ./scripts/install_wps_office.sh putanja/wps-office_XXX_amd64.deb

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

[[ $(dpkg --print-architecture) == amd64 ]] || die "WPS Office za Linux postoji samo za amd64."

deb="${1:-}"
if [[ -z ${deb} ]]; then
    dl="$(user_xdg_dir DOWNLOAD)"
    deb="$(ls -1t -- "${dl}"/wps-office*.deb "${TARGET_HOME}"/Downloads/wps-office*.deb \
                     "${FB_DIR}"/wps-office*.deb 2>/dev/null | head -n 1 || true)"
fi
if [[ -z ${deb} || ! -f ${deb} ]]; then
    warn "Nije pronađen wps-office*.deb."
    echo "Preuzmi 'Deb Package' sa https://www.wps.com/office/linux/ u ~/Downloads,"
    echo "pa ponovo pokreni: sudo ./scripts/install_wps_office.sh"
    exit 1
fi
deb="$(readlink -f -- "${deb}")"

step "Instalacija: $(basename -- "${deb}")"
# apt preuzima i lokalni .deb kao korisnik _apt, koji ne može da čita home fasciklu
# ("couldn't be accessed by user '_apt'"): zato ide iz privremene fascikle.
apt_tmp="$(mktemp -d)"
chmod 755 "${apt_tmp}"
install -m 644 -- "${deb}" "${apt_tmp}/"
apt-get install -y "${apt_tmp}/$(basename -- "${deb}")" || { rm -rf -- "${apt_tmp}"; die "Instalacija WPS-a nije uspela."; }
rm -rf -- "${apt_tmp}"

step "Fontovi za WPS (ttf-wps-fonts)"
tmp="$(mktemp -d)"
if git clone --quiet --depth 1 https://github.com/iamdh4/ttf-wps-fonts.git "${tmp}/fonts"; then
    install -d -m 755 /usr/share/fonts/truetype/wps-fonts
    find "${tmp}/fonts" -maxdepth 1 -type f \( -iname '*.ttf' -o -iname '*.otf' \) \
        -exec install -m 644 -t /usr/share/fonts/truetype/wps-fonts {} +
    fc-cache -f >/dev/null
    msg "Fontovi instalirani u /usr/share/fonts/truetype/wps-fonts"
else
    warn "Fontovi nisu preuzeti (GitHub nedostupan?)."
fi
rm -rf -- "${tmp}"
msg "WPS Office je instaliran."
