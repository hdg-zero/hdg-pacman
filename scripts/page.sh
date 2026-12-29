#!/usr/bin/env bash
# Écrit la page d'accueil du dépôt, avec les versions réellement publiées.
#
#   scripts/page.sh DOSSIER    dossier écrit par scripts/build.sh ; ajoute index.html et logo.svg
#
# Demande bsdtar et gpg, sans clé secrète.
set -euo pipefail
shopt -s inherit_errexit

site=$(realpath "${1:?usage : scripts/page.sh DOSSIER}")
cd "$(dirname "$0")/.."

fingerprint=$(gpg --batch --with-colons --show-keys hdg.asc | awk -F: '$1 == "fpr" { print $10; exit }')

# Le nom, la version et la description viennent des paquets : ils sont affichés comme du texte.
escape() { sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g'; }

rows=$(
  while read -r name; do
    info=$(bsdtar -xOf "$site/x86_64/$name"-[0-9]*.pkg.tar.zst .PKGINFO | escape)
    field() { sed -n "s/^$1 = //p" <<<"$info"; }
    printf '    <li><a href="https://hdg-zero.github.io/%s/">%s</a> <span>%s</span> <code>%s</code></li>\n' \
      "$name" "$name" "$(field pkgdesc)" "$(field pkgver)"
  done < <(grep -Ev '^(#|$)' packages.txt)
)
# agent-ws reste dans la liste, mais il ne s'installe que sur décision : il crée un compte et un conteneur.
packages=$(grep -E '^hdg-' packages.txt | paste -sd' ')

page=$(<page/index.html)
page=${page//@APPLICATIONS@/"$rows"}
page=${page//@EMPREINTE@/"$fingerprint"}
page=${page//@PAQUETS@/"$packages"}
page=${page//@DATE_ISO@/"$(date -u +%Y-%m-%dT%H:%MZ)"}
page=${page//@DATE@/"$(date -u '+%d/%m/%Y à %H:%M UTC')"}
printf '%s\n' "$page" >"$site/index.html"
cp page/logo.svg "$site/"

[[ -n $fingerprint && -n $packages ]] || { echo "Erreur : empreinte ou liste des paquets vide" >&2; exit 1; }
if grep -oE '@[A-Z_]+@' "$site/index.html"; then
  echo "Erreur : la page contient encore les mots ci-dessus" >&2
  exit 1
fi
