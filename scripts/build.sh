#!/usr/bin/env bash
# Signe les paquets téléchargés et crée la base de données du dépôt.
#
#   scripts/build.sh TÉLÉCHARGEMENTS DOSSIER    écrit DOSSIER/x86_64/
#
# Demande Arch Linux et une clé secrète dans le trousseau GnuPG, celle de hdg.asc.
set -euo pipefail

downloads=$(realpath "${1:?usage : scripts/build.sh TÉLÉCHARGEMENTS DOSSIER}")
output=${2:?usage : scripts/build.sh TÉLÉCHARGEMENTS DOSSIER}
cd "$(dirname "$0")/.."

fail() {
  echo "Erreur : $*" >&2
  exit 1
}

fingerprint=$(gpg --batch --with-colons --show-keys hdg.asc | awk -F: '$1 == "fpr" { print $10; exit }')
gpg --batch --list-secret-keys "$fingerprint" >/dev/null 2>&1 || fail "la clé secrète de hdg.asc est absente"

repo=$output/x86_64
[[ ! -e $repo ]] || fail "$repo existe déjà"
mkdir -p "$repo"
repo=$(realpath "$repo")

while read -r name; do
  files=("$downloads/$name"/*.pkg.tar.zst)
  [[ ${#files[@]} -eq 1 && -f ${files[0]} ]] || fail "$name : un seul paquet attendu"

  info=$(bsdtar -xOf "${files[0]}" .PKGINFO)
  field() { sed -n "s/^$1 = //p" <<<"$info"; }
  [[ $(field pkgname) == "$name" ]] || fail "$name : le paquet s'appelle $(field pkgname)"
  [[ $(field arch) =~ ^(x86_64|any)$ ]] || fail "$name : architecture $(field arch) non prise en charge"

  # Nom habituel, avec la version : sans elle, pacman prendrait la nouvelle version pour l'ancienne,
  # déjà dans son cache.
  package=$repo/$name-$(field pkgver)-$(field arch).pkg.tar.zst
  install -m644 "${files[0]}" "$package"
  gpg --batch --no-armor --local-user "$fingerprint" --detach-sign "$package"
done < <(grep -Ev '^(#|$)' packages.txt)

repo-add --quiet "$repo/hdg.db.tar.gz" "$repo"/*.pkg.tar.zst
# GitHub Pages ne sert pas les liens symboliques.
for database in db files; do
  mv --force "$repo/hdg.$database.tar.gz" "$repo/hdg.$database"
done

cp hdg.asc "$output/"
scripts/page.sh "$output"
