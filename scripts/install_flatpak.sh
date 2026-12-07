#!/usr/bin/env bash
# Flatpak + Flathub.
#
#   sudo ./scripts/install_flatpak.sh
#
# Programi sa Flathub-a se posle instaliraju sa:
#   flatpak install flathub <id>      (npr. flatpak install flathub org.gimp.GIMP)
# i pojavljuju se u meniju Applications posle sledeće prijave
# (Debianov paket sam dodaje Flatpak putanje, nije potrebno menjati PATH).

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

install_pkgs flatpak
pkg_installed flatpak || die "Flatpak nije instaliran."
flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
msg "Flathub je dodat. Odjavi se i ponovo prijavi."
