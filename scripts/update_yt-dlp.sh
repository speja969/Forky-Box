#!/usr/bin/env bash
# Najnoviji yt-dlp (naslednik youtube-dl-a) preko pipx-a, u ~/.local/bin.
#
#   ./scripts/update_yt-dlp.sh        (bez sudo)
#
# Debianov paket yt-dlp je već instaliran, ali sajtovi se često menjaju pa
# ponekad zatreba novija verzija. pipx je drži odvojeno od sistema, a
# ~/.local/bin je u PATH-u pre /usr/bin.

set -Euo pipefail

[[ ${EUID} -ne 0 ]] || { echo "Pokreni bez sudo (instalira se samo za tvog korisnika)." >&2; exit 1; }
command -v pipx >/dev/null 2>&1 || { echo "Nema pipx-a: sudo apt install pipx" >&2; exit 1; }

if pipx list --short 2>/dev/null | grep -q '^yt-dlp '; then
    pipx upgrade yt-dlp
else
    pipx install yt-dlp
fi
pipx ensurepath >/dev/null 2>&1 || true
echo "yt-dlp: $("${HOME}/.local/bin/yt-dlp" --version)"
