#!/usr/bin/env bash
# LibreOffice (Writer, Calc, Impress) sa srpskim jezikom i pravopisom,
# isti paketi kao u odeljku [libreoffice] u packages.list.
#
#   sudo ./scripts/install_libreoffice.sh
#
# Poziva ga meni Install (dodatno) → LibreOffice (forky-box.sh to radi sam
# kad se pri instalaciji izabere LibreOffice).

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

step "LibreOffice"
apt-get update -qq || warn "apt-get update nije uspeo; pokušavam sa postojećim spiskom paketa."
install_section "${FB_DIR}/packages.list" libreoffice
pkg_installed libreoffice-writer || die "LibreOffice nije instaliran."
msg "LibreOffice je instaliran (meni Applications → Office)."
