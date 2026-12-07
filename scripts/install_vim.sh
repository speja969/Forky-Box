#!/usr/bin/env bash
# Vim sa dodacima (vim-plug, NERDTree, fzf, coc.nvim, teme...) za sve korisnike.
#
#   sudo ./scripts/install_vim.sh
#
# - vim-gtk3 (podrška za sistemski clipboard) i nodejs (za coc.nvim)
# - vim-plug i dodaci u /etc/vim (zajednički za sve korisnike)
# - ~/.vimrc za tvog korisnika, root-a i nove korisnike (/etc/skel)
# Dodaci se menjaju u scripts/vim/vimrc.local. Original: debian-openbox (Leonardo Marco).

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root
detect_target_user

vim_dir="${FB_DIR}/scripts/vim"
mark='"DEBIAN-OPENBOX-vim'

step "Paketi"
install_pkgs vim-gtk3 nodejs git curl

step "vim-plug u /etc/vim"
install -d -m 755 /etc/vim/autoload /etc/vim/plugged
curl -fsSLo /etc/vim/autoload/plug.vim \
    https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim \
    || die "vim-plug nije preuzet."

step "/etc/vim/vimrc.local"
local_rc=/etc/vim/vimrc.local
tmp="$(mktemp)"
cat "${vim_dir}/vimrc.local" > "${tmp}"
if [[ -s ${local_rc} ]]; then
    backup_path "${local_rc}"
    # zadrži tuđe linije, ukloni stare Forky-Box/Bullseye_Box linije
    grep -vF -- "${mark}" "${local_rc}" >> "${tmp}" || true
fi
install -m 644 "${tmp}" "${local_rc}"
rm -f -- "${tmp}"

step "Preuzimanje dodataka (PlugInstall)"
vim -E -s -u "${local_rc}" -i NONE +'PlugInstall --sync' +qa || warn "PlugInstall je prijavio grešku."
chmod -R u=rwX,go=rX /etc/vim/plugged

step "Podešavanje .vimrc"
for home in /etc/skel /root "${TARGET_HOME}"; do
    if [[ ${home} == "${TARGET_HOME}" ]]; then
        user_install_file "${vim_dir}/vimrc" "${home}/.vimrc" 644
    else
        backup_path "${home}/.vimrc"
        install -m 644 "${vim_dir}/vimrc" "${home}/.vimrc"
    fi
done
msg "Vim je podešen."
