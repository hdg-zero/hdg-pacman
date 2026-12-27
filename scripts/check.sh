#!/usr/bin/env bash
# Vérifie le dépôt comme le ferait un poste : clé importée, signatures exigées, dépendances résolues.
#
#   scripts/check.sh DOSSIER    dossier écrit par scripts/build.sh
#
# À lancer en root sur Arch Linux. Rien n'est installé et le trousseau du système n'est pas modifié.
set -euo pipefail

site=$(realpath "${1:?usage : scripts/check.sh DOSSIER}")
cd "$(dirname "$0")/.."

work=$(mktemp -d)
trap 'gpgconf --homedir "$work/gnupg" --kill all; rm -rf "$work"' EXIT
# pacman télécharge sous un autre compte.
chmod 755 "$work"
mkdir -p "$work"/{gnupg,db,cache}

cat >"$work/pacman.conf" <<CONF
[options]
Architecture = x86_64
DBPath = $work/db
CacheDir = $work/cache
GPGDir = $work/gnupg
SigLevel = Required DatabaseOptional

[hdg]
Server = file://$site/x86_64

[core]
SigLevel = Never
Include = /etc/pacman.d/mirrorlist

[extra]
SigLevel = Never
Include = /etc/pacman.d/mirrorlist
CONF

fingerprint=$(gpg --batch --with-colons --show-keys "$site/hdg.asc" | awk -F: '$1 == "fpr" { print $10; exit }')
key() { pacman-key --config "$work/pacman.conf" --gpgdir "$work/gnupg" "$@"; }
key --init
key --add "$site/hdg.asc"
key --lsign-key "$fingerprint"

mapfile -t names < <(grep -Ev '^(#|$)' packages.txt)
targets=("${names[@]/#/hdg/}")
pacman --config "$work/pacman.conf" -Sy
# Toutes les dépendances existent dans les dépôts officiels ou dans celui-ci.
pacman --config "$work/pacman.conf" -Sp --print-format '%r/%n %v' "${targets[@]}" | grep '^hdg/'
# Télécharge les paquets et contrôle leur signature.
pacman --config "$work/pacman.conf" -Swdd --noconfirm "${targets[@]}"
echo "Dépôt vérifié."
