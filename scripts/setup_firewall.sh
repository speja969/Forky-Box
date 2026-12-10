#!/usr/bin/env bash
# Firewall (ufw) kao u Forky-Box-u: dolazne veze zabranjene, odlazne dozvoljene,
# SSH dozvoljen uz zaštitu od pogađanja lozinke. Ponovno pokretanje ne duplira
# pravila, a postojeća pravila korisnika ostaju.
#
#   sudo ./scripts/setup_firewall.sh
#
# Poziva ga forky-box.sh i meni Install (dodatno) → Firewall.

set -Euo pipefail
FB_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
# shellcheck source=../lib/common.sh
source "${FB_DIR}/lib/common.sh"
require_root

if ! command -v ufw >/dev/null 2>&1; then
    msg "Instaliram ufw..."
    apt-get install -y ufw >/dev/null || die "ufw nije instaliran."
fi

# Sve dolazno zabranjeno, sve odlazno dozvoljeno. Odgovori na veze koje
# računar sam započne (web, ažuriranja, torrenti...) i dalje prolaze.
ufw default deny incoming >/dev/null
ufw default allow outgoing >/dev/null

# SSH server (Debian instaler: "SSH server"): dozvoljen, uz zaštitu od
# pogađanja lozinke (ufw limit: najviše 6 novih veza za 30 s sa iste adrese).
if [[ -x /usr/sbin/sshd ]]; then
    port="" ports=""
    ports="$(/usr/sbin/sshd -T 2>/dev/null | awk '$1 == "port" { print $2 }' | sort -u)"
    # sshd -T ne radi kad ssh nije pokrenut: tada pročitaj Port iz podešavanja.
    [[ -n ${ports} ]] || ports="$(cat /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null \
        | awk 'tolower($1) == "port" && $2 ~ /^[0-9]+$/ { print $2 }' | sort -u)"
    [[ -n ${ports} ]] || ports=22
    for port in ${ports}; do
        if ufw limit "${port}/tcp" comment 'SSH' >/dev/null; then
            msg "SSH (port ${port}) je dozvoljen, uz zaštitu od pogađanja lozinke."
        else
            warn "Nije uspelo pravilo za SSH (port ${port})."
        fi
    done
else
    msg "SSH server nije instaliran; ako ga dodaš kasnije: sudo ufw limit ssh"
fi

ufw logging low >/dev/null
ufw --force enable >/dev/null || die "Firewall nije mogao da se uključi (sudo ufw enable)."
msg "Firewall je uključen: dolazne veze zabranjene, odlazne dozvoljene (Settings → Firewall (status))."
