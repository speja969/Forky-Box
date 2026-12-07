#!/usr/bin/env bash
# Dodatne teme u ~/.themes:
#   - DT Dark Theme (Derek Taylor) — Openbox/GTK, korišćena u Bullseye_Box-u
#     (repozitorijum je arhiviran, ali i dalje može da se preuzme)
#   - addy-dclxvi: openbox-theme-collections i gtk-theme-collections
#
#   sudo ./scripts/install_extra_themes.sh
# Teme se biraju u ObConf-u (Openbox) i lxappearance-u (GTK).

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

themes="${TARGET_HOME}/.themes"
user_mkdir "${themes}"   # Bullseye_Box ga je pravio kao root
tmp="$(as_user mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

clone() { as_user git clone --quiet --depth 1 "$1" "$2"; }

step "DT Dark Theme"
if clone https://gitlab.com/dwt1/dt-dark-theme.git "${tmp}/dt-dark-theme"; then
    rm -rf -- "${tmp}/dt-dark-theme/.git"
    rm -rf -- "${themes}/dt-dark-theme"
    as_user cp -r -- "${tmp}/dt-dark-theme" "${themes}/"
    msg "Instalirana: ${themes}/dt-dark-theme"
else
    warn "DT Dark Theme nije preuzeta."
fi

step "addy-dclxvi kolekcije (Openbox i GTK)"
for repo in openbox-theme-collections gtk-theme-collections; do
    if clone "https://github.com/addy-dclxvi/${repo}.git" "${tmp}/${repo}"; then
        rm -rf -- "${tmp:?}/${repo}/.git"
        find "${tmp}/${repo}" -mindepth 1 -maxdepth 1 -type d -print0 \
            | while IFS= read -r -d '' d; do
                rm -rf -- "${themes:?}/$(basename -- "${d}")"
                as_user cp -r -- "${d}" "${themes}/"
            done
        msg "Instalirana kolekcija ${repo}"
    else
        warn "${repo} nije preuzet."
    fi
done
