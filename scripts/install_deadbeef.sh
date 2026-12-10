#!/usr/bin/env bash
# DeaDBeeF — muzički plejer (nije u Debianu).
#
# Zvanični .deb instalira program u /opt/deadbeef; Forky-Box dodaje
# /opt/*/bin u PATH, pa radi i komanda "deadbeef". Postupak:
#   1. Na https://deadbeef.sourceforge.io/download.html preuzmi
#      "universal deb package amd64" u ~/Downloads (ili ~/Preuzimanja).
#   2. sudo ./scripts/install_deadbeef.sh            (pronalazi najnoviji .deb)
#      sudo ./scripts/install_deadbeef.sh putanja/deadbeef-static_XXX_amd64.deb
#
# Poziva ga forky-box.sh (kad pronađe .deb) i meni Install (dodatno) → DeaDBeeF.

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

DOWNLOAD_PAGE="https://deadbeef.sourceforge.io/download.html"

deb="${1:-}"
if [[ -z ${deb} ]]; then
    dl="$(user_xdg_dir DOWNLOAD)"
    # shellcheck disable=SC2012  # ls -t: najnoviji .deb; imena paketa su bez razmaka
    deb="$(ls -1t -- "${dl}"/deadbeef*.deb "${TARGET_HOME}"/Downloads/deadbeef*.deb \
                     "${FB_DIR}"/deadbeef*.deb 2>/dev/null | head -n 1 || true)"
fi
if [[ -z ${deb} || ! -f ${deb} ]]; then
    warn "Nije pronađen deadbeef*.deb."
    echo "Preuzmi \"universal deb package amd64\" sa ${DOWNLOAD_PAGE}"
    echo "u ~/Downloads, pa ponovo pokreni instalaciju DeaDBeeF-a."
    exit 1
fi
deb="$(readlink -f -- "${deb}")"

step "Instalacija: $(basename -- "${deb}")"
# apt preuzima i lokalni .deb kao korisnik _apt, koji ne može da čita home fasciklu
# ("couldn't be accessed by user '_apt'"): zato ide iz privremene fascikle.
apt_tmp="$(mktemp -d)"
chmod 755 "${apt_tmp}"
install -m 644 -- "${deb}" "${apt_tmp}/"
apt-get install -y "${apt_tmp}/$(basename -- "${deb}")" || { rm -rf -- "${apt_tmp}"; die "Instalacija DeaDBeeF-a nije uspela."; }
rm -rf -- "${apt_tmp}"

bin=""
for b in /opt/deadbeef/bin/deadbeef /usr/bin/deadbeef; do
    [[ -x ${b} ]] && { bin="${b}"; break; }
done
[[ -n ${bin} ]] || die "Paket je instaliran, ali program deadbeef nije pronađen."

# Stavka u meniju Applications: ako je paket ne sadrži, napravi se ovde.
if ! compgen -G "/usr/share/applications/*deadbeef*.desktop" >/dev/null \
   && ! compgen -G "/usr/local/share/applications/*deadbeef*.desktop" >/dev/null; then
    icon="$(find /opt/deadbeef -type f \( -name 'deadbeef*.svg' -o -name 'deadbeef*.png' \) \
                2>/dev/null | sort -r | head -n 1 || true)"
    install -d -m 755 /usr/local/share/applications
    cat > /usr/local/share/applications/deadbeef.desktop <<EOF
[Desktop Entry]
Type=Application
Name=DeaDBeeF
GenericName=Audio Player
Comment=Listen to music
Exec=${bin} %F
Icon=${icon:-audio-x-generic}
Terminal=false
Categories=AudioVideo;Audio;Player;
MimeType=audio/mpeg;audio/flac;audio/ogg;audio/x-vorbis+ogg;audio/x-wav;audio/mp4;audio/x-ms-wma;audio/x-mpegurl;
EOF
    msg "Dodata stavka u meni: /usr/local/share/applications/deadbeef.desktop"
fi

msg "DeaDBeeF je instaliran: meni Applications, ili komanda deadbeef (u novom terminalu)."
