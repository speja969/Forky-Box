#!/usr/bin/env bash
# NVIDIA vlasnički drajver iz Debianovog non-free repozitorijuma.
#
#   sudo ./scripts/install_nvidia_driver.sh
#
# - proverava da li postoji NVIDIA kartica
# - instalira kernel headere i nvidia-detect, pa paket koji nvidia-detect preporuči
# - Secure Boot: posle restarta će se pojaviti plavi MOK ekran za upis ključa
#   (lozinku koju zada dkms/mokutil treba ukucati tada)

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

lspci | grep -qiE '(VGA|3D).*NVIDIA' || die "Nije pronađena NVIDIA grafička kartica."

arch="$(dpkg --print-architecture)"
step "Kernel headeri i nvidia-detect"
install_pkgs "linux-headers-${arch}" nvidia-detect

recommended="$(nvidia-detect 2>/dev/null | awk '
    /recommended to install/ { want = 1; next }
    want && $1 ~ /^nvidia-/ { print $1; exit }')"
if [[ -z ${recommended} ]]; then
    nvidia-detect || true
    die "nvidia-detect nije preporučio paket (stara kartica? pogledaj ispis iznad)."
fi

step "Instalacija: ${recommended}"
install_pkgs "${recommended}" firmware-misc-nonfree
(( ${#FB_FAILED_PKGS[@]} + ${#FB_MISSING_PKGS[@]} == 0 )) || die "Instalacija nije uspela."

if command -v mokutil >/dev/null 2>&1 && mokutil --sb-state 2>/dev/null | grep -qi enabled; then
    warn "Secure Boot je uključen: posle restarta potvrdi upis ključa (Enroll MOK)."
fi
msg "Gotovo. Restartuj računar: sudo reboot"
