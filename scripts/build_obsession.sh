#!/usr/bin/env bash
# Prozor za izlaz (obsession-logout), Forky-Box verzija: GTK3 sa zatamnjenom
# pozadinom i Esc za zatvaranje. Izvorni kod i objašnjenje: extra/obsession/FORKY-BOX.md
#
#   sudo ./scripts/build_obsession.sh            prevedi i instaliraj u /usr/local/bin
#   sudo ./scripts/build_obsession.sh --remove   vrati Debianov obsession-logout
#
# Alati i -dev paketi se instaliraju samo za prevođenje, pa se uklanjaju oni koje je
# skripta sama dodala. Debianov paket obsession ostaje (slike dugmadi, prevodi).

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

SRC="${FB_DIR}/extra/obsession"
DEST="/usr/local/bin/obsession-logout"
BUILD_DEPS=(gcc make pkg-config libgtk-3-dev libdbus-1-dev libx11-dev)

if [[ ${1:-} == --remove ]]; then
    rm -f -- "${DEST}"
    msg "Uklonjen ${DEST}; koristi se Debianov obsession-logout."
    exit 0
fi

[[ -f ${SRC}/obsession-logout.c ]] || die "Nema izvornog koda: ${SRC}"
pkg_installed obsession || install_pkgs obsession
pkg_installed obsession || warn "Paket obsession nije instaliran: dugmad će biti bez slika."

step "Prozor za izlaz (obsession-logout, Forky-Box verzija)"
before="$(dpkg-query -W -f='${Package}\n' | sort)"
apt-get install -y --no-install-recommends "${BUILD_DEPS[@]}" \
    || die "Ne mogu da instaliram alate za prevođenje."

work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT
cp -r -- "${SRC}/." "${work}/"
rc=0
( cd "${work}" && CFLAGS="-O2 -Wall -Wno-deprecated-declarations" make --no-print-directory obsession-logout ) || rc=$?
if (( rc == 0 )); then
    install -m 755 -o root -g root -- "${work}/obsession-logout" "${DEST}"
    msg "Instaliran ${DEST}."
fi

# Ukloni samo pakete koje je ova skripta dodala.
after="$(dpkg-query -W -f='${Package}\n' | sort)"
mapfile -t added < <(comm -13 <(printf '%s\n' "${before}") <(printf '%s\n' "${after}"))
if (( ${#added[@]} )); then
    msg "Uklanjam alate za prevođenje (${#added[@]} paketa)."
    apt-get purge -y "${added[@]}" >/dev/null || warn "Neki paketi za prevođenje nisu uklonjeni."
fi

(( rc == 0 )) || die "Prevođenje obsession-logout nije uspelo."
